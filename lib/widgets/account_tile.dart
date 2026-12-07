import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/account.dart';
import '../services/totp.dart';
import '../theme.dart';

/// Une carte qui affiche un compte, son code et le temps restant.
class AccountTile extends StatefulWidget {
  const AccountTile({
    super.key,
    required this.account,
    required this.masquerCode,
    required this.onModifier,
    required this.onSupprimer,
  });

  final Account account;
  final bool masquerCode;
  final VoidCallback onModifier;
  final VoidCallback onSupprimer;

  @override
  State<AccountTile> createState() => _AccountTileState();
}

class _AccountTileState extends State<AccountTile> {
  bool _revele = false;
  Timer? _masquerApres;

  @override
  void dispose() {
    _masquerApres?.cancel();
    super.dispose();
  }

  /// "123456" -> "123 456" pour que ce soit plus lisible.
  static String formater(String code) {
    final moitie = code.length ~/ 2;
    return '${code.substring(0, moitie)} ${code.substring(moitie)}';
  }

  String _code({DateTime? temps}) {
    final a = widget.account;
    try {
      return Totp.generate(
        a.secret,
        time: temps,
        digits: a.digits,
        period: a.period,
        algorithm: a.algorithm,
      );
    } catch (_) {
      return '-' * a.digits;
    }
  }

  void _copier(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Code ${widget.account.issuer} copié'),
          duration: const Duration(seconds: 2),
        ),
      );
    // Si les codes sont masqués, on l'affiche 10 secondes.
    if (widget.masquerCode) {
      setState(() => _revele = true);
      _masquerApres?.cancel();
      _masquerApres = Timer(const Duration(seconds: 10), () {
        if (mounted) setState(() => _revele = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = widget.account;
    final code = _code();
    final reste = Totp.secondsRemaining(period: a.period);
    final bientotExpire = reste <= 5;
    final couleurTemps =
        bientotExpire ? CerbereTheme.rougeVif : theme.colorScheme.primary;
    final cache = widget.masquerCode && !_revele;
    final couleurService = CerbereTheme.couleurPour(a.issuer);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _copier(code),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: couleurService.withValues(alpha: 0.18),
                child: Text(
                  a.issuer.isNotEmpty ? a.issuer[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: couleurService,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.issuer,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (a.name.isNotEmpty)
                      Text(
                        a.name,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: CerbereTheme.texteSecondaire),
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      cache ? '••• •••' : formater(code),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        fontFamily: 'monospace',
                        color: bientotExpire && !cache
                            ? CerbereTheme.rougeVif
                            : Colors.white,
                      ),
                    ),
                    // Le code suivant, pour ne pas être pris de court.
                    if (bientotExpire && !cache)
                      Text(
                        'Suivant : ${formater(_code(temps: DateTime.now().add(Duration(seconds: reste))))}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: CerbereTheme.texteSecondaire,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 40,
                height: 40,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: reste / a.period,
                      strokeWidth: 4,
                      color: couleurTemps,
                      backgroundColor: Colors.white12,
                    ),
                    Text(
                      '$reste',
                      style: TextStyle(
                        color: couleurTemps,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Options',
                icon: const Icon(Icons.more_vert, color: Colors.white54),
                onSelected: (choix) {
                  if (choix == 'modifier') widget.onModifier();
                  if (choix == 'supprimer') widget.onSupprimer();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'modifier',
                    child: ListTile(
                      leading: Icon(Icons.edit),
                      title: Text('Modifier'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'supprimer',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline, color: CerbereTheme.rougeVif),
                      title: Text('Supprimer'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
