<div align="center">

# 🛠️ FixIt

### Signaler. Intervenir. Suivre.

Une application de suivi des pannes du campus, pensée pour relier les personnes qui signalent un problème à celles qui le prennent en charge.

![FixIt](https://img.shields.io/badge/FixIt-Signaler%20%7C%20Intervenir%20%7C%20Suivre-FFC400?style=for-the-badge&labelColor=0B0B0C)

![Flutter](https://img.shields.io/badge/Mobile-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![API](https://img.shields.io/badge/API-Express%20%2B%20TypeScript-3178C6?style=for-the-badge&logo=typescript&logoColor=white)
![MongoDB](https://img.shields.io/badge/Base%20de%20donn%C3%A9es-MongoDB-47A248?style=for-the-badge&logo=mongodb&logoColor=white)
![Cloudinary](https://img.shields.io/badge/Photos-Cloudinary-3448C5?style=for-the-badge&logo=cloudinary&logoColor=white)

[Aperçu](#-aperçu-de-lapplication) · [Fonctionnement](#-comment-ça-marche) · [Les rôles](#-quatre-rôles-un-même-parcours) · [Démarrer](#-démarrage-local) · [API](#référence-de-lapi)

</div>

---

## ✨ Le projet en bref

FixIt permet de signaler une panne, de suivre son évolution et d'organiser les interventions. L'application mobile Flutter communique avec une API Express et MongoDB ; les photos sont stockées sur Cloudinary lorsque ce service est configuré. Les écrans s'appuient sur les maquettes HTML du projet.

## 📱 Aperçu de l’application

<table align="center">
  <tr>
    <td align="center"><img src="docs/screenshots/11-flutter-demandeur.png" width="210" alt="Aperçu de la liste des signalements dans FixIt"><br><strong>Suivre les signalements</strong></td>
    <td align="center"><img src="docs/screenshots/12-flutter-technicien.png" width="210" alt="Aperçu des interventions du technicien dans FixIt"><br><strong>Intervenir</strong></td>
    <td align="center"><img src="docs/screenshots/13-flutter-responsable.png" width="210" alt="Aperçu du tableau de bord responsable dans FixIt"><br><strong>Organiser la maintenance</strong></td>
  </tr>
</table>

> Ces captures illustrent une **version antérieure** de l’application Flutter, avec des données de démonstration. Certaines interfaces et la navigation ont évolué depuis ; des captures actuelles restent à réaliser.

## 🔄 Comment ça marche

**1. Signaler** — Une personne décrit une panne, ajoute une photo et indique son emplacement.

**2. Affecter** — Un responsable consulte le signalement et l’attribue à un technicien.

**3. Intervenir** — Le technicien démarre l’intervention, peut signaler un blocage et indique ce qui a été fait avant de clôturer.

**4. Suivre** — Le demandeur consulte l’avancement ; le responsable suit l’activité et les statistiques.

## ✨ Les fonctionnalités principales

- **Signalements** avec photo, localisation et recherche de problèmes similaires.
- **Suivi des interventions**, échanges et historique des statuts selon les droits de chaque rôle.
- **Gestion du campus** : bâtiments, salles, catégories et équipes.
- **Tableau de bord** et statistiques pour les responsables.

Les notifications présentées dans l’application sont des notifications internes : les notifications système et push ne sont pas encore prises en charge.

---

## 👥 Quatre rôles, un même parcours

| | Rôle | Ce qu'il fait |
|---|---|---|
| 📝 | **Demandeur** (`reporter`) | Signale une panne et suit ses signalements ainsi que les signalements publics. Il ne voit pas l'identité du technicien affecté. |
| 🔧 | **Technicien** (`technician`) | Consulte les interventions qui lui sont affectées, les prend en charge et les clôture. |
| 📊 | **Responsable** (`manager`) | Consulte les techniciens, affecte les interventions et pilote la gestion et les statistiques. |
| 🔑 | **Administrateur** (`admin`) | Dispose des fonctions du responsable ; crée les responsables et techniciens et gère les utilisateurs. |

L'administrateur et le responsable peuvent créer des techniciens. Seul l'administrateur crée des responsables ou attribue ce rôle. La procédure locale pour initialiser le premier administrateur sur une base vide est décrite dans [la documentation mobile](docs/mobile.md).

## 🗂️ Organisation

```text
FixIt/
├── app/            Application Flutter
├── api/            API Express 5, TypeScript et MongoDB
├── html_mockup/    Maquettes HTML de référence
├── docs/           Documentation et livrables du projet
└── README_SUIVI.md Suivi du travail et des validations
```

L'application utilise une organisation par fonctionnalités avec BLoC ; l'API expose des routes sous `/api/v1`. Les règles détaillées sont dans [les rôles et règles](docs/roles-et-regles.md) et [l'architecture](docs/architecture.md).

## 📦 Dépôt Git et configuration locale

Le dépôt doit être ouvert à la racine de ce dossier, qui contient `app/` et `api/`. Il inclut les maquettes, les fichiers de verrouillage des dépendances, le wrapper Gradle et le workflow GitHub Actions dans `.github/workflows/ci.yml`.

Les fichiers `.env`, les identifiants locaux, les clés de signature, les dépendances installées et les résultats de compilation sont exclus par `.gitignore`. Après un clonage, chaque personne doit créer son propre `api/.env` à partir de `api/.env.example` et y renseigner sa configuration. Les fichiers de configuration des fournisseurs Google ou Firebase, s'ils sont ajoutés localement, ne sont pas publiés non plus.

Avant chaque envoi, vérifier le contenu avec `git status` et ne jamais ajouter de secrets avec `git add -f`. Si un secret a déjà été publié dans un historique Git, l'ignorer ensuite ne le retire pas de cet historique : il faut révoquer ou remplacer ce secret.

## 🚀 Démarrage local

### Prérequis

- Flutter et Dart compatibles avec [app/pubspec.yaml](app/pubspec.yaml).
- Node.js **24 ou supérieur** et npm pour l'API.
- MongoDB pour utiliser l'API avec une base persistante.

### 1. Démarrer l'API

Copier `api/.env.example` vers `api/.env`, configurer MongoDB et remplacer les secrets JWT par des valeurs longues et aléatoires. Le fichier `.env` et les secrets restent locaux.

```sh
cd api
npm ci
npm run dev
```

Pour la base locale persistante dédiée et le téléphone connecté par USB, suivre [la procédure mobile](docs/mobile.md). Elle ne crée aucun compte, lieu ou signalement de démonstration.

### 2. Démarrer l'application

Dans un autre terminal, depuis `app/` :

```sh
flutter pub get
flutter run -d chrome --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1
```

Pour l'émulateur Android, utiliser `10.0.2.2` à la place de `127.0.0.1`. La vraie API est utilisée par défaut : son adresse doit être fournie au lancement. Voir [la documentation mobile](docs/mobile.md).

La connexion Google et Apple nécessite la configuration des fournisseurs et n'a pas encore été testée avec de vrais comptes. Voir [la configuration de l'API](api/README.md#connexion-avec-google-ou-apple).

### 📷 Photos avec Cloudinary

L'application demande une signature à l'API puis envoie l'image à Cloudinary. Pour l'API réelle, renseigner `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY` et `CLOUDINARY_API_SECRET` dans l'environnement de l'API. Sans configuration, `/uploads/sign` répond `503 UPLOADS_UNAVAILABLE`. Le secret Cloudinary ne doit jamais être placé dans l'application ou le dépôt.

Un envoi réel a été vérifié en navigateur. La sélection et le parcours photo complet sur téléphone restent à valider. Le mode mock ne constitue pas un test d'envoi réel.

## ✅ Vérifications

Depuis `api/` :

```sh
npm run typecheck
npm run build
npm test
```

Depuis `app/` :

```sh
flutter analyze
flutter test --dart-define=USE_MOCK=true
```

Les tests automatisés ne remplacent pas la vérification visuelle des écrans et des parcours sur un téléphone. Les résultats et tâches en cours sont détaillés dans [le suivi](README_SUIVI.md).

## 📱 Application Android

Pour utiliser l'API locale depuis un téléphone branché en USB, utiliser la procédure dans [la documentation mobile](docs/mobile.md). Pour une version connectée à une API déployée en HTTPS :

```sh
flutter build apk --release --dart-define=API_BASE_URL=https://adresse-de-votre-api/api/v1
```

L'APK est généré dans `app/build/app/outputs/flutter-apk/app-release.apk`. Sans clé d'équipe configurée, il utilise la signature de débogage : pour une livraison finale, l'équipe doit configurer une signature de release et l'URL HTTPS de l'API.

## 📚 Documentation et points à finaliser

- [Fonctionnalités](docs/fonctionnalites.md) · [Rôles et règles](docs/roles-et-regles.md) · [Contrat API](docs/contrat-api.md)
- [Composition des écrans](docs/ecrans.md) · [Architecture](docs/architecture.md) · [Mobile](docs/mobile.md) · [Déploiement](docs/deploiement.md) · [Design system](docs/design-system.md)
- [Suivi des corrections et validations](README_SUIVI.md) · [Exemples de requêtes API](api/requests.http)

Les brouillons de conception, rapport et diapositives dans `docs/` restent à compléter et à valider en équipe. La vérification sur téléphone, l'API HTTPS déployée, la CI hébergée et les preuves de livraison restent à confirmer. La limite de charge des techniciens est protégée dans une seule instance de l'API ; plusieurs instances nécessitent une coordination en base. Le stockage Cloudinary doit être disponible lors de la création d'un ticket pour vérifier ses photos.

---

## Référence de l’API

<details>
<summary>Afficher les routes et leurs permissions</summary>


Le préfixe est `/api/v1`, sauf pour `GET /health`. Les routes marquées « connecté » exigent un jeton `Authorization: Bearer <jeton>`. D = demandeur (`reporter`), T = technicien (`technician`), M = responsable (`manager`), A = administrateur (`admin`). Une lecture ou une action sur un ticket reste soumise aux règles de visibilité et d’affectation, même lorsque le rôle est autorisé.

Les listes utilisent `page` et `limit` (défaut : 1 et 50 ; limite maximale : 100) et renvoient les en-têtes `X-Page` et `X-Total-Count`. Les erreurs suivent le format `{ "error": { "code": "...", "message": "...", "details": ... } }`. Pour les routes authentifiées, 401 peut s’ajouter aux erreurs ci-dessous. Une ressource invisible peut répondre 404 ; les routes d’authentification peuvent répondre 429 si la limite est atteinte.

| Méthode | Chemin | Accès | Succès | Erreurs principales |
|---|---|---|---|---|
| GET | `/health`, `/api/v1/health` | Public | 200 | — |
| POST | `/auth/register` | Public ; crée un D | 201 | 409, 422, 429 |
| POST | `/auth/login` | Public | 200 | 401, 422, 429 |
| POST | `/auth/refresh` | Public ; jeton de renouvellement valide | 200 | 401, 422, 429 |
| POST | `/auth/logout` | Public ; révoque le jeton fourni | 204 | 422, 429 |
| GET | `/auth/me` | Connecté | 200 | 401, 429 |
| PATCH | `/users/me` | D, M, A | 200 | 403, 409, 422 |
| GET | `/users/me/notifications` | Connecté ; préférence du compte | 200 | 401 |
| PATCH | `/users/me/notifications` | Connecté ; `{ "enabled": true\|false }` | 200 | 401, 422 |
| GET | `/tickets` | D, T, M, A ; filtré selon le rôle | 200 | 403, 422 |
| GET | `/tickets/duplicates` | D, T, M, A ; visibilité appliquée | 200 | 403, 422 |
| POST | `/tickets` | D | 201 | 403, 422 |
| GET | `/tickets/:id` | Ticket visible | 200 | 404 |
| POST | `/tickets/:id/plusone` | D ; ticket visible | 200 | 403, 404, 409 |
| POST | `/tickets/:id/assign` | M, A | 200 | 403, 404, 409, 422 |
| POST | `/tickets/:id/start` | T affecté | 200 | 403, 404, 409 |
| POST | `/tickets/:id/close` | T affecté | 200 | 403, 404, 409, 422 |
| POST | `/tickets/:id/block` | T affecté | 200 | 403, 404, 409, 422 |
| POST | `/tickets/:id/unblock` | M, A ou T affecté | 200 | 403, 404, 409 |
| POST | `/tickets/:id/comments` | M, A, D propriétaire ou T affecté | 201 | 403, 404, 422 |
| POST | `/tickets/:id/block/messages` | M, A ou T affecté | 201 | 403, 404, 409, 422 |
| GET | `/places` | Connecté | 200 | 422 |
| GET | `/places/nearest` | Connecté | 200 | 404 |
| POST | `/places` | M, A | 201 | 403, 409, 422 |
| PATCH | `/places/:id` | M, A | 200 | 403, 404, 409, 422 |
| DELETE | `/places/:id` | M, A | 204 | 403, 404 |
| POST | `/places/:id/rooms` | M, A | 201 | 403, 404, 409, 422 |
| PATCH | `/places/:id/rooms/:roomId` | M, A | 200 | 403, 404, 409, 422 |
| DELETE | `/places/:id/rooms/:roomId` | M, A | 204 | 403, 404 |
| GET | `/categories` | Connecté | 200 | 422 |
| POST | `/categories` | M, A | 201 | 403, 409, 422 |
| PATCH | `/categories/:id` | M, A | 200 | 403, 404, 409, 422 |
| DELETE | `/categories/:id` | M, A | 204 | 403, 404, 409 |
| GET | `/technicians` | M, A | 200 | 403, 422 |
| GET | `/technicians/:id` | M, A | 200 | 403, 404, 422 |
| POST | `/technicians` | M, A | 201 | 403, 409, 422 |
| GET | `/users` | M, A | 200 | 403, 422 |
| POST | `/users/managers` | A | 201 | 403, 409, 422 |
| POST | `/users/:id/role` | A ; aucune conversion vers technicien | 200 | 403, 404, 409, 422 |
| GET | `/notifications` | Connecté ; ses notifications | 200 | 422 |
| POST | `/notifications/read-all` | Connecté ; ses notifications | 204 | — |
| POST | `/notifications/:id/read` | Connecté ; sa notification | 204 | 404 |
| GET | `/stats` | M, A | 200 | 403 |
| POST | `/uploads/sign` | Connecté | 200 | 503 si stockage indisponible |

`GET /tickets` accepte notamment `scope=mine|campus`, `status`, `categoryId` et `q`. La déconnexion est tolérante : un jeton absent ou inconnu renvoie également 204. La réponse 404 de `/places/nearest` peut indiquer des coordonnées invalides ou l’absence de lieu.

Le réglage des notifications est conservé par compte. Lorsqu'il est désactivé, aucune nouvelle notification interne n'est créée pour ce compte ; les anciennes restent consultables. Les notifications système et push ne sont pas encore prises en charge.

Le fichier [api/requests.http](api/requests.http) contient des exemples manuels pour l’extension REST Client de VS Code. Aucun exemple n’est lancé automatiquement ; les identifiants et jetons doivent être saisis par la personne qui teste. Les parcours complets avec photos et les statuts d’erreur des cas limites restent à valider sur une instance configurée.

</details>
