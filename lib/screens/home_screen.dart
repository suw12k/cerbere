import 'dart:async';

import 'package:flutter/material.dart';

import '../models/account.dart';
import '../services/storage.dart';
import '../widgets/account_tile.dart';
import 'add_account_screen.dart';

/// Écran principal : la liste des comptes et leurs codes.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  List<Account> _accounts = [];
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    // Rafraîchit l'écran chaque seconde (codes + compte à rebours).
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final accounts = await _storage.loadAccounts();
    setState(() {
      _accounts = accounts;
      _loading = false;
    });
  }

  Future<void> _addAccount() async {
    final account = await Navigator.push<Account>(
      context,
      MaterialPageRoute(builder: (_) => const AddAccountScreen()),
    );
    if (account == null) return;
    setState(() => _accounts.add(account));
    await _storage.saveAccounts(_accounts);
  }

  Future<void> _deleteAccount(Account account) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce compte ?'),
        content: Text(
          'Le compte ${account.issuer} sera retiré de Cerbère.\n\n'
          'Attention : si la double authentification est toujours active sur '
          'ce site, tu ne pourras plus générer de code pour te connecter.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _accounts.removeWhere((a) => a.id == account.id));
    await _storage.saveAccounts(_accounts);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield, color: Color(0xFFC62828)),
            SizedBox(width: 8),
            Text(
              'Cerbère',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _accounts.isEmpty
              ? _buildEmpty()
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 96),
                  itemCount: _accounts.length,
                  itemBuilder: (context, i) => AccountTile(
                    account: _accounts[i],
                    onDelete: () => _deleteAccount(_accounts[i]),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAccount,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_outlined, size: 80, color: Colors.white24),
            SizedBox(height: 16),
            Text(
              'Aucun compte protégé',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            Text(
              'Appuie sur « Ajouter » pour protéger ton premier compte.\n'
              'Astuce : appui long sur un compte pour le supprimer.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}
