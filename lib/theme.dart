import 'package:material_ui/material_ui.dart';

/// Couleurs et thème de Cerbère : noir et rouge "Enfers".
class CerbereTheme {
  static const Color rouge = Color(0xFFC62828);
  static const Color rougeVif = Color(0xFFFF5252);
  static const Color fond = Color(0xFF0E0E10);
  static const Color carte = Color(0xFF1A1A1E);
  static const Color carteClaire = Color(0xFF26262C);
  static const Color texteSecondaire = Color(0x8AFFFFFF);

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: fond,
        colorScheme: ColorScheme.fromSeed(
          seedColor: rouge,
          brightness: Brightness.dark,
          primary: rouge,
          surface: carte,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: fond,
          centerTitle: true,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        cardTheme: CardThemeData(
          color: carte,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: carte,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: rouge,
            foregroundColor: Colors.white,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: rougeVif,
            side: const BorderSide(color: Colors.white24),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: rougeVif),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: rouge,
          foregroundColor: Colors.white,
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      );

  /// Une couleur stable par service (la même à chaque lancement).
  static Color couleurPour(String texte) {
    const palette = [
      Color(0xFFEF5350),
      Color(0xFFAB47BC),
      Color(0xFF5C6BC0),
      Color(0xFF29B6F6),
      Color(0xFF26A69A),
      Color(0xFF9CCC65),
      Color(0xFFFFCA28),
      Color(0xFFFF7043),
    ];
    var somme = 0;
    for (final c in texte.toLowerCase().codeUnits) {
      somme = (somme * 31 + c) & 0x7FFFFFFF;
    }
    return palette[somme % palette.length];
  }
}
