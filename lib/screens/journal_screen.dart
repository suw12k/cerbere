import 'package:material_ui/material_ui.dart';

import '../models/security_event.dart';
import '../theme.dart';
import '../vault_scope.dart';

/// Journal de sécurité : qui a ouvert l'app, quand, et ce qui a changé.
class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  static String _date(DateTime d) {
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${deux(d.day)}/${deux(d.month)}/${d.year} à ${deux(d.hour)}:${deux(d.minute)}';
  }

  static IconData _icone(SecurityEventType type) {
    switch (type) {
      case SecurityEventType.deverrouillagePin:
      case SecurityEventType.deverrouillageBiometrie:
        return Icons.lock_open;
      case SecurityEventType.verrouillage:
        return Icons.lock_outline;
      case SecurityEventType.echecPin:
      case SecurityEventType.echecBiometrie:
        return Icons.error_outline;
      case SecurityEventType.blocage:
        return Icons.block;
      case SecurityEventType.compteAjoute:
        return Icons.add_circle_outline;
      case SecurityEventType.compteModifie:
        return Icons.edit_outlined;
      case SecurityEventType.compteSupprime:
        return Icons.delete_outline;
      case SecurityEventType.pinCree:
      case SecurityEventType.pinModifie:
        return Icons.pin_outlined;
      case SecurityEventType.codePiegeActive:
      case SecurityEventType.codePiegeSupprime:
        return Icons.theater_comedy_outlined;
      case SecurityEventType.parametresModifies:
        return Icons.settings_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vault = VaultScope.of(context);
    final evenements = vault.journal;
    final alertes = evenements.where((e) => e.estAlerte).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal de sécurité'),
        actions: [
          if (evenements.isNotEmpty)
            IconButton(
              tooltip: 'Effacer le journal',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Effacer le journal ?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Annuler'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Effacer'),
                      ),
                    ],
                  ),
                );
                if (ok == true) await vault.effacerJournal();
              },
            ),
        ],
      ),
      body: evenements.isEmpty
          ? const Center(
              child: Text(
                'Aucun événement',
                style: TextStyle(color: CerbereTheme.texteSecondaire),
              ),
            )
          : ListView(
              children: [
                if (alertes > 0)
                  Card(
                    margin: const EdgeInsets.all(16),
                    color: CerbereTheme.rouge.withValues(alpha: 0.15),
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber_rounded,
                          color: CerbereTheme.rougeVif),
                      title: Text(
                          '$alertes événement${alertes > 1 ? 's' : ''} suspect${alertes > 1 ? 's' : ''}'),
                      subtitle: const Text(
                          'Codes ratés ou blocages : quelqu\'un a peut-être essayé d\'ouvrir ton app.'),
                    ),
                  ),
                ...evenements.map((e) => ListTile(
                      leading: Icon(
                        _icone(e.type),
                        color: e.estAlerte
                            ? CerbereTheme.rougeVif
                            : CerbereTheme.texteSecondaire,
                      ),
                      title: Text(
                        e.titre,
                        style: TextStyle(
                          color: e.estAlerte ? CerbereTheme.rougeVif : null,
                        ),
                      ),
                      subtitle: Text(
                        e.detail.isEmpty
                            ? _date(e.date)
                            : '${e.detail}\n${_date(e.date)}',
                      ),
                      isThreeLine: e.detail.isNotEmpty,
                    )),
              ],
            ),
    );
  }
}
