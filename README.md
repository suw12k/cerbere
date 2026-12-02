# 🛡️ Cerbère

> *Rien ne passe sans ton accord.*

**Cerbère** est une application mobile d'authentification à double facteur (2FA), développée avec Flutter.
Comme le chien à trois têtes qui garde les Enfers, Cerbère protège tes comptes avec trois couches de sécurité :
**biométrie**, **chiffrement** et **double authentification**.

## ✨ Fonctionnalités

### V1 (actuelle)
- Génération de codes à usage unique **TOTP** (norme RFC 6238), renouvelés toutes les 30 secondes
- Ajout d'un compte par **saisie de la clé secrète** ou par **lien `otpauth://`**
- Compte à rebours animé, qui passe au rouge quand le code va expirer
- Copie du code en un appui
- Suppression d'un compte (appui long), avec confirmation
- Prise en charge de SHA1 / SHA256 / SHA512 et des codes à 6 ou 8 chiffres
- **Tests unitaires** validés sur les vecteurs officiels de la RFC 6238

### Prévu
- [ ] V2 : scan du QR code avec la caméra
- [ ] V2 : déverrouillage par empreinte digitale / Face ID
- [ ] V2 : stockage chiffré des clés (AES-256)
- [ ] V2 : sauvegarde chiffrée et transfert vers un nouveau téléphone
- [ ] V3 : serveur de démonstration (page de connexion protégée par Cerbère)
- [ ] V3 : validation de connexion par notification

## 🧠 Comment ça marche ?

1. Le site et l'application partagent une **clé secrète** (contenue dans le QR code).
2. Toutes les 30 secondes, chacun calcule `HMAC-SHA1(clé, numéro de la période de 30 s)`.
3. Une "troncature dynamique" transforme ce résultat en un code à 6 chiffres.
4. Si le code tapé par l'utilisateur correspond à celui calculé par le serveur, l'accès est accordé.

Aucune connexion internet n'est nécessaire : les deux côtés calculent le même code grâce à l'heure.

## 🗂️ Structure du projet

```
lib/
├── main.dart                  # Point d'entrée + thème
├── models/account.dart        # Modèle d'un compte + lecture des liens otpauth://
├── services/totp.dart         # Algorithme TOTP + décodage Base32
├── services/storage.dart      # Sauvegarde des comptes
├── screens/home_screen.dart   # Liste des comptes
├── screens/add_account_screen.dart
└── widgets/account_tile.dart  # Carte d'un compte (code + compte à rebours)
test/
└── totp_test.dart             # Tests RFC 6238
```

## 🚀 Lancer le projet

```bash
git clone https://github.com/suw12k/cerbere.git
cd cerbere
flutter create . --project-name cerbere --platforms android,ios,web,windows   # génère les dossiers des plateformes
flutter pub get
flutter test   # lance les tests unitaires
flutter run
```

## 🛠️ Technologies
Flutter · Dart · HMAC-SHA1 (package `crypto`) · shared_preferences

## 👤 Auteur
Projet réalisé par [Ton prénom], élève en Bac Pro CIEL (Cybersécurité, Informatique et réseaux, Électronique).
