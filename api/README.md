# Construire le backend FixIt

Ce guide est pour la personne qui écrit le serveur. L'application Flutter est déjà faite et fonctionne avec un faux serveur : **votre travail est de faire répondre le vrai serveur exactement comme lui.**

Références (à lire dans cet ordre) :
1. `docs/contrat-api.md` : toutes les adresses et formats.
2. `docs/roles-et-regles.md` : les règles.
3. `fixit_app/lib/core/network/mock/mock_store.dart` : le faux serveur, ~760 lignes de code qui **est** la spécification. En cas de doute, il a raison.

## Technologies (selon le lab et le fichier T9)
Node.js 20+ · Express · MongoDB + Mongoose · Zod (validation) · JWT · bcrypt · Vitest + Supertest + mongodb-memory-server.

## Structure conseillée (par fonctionnalité, comme l'app)

```
backend/
├── package.json
├── .env.example           PORT, MONGODB_URI, JWT_ACCESS_SECRET, JWT_REFRESH_SECRET
├── src/
│   ├── server.js          démarre (connexion Mongo + écoute)
│   ├── app.js             Express : middlewares, routes /api/v1, gestion d'erreurs
│   ├── config/            env.js (lecture et vérification des variables)
│   ├── core/
│   │   ├── errors.js      class ApiError(status, code, message, details)
│   │   ├── asyncHandler.js
│   │   ├── validate.js    middleware Zod → 422 VALIDATION_ERROR
│   │   ├── auth.js        requireAuth, requireRole(...)
│   │   └── errorHandler.js
│   └── features/
│       ├── auth/          auth.routes.js, auth.controller.js, auth.service.js, auth.schemas.js, user.model.js
│       ├── tickets/       ticket.model.js, tickets.* , dto.js (réponse selon le rôle)
│       ├── notifications/ notification.model.js, notifications.*
│       ├── places/        place.model.js (salles en sous-documents), places.*, nearest.js
│       ├── categories/    category.model.js, categories.*
│       ├── technicians/   technicians.*
│       └── stats/         stats.*
└── tests/
```

Dans chaque fonctionnalité : **routes** (adresses) → **controller** (lit la requête, répond) → **service** (les règles métier) → **model** (Mongoose). Les règles vivent dans le service, jamais dans la route.

## Format des réponses (obligatoire)
- Succès : `res.json({ data })` ; création `201` ; suppression et « lu » : `204`.
- Erreur : `{ error: { code, message, details } }`. Un seul `errorHandler` à la fin d'`app.js` transforme `ApiError`, `ZodError` (→ 422, `details` = `{champ: [messages]}`), erreur de clé unique Mongo (→ 409) et le reste (→ 500 sans détail).
- Les messages sont **en français** et lisibles par l'utilisateur : l'app les affiche tels quels (voir le faux serveur pour les textes exacts).

## Modèle de données (Mongoose)

**User** : `name, email (unique, minuscules), passwordHash, role ('reporter'|'technician'|'manager'|'admin'), specialties [String], since, refreshTokens [{hash, expiresAt}]`

L’administrateur gère les comptes et dispose des mêmes accès opérationnels que le responsable. Lui seul crée les responsables via `POST /users/managers` et peut attribuer ou retirer le rôle responsable à un compte existant. L'administrateur et le responsable peuvent créer des techniciens. Un responsable ne modifie aucun rôle. Aucun compte demandeur ne peut devenir technicien ; un compte technicien est créé séparément. Au démarrage, si aucun administrateur n’existe, l’API crée le premier compte administrateur à partir de `BOOTSTRAP_ADMIN_EMAIL` et `BOOTSTRAP_ADMIN_PASSWORD` dans l’environnement local. Elle ne remplace aucun compte existant. L’ancienne commande de promotion reste réservée à l’administration locale et refuse une seconde initialisation.

**Place** : `name (unique), kind, rooms: [{name, kind}]` — `kind` lieu : Bâtiment, Résidence, Restaurant, Bibliothèque, Extérieur ; `kind` salle : Salle de cours, Laboratoire, Bureau, Toilettes, Couloir, Autre. Ajouter `latitude`, `longitude` à chaque lieu (nécessaire pour « le plus proche »).

**Category** : `name (unique), icon, art, isOther, order`. Une catégorie « Autre » (`isOther: true`) existe toujours, en dernier.

