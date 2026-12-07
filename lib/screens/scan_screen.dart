import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/vault.dart';
import '../theme.dart';
import '../vault_scope.dart';

/// Scanne un QR code de double authentification.
/// Renvoie le texte du QR code (un lien otpauth://...) ou null.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  late final Vault _vault;
  bool _trouve = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    // La demande d'accès à la caméra met l'app en pause un instant :
    // on évite qu'elle se verrouille pendant ce temps.
    _vault = VaultScope.read(context);
    _vault.pauseVerrouillageAuto++;
  }

  @override
  void dispose() {
    if (_vault.pauseVerrouillageAuto > 0) _vault.pauseVerrouillageAuto--;
    _controller.dispose();
    super.dispose();
  }

  void _surDetection(BarcodeCapture capture) {
    if (_trouve) return;
    for (final code in capture.barcodes) {
      final texte = code.rawValue;
      if (texte == null) continue;
      if (texte.startsWith('otpauth://totp/')) {
        _trouve = true;
        Navigator.pop(context, texte);
        return;
      }
      setState(() => _message = 'Ce QR code n\'est pas un code de double authentification.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Scanner un QR code'),
        actions: [
          IconButton(
            tooltip: 'Lampe',
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _surDetection,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.no_photography_outlined,
                        size: 64, color: Colors.white38),
                    const SizedBox(height: 16),
                    const Text(
                      'Impossible d\'accéder à la caméra.',
                      style: TextStyle(fontSize: 18),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Autorise la caméra dans les réglages, ou ajoute le compte '
                      'avec la clé secrète.\n(${error.errorCode.name})',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: CerbereTheme.texteSecondaire),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Cadre de visée
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: CerbereTheme.rouge, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _message ?? 'Place le QR code affiché par le site dans le cadre.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _message != null ? CerbereTheme.rougeVif : Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
