import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/account.dart';
import '../theme.dart';
import '../vault_scope.dart';
import '../widgets/account_tile.dart';
import 'add_account_screen.dart';
import 'settings_screen.dart';

/// Écran principal : la liste des comptes et leurs codes.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _timer;
  final _recherche = TextEditingController();
  String _filtre = '';

  @override
  void initState() {
    super.initState();
    // Rafraîchit l'écran chaque seconde (codes + compte à rebours).
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _recherche.addListener(() {
      setState(() => _filtre = _recherche.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  Future<void> _ajouter() async {
    final compte = await Navigator.push<Account>(
      context,
      MaterialPageRoute(builder: (_) => const AddAccountScreen()),
    );
    if (compte == null || !mounted) return;
    await VaultScope.read(context).ajouterCompte(compte);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${compte.issuer} est maintenant protégé 🛡️')),
    );
  }

  Future<void> _modifier(Account compte) async {
    final modifie = await showDialog<Account>(
      context: context,
      builder: (_) => _DialogueModifier(compte: compte),
    );
    if (modifie == null || !mounted) return;
    await VaultScope.read(context).modifierCompte(modifie);
  }

  Future<void> _supprimer(Account compte) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded,
            color: CerbereTheme.rougeVif, size: 36),
        title: Text('Supprimer ${compte.issuer} ?'),
        content: const Text(
          'Si la double authentification est toujours active sur ce site, '
          'tu ne pourras plus générer de code pour te connecter.\n\n'
          'Désactive d\'abord la 2FA sur le site, ou garde un code de secours.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: CerbereTheme.rouge),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;
    await VaultScope.read(context).supprimerCompte(compte);
  }

  @override
  Widget build(BuildContext context) {
    final vault = VaultScope.of(context);
    final comptes = vault.comptes;
    final filtres = _filtre.isEmpty
        ? comptes
        : comptes
            .where((c) =>
                c.issuer.toLowerCase().contains(_filtre) ||
                c.name.toLowerCase().contains(_filtre))
            .toList();

    Widget tuile(Account c) => AccountTile(
          key: ValueKey('tuile-${c.id}'),
          account: c,
          masquerCode: vault.settings.masquerCodes,
          onModifier: () => _modifier(c),
          onSupprimer: () => _supprimer(c),
        );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Verrouiller',
          icon: const Icon(Icons.lock_outline),
          onPressed: () => vault.verrouiller(),
        ),
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield, color: CerbereTheme.rouge),
            SizedBox(width: 8),
            Text(
              'Cerbère',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Paramètres',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: comptes.isEmpty
          ? _vide()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: TextField(
                    controller: _recherche,
                    decoration: InputDecoration(
                      hintText: 'Rechercher un compte',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      suffixIcon: _filtre.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: _recherche.clear,
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: _filtre.isEmpty
                      // Sans recherche : on peut réorganiser (appui long + glisser)
                      ? ReorderableListView.builder(
                          padding: const EdgeInsets.only(top: 4, bottom: 96),
                          buildDefaultDragHandles: false,
                          onReorderItem: vault.deplacerCompte,
                          itemCount: comptes.length,
                          itemBuilder: (context, i) =>
                              ReorderableDelayedDragStartListener(
                            key: ValueKey(comptes[i].id),
                            index: i,
                            child: tuile(comptes[i]),
                          ),
                        )
                      : filtres.isEmpty
                          ? const Center(
                              child: Text(
                                'Aucun résultat',
                                style: TextStyle(
                                    color: CerbereTheme.texteSecondaire),
                              ),
                            )
                          : ListView(
                              padding:
                                  const EdgeInsets.only(top: 4, bottom: 96),
                              children: filtres.map(tuile).toList(),
                            ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ajouter,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }

  Widget _vide() {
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
              'Ensuite : appui sur un code pour le copier,\n'
              'appui long pour le déplacer.',
              textAlign: TextAlign.center,
              style: TextStyle(color: CerbereTheme.texteSecondaire),
            ),
          ],
        ),
      ),
    );
  }
}

/// Boîte de dialogue pour renommer un compte.
class _DialogueModifier extends StatefulWidget {
  const _DialogueModifier({required this.compte});

  final Account compte;

  @override
  State<_DialogueModifier> createState() => _DialogueModifierState();
}

class _DialogueModifierState extends State<_DialogueModifier> {
  late final _issuer = TextEditingController(text: widget.compte.issuer);
  late final _name = TextEditingController(text: widget.compte.name);

  @override
  void dispose() {
    _issuer.dispose();
    _name.dispose();
    super.dispose();
  }

  void _valider() {
    final issuer = _issuer.text.trim();
    if (issuer.isEmpty) return;
    Navigator.pop(
      context,
      widget.compte.copyWith(issuer: issuer, name: _name.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifier le compte'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _issuer,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Service'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Compte'),
            onSubmitted: (_) => _valider(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _valider, child: const Text('Enregistrer')),
      ],
    );
  }
}
