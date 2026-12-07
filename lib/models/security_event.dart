/// Types d'événements enregistrés dans le journal de sécurité.
enum SecurityEventType {
  pinCree,
  deverrouillagePin,
  deverrouillageBiometrie,
  echecPin,
  echecBiometrie,
  blocage,
  verrouillage,
  compteAjoute,
  compteModifie,
  compteSupprime,
  pinModifie,
  codePiegeActive,
  codePiegeSupprime,
  parametresModifies,
}

/// Un événement du journal de sécurité.
class SecurityEvent {
  final SecurityEventType type;
  final DateTime date;
  final String detail;

  const SecurityEvent({
    required this.type,
    required this.date,
    this.detail = '',
  });

  /// Texte affiché dans le journal.
  String get titre {
    switch (type) {
      case SecurityEventType.pinCree:
        return 'Code PIN créé';
      case SecurityEventType.deverrouillagePin:
        return 'Déverrouillage par code PIN';
      case SecurityEventType.deverrouillageBiometrie:
        return 'Déverrouillage par biométrie';
      case SecurityEventType.echecPin:
        return 'Code PIN incorrect';
      case SecurityEventType.echecBiometrie:
        return 'Échec de la biométrie';
      case SecurityEventType.blocage:
        return 'Trop d\'essais : app bloquée';
      case SecurityEventType.verrouillage:
        return 'App verrouillée';
      case SecurityEventType.compteAjoute:
        return 'Compte ajouté';
      case SecurityEventType.compteModifie:
        return 'Compte modifié';
      case SecurityEventType.compteSupprime:
        return 'Compte supprimé';
      case SecurityEventType.pinModifie:
        return 'Code PIN modifié';
      case SecurityEventType.codePiegeActive:
        return 'Code piège configuré';
      case SecurityEventType.codePiegeSupprime:
        return 'Code piège supprimé';
      case SecurityEventType.parametresModifies:
        return 'Paramètres modifiés';
    }
  }

  /// Événement "suspect" (affiché en rouge).
  bool get estAlerte =>
      type == SecurityEventType.echecPin ||
      type == SecurityEventType.echecBiometrie ||
      type == SecurityEventType.blocage;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'date': date.toIso8601String(),
        'detail': detail,
      };

  factory SecurityEvent.fromJson(Map<String, dynamic> json) => SecurityEvent(
        type: SecurityEventType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => SecurityEventType.parametresModifies,
        ),
        date: DateTime.parse(json['date'] as String),
        detail: json['detail'] as String? ?? '',
      );
}