**Ticket** : `number (auto-incrémenté → code "FX-" + number), title, description, category (ref), otherCategory, place (ref), room (texte), priority, status ('new'|'assigned'|'in_progress'|'closed'), reporter (ref), technician (ref|null), isPublic, duplicateCount, latitude, longitude, hasPhoto, photoUrl, comments [{author, authorRole, text, createdAt}], log [{kind, text, who, createdAt}], block: {reason, note, thread [...]} | null, closedAt, createdAt`.
Index : `status`, `reporter`, `technician`, `{category, place, status}` (doublons), `createdAt` (statistiques), ainsi que des index de tri par numéro pour `reporter`, `technician/status`, `status` et `isPublic`.

**Notification** : `user, icon, text, ticket, unread, createdAt`.

Des index composites couvrent également le tri des notifications par utilisateur et date, des utilisateurs et lieux par nom, des utilisateurs par rôle et nom, ainsi que des catégories par ordre d'affichage. La recherche actuelle utilise des expressions régulières : elle ne bénéficie pas d'un index de texte MongoDB pour toutes les recherches partielles.

## Les règles à ne pas oublier

1. **Inscription = demandeur**, toujours. Ignorer tout `role` envoyé.
2. **Transitions** : `new → assigned → in_progress → closed`. Autre chose = 409 `INVALID_TRANSITION`.
3. **Qui agit** : seul le technicien *affecté* démarre, clôture, bloque. Le responsable affecte et lève un blocage.
4. **Capacité** : compter les pannes `assigned` + `in_progress` du technicien. Si ≥ 3 et que ce n'est pas déjà sa panne → 409 `TECHNICIAN_BUSY` (« X a déjà 3 interventions actives. »). Faire la vérification et l'écriture ensemble (transaction ou mise à jour conditionnelle) pour éviter que deux affectations simultanées dépassent 3.
5. **Blocage ≠ état** : un champ `block` sur une panne `in_progress`. Clôturer le supprime.
6. **Visibilité par rôle** (fonction `toTicketDto(ticket, viewer, {detail})`) :
   - demandeur : pas de `technician`, `log`, `block`, `reporterName`, `isBlocked` ; commentaires d'un technicien rendus `authorId: "staff"`, `authorName: "Équipe technique"` ;
   - il voit ses pannes + les pannes `isPublic` ;
   - technicien : seulement ses pannes ; responsable : tout ;
   - panne invisible → **404**.
7. **Technicien ne modifie pas son profil** : `PATCH /users/me` → 403.
8. **Photos** : le demandeur envoie 1 à 3 images via une signature fournie par `POST /uploads/sign`, puis transmet leurs URL dans `photos`. À la création du ticket, l'API vérifie auprès de Cloudinary que chaque image existe et correspond au dossier du demandeur. Elle refuse notamment une URL arbitraire ou une ressource absente.
9. **« Autre »** : `otherCategory` obligatoire ; la catégorie « Autre » ne se modifie ni ne se supprime ; une nouvelle catégorie s'insère avant elle.
10. **Retirer le rôle de technicien** : refusé (409 `TECHNICIAN_BUSY`) s'il reste des interventions actives. Promouvoir : `specialties: ['Général']`.
11. **Création d'un technicien** : mot de passe provisoire généré (aléatoire, à usage unique idéalement) renvoyé **une seule fois** dans `temporaryPassword`.
12. **Renommer une salle** met à jour la salle des pannes existantes (texte).
13. **Doublons** : `status != closed`, `isPublic`, même catégorie et même lieu.
14. **Statistiques** : sur les pannes créées dans les `days` derniers jours ; `resolutionRate = clôturées × 100 / total` (arrondi) ; `averageResolutionHours = moyenne(closedAt − createdAt)` en heures, 1 décimale.

## Lieu le plus proche (haversine)

Pour chaque lieu, distance entre la position reçue et ses coordonnées ; prendre la plus petite. Si aucun lieu : 404.

```js
const R = 6371000; // mètres
const rad = (d) => (d * Math.PI) / 180;
export function distance(lat1, lon1, lat2, lon2) {
  const dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  const a = Math.sin(dLat / 2) ** 2 +
    Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(a));
}
```

## Notifications : textes exacts

À créer **dans la même opération** que l'action (`icon` entre parenthèses).

