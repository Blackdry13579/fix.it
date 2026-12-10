# Applications mobiles (Android / iOS)

Les dossiers `app/android/` et `app/ios/` sont déjà présents dans le projet.

## 1. Adresse de l'API selon la cible

L'URL est compilée dans l'application via `--dart-define=API_BASE_URL=...` (voir `lib/core/config/app_config.dart`). La vraie API est utilisée par défaut et son URL est obligatoire. `USE_MOCK=true` est réservé aux tests et à une démonstration explicitement demandée.

## Téléphone Android connecté en USB avec la vraie API locale

Une base MongoDB locale dédiée peut être créée une seule fois (Docker requis) :

```sh
docker run -d --name fixit-local-mongo -p 127.0.0.1:27028:27017 -v fixit-local-data:/data/db --restart unless-stopped mongo:8
```

Depuis la racine du projet, démarrer l'API, avec `api/.env` configuré localement :

```sh
./scripts/start-local-api.sh
```

Dans un second terminal, connecter et déverrouiller le téléphone, activer le débogage USB et autoriser l'ordinateur sur le téléphone, puis lancer :

```sh
./scripts/run-local-device.sh
```

Ce script utilise `adb reverse` pour atteindre le serveur local et requiert `adb`, `flutter` et `curl` dans le `PATH`. La base `fixit-local-data` est persistante et initialement vide : il faut y créer les vrais comptes et renseigner les lieux et catégories du campus. Elle reste sur cet ordinateur ; les données ne sont ni déployées ni sauvegardées automatiquement. Ne pas supprimer son volume si les données doivent être conservées.

Le premier administrateur est créé automatiquement au démarrage de l’API lorsque `BOOTSTRAP_ADMIN_EMAIL` et `BOOTSTRAP_ADMIN_PASSWORD` sont configurés dans `api/.env` et qu’aucun administrateur n’existe. Les valeurs restent locales et ne doivent pas être publiées. Un compte existant n’est jamais transformé ni remplacé automatiquement. L’administrateur crée ensuite les responsables et les techniciens ; les responsables peuvent aussi créer des techniciens.

### Connexion Google et Apple

Ces connexions nécessitent des comptes développeur configurés ; elles ne sont pas encore validées avec de vrais fournisseurs. Les variables publiques de compilation `GOOGLE_SERVER_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID`, `APPLE_SERVICE_ID` et `APPLE_REDIRECT_URL`, si elles existent dans l'environnement du terminal, sont transmises par `run-local-device.sh`. Configurer également l'API selon [son guide OAuth](../api/README.md#connexion-avec-google-ou-apple).

Google Android nécessite l'identifiant de l'application et l'empreinte du certificat de signature dans Google Cloud. Apple sur Android demande un Services ID et une URL de retour HTTPS publique. Sur iOS, les configurations natives et les essais sur Mac restent à réaliser. Ne jamais mettre de secret fournisseur dans les paramètres de compilation de Flutter.

| Cible | `API_BASE_URL` |
|---|---|
| Émulateur Android | `http://10.0.2.2:3000/api/v1` |
| Appareil Android / iOS | URL publique **HTTPS**, ex. `https://api.exemple.com/api/v1` |
| Web / simulateur iOS (local) | `http://localhost:3000/api/v1` |

`10.0.2.2` est l'adresse de la machine hôte vue depuis l'émulateur Android. Un appareil physique ne peut pas atteindre `localhost` : il faut une URL HTTPS publique joignable depuis Internet.

## 2. HTTP local sur Android (développement uniquement)

Android bloque le trafic en texte clair par défaut. Le fichier
`android/app/src/main/res/xml/network_security_config.xml` autorise le HTTP **uniquement** vers `10.0.2.2` et `127.0.0.1`, et est référencé dans `AndroidManifest.xml` via `android:networkSecurityConfig`. La permission `android.permission.INTERNET` est présente dans le manifeste principal.

Aucun domaine n'est autorisé en cleartext de manière globale : **tout le reste reste en HTTPS**, y compris en production. Ne pas ajouter `android:usesCleartextTraffic="true"`.

## 3. Build Android

Depuis `app/` :

```bash
flutter build apk --release \
  --dart-define=USE_MOCK=false \
  --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

APK produit : `build/app/outputs/flutter-apk/app-release.apk`.

Sans configuration supplémentaire, cet APK est signé avec la clé de débogage : il convient à des essais locaux, pas à une distribution finale. Pour préparer la signature de release, l'équipe peut copier `android/key.properties.example` vers `android/key.properties`, y renseigner le chemin de sa propre clé ainsi que ses identifiants, puis reconstruire avec l'URL HTTPS de l'API déployée. Conserver la clé et ses mots de passe en lieu sûr : `key.properties` et les fichiers de clé sont exclus du dépôt.

Installation sur un émulateur ou un appareil connecté (via `adb`) :

```bash
adb install build/app/outputs/flutter-apk/app-release.apk
# mise à jour d'une version déjà installée :
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Pour un appareil réel, reconstruire avec l'URL publique **HTTPS** avant installation :

```bash
flutter build apk --release \
  --dart-define=USE_MOCK=false \
  --dart-define=API_BASE_URL=https://api.exemple.com/api/v1
```

## 4. Build iOS

Un build iOS nécessite macOS avec Xcode (impossible sur Linux). Depuis `app/` sur une machine macOS :

```bash
flutter build ios --release --no-codesign
```

Pour une distribution signée, ouvrir `ios/Runner.xcworkspace` dans Xcode et configurer l'équipe de signature, ou utiliser `--codesign` avec un profil de provisionnement valide. L'appareil réel doit lui aussi utiliser une `API_BASE_URL` en HTTPS.

## 5. Vérifications avant build

```bash
flutter analyze
flutter test --dart-define=USE_MOCK=true
```
