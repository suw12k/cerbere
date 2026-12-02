import 'package:flutter/material.dart';

import '../models/account.dart';
import '../services/totp.dart';

/// Écran d'ajout d'un compte : saisie manuelle ou lien otpauth://.
/// (Le scan de QR code arrivera dans une prochaine version.)
class AddAccountScreen extends StatefulWidget {
  const AddAccountScreen({super.key});

  @override
  State<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends State<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _issuerCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _secretCtrl = TextEditingController();
  final _uriCtrl = TextEditingController();
  int _digits = 6;

  @override
  void dispose() {
    _issuerCtrl.dispose();
    _nameCtrl.dispose();
    _secretCtrl.dispose();
    _uriCtrl.dispose();
    super.dispose();
  }

  void _saveManual() {
    if (!_formKey.currentState!.validate()) return;
    final account = Account(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      issuer: _issuerCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      secret: _secretCtrl.text.replaceAll(' ', '').toUpperCase(),
      digits: _digits,
    );
    Navigator.pop(context, account);
  }

  void _saveFromUri() {
    try {
      final account = Account.fromOtpAuthUri(_uriCtrl.text);
      if (!Totp.isValidSecret(account.secret)) {
        throw const FormatException('La clé secrète du lien est invalide.');
      }
      Navigator.pop(context, account);
    } on FormatException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un compte')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // --- Option 1 : saisie manuelle ---
            const Text(
              'Saisie manuelle',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sur le site, choisis « Je ne peux pas scanner le QR code » '
              'pour afficher la clé secrète.',
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _issuerCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Service (ex : Discord)',
                      prefixIcon: Icon(Icons.apps),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Indique le nom du service'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Compte (ex : ton e-mail) – facultatif',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _secretCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Clé secrète',
                      prefixIcon: Icon(Icons.key),
                      border: OutlineInputBorder(),
                    ),
                    autocorrect: false,
                    enableSuggestions: false,
                    validator: (v) => Totp.isValidSecret(v ?? '')
                        ? null
                        : 'Clé invalide (lettres A-Z et chiffres 2-7 uniquement)',
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _digits,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de chiffres',
                      prefixIcon: Icon(Icons.pin),
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 6, child: Text('6 chiffres (standard)')),
                      DropdownMenuItem(value: 8, child: Text('8 chiffres')),
                    ],
                    onChanged: (v) => setState(() => _digits = v ?? 6),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saveManual,
                      icon: const Icon(Icons.check),
                      label: const Text('Ajouter le compte'),
                    ),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('OU', style: TextStyle(color: Colors.white54)),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            ),

            // --- Option 2 : lien otpauth:// ---
            const Text(
              'Coller un lien otpauth://',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _uriCtrl,
              decoration: const InputDecoration(
                hintText: 'otpauth://totp/Service:compte?secret=...',
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
              ),
              autocorrect: false,
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _saveFromUri,
                icon: const Icon(Icons.download),
                label: const Text('Importer depuis le lien'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
