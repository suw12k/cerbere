import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/account.dart';
import '../services/totp.dart';
import '../theme.dart';
import '../vault_scope.dart';
import 'scan_screen.dart';

/// Écran d'ajout d'un compte : QR code, clé secrète ou lien otpauth://.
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
  bool _secretVisible = false;

  /// Le scan marche sur Android, iPhone et dans le navigateur.
  bool get _scanDisponible =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void dispose() {
    _issuerCtrl.dispose();
    _nameCtrl.dispose();
    _secretCtrl.dispose();
    _uriCtrl.dispose();
    super.dispose();
  }

  void _erreur(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Vérifie le compte puis le renvoie à l'écran principal.
  void _valider(Account compte) {
    if (!Totp.isValidSecret(compte.secret)) {
      _erreur('La clé secrète est invalide.');
      return;
    }
    if (VaultScope.read(context).existeDeja(compte.secret)) {
      _erreur('Ce compte est déjà dans Cerbère.');
      return;
    }
    Navigator.pop(context, compte);
  }

  Future<void> _scanner() async {
    final texte = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
    if (texte == null || !mounted) return;
    _depuisLien(texte);
  }

  void _depuisLien(String texte) {
    try {
      _valider(Account.fromOtpAuthUri(texte));
    } on FormatException catch (e) {
      _erreur(e.message);
    }
  }

  void _depuisFormulaire() {
    if (!_formKey.currentState!.validate()) return;
    _valider(Account(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      issuer: _issuerCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      secret: _secretCtrl.text.replaceAll(' ', '').toUpperCase(),
      digits: _digits,
    ));
  }

  Widget _titre(String texte) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          texte,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      );

  Widget _separateur() => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('OU', style: TextStyle(color: CerbereTheme.texteSecondaire)),
            ),
            Expanded(child: Divider()),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un compte')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // --- Option 1 : QR code ---
            if (_scanDisponible) ...[
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: _scanner,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text(
                    'Scanner un QR code',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
              _separateur(),
            ],

            // --- Option 2 : saisie manuelle ---
            _titre('Saisir la clé secrète'),
            const Text(
              'Sur le site, choisis « Je ne peux pas scanner le QR code » '
              'pour afficher la clé.',
              style: TextStyle(color: CerbereTheme.texteSecondaire),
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
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Indique le nom du service'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Compte (ex : ton e-mail), facultatif',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _secretCtrl,
                    obscureText: !_secretVisible,
                    decoration: InputDecoration(
                      labelText: 'Clé secrète',
                      prefixIcon: const Icon(Icons.key),
                      suffixIcon: IconButton(
                        icon: Icon(_secretVisible
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => _secretVisible = !_secretVisible),
                      ),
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
                      prefixIcon: Icon(Icons.pin_outlined),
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
                    child: OutlinedButton.icon(
                      onPressed: _depuisFormulaire,
                      icon: const Icon(Icons.check),
                      label: const Text('Ajouter le compte'),
                    ),
                  ),
                ],
              ),
            ),

            _separateur(),

            // --- Option 3 : lien otpauth:// ---
            _titre('Coller un lien otpauth://'),
            TextField(
              controller: _uriCtrl,
              decoration: const InputDecoration(
                hintText: 'otpauth://totp/Service:compte?secret=...',
                prefixIcon: Icon(Icons.link),
              ),
              autocorrect: false,
              maxLines: 2,
              minLines: 1,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _depuisLien(_uriCtrl.text),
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