| Action | Pour qui | Texte |
|---|---|---|
| Création | tous les responsables | (list) `Nouvelle panne reçue : FX-12 Titre` |
| Affectation | le technicien | (alert) `Nouvelle intervention affectée : FX-12 Titre` |
| Affectation | le demandeur | (users) `FX-12 a été pris en charge` |
| Démarrage | le demandeur | (wrench) `FX-12 est en cours : l’intervention a commencé` |
| Démarrage | les responsables | (wrench) `FX-12 : Nom a commencé l’intervention` |
| Clôture | le demandeur | (check) `FX-12 est clôturé` |
| Clôture | les responsables | (check) `FX-12 a été clôturé par Nom` |
| Blocage | les responsables | (alert) `Blocage sur FX-12 : Matériel manquant (Nom)` |
| Blocage levé par le responsable | le technicien | (check) `Blocage levé sur FX-12` |
| Blocage levé par le technicien | les responsables | (check) `Blocage réglé sur FX-12` |
| Commentaire | responsables (si l'auteur n'en est pas un), technicien affecté, demandeur — **sauf l'auteur** | (msg) `Nouveau message sur FX-12 : Titre` |
| Message de blocage par le responsable | le technicien | (msg) `Le responsable a répondu sur FX-12` |
| Message de blocage par le technicien | les responsables | (msg) `Message de Nom sur le blocage FX-12` |

Libellés de raison : Matériel manquant, Accès, Compétence, Informations manquantes, Sécurité, Externe.

## Sécurité
- Mots de passe : **bcrypt** (coût 10+), jamais renvoyés ni journalisés.
- Jeton d'accès JWT court (15 min), jeton de renouvellement long (7 jours) **stocké haché**, **changé à chaque usage** (rotation) ; un jeton déjà utilisé est refusé. Déconnexion = suppression.
- Message identique pour « e-mail inconnu » et « mauvais mot de passe » (`INVALID_CREDENTIALS`).
- Limiter les tentatives sur `/auth/*` (`express-rate-limit`), ajouter `helmet`, `cors` limité aux adresses de l'app, taille du corps JSON limitée.
- Valider **toutes** les entrées avec Zod ; ne jamais faire confiance au `role`, à `reporter` ou à `status` envoyés par le client.
- Toujours vérifier les droits côté serveur (`requireRole`) même si l'app cache le bouton.
- Secrets dans `.env` (jamais dans git).

## Ordre de travail conseillé
1. Projet Express + connexion Mongo + `errorHandler` + route `/health`.
2. `auth` (register, login, refresh, logout, me) + `requireAuth` / `requireRole`. Tester avec l'app : `USE_MOCK=false`.
3. `places` et `categories` (+ données de départ : script `seed.js`, repartir des lieux et catégories de `mock_seed.dart`).
4. `tickets` : création, listes (avec `toTicketDto`), détail.
5. Actions : assign → start → close → block/unblock → comments.
6. `notifications`.
7. `technicians`, `users` (rôles), `stats`.
8. Photo (upload), réglages de sécurité, déploiement.

À chaque étape, relancer l'app contre votre serveur et comparer avec le mode démo.

## Tests
- **Vitest + Supertest + mongodb-memory-server** : on lance l'app en mémoire, sans vraie base.
- À écrire en priorité (un test par règle ci-dessus) : inscription impose `reporter` ; refresh à usage unique ; un technicien ne voit pas la panne d'un autre (404) ; un demandeur ne reçoit pas `technician` ni `block` ; affectation refusée à la 4e panne ; `start` par un autre technicien → 403 ; `close` sans note → 422 ; `PATCH /users/me` par un technicien → 403 ; notifications créées avec les bons textes ; plus proche lieu (haversine) ; statistiques.
- Le faux serveur peut servir de comparaison : mêmes appels, mêmes réponses.

## Pagination des listes

Les routes `GET /api/v1/tickets`, `/tickets/duplicates`, `/places`, `/categories`, `/notifications`, `/technicians` et `/users` acceptent `page` et `limit`. La réponse reste `{ "data": [...] }` ; les en-têtes `X-Page` et `X-Total-Count` indiquent la page et le nombre total après application des droits et des filtres. Ces en-têtes sont exposés aux navigateurs par CORS.

La première page est `1` et la taille par défaut est `50`. La taille maximale est `100` : une valeur supérieure, non entière ou inférieure à 1 produit une erreur `422 VALIDATION_ERROR`. Exemple : `GET /api/v1/places?page=2&limit=50`.

