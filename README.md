# 📄 Facture Offline - Generateur de Factures Mobile (Flutter)

**Facture Offline** est une application mobile Android développée avec **Flutter** permettant de générer, personnaliser et exporter rapidement des factures professionnelles au format PDF, entièrement en mode hors-ligne (sans serveur ni connexion Internet requise).

## 🛠️ Tech Stack
- **Framework :** Flutter
- **Langage :** Dart
- **Plateforme cible :** Android
- **Génération de documents :** Package `pdf` & `printing`
- **Stockage local :** Shared Preferences / Hive / Sqflite (données sauvegardées en local)
- **UI/UX :** Material Design

## 🔑 Fonctionnalités Clés
- ⚡ **100% Offline :** Aucune connexion Internet requise, fonctionnement fluide et instantané.
- 📝 **Création de Factures :** Saisie des informations client, détails des articles/services, prix unitaires et quantités.
- 🧮 **Calcul Automatique :** Calcul direct du total HT, TVA et TTC.
- 📑 **Exportation PDF :** Génération automatique d'une facture structurée et téléchargeable au format PDF.
- 🖨️ **Impression & Partage :** Envoi direct de la facture par e-mail, WhatsApp ou impression physique depuis le téléphone.

## 🚀 Lancement du Projet

```bash
# 1. Cloner le projet
git clone [https://github.com/yassinefati/Facture-Offline.git](https://github.com/yassinefati/Facture-Offline.git)

# 2. Accéder au dossier
cd Facture-Offline

# 3. Installer les dépendances
flutter pub get

# 4. Lancer l'application sur un appareil/émulateur Android
flutter run