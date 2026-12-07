import 'package:flutter/widgets.dart';

import 'services/vault.dart';

/// Donne accès au coffre-fort depuis n'importe quel écran :
/// `final vault = VaultScope.of(context);`
/// L'écran se reconstruit automatiquement quand le coffre change.
class VaultScope extends InheritedNotifier<Vault> {
  const VaultScope({super.key, required Vault vault, required super.child})
      : super(notifier: vault);

  static Vault of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VaultScope>()!.notifier!;

  /// Accès sans abonnement (pour les actions, dans les callbacks).
  static Vault read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<VaultScope>()!.notifier!;
}
