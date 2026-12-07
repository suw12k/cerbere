import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stockage chiffré de Cerbère.
///
/// Toutes les données passent par flutter_secure_storage :
/// - Android : chiffrement AES avec une clé protégée par l'Android Keystore
///   (la clé ne sort jamais de la puce de sécurité du téléphone) ;
/// - Web : chiffrement AES-GCM via l'API WebCrypto du navigateur.
class StorageService {
  StorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const keyComptes = 'comptes';
  static const keyComptesPiege = 'comptes_piege';
  static const keyPin = 'pin';
  static const keyPinPiege = 'pin_piege';
  static const keyParametres = 'parametres';
  static const keyJournal = 'journal';
  static const keyBlocage = 'blocage';

  /// Ancienne clé de la V1 (stockage non chiffré).
  static const _ancienneCleV1 = 'cerbere_accounts';

  Future<dynamic> readJson(String key) async {
    final raw = await _storage.read(key: key);
    if (raw == null) return null;
    return jsonDecode(raw);
  }

  Future<void> writeJson(String key, Object? value) async {
    if (value == null) {
      await _storage.delete(key: key);
    } else {
      await _storage.write(key: key, value: jsonEncode(value));
    }
  }

  /// Migration V1 -> V2 : si des comptes ont été enregistrés en clair par
  /// la V1, on les déplace dans le stockage chiffré puis on efface l'ancien.
  Future<void> migrerDepuisV1() async {
    final prefs = await SharedPreferences.getInstance();
    final ancien = prefs.getString(_ancienneCleV1);
    if (ancien == null) return;
    final existant = await _storage.read(key: keyComptes);
    if (existant == null) {
      await _storage.write(key: keyComptes, value: ancien);
    }
    await prefs.remove(_ancienneCleV1);
  }
}
