import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/vault.dart';
import '../theme.dart';
import '../vault_scope.dart';
import '../widgets/cerbere_logo.dart';
import '../widgets/pin_entry.dart';

/// Écran de verrouillage.
/// - creation = true : premier lancement, on crée le code PIN (2 étapes).
/// - creation = false : on déverrouille avec le PIN ou l'empreinte.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.creation});

  final bool creation;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String? _premierPin; // création : le PIN tapé à l'étape 1
  String? _erreur;
  Timer? _minuteur;
  bool _biometrieProposee = false;

  @override
  void initState() {
    super.initState();
    // Rafraîchit le compte à rebours en cas de blocage.
    _minuteur = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && VaultScope.read(context).blocageRestant != null) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Propose l'empreinte automatiquement à l'ouverture.
    final vault = VaultScope.read(context);
    if (!widget.creation && !_biometrieProposee && vault.biometrieActive) {
      _biometrieProposee = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _biometrie());
    }
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    super.dispose();
  }

  Future<void> _biometrie() async {
    final vault = VaultScope.read(context);
    final ok = await vault.deverrouillerAvecBiometrie();
    if (!ok && mounted) {
      setState(() => _erreur = 'Empreinte non reconnue. Utilise ton code PIN.');
    }
  }

  Future<bool> _surPinCreation(String pin) async {
    if (_premierPin == null) {
      if (_estTropSimple(pin)) {
        setState(() => _erreur = 'Code trop simple, choisis-en un autre.');
        return false;
      }
      setState(() {
        _premierPin = pin;
        _erreur = null;
      });
      return true;
    }
    if (pin != _premierPin) {
      setState(() {
        _premierPin = null;
        _erreur = 'Les deux codes ne correspondent pas. Recommence.';
      });
      return false;
    }
    await VaultScope.read(context).creerPin(pin);
    return true;
  }

  Future<bool> _surPinDeverrouillage(String pin) async {
    final vault = VaultScope.read(context);
    final resultat = await vault.deverrouillerAvecPin(pin);
    if (!mounted) return resultat == UnlockResult.ok;
    switch (resultat) {
      case UnlockResult.ok:
        return true;
      case UnlockResult.bloque:
        setState(() => _erreur = null);
        return false;
      case UnlockResult.mauvaisCode:
        final restants = Vault.essaisAvantBlocage - vault.essaisRates;
        setState(() {
          _erreur = restants > 0
              ? 'Code incorrect. Encore $restants essai${restants > 1 ? 's' : ''} avant blocage.'
              : 'Code incorrect.';
        });
        return false;
    }
  }

  /// Refuse les codes évidents : 000000, 123456, 654321...
  static bool _estTropSimple(String pin) {
    if (pin.split('').toSet().length == 1) return true;
    const suites = ['0123456789', '9876543210'];
    return suites.any((s) => s.contains(pin));
  }

  String _formatDuree(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final vault = VaultScope.of(context);
    final blocage = widget.creation ? null : vault.blocageRestant;

    final String titre;
    final String sousTitre;
    if (widget.creation) {
      titre = _premierPin == null ? 'Crée ton code PIN' : 'Confirme ton code';
      sousTitre = _premierPin == null
          ? '6 chiffres. Il protège l\'accès à tous tes comptes.'
          : 'Tape le même code une seconde fois.';
    } else {
      titre = 'Cerbère est verrouillé';
      sousTitre = blocage != null
          ? 'Trop d\'essais ratés. Réessaie dans ${_formatDuree(blocage)}.'
          : 'Entre ton code PIN';
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CerbereLogo(taille: 88),
                const SizedBox(height: 12),
                const Text(
                  'CERBÈRE',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 6,
                    color: CerbereTheme.texteSecondaire,
                  ),
                ),
                const SizedBox(height: 32),
                PinEntryView(
                  // Nouvelle clé à chaque étape : la saisie repart de zéro.
                  key: ValueKey(_premierPin == null ? 'etape1' : 'etape2'),
                  titre: titre,
                  sousTitre: sousTitre,
                  erreur: _erreur,
                  bloque: blocage != null,
                  onComplete: widget.creation
                      ? _surPinCreation
                      : _surPinDeverrouillage,
                  onBiometrie: !widget.creation && vault.biometrieActive
                      ? _biometrie
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
