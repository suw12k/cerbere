import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/account.dart';
import '../models/security_event.dart';
import '../models/settings.dart';
import 'device_security.dart';
import 'pin_hasher.dart';
import 'storage.dart';

/// Résultat d'une tentative de déverrouillage.
enum UnlockResult { ok, mauvaisCode, bloque }

/// Le coffre-fort de Cerbère : il garde les comptes, le code PIN,
/// le journal de sécurité et l'état verrouillé / déverrouillé.
///
/// Les écrans "écoutent" le coffre (ChangeNotifier) et se mettent à jour
/// automatiquement quand quelque chose change.
class Vault extends ChangeNotifier {
  Vault({
    StorageService? storage,
    DeviceSecurity? device,
    DateTime Function()? clock,
    this.pinIterations = PinHasher.defaultIterations,
    this.useIsolate = true,
  })  : _storage = storage ?? StorageService(),
        device = device ?? DeviceSecurity(),
        _clock = clock ?? DateTime.now;

  final StorageService _storage;
  final DeviceSecurity device;
  final DateTime Function() _clock;

  /// Nombre de tours PBKDF2 pour les nouveaux PIN (réduit dans les tests).
  final int pinIterations;

  /// Calcule les empreintes dans un isolate (thread séparé) pour ne pas
  /// figer l'interface. Désactivé dans les tests.
  final bool useIsolate;

  /// Nombre d'essais ratés avant blocage temporaire.
  static const int essaisAvantBlocage = 5;
  static const int journalMax = 200;

  /// > 0 pendant une action qui fait passer l'app en arrière-plan sans que
  /// l'utilisateur la quitte (ex : demande d'accès à la caméra). Évite un
  /// verrouillage automatique au mauvais moment.
  int pauseVerrouillageAuto = 0;

  bool _charge = false;
  bool _deverrouille = false;
  bool _modePiege = false;
  bool _biometrieDisponible = false;

  List<Account> _comptes = [];
  List<Account> _comptesPiege = [];
  List<SecurityEvent> _journal = [];
  CerbereSettings _settings = const CerbereSettings();
  PinRecord? _pin;
  PinRecord? _pinPiege;
  int _essaisRates = 0;
  DateTime? _bloqueJusqua;

  // ---------------------------------------------------------------------
  // Lecture de l'état
  // ---------------------------------------------------------------------

  bool get charge => _charge;
  bool get deverrouille => _deverrouille;
  bool get aUnPin => _pin != null;

  /// true quand on a ouvert l'app avec le code piège : on montre un faux
  /// coffre-fort, sans les vrais comptes.
  bool get modePiege => _modePiege;
  bool get aUnCodePiege => _pinPiege != null;
  bool get biometrieDisponible => _biometrieDisponible;
  bool get biometrieActive => _settings.biometrie && _biometrieDisponible;
  CerbereSettings get settings => _settings;
  int get essaisRates => _essaisRates;

  List<Account> get comptes =>
      List.unmodifiable(_modePiege ? _comptesPiege : _comptes);

  /// Le vrai journal n'est jamais visible en mode piège.
  List<SecurityEvent> get journal =>
      _modePiege ? const [] : List.unmodifiable(_journal.reversed);

  /// Temps restant avant de pouvoir réessayer (null si pas bloqué).
  Duration? get blocageRestant {
    final fin = _bloqueJusqua;
    if (fin == null) return null;
    final reste = fin.difference(_clock());
    return reste.isNegative ? null : reste;
  }

  // ---------------------------------------------------------------------
  // Chargement
  // ---------------------------------------------------------------------

