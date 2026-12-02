import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/account.dart';
import '../services/totp.dart';

/// Une "carte" qui affiche un compte, son code et le temps restant.
class AccountTile extends StatelessWidget {
  final Account account;
  final VoidCallback onDelete;

  const AccountTile({super.key, required this.account, required this.onDelete});

  /// "123456" -> "123 456" pour que ce soit plus lisible.
  String _formatCode(String code) {
    final half = code.length ~/ 2;
    return '${code.substring(0, half)} ${code.substring(half)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    String code;
    try {
      code = Totp.generate(
        account.secret,
        digits: account.digits,
        period: account.period,
        algorithm: account.algorithm,
      );
    } catch (_) {
      code = '------';
    }

    final remaining = Totp.secondsRemaining(period: account.period);
    final bientotExpire = remaining <= 5;
    final couleur = bientotExpire ? Colors.redAccent : theme.colorScheme.primary;

    return Card(
      color: theme.colorScheme.surface,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Clipboard.setData(ClipboardData(text: code));
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('Code ${account.issuer} copié'),
                duration: const Duration(seconds: 2),
              ),
            );
        },
        onLongPress: onDelete,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Initiale du service dans un cercle
              CircleAvatar(
                radius: 22,
                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
                child: Text(
                  account.issuer.isNotEmpty ? account.issuer[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.issuer,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (account.name.isNotEmpty)
                      Text(
                        account.name,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: Colors.white54),
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 6),
                    Text(
                      _formatCode(code),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        fontFamily: 'monospace',
                        color: bientotExpire ? Colors.redAccent : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              // Compte à rebours circulaire
              SizedBox(
                width: 40,
                height: 40,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: remaining / account.period,
                      strokeWidth: 4,
                      color: couleur,
                      backgroundColor: Colors.white12,
                    ),
                    Text(
                      '$remaining',
                      style: TextStyle(color: couleur, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