Les filtres de `/tickets` sont `scope` (`mine` ou `campus`), `status` (`new`, `assigned`, `in_progress`, `closed`), `categoryId` (identifiant MongoDB) et `q` (200 caractères maximum). `/tickets/duplicates` accepte `categoryId` et `placeId` comme identifiants MongoDB. Un filtre mal formé renvoie 422 ; les paramètres inconnus sont ignorés. Les identifiants de chemin non valides répondent 404, comme les ressources introuvables. Les coordonnées des tickets doivent être comprises entre -90 et 90 pour la latitude, et entre -180 et 180 pour la longitude. Sur `/stats`, `days` doit être entier et reste borné entre 1 et 365.

Un client doit demander les pages successives pour obtenir toute la liste ; la seule première page peut omettre des éléments, y compris la catégorie « Autre » qui est triée en dernier.

`GET /api/v1/technicians/:id` conserve `data.technician`, `data.current` et `data.done`, et ajoute `data.pagination.current` et `data.pagination.done`, chacun contenant `{page, limit, total}`. Les tableaux d'interventions sont paginés séparément avec `currentPage` et `donePage` (défaut 1) et un paramètre `limit` commun (défaut 50, maximum 100). Exemple : `?currentPage=1&donePage=2&limit=50`. Le client doit lire chaque tableau jusqu'à son total, en avançant seulement la page concernée. Les paramètres invalides donnent 422.

## Vérification des photos

Configurer `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY` et `CLOUDINARY_API_SECRET` dans l'environnement serveur, sans les publier. Le compte doit autoriser l'API Admin à lire les ressources et ne pas autoriser les uploads non signés arbitraires dans les dossiers `fixit/<id utilisateur>`. Conserver le paramètre signé `folder` et un préfixe public correspondant, sans preset qui le remplace. La vérification est une requête HTTPS authentifiée à l'API Admin Cloudinary : URL retournée exacte, public ID dans le dossier utilisateur, type image/upload, format JPEG/PNG/WebP et taille maximale de 5 Mio. Voir la [documentation officielle de l'API Admin](https://cloudinary.com/documentation/admin_api).

Une photo introuvable ou invalide donne une erreur 422 ; une configuration absente, un échec réseau, une limite fournisseur ou une réponse fournisseur inexploitable donne `503 UPLOADS_UNAVAILABLE`. La création du ticket dépend donc de la disponibilité et des limites de l'API Admin. Les tests automatisés remplacent le fournisseur par un faux ; un envoi réel a également été vérifié avec un compte Cloudinary, depuis l'API et depuis Flutter web. L'existence d'un fichier dans le dossier ne permet pas de prouver qui l'a envoyé si le compte autorise des uploads non signés ou si ses identifiants sont compromis.

### Connexion avec Google ou Apple

Les routes `POST /api/v1/auth/oauth/google` et `POST /api/v1/auth/oauth/apple` acceptent `{ "idToken", "nonce", "acceptedTerms", "name" }`. `nonce` est une chaîne aléatoire d'au moins 32 caractères ; le client transmet son empreinte SHA-256 au fournisseur et la valeur d'origine à l'API. Un nouveau compte exige `acceptedTerms: true` et un e-mail vérifié ; il reçoit toujours le rôle de demandeur. `name` est facultatif et sert notamment au premier accès Apple. Pour un compte déjà associé, les conditions ne sont pas redemandées.

L'API vérifie la signature et les clés publiques officielles, l'émetteur, l'audience, l'expiration et le nonce. Le fournisseur et son identifiant stable reconnaissent l'utilisateur ; un e-mail déjà utilisé par un compte non lié est refusé avec `EMAIL_TAKEN`. Aucun compte existant n'est lié ou promu automatiquement. Chaque jeton d'identité ne peut être utilisé qu'une seule fois : son empreinte SHA-256 est conservée en MongoDB jusqu'à expiration (index unique et TTL). Si le fournisseur renvoie le même jeton après une déconnexion, le client doit demander un nouveau jeton.

Configurer localement `GOOGLE_CLIENT_ID` (identifiant client Web Google), `APPLE_CLIENT_ID` (Services ID Apple) et pour Apple sur Android `APPLE_ANDROID_PACKAGE` (identifiant de l'application Android). La route de retour Apple Android est `POST /api/v1/auth/oauth/apple/callback`, à enregistrer comme URL HTTPS auprès d'Apple. L'absence de configuration répond `503 OAUTH_UNAVAILABLE`. Le test de bout en bout exige une application et des comptes fournisseurs réellement configurés ; aucune clé secrète ne doit être envoyée dans le chat ni incluse dans l'application mobile.
