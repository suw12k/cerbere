<p align="center">
  <img src="assets/logo.png" width="120" alt="Logo Cerbère">
</p>

<h1 align="center">Cerbère</h1>

<p align="center"><em>Rien ne passe sans ton accord.</em></p>

<p align="center">
  Application mobile d'authentification à double facteur (2FA), développée avec Flutter.
</p>

![Aperçu de Cerbère](docs/apercu.png)

Comme le chien à trois têtes qui garde les Enfers, **Cerbère** protège tes comptes avec trois gardiens :

| Tête | Rôle | Technique |
|---|---|---|
| 1. Le code PIN | Personne n'ouvre l'app sans toi | PBKDF2-HMAC-SHA256, sel aléatoire, comparaison en temps constant |
| 2. Le chiffrement | Tes clés sont illisibles hors de l'app | AES via Android Keystore (Android) / WebCrypto (web) |
| 3. La double authentification | Des codes à usage unique toutes les 30 s | TOTP, norme RFC 6238 |

## ✨ Fonctionnalités

### Codes à usage unique
- Génération des codes **TOTP** (SHA1 / SHA256 / SHA512, 6 ou 8 chiffres)
- Ajout par **scan de QR code**, par clé secrète ou par lien `otpauth://`
- Compte à rebours animé, avec affichage du **code suivant** dans les 5 dernières secondes
- Copie en un appui, recherche, réorganisation par glisser-déposer, renommage
- Détection des comptes en double

### Sécurité
- **Verrouillage par code PIN** à 6 chiffres (les codes trop simples comme `123456` sont refusés)
- **Empreinte digitale / reconnaissance faciale** (Android, iOS)
- **Anti force brute** : après 5 essais ratés, l'app se bloque 30 s, puis 1 min, 2 min… (max 15 min). Le blocage survit à un redémarrage de l'app.
- **Code piège** : un second code PIN qui ouvre un faux coffre-fort vide, si quelqu'un te force à déverrouiller l'app
- **Verrouillage automatique** quand l'app passe en arrière-plan (immédiat, 30 s, 1 min ou 5 min)
- **Journal de sécurité** : déverrouillages, essais ratés, blocages, modifications, avec alerte en cas d'événement suspect
- **Blocage des captures d'écran** et masquage dans les applis récentes (Android, `FLAG_SECURE`)
- **Mode discret** : codes masqués (`••• •••`) jusqu'à l'appui
- Pas de sauvegarde automatique dans le cloud (`allowBackup="false"`) : les clés ne quittent pas le téléphone
- Migration automatique des données de la V1 (non chiffrées) vers le stockage chiffré

## 🧠 Comment ça marche ?

**Les codes (TOTP)**
1. Le site et l'application partagent une **clé secrète** (contenue dans le QR code).
2. Toutes les 30 secondes, chacun calcule `HMAC-SHA1(clé, numéro de la période)`.
3. Une « troncature dynamique » transforme ce résultat en code à 6 chiffres.
4. Si les deux codes sont identiques, l'accès est accordé. Aucune connexion internet n'est nécessaire.

**Le code PIN**
Le PIN n'est jamais enregistré. L'app stocke un **sel** aléatoire et le résultat de 20 000 tours de PBKDF2-HMAC-SHA256. Pour vérifier un PIN, elle refait le calcul et compare les résultats octet par octet, toujours en entier (temps constant), pour ne rien laisser deviner.

**Limites connues** (on ne cache rien) : un PIN à 6 chiffres n'a qu'un million de combinaisons. La vraie protection vient de la combinaison PIN + blocage anti force brute + clé de chiffrement enfermée dans le Keystore du téléphone.

## 🗂️ Structure du projet

```
lib/
├── main.dart                    # Démarrage, verrouillage automatique
├── theme.dart                   # Couleurs et thème
├── vault_scope.dart             # Accès au coffre-fort depuis les écrans
├── models/                      # Compte, paramètres, événement du journal
├── services/
│   ├── totp.dart                # Algorithme TOTP + Base32
│   ├── pin_hasher.dart          # PBKDF2 + comparaison en temps constant
│   ├── vault.dart               # Coffre-fort : PIN, blocage, code piège, comptes, journal
│   ├── storage.dart             # Stockage chiffré + migration V1
│   └── device_security.dart     # Biométrie + protection de l'écran
├── screens/                     # Verrouillage, accueil, ajout, scan, paramètres, journal
└── widgets/                     # Carte de compte, pavé PIN, logo
android/…/MainActivity.kt        # FLAG_SECURE + canal natif Flutter ↔ Kotlin
test/                            # 29 tests automatiques
```

## ✅ Tests

29 tests automatiques, dont :
- les **vecteurs officiels** de la RFC 6238 (TOTP) et de PBKDF2-HMAC-SHA256 ;
- le blocage après 5 essais, le déblocage après 30 s et la persistance du blocage ;
- le code piège (les vrais comptes et le vrai journal restent invisibles) ;
- la migration V1 → V2 ;
- des tests d'interface qui tapent le code PIN comme un utilisateur.

```bash
flutter test
```

## 🚀 Lancer le projet

```bash
git clone https://github.com/suw12k/cerbere.git
cd cerbere
flutter pub get
flutter run -d chrome      # dans le navigateur
flutter run                # sur l'émulateur ou un téléphone Android
```

> Sous Windows, active le **Mode développeur** (`start ms-settings:developers`) : Flutter en a besoin pour les plugins.

## 🗺️ Prochaines étapes
- [ ] Sauvegarde chiffrée exportable et transfert vers un nouveau téléphone
- [ ] Serveur de démonstration : page de connexion protégée par Cerbère
- [ ] Validation de connexion par notification
- [ ] Icônes des services (Google, Discord…)

## 🛠️ Technologies
Flutter · Dart · Kotlin · `crypto` (HMAC, SHA, PBKDF2) · `flutter_secure_storage` · `local_auth` · `mobile_scanner`

## 👤 Auteur
Projet réalisé par [Ton prénom], élève en Bac Pro CIEL (Cybersécurité, Informatique et réseaux, Électronique).
