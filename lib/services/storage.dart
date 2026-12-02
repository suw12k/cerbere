import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/account.dart';

/// Sauvegarde des comptes sur l'appareil.
///
/// ⚠️ V1 : les données sont stockées sans chiffrement, c'est OK pour
/// développer et tester. En V2, on passera à un stockage chiffré
/// (flutter_secure_storage + AES-256) : c'est une des "3 têtes" de Cerbère.
class StorageService {
  static const _key = 'cerbere_accounts';

  Future<List<Account>> loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Account.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveAccounts(List<Account> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(accounts.map((a) => a.toJson()).toList());
    await prefs.setString(_key, raw);
  }
}
