import 'package:material_ui/material_ui.dart';

import '../widgets/pin_entry.dart';

/// Demande un code PIN (avec confirmation si besoin) et le renvoie.
/// Renvoie null si l'utilisateur annule.
///
/// Exemple : `final pin = await demanderPin(context, titre: 'Nouveau code');`
Future<String?> demanderPin(
  BuildContext context, {
  required String titre,
  String? sousTitre,
  bool confirmer = false,
}) {
  return Navigator.push<String>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _PinPromptScreen(
        titre: titre,
        sousTitre: sousTitre,
        confirmer: confirmer,
      ),
    ),
  );
}

class _PinPromptScreen extends StatefulWidget {
  const _PinPromptScreen({
    required this.titre,
    required this.confirmer,
    this.sousTitre,
  });

  final String titre;
  final String? sousTitre;
  final bool confirmer;

  @override
  State<_PinPromptScreen> createState() => _PinPromptScreenState();
}

class _PinPromptScreenState extends State<_PinPromptScreen> {
  String? _premier;
  String? _erreur;

  Future<bool> _surPin(String pin) async {
    if (!widget.confirmer) {
      Navigator.pop(context, pin);
      return true;
    }
    if (_premier == null) {
      setState(() {
        _premier = pin;
        _erreur = null;
      });
      return true;
    }
    if (pin != _premier) {
      setState(() {
        _premier = null;
        _erreur = 'Les deux codes ne correspondent pas. Recommence.';
      });
      return false;
    }
    Navigator.pop(context, pin);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final etape2 = _premier != null;
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: PinEntryView(
            key: ValueKey(etape2),
            titre: etape2 ? 'Confirme le code' : widget.titre,
            sousTitre: etape2 ? 'Tape le même code une seconde fois.' : widget.sousTitre,
            erreur: _erreur,
            onComplete: _surPin,
          ),
        ),
      ),
    );
  }
}
