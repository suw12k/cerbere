import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Fonctions qui dépendent du téléphone : biométrie et protection de l'écran.
class DeviceSecurity {
  final LocalAuthentication _auth = LocalAuthentication();
  static const _channel = MethodChannel('cerbere/securite');

  bool get _estAndroidOuIos =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// L'appareil a-t-il une empreinte / un visage enregistré ?
  Future<bool> biometrieDisponible() async {
    if (!_estAndroidOuIos) return false;
    try {
      final supporte = await _auth.isDeviceSupported();
      final possible = await _auth.canCheckBiometrics;
      if (!supporte || !possible) return false;
      final types = await _auth.getAvailableBiometrics();
      return types.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Affiche la demande d'empreinte. Renvoie true si c'est bien l'utilisateur.
  Future<bool> authentifier() async {
    if (!_estAndroidOuIos) return false;
    try {
      return await _auth.authenticate(
        localizedReason: 'Déverrouille Cerbère',
        biometricOnly: true,
      );
    } catch (_) {
      return false;
    }
  }

  /// Active ou désactive le blocage des captures d'écran (Android).
  Future<void> setEcranProtege(bool actif) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('setEcranProtege', {'actif': actif});
    } catch (_) {
      // Pas grave si ça échoue : la protection reste celle par défaut.
    }
  }
}