  Future<void> charger() async {
    await _storage.migrerDepuisV1();

    final comptes = await _storage.readJson(StorageService.keyComptes);
    _comptes = _lireComptes(comptes);
    _comptesPiege =
        _lireComptes(await _storage.readJson(StorageService.keyComptesPiege));

    final pin = await _storage.readJson(StorageService.keyPin);
    _pin = pin == null ? null : PinRecord.fromJson(pin as Map<String, dynamic>);
    final pinPiege = await _storage.readJson(StorageService.keyPinPiege);
    _pinPiege = pinPiege == null
        ? null
        : PinRecord.fromJson(pinPiege as Map<String, dynamic>);

    final settings = await _storage.readJson(StorageService.keyParametres);
    if (settings != null) {
      _settings = CerbereSettings.fromJson(settings as Map<String, dynamic>);
    }

    final journal = await _storage.readJson(StorageService.keyJournal);
    if (journal != null) {
      _journal = (journal as List)
          .map((e) => SecurityEvent.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final blocage = await _storage.readJson(StorageService.keyBlocage);
    if (blocage != null) {
      final b = blocage as Map<String, dynamic>;
      _essaisRates = b['essais'] as int? ?? 0;
      final fin = b['jusqua'] as String?;
      _bloqueJusqua = fin == null ? null : DateTime.parse(fin);
    }

    _biometrieDisponible = await device.biometrieDisponible();
    await device.setEcranProtege(_settings.ecranProtege);

    _charge = true;
    notifyListeners();
  }

  List<Account> _lireComptes(dynamic json) {
    if (json == null) return [];
    return (json as List)
        .map((e) => Account.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------------------------------------------------------------------
  // Code PIN
  // ---------------------------------------------------------------------

  Future<PinRecord> _creerEmpreinte(String pin) {
    final args = _PinArgs(pin, pinIterations, null);
    return useIsolate ? compute(_creerPin, args) : Future.value(_creerPin(args));
  }

  Future<bool> _verifier(String pin, PinRecord record) {
    final args = _PinArgs(pin, record.iterations, record);
    return useIsolate
        ? compute(_verifierPin, args)
        : Future.value(_verifierPin(args));
  }

  /// Premier lancement : création du code PIN.
  Future<void> creerPin(String pin) async {
    _pin = await _creerEmpreinte(pin);
    await _storage.writeJson(StorageService.keyPin, _pin!.toJson());
    _deverrouille = true;
    _modePiege = false;
    await _log(SecurityEventType.pinCree);
    notifyListeners();
  }

  /// Tentative de déverrouillage avec un code PIN.
  Future<UnlockResult> deverrouillerAvecPin(String pin) async {
    if (blocageRestant != null) return UnlockResult.bloque;
    final pinRecord = _pin;
    if (pinRecord == null) return UnlockResult.mauvaisCode;

    if (await _verifier(pin, pinRecord)) {
      await _reinitialiserEssais();
      _deverrouille = true;
      _modePiege = false;
      await _log(SecurityEventType.deverrouillagePin);
      notifyListeners();
      return UnlockResult.ok;
    }

    final piege = _pinPiege;
    if (piege != null && await _verifier(pin, piege)) {
      // Code piège : on ouvre un faux coffre. Le vrai propriétaire le verra
      // dans son journal, mais la personne qui force l'ouverture ne voit rien.
      await _reinitialiserEssais();
      await _log(SecurityEventType.deverrouillagePin, 'avec le code piège');
      _deverrouille = true;
      _modePiege = true;
      notifyListeners();
      return UnlockResult.ok;
    }

    _essaisRates++;
    await _log(
      SecurityEventType.echecPin,
      'Essai raté n°$_essaisRates',
    );
    if (_essaisRates >= essaisAvantBlocage) {
      // 30 s, puis 1 min, 2 min, 4 min... (maximum 15 min)
      final palier = _essaisRates - essaisAvantBlocage;
      final secondes = min(30 * pow(2, palier).toInt(), 15 * 60);
      _bloqueJusqua = _clock().add(Duration(seconds: secondes));
      await _log(SecurityEventType.blocage, 'Bloquée pendant $secondes s');
    }
    await _sauverBlocage();
    notifyListeners();
    return blocageRestant != null ? UnlockResult.bloque : UnlockResult.mauvaisCode;
  }

  /// Déverrouillage par empreinte (toujours le vrai coffre).
  Future<bool> deverrouillerAvecBiometrie() async {
    if (!biometrieActive || blocageRestant != null) return false;
    final ok = await device.authentifier();
    if (ok) {
      await _reinitialiserEssais();
      _deverrouille = true;
      _modePiege = false;
      await _log(SecurityEventType.deverrouillageBiometrie);
    } else {
      await _log(SecurityEventType.echecBiometrie);
    }
    notifyListeners();
    return ok;
  }

  void verrouiller({bool automatique = false}) {
    if (!_deverrouille) return;
    final etaitPiege = _modePiege;
    _deverrouille = false;
    _modePiege = false;
    if (!etaitPiege) {
      _log(SecurityEventType.verrouillage, automatique ? 'automatique' : '');
    }
    notifyListeners();
  }

  /// Change le code PIN (il faut connaître l'ancien).
  Future<bool> changerPin(String ancien, String nouveau) async {
    final pinRecord = _pin;
    if (_modePiege || pinRecord == null) return false;
    if (!await _verifier(ancien, pinRecord)) return false;
    final piege = _pinPiege;
    if (piege != null && await _verifier(nouveau, piege)) return false;
    _pin = await _creerEmpreinte(nouveau);
    await _storage.writeJson(StorageService.keyPin, _pin!.toJson());
    await _log(SecurityEventType.pinModifie);
    notifyListeners();
    return true;
  }

  /// Configure le code piège. Il doit être différent du vrai code.
  Future<bool> definirCodePiege(String pin) async {
    final pinRecord = _pin;
    if (_modePiege || pinRecord == null) return false;
    if (await _verifier(pin, pinRecord)) return false;
    _pinPiege = await _creerEmpreinte(pin);
    await _storage.writeJson(StorageService.keyPinPiege, _pinPiege!.toJson());
    await _log(SecurityEventType.codePiegeActive);
    notifyListeners();
    return true;
  }

  Future<void> supprimerCodePiege() async {
    if (_modePiege) return;
    _pinPiege = null;
    _comptesPiege = [];
    await _storage.writeJson(StorageService.keyPinPiege, null);
    await _storage.writeJson(StorageService.keyComptesPiege, null);
    await _log(SecurityEventType.codePiegeSupprime);
    notifyListeners();
  }

  Future<void> _reinitialiserEssais() async {
    _essaisRates = 0;
    _bloqueJusqua = null;
    await _sauverBlocage();
  }

  Future<void> _sauverBlocage() => _storage.writeJson(StorageService.keyBlocage, {
        'essais': _essaisRates,
        'jusqua': _bloqueJusqua?.toIso8601String(),
      });

  // ---------------------------------------------------------------------
  // Comptes
  // ---------------------------------------------------------------------

  Future<void> ajouterCompte(Account compte) async {
    _listeActive.add(compte);
    await _sauverComptes();
    await _log(SecurityEventType.compteAjoute, compte.issuer);
    notifyListeners();
  }

  Future<void> modifierCompte(Account compte) async {
    final liste = _listeActive;
    final i = liste.indexWhere((c) => c.id == compte.id);
    if (i < 0) return;
    liste[i] = compte;
    await _sauverComptes();
    await _log(SecurityEventType.compteModifie, compte.issuer);
    notifyListeners();
  }

  Future<void> supprimerCompte(Account compte) async {
    _listeActive.removeWhere((c) => c.id == compte.id);
    await _sauverComptes();
    await _log(SecurityEventType.compteSupprime, compte.issuer);
    notifyListeners();
  }

  /// Change l'ordre des comptes (glisser-déposer).
  Future<void> deplacerCompte(int ancienIndex, int nouvelIndex) async {
    final liste = _listeActive;
    final compte = liste.removeAt(ancienIndex);
    liste.insert(nouvelIndex, compte);
    await _sauverComptes();
    notifyListeners();
  }

  /// Un compte avec la même clé existe-t-il déjà ?
  bool existeDeja(String secret) =>
      _listeActive.any((c) => c.secret == secret.toUpperCase());

  List<Account> get _listeActive => _modePiege ? _comptesPiege : _comptes;

  Future<void> _sauverComptes() => _storage.writeJson(
        _modePiege ? StorageService.keyComptesPiege : StorageService.keyComptes,
        _listeActive.map((c) => c.toJson()).toList(),
      );

  // ---------------------------------------------------------------------
  // Paramètres et journal
  // ---------------------------------------------------------------------

  Future<void> modifierParametres(CerbereSettings nouveaux) async {
    // En mode piège, seuls les réglages d'affichage changent "pour de faux".
    if (_modePiege) {
      _settings = _settings.copyWith(masquerCodes: nouveaux.masquerCodes);
      notifyListeners();
      return;
    }
    _settings = nouveaux;
    await _storage.writeJson(StorageService.keyParametres, _settings.toJson());
    await device.setEcranProtege(_settings.ecranProtege);
    await _log(SecurityEventType.parametresModifies);
    notifyListeners();
  }

  Future<void> effacerJournal() async {
    if (_modePiege) return;
    _journal = [];
    await _storage.writeJson(StorageService.keyJournal, []);
    notifyListeners();
  }

  Future<void> _log(SecurityEventType type, [String detail = '']) async {
    if (_modePiege) return; // rien ne trahit le faux coffre
    _journal.add(SecurityEvent(type: type, date: _clock(), detail: detail));
    if (_journal.length > journalMax) {
      _journal = _journal.sublist(_journal.length - journalMax);
    }
    await _storage.writeJson(
      StorageService.keyJournal,
      _journal.map((e) => e.toJson()).toList(),
    );
  }
}

// -----------------------------------------------------------------------
// Fonctions exécutées dans un isolate (elles doivent être "top-level").
// -----------------------------------------------------------------------

class _PinArgs {
  final String pin;
  final int iterations;
  final PinRecord? record;
  const _PinArgs(this.pin, this.iterations, this.record);
}

PinRecord _creerPin(_PinArgs a) =>
    PinHasher.create(a.pin, iterations: a.iterations);

bool _verifierPin(_PinArgs a) => PinHasher.verify(a.pin, a.record!);
