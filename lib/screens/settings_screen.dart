import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../vault_scope.dart';
import '../widgets/cerbere_logo.dart';
import 'journal_screen.dart';
import 'pin_prompt_screen.dart';

/// Paramètres de Cerbère.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _delais = {
    0: 'Immédiatement',
    30: 'Après 30 secondes',
    60: 'Après 1 minute',
    300: 'Après 5 minutes',
  };

  void _info(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _changerPin(BuildContext context) async {
    final vault = VaultScope.read(context);
    final ancien = await demanderPin(context, titre: 'Code PIN actuel');
    if (ancien == null || !context.mounted) return;
    final nouveau = await demanderPin(
      context,
      titre: 'Nouveau code PIN',
      sousTitre: '6 chiffres',
      confirmer: true,
    );
    if (nouveau == null || !context.mounted) return;
    final ok = await vault.changerPin(ancien, nouveau);
    if (!context.mounted) return;
    _info(
      context,
      ok
          ? 'Code PIN modifié ✅'
          : 'Échec : code actuel incorrect, ou nouveau code identique au code piège.',
    );
  }

  Future<void> _configurerCodePiege(BuildContext context) async {
    final vault = VaultScope.read(context);
    final accepte = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.theater_comedy_outlined, size: 36),
        title: const Text('Le code piège'),
        content: const Text(
          'Si quelqu\'un te force à ouvrir Cerbère, tape ce code à la place '
          'du vrai : l\'app s\'ouvre normalement, mais sur un faux coffre-fort '
          'vide. Tes vrais comptes restent cachés.\n\n'
          'Ce code doit être différent de ton vrai code PIN.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Choisir le code'),
          ),
        ],
      ),
    );
    if (accepte != true || !context.mounted) return;
    final pin = await demanderPin(
      context,
      titre: 'Code piège',
      sousTitre: '6 chiffres, différent de ton vrai code',
      confirmer: true,
    );
    if (pin == null || !context.mounted) return;
    final ok = await vault.definirCodePiege(pin);
    if (!context.mounted) return;
    _info(
      context,
      ok ? 'Code piège activé 🎭' : 'Ce code est identique à ton vrai code PIN.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final vault = VaultScope.of(context);
    final s = vault.settings;
    final piege = vault.modePiege;
    final estAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        children: [
          // En mode piège, on n'affiche pas les réglages de sécurité.
          if (!piege) ...[
            const _Section('Sécurité'),
            ListTile(
              leading: const Icon(Icons.pin_outlined),
              title: const Text('Changer le code PIN'),
              onTap: () => _changerPin(context),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint),
              title: const Text('Déverrouillage par empreinte'),
              subtitle: Text(vault.biometrieDisponible
                  ? 'Empreinte digitale ou visage'
                  : 'Non disponible sur cet appareil'),
              value: s.biometrie && vault.biometrieDisponible,
              onChanged: vault.biometrieDisponible
                  ? (v) => vault.modifierParametres(s.copyWith(biometrie: v))
                  : null,
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Verrouillage automatique'),
              subtitle: Text(_delais[s.verrouillageAutoSecondes] ??
                  'Après ${s.verrouillageAutoSecondes} secondes'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final choix = await showDialog<int>(
                  context: context,
                  builder: (context) => SimpleDialog(
                    title: const Text('Verrouiller l\'app quand elle passe en arrière-plan'),
                    children: _delais.entries
                        .map((e) => SimpleDialogOption(
                              onPressed: () => Navigator.pop(context, e.key),
                              child: Row(
                                children: [
                                  Icon(
                                    e.key == s.verrouillageAutoSecondes
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    color: CerbereTheme.rouge,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(e.value),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                );
                if (choix != null) {
                  await vault.modifierParametres(
                      s.copyWith(verrouillageAutoSecondes: choix));
                }
              },
            ),
            if (estAndroid)
              SwitchListTile(
                secondary: const Icon(Icons.screenshot_monitor_outlined),
                title: const Text('Bloquer les captures d\'écran'),
                subtitle: const Text(
                    'Cache aussi l\'app dans les applis récentes. À couper pour filmer une démo.'),
                value: s.ecranProtege,
                onChanged: (v) =>
                    vault.modifierParametres(s.copyWith(ecranProtege: v)),
              ),
            ListTile(
              leading: const Icon(Icons.theater_comedy_outlined),
              title: const Text('Code piège'),
              subtitle: Text(vault.aUnCodePiege
                  ? 'Activé : ouvre un faux coffre-fort vide'
                  : 'Désactivé'),
              trailing: vault.aUnCodePiege
                  ? IconButton(
                      tooltip: 'Supprimer le code piège',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await vault.supprimerCodePiege();
                        if (context.mounted) {
                          _info(context, 'Code piège supprimé');
                        }
                      },
                    )
                  : const Icon(Icons.chevron_right),
              onTap: () => _configurerCodePiege(context),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Journal de sécurité'),
              subtitle: const Text('Connexions, essais ratés, modifications'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const JournalScreen()),
              ),
            ),
          ],
          const _Section('Affichage'),
          SwitchListTile(
            secondary: const Icon(Icons.visibility_off_outlined),
            title: const Text('Masquer les codes'),
            subtitle: const Text(
                'Affiche ••• ••• ; appuie sur un compte pour voir et copier son code'),
            value: s.masquerCodes,
            onChanged: (v) =>
                vault.modifierParametres(s.copyWith(masquerCodes: v)),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Verrouiller maintenant'),
            onTap: () => vault.verrouiller(),
          ),
          const _Section('À propos'),
          const _APropos(),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.titre);
  final String titre;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(
          titre.toUpperCase(),
          style: const TextStyle(
            color: CerbereTheme.rouge,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            fontSize: 13,
          ),
        ),
      );
}

class _APropos extends StatelessWidget {
  const _APropos();

  @override
  Widget build(BuildContext context) {
    Widget tete(IconData icone, String titre, String texte) => ListTile(
          leading: Icon(icone, color: CerbereTheme.rouge),
          title: Text(titre),
          subtitle: Text(texte),
        );

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              CerbereLogo(taille: 56),
              SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Comme le chien à trois têtes qui garde les Enfers, '
                  'Cerbère protège tes comptes avec trois gardiens.',
                  style: TextStyle(color: CerbereTheme.texteSecondaire),
                ),
              ),
            ],
          ),
        ),
        tete(Icons.looks_one_outlined, 'Tête 1 : le code PIN',
            'Haché avec PBKDF2-SHA256, jamais stocké en clair'),
        tete(Icons.looks_two_outlined, 'Tête 2 : le chiffrement',
            'Comptes chiffrés en AES, clé protégée par le téléphone'),
        tete(Icons.looks_3_outlined, 'Tête 3 : la double authentification',
            'Codes TOTP (RFC 6238) qui changent toutes les 30 s'),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Cerbère v2.0',
            style: TextStyle(color: CerbereTheme.texteSecondaire),
          ),
        ),
      ],
    );
  }
}
