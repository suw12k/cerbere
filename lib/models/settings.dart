/// Préférences de l'utilisateur.
class CerbereSettings {
  /// Déverrouillage par empreinte digitale / reconnaissance faciale.
  final bool biometrie;

  /// Les codes sont masqués (••• •••) tant qu'on n'appuie pas dessus.
  final bool masquerCodes;

  /// Bloque les captures d'écran et l'aperçu dans le sélecteur d'apps (Android).
  final bool ecranProtege;

  /// Délai avant verrouillage automatique quand l'app passe en arrière-plan.
  final int verrouillageAutoSecondes;

  const CerbereSettings({
    this.biometrie = false,
    this.masquerCodes = false,
    this.ecranProtege = true,
    this.verrouillageAutoSecondes = 30,
  });

  CerbereSettings copyWith({
    bool? biometrie,
    bool? masquerCodes,
    bool? ecranProtege,
    int? verrouillageAutoSecondes,
  }) =>
      CerbereSettings(
        biometrie: biometrie ?? this.biometrie,
        masquerCodes: masquerCodes ?? this.masquerCodes,
        ecranProtege: ecranProtege ?? this.ecranProtege,
        verrouillageAutoSecondes:
            verrouillageAutoSecondes ?? this.verrouillageAutoSecondes,
      );

  Map<String, dynamic> toJson() => {
        'biometrie': biometrie,
        'masquerCodes': masquerCodes,
        'ecranProtege': ecranProtege,
        'verrouillageAutoSecondes': verrouillageAutoSecondes,
      };

  factory CerbereSettings.fromJson(Map<String, dynamic> json) =>
      CerbereSettings(
        biometrie: json['biometrie'] as bool? ?? false,
        masquerCodes: json['masquerCodes'] as bool? ?? false,
        ecranProtege: json['ecranProtege'] as bool? ?? true,
        verrouillageAutoSecondes:
            json['verrouillageAutoSecondes'] as int? ?? 30,
      );
}
