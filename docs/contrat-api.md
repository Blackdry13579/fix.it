# Contrat de l'API

Déduit du code réel : `lib/core/network/mock/mock_store.dart` (le faux serveur) et les `datasources`. **C'est la référence** : le vrai serveur doit répondre pareil.

## Généralités
- Base : `/api/v1`. JSON partout. Dates en ISO 8601.
- En-tête : `Authorization: Bearer <accessToken>` (sauf `register`, `login`, `refresh`).
- **Succès** : `{ "data": ... }` (ou `204` sans corps).
- **Erreur** : `{ "error": { "code": "...", "message": "...", "details": ... } }`.
- **422** : `details` = `{ "champ": ["message", ...] }`.

| Statut | Code | Quand |
|---|---|---|
| 401 | `UNAUTHORIZED` / `INVALID_CREDENTIALS` | jeton absent, invalide ; mauvais mot de passe |
| 403 | `FORBIDDEN` | rôle insuffisant, panne non affectée à ce technicien |
| 404 | `NOT_FOUND` | ressource absente **ou invisible pour ce rôle** |
| 409 | `CONFLICT`, `EMAIL_TAKEN`, `INVALID_TRANSITION`, `TECHNICIAN_BUSY` | règle métier |
| 422 | `VALIDATION_ERROR` | données invalides |

## Objets

**User** : `{id, name, email, role: "reporter"|"technician"|"manager"|"admin", specialties: [string], since}`

**Technicien** : User + `{activeCount, maxActive (3), isAvailable, closedCount}`

**Ticket** (liste) : `id, code ("FX-1026"), title, description, categoryId, categoryName, categoryIcon, categoryArt, otherCategory, placeId, placeName, room, priority ("urgent"|"medium"|"low"), status ("new"|"assigned"|"in_progress"|"closed"), isPublic, isOwn, duplicateCount, hasPosition, latitude, longitude, hasPhoto, photoUrl, photos, createdAt`
  + **seulement pour technicien et responsable** : `reporterName, isBlocked, technician {id, name, specialties, activeCount} | null`

**Ticket** (détail) : Ticket + `comments: [Comment]` ; + **technicien et responsable seulement** : `log: [{kind, text, who, createdAt}]` et `block: null | {reason, note, thread: [Comment]}`.

**Comment** : `{id, authorId, authorName, authorRole, text, createdAt}`. Pour un demandeur, les commentaires d'un technicien sortent avec `authorId: "staff"` et `authorName: "Équipe technique"`.

**Place** : `{id, name, kind, rooms: [{id, name, kind}]}` · **Category** : `{id, name, icon, art, isOther}` · **Notification** : `{id, icon, text, createdAt, unread, ticketId}`

Raisons de blocage : `missing_material`, `access`, `skill`, `missing_info`, `safety`, `external`.

## Authentification
| Méthode et chemin | Corps | Réponse |
|---|---|---|
| `POST /auth/register` | `{name, email, password}` | `201` `{user, accessToken, refreshToken}` — rôle `reporter` imposé |
| `POST /auth/login` | `{email, password}` | `{user, accessToken, refreshToken}` |
| `POST /auth/refresh` | `{refreshToken}` | `{accessToken, refreshToken}` — l'ancien jeton devient invalide |
| `POST /auth/logout` | `{refreshToken}` | `204` |
| `GET /auth/me` | | `User` |
| `PATCH /users/me` | `{name, email}` | `User` — **403 pour un technicien** ; 409 `EMAIL_TAKEN` |
| `GET /users/me/notifications` | | `{enabled}` — préférence du compte connecté |
| `PATCH /users/me/notifications` | `{enabled: boolean}` | `{enabled}` — 422 si le corps est invalide |

## Pannes
| Chemin | Qui | Détails |
|---|---|---|
| `GET /tickets?scope=mine\|campus&status=&categoryId=&q=` | tous | filtré par rôle ; plus récentes d'abord. `scope` ne concerne que le demandeur |
| `GET /tickets/duplicates?categoryId=&placeId=` | tous | pannes publiques non clôturées de même catégorie et lieu |
| `POST /tickets` | demandeur | `{title, description, categoryId, otherCategory, placeId, room, photos, latitude, longitude, isPublic}` ; `photos` contient 1 à 3 URL obtenues après envoi signé. L'API vérifie les images auprès de Cloudinary. Retour : `201` Ticket détail ; 422 si les données sont invalides, 503 si le stockage est indisponible. |
| `GET /tickets/:id` | tous | détail ; 404 si invisible |
| `POST /tickets/:id/plusone` | demandeur | `duplicateCount + 1` ; 409 si clôturée |
| `POST /tickets/:id/assign` | responsable | `{technicianId}` ; 409 `TECHNICIAN_BUSY` si 3 actives ; 409 si clôturée |
| `POST /tickets/:id/start` | technicien affecté | `assigned → in_progress`, sinon 409 `INVALID_TRANSITION` |
| `POST /tickets/:id/close` | technicien affecté | `{note}` obligatoire ; `in_progress → closed` ; retire le blocage |
| `POST /tickets/:id/block` | technicien affecté | `{reason, note}` ; seulement `in_progress` ; 409 si déjà bloquée |
| `POST /tickets/:id/unblock` | technicien affecté ou responsable | 409 si pas de blocage |
| `POST /tickets/:id/comments` | demandeur, responsable, technicien affecté | `{text}` → `201` détail |
| `POST /tickets/:id/block/messages` | technicien affecté ou responsable | `{text}` → `201` détail ; 409 si pas de blocage |

