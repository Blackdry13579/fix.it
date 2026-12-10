# Déploiement en production (MongoDB persistante + HTTPS)

Deux options sont documentées :

- **Option A — Render + MongoDB Atlas** (recommandée) : hébergement géré, HTTPS automatique, aucune machine à administrer. C'est la configuration utilisée pour la remise.
- **Option B — VPS + Docker Compose + Caddy** : tout est auto-hébergé, utile lorsqu'un serveur et un domaine sont déjà disponibles.

## Option A — Render + MongoDB Atlas

### A1. Base de données : MongoDB Atlas

1. Créer un cluster gratuit (M0) dans la région la plus proche de l'hébergeur (Francfort pour Render).
2. *Database Access* → créer un utilisateur dédié, par exemple `fixit-api`, avec un mot de passe long et aléatoire.
3. *Network Access* → autoriser `0.0.0.0/0`. Les adresses de sortie de Render sont dynamiques sur l'offre gratuite ; la protection repose alors sur le mot de passe et les rôles de la base.
4. Récupérer la chaîne de connexion `mongodb+srv://...` et ajouter le nom de la base : `/fixit?retryWrites=true&w=majority`.

### A2. API : Render

Le fichier `render.yaml` à la racine décrit le service. Deux manières de l'utiliser :

- *New → Blueprint*, choisir le dépôt : Render lit `render.yaml` ;
- ou *New → Web Service*, choisir le dépôt, `Root Directory = api`, `Runtime = Docker`, `Health Check Path = /health`.

Variables à renseigner dans le tableau de bord (jamais dans le dépôt) :

| Variable | Valeur |
|---|---|
| `MONGODB_URI` | chaîne Atlas de l'étape A1 |
| `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | identifiants Cloudinary |
| `BOOTSTRAP_ADMIN_EMAIL`, `BOOTSTRAP_ADMIN_PASSWORD` | premier administrateur (facultatif) |

`JWT_ACCESS_SECRET` et `JWT_REFRESH_SECRET` sont générés par Render (`generateValue`). `UPLOADS_ENABLED=false` est normal : les photos sont envoyées directement à Cloudinary, signées par l'API.

En production, l'application active `trust proxy` : derrière le proxy de l'hébergeur, `req.ip` redevient l'adresse du client et le rate limit de `/auth` ne mélange plus tous les utilisateurs.

### A3. Données de démonstration

Le seed s'exécute depuis le poste de développement, en pointant vers Atlas :

```bash
cd api
MONGODB_URI='mongodb+srv://.../fixit?retryWrites=true&w=majority' npm run seed
```

Les comptes créés utilisent le mot de passe `motdepasse` (voir `api/src/scripts/seed.ts`). Ne pas lancer ce seed sur une base réelle.

### A4. Vérification

```bash
curl -i https://<service>.onrender.com/health
curl -i https://<service>.onrender.com/api/v1/health
```

Réponse attendue : `{"data":{"status":"ok"}}`. L'offre gratuite met le service en veille après une période d'inactivité : le premier appel peut prendre plusieurs dizaines de secondes.

### A5. Brancher l'application

```bash
cd app
flutter build apk --release \
  --dart-define=USE_MOCK=false \
  --dart-define=API_BASE_URL=https://<service>.onrender.com/api/v1
```

## Option B — VPS + Docker Compose + Caddy

Cette procédure déploie les 3 services définis dans `docker-compose.yml` à la racine du projet :

| Service | Rôle | Données |
|---|---|---|
| `mongo` | MongoDB 7, Base `fixit` | volume nommé `mongo-data` (`/data/db`) |
| `api` | Backend Node 24 construit depuis `api/Dockerfile` | aucune donnée locale, uniquement `MONGODB_URI` vers `mongo` |
| `caddy` | Reverse proxy HTTPS (Let's Encrypt automatique) | volumes `caddy-data` (certificats) et `caddy-config` |

L'API n'est **pas** publiée directement sur l'hôte : seul Caddy expose les ports 80 et 443. Le fichier `Caddyfile` utilisé est celui à la racine du projet (`./Caddyfile`).

## 1. Prérequis

- Docker avec le plugin `docker compose` installé sur le serveur.
- Un nom de domaine réel, par exemple `api.exemple.com` (placeholder à remplacer partout dans ce document **et** dans `Caddyfile`), avec un enregistrement DNS de type A/AAAA pointant vers l'IP publique du serveur.
- Les ports TCP **80** et **443** ouverts dans le firewall / le groupe de sécurité : le port 80 sert au challenge HTTP-01 de Let's Encrypt (et à la redirection vers HTTPS), le 443 au trafic HTTPS.
- Le code du projet présent sur le serveur (le dossier contenant `docker-compose.yml`).

## 2. Configuration de l'environnement

```bash
cd /chemin/vers/FixIt
cp api/.env.production.example api/.env
```

Générer deux secrets distincts, puis remplacer les deux valeurs `JWT_ACCESS_SECRET` et `JWT_REFRESH_SECRET` dans `api/.env` par les résultats :

```bash
openssl rand -hex 32
openssl rand -hex 32
```

Vérifier ensuite `api/.env` :

- `PORT=3000` ;
- `MONGODB_URI=mongodb://mongo:27017/fixit` (Compose impose cette valeur au conteneur `api`) ;
- `CORS_ORIGIN=https://ton-app.example.com` : remplacer par l'origine réelle de l'app Flutter web/mobile (plusieurs origines séparées par des virgules si besoin) ;
- `NODE_ENV=production`.

