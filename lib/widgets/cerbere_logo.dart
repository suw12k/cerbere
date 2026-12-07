import 'package:material_ui/material_ui.dart';

/// Le logo de Cerbère (bouclier aux trois têtes).
class CerbereLogo extends StatelessWidget {
  const CerbereLogo({super.key, this.taille = 96});

  final double taille;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(taille * 0.22),
      child: Image.asset(
        'assets/logo.png',
        width: taille,
        height: taille,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