Les actions renvoient le **ticket détail** mis à jour.

## Notifications
`GET /notifications` · `POST /notifications/:id/read` (204) · `POST /notifications/read-all` (204). Toujours celles de la personne connectée.

## Lieux
| Chemin | Qui |
|---|---|
| `GET /places` | tous |
| `GET /places/nearest?latitude=&longitude=` | tous → `Place` le plus proche (404 si aucun lieu) |
| `POST /places` `{name, kind}` · `PATCH /places/:id` · `DELETE /places/:id` (204) | responsable ; 409 si nom déjà pris |
| `POST /places/:id/rooms` `{name, kind}` · `PATCH /places/:id/rooms/:roomId` · `DELETE …` | responsable |

## Catégories
`GET /categories` (tous) · `POST /categories {name, icon}` · `PATCH /categories/:id` · `DELETE /categories/:id` (responsable ; 409 sur « Autre » ou nom déjà pris). Une nouvelle catégorie se place **avant** « Autre ».

## Techniciens et rôles (responsable et administrateur)
| Chemin | Détails |
|---|---|
| `GET /technicians` | liste de Technicien |
| `POST /users/managers` | Administrateur uniquement : `{name, email}` → `201 {data: { ...User, temporaryPassword }}` ; le mot de passe temporaire est visible uniquement à la création |
| `GET /technicians/:id` | Technicien + `current: [Ticket]` + `done: [Ticket]`, pages indépendantes `currentPage` et `donePage` ; pour l'administrateur, les listes de tickets sont vides |
| `POST /technicians` | `{name, email, specialties: [string]}` → `201` Technicien + `temporaryPassword` ; 409 `EMAIL_TAKEN` |
| `GET /users` | Demandeurs et techniciens pour le responsable ; demandeurs, techniciens et responsables pour l'administrateur |
| `POST /users/:id/role` | `{role: "technician"\|"reporter"\|"manager"}` ; seul l’administrateur modifie les rôles et aucun compte non technicien ne peut devenir technicien. Aucun changement ne peut cibler un admin ; un changement quittant le rôle technicien est refusé (409) s'il reste des interventions actives |

## Photos et pagination

`POST /uploads/sign` est réservé aux utilisateurs connectés. Sans stockage configuré, il répond `503 UPLOADS_UNAVAILABLE`. La signature permet un envoi direct vers Cloudinary ; le ticket contient les URL renvoyées par le fournisseur dans `photos`. L'API vérifie l'existence et les métadonnées des images avant de créer le ticket.

Les listes de tickets, doublons, lieux, catégories, notifications, techniciens et utilisateurs acceptent `page` et `limit` : page 1 et 50 éléments par défaut, maximum 100. Les en-têtes `X-Page` et `X-Total-Count` donnent la page et le total après filtrage des droits.

## Statistiques (responsable)
`GET /stats?days=7|30` → `{days, total, resolutionRate (%), averageResolutionHours, byPlace: {nom: n}, byCategory: {nom: n}}`.
`days` : défaut 7, borné à 1–365. Période : `createdAt >= maintenant - days` ; `total` = tickets de la période. `resolutionRate` = pourcentage arrondi de tickets `closed` avec `closedAt` (0 si période vide) ; `averageResolutionHours` = moyenne des durées `closedAt - createdAt`, arrondie à 1 décimale (0 si aucun). `byPlace` liste tous les lieux (même à 0), `byCategory` seulement les catégories avec au moins un ticket ; les clés sont les **noms**, pas les identifiants.

Pour une période exacte, utiliser `GET /stats?from=<instant-ISO-8601>&to=<instant-ISO-8601>` : début inclus, fin exclue. `GET /stats?all=true` couvre toutes les dates. Ces paramètres sont exclusifs de `days` ; une plage incomplète ou inversée est rejetée. Les réponses de ces deux modes ajoutent `statusCounts` et `team`. L'équipe regroupe les signalements de la période selon le technicien actuellement affecté et leur statut actuel ; elle ne reconstitue pas l'historique des réaffectations.