`api/.env` contient des secrets : ne pas le committer. Il est exclu de l'image Docker par `api/.dockerignore` et transmis au conteneur par `env_file`.

## 3. Domaine et Caddyfile

Éditer `Caddyfile` à la racine et remplacer `api.exemple.com` par le domaine réel :

```caddyfile
votre-domaine-reel.example.com {
    reverse_proxy api:3000
}
```

Le bloc `http://localhost` commenté sert uniquement à un test local sans DNS ni certificat : le décommenter et commenter le bloc du domaine pour ce test, puis revenir à la configuration HTTPS avant de déployer.

## 4. Premier lancement

```bash
docker compose up -d --build
```

Compose construit l'image `api`, crée le réseau interne et les volumes nommés `mongo-data`, `caddy-data`, `caddy-config`, puis démarre les services. `api` attend que le healthcheck MongoDB réponde (`service_healthy`) avant de démarrer.

## 5. Vérification

```bash
docker compose ps
docker compose logs -f api caddy
curl -i https://api.exemple.com/health
curl -i https://api.exemple.com/api/v1/health
```

Réponse attendue : `{"data":{"status":"ok"}}` avec un code 200 et un certificat valide. Les journaux Caddy doivent indiquer que le certificat a été obtenu ; si le challenge échoue, vérifier le DNS et les ports 80/443.

## 6. Brancher l'application Flutter sur l'API

```bash
cd app
flutter run -d chrome --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://api.exemple.com/api/v1
```

Pour un build web de production, utiliser les mêmes `--dart-define` avec `flutter build web`. Sur mobile, retirer `-d chrome` et utiliser `flutter build apk` / `flutter build ipa` avec les mêmes defines. Remplacer `api.exemple.com` par le domaine réel, et vérifier que cette origine est bien autorisée dans `CORS_ORIGIN`.

Le mode `npm run dev:demo` (MongoDB en mémoire) reste inchangé et réservé au développement local ; en production, les données sont conservées dans le volume `mongo-data`.

## 7. Sauvegarde et restauration de MongoDB

Sauvegarde (archive gzip copiée hors du conteneur) :

```bash
docker compose exec mongo mongodump \
  --uri="mongodb://127.0.0.1:27017/fixit" --gzip --archive=/tmp/fixit.archive.gz
docker compose cp mongo:/tmp/fixit.archive.gz ./fixit.archive.gz
```

Restauration (arrêter l'API pendant l'opération pour éviter des écritures concurrentes) :

```bash
docker compose stop api
docker compose cp ./fixit.archive.gz mongo:/tmp/fixit.archive.gz
docker compose exec mongo mongorestore \
  --uri="mongodb://127.0.0.1:27017/fixit" --gzip --archive=/tmp/fixit.archive.gz
docker compose start api
```

Ajouter `--drop` à `mongorestore` pour écraser les collections existantes (destructif). Stocker l'archive hors du serveur. Tester régulièrement une restauration.

## 8. Mise à jour de l'API

Après avoir déposé la nouvelle version du code sur le serveur, reconstruire et redémarrer uniquement le service `api` (MongoDB et Caddy restent en place) :

```bash
docker compose up -d --build api
docker compose ps
curl -i https://api.exemple.com/health
```

Cette mise à jour cible l'API sans toucher aux volumes ni aux certificats. Avec une seule instance `api`, le redémarrage provoque une courte interruption ; pour une disponibilité réellement continue (zero-downtime), prévoir plusieurs instances derrière Caddy ou un orchestrateur.

## 9. Seed : optionnel et démo uniquement

Le seed **ne tourne jamais automatiquement** en production (`npm start` seul). Si vous voulez des données de démonstration sur une installation de test :

```bash
docker compose exec api npm run seed
```

Cela crée notamment les comptes de démonstration avec le mot de passe `motdepasse` : ne pas exécuter cette commande sur une installation réelle. En local, le mode `npm run dev:demo` reste la manière habituelle de travailler avec ces données.
