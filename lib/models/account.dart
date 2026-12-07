/// Un compte protégé par la double authentification (ex : Discord, Google…).
class Account {
  final String id;
  final String issuer; // Le service : "Discord", "Google"...
  final String name; // L'identifiant : "laszlo@mail.com"
  final String secret; // La clé secrète en Base32
  final int digits; // Nombre de chiffres du code (6 en général)
  final int period; // Durée de validité du code en secondes (30 en général)
  final String algorithm; // SHA1 (par défaut), SHA256 ou SHA512

  const Account({
    required this.id,
    required this.issuer,
    required this.name,
    required this.secret,
    this.digits = 6,
    this.period = 30,
    this.algorithm = 'SHA1',
  });

  /// Copie du compte avec un nom ou un service modifié.
  Account copyWith({String? issuer, String? name}) => Account(
        id: id,
        issuer: issuer ?? this.issuer,
        name: name ?? this.name,
        secret: secret,
        digits: digits,
        period: period,
        algorithm: algorithm,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'issuer': issuer,
        'name': name,
        'secret': secret,
        'digits': digits,
        'period': period,
        'algorithm': algorithm,
      };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
        id: json['id'] as String,
        issuer: json['issuer'] as String,
        name: json['name'] as String,
        secret: json['secret'] as String,
        digits: json['digits'] as int? ?? 6,
        period: json['period'] as int? ?? 30,
        algorithm: json['algorithm'] as String? ?? 'SHA1',
      );

  /// Crée un compte à partir d'un lien otpauth:// (le contenu des QR codes 2FA).
  /// Exemple : otpauth://totp/Discord:laszlo?secret=JBSWY3DPEHPK3PXP&issuer=Discord
  static Account fromOtpAuthUri(String text) {
    final uri = Uri.parse(text.trim());
    if (uri.scheme != 'otpauth' || uri.host != 'totp') {
      throw const FormatException('Ce n\'est pas un lien otpauth://totp/ valide.');
    }

    final secret = uri.queryParameters['secret'];
    if (secret == null || secret.isEmpty) {
      throw const FormatException('Le lien ne contient pas de clé secrète.');
    }

    // Le "label" est de la forme "Service:compte" ou juste "compte".
    final label = Uri.decodeComponent(
      uri.path.startsWith('/') ? uri.path.substring(1) : uri.path,
    );
    var issuer = uri.queryParameters['issuer'] ?? '';
    var name = label;
    if (label.contains(':')) {
      final parts = label.split(':');
      if (issuer.isEmpty) issuer = parts.first.trim();
      name = parts.sublist(1).join(':').trim();
    }

    return Account(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      issuer: issuer.isEmpty ? 'Compte' : issuer,
      name: name,
      secret: secret.toUpperCase(),
      digits: int.tryParse(uri.queryParameters['digits'] ?? '') ?? 6,
      period: int.tryParse(uri.queryParameters['period'] ?? '') ?? 30,
      algorithm: (uri.queryParameters['algorithm'] ?? 'SHA1').toUpperCase(),
    );
  }
}
