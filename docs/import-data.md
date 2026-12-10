# Importer des données réelles

Le script `api/src/scripts/import-data.js` remplace les données de démonstration par des données réelles fournies dans un fichier JSON. **Il n'invente aucune donnée** : aucun mot de passe par défaut, aucune référence créée silencieusement.

## Commandes

Depuis le dossier `api/` :

```bash
# Ajoute / met à jour les données du fichier (idempotent)
npm run import:data -- data/real-data.json

# Vide d'abord les collections users, places, categories, tickets, notifications et counter
npm run import:data -- data/real-data.json --reset
```

`MONGODB_URI` est lu depuis `.env` (valeur par défaut : `mongodb://127.0.0.1:27017/fixit`). Aucun serveur n'est démarré. En cas d'erreur (fichier absent, JSON invalide, champ manquant, référence introuvable), le message est affiché et le code de sortie vaut `1`.

## Schéma JSON

Toutes les clés sont optionnelles ; seules les sections présentes sont importées. Le fichier doit être du **JSON valide** (les commentaires ci-dessous sont destinés à la documentation).

```jsonc
{
  "users": [                              // upsert par email
    {
      "name": " Nom complet ",            // obligatoire
      "email": " Adresse@Exemple.bf ",    // obligatoire, unique, mis en minuscules
      "password": "mot de passe réel",    // OBLIGATOIRE, haché bcrypt (coût 10)
      "role": "manager",                  // "reporter" | "technician" | "manager"
      "specialties": ["Eau et plomberie"],// optionnel, tableau de textes
      "since": "2024-04-01T00:00:00.000Z" // optionnel, date ISO
    }
  ],
  "places": [                             // upsert par nom
    {
      "name": "Bâtiment Nord",            // obligatoire, unique
      "kind": "Bâtiment",                 // Bâtiment | Résidence | Restaurant | Bibliothèque | Extérieur
      "latitude": 12.3714,                // optionnel
      "longitude": -1.5197,               // optionnel
      "rooms": [                          // optionnel
        { "name": "Salle 4", "kind": "Salle de cours" },
        "Couloir"                         // forme courte : kind = "Autre"
      ]
    }
  ],
  "categories": [                         // upsert par nom
    {
      "name": "Eau et plomberie",         // obligatoire, unique
      "icon": "droplet",                  // optionnel
      "art": "water",                     // optionnel
      "isOther": false,                   // optionnel
      "order": 2                          // optionnel, entier
    }
  ],
  "tickets": [                            // upsert par number
    {
      "number": 2101,                     // obligatoire, entier positif
      "title": "Robinet qui fuit",        // obligatoire
      "categoryName": "Eau et plomberie", // obligation : categoryName OU categoryId (ObjectId 24 hex)
      "placeName": "Bâtiment Nord",       // obligation : placeName OU placeId
      "reporterEmail": "nadia@exemple.bf",// obligation : reporterEmail OU reporterId
      "technicianEmail": "camille@exemple.bf", // optionnel, doit exister
      "status": "new",                    // new | assigned | in_progress | closed
      "priority": "urgent",               // optionnel : urgent | medium | low
      "room": "Couloir",                  // optionnel
      "description": "Le robinet fuit.",  // optionnel
      "isPublic": false,                  // optionnel
      "createdAt": "2026-11-20T08:00:00.000Z", // optionnel, date ISO
      "closedAt": null,                   // optionnel, date ISO ou null
      "comments": [                       // optionnel
        {
          "authorEmail": "camille@exemple.bf", // obligation : authorEmail OU authorId
          "text": "Je prends la panne.",  // obligatoire
          "authorName": "Camille Diallo", // optionnel (sinon nom de l'utilisateur)
          "authorRole": "manager",        // optionnel (sinon rôle de l'utilisateur)
          "createdAt": "2026-11-20T09:00:00.000Z" // optionnel
        }
      ],
      "log": [                            // optionnel
        { "kind": "new", "text": "Signalement reçu", "who": "Nadia Sanogo", "createdAt": "2026-11-20T08:00:00.000Z" }
      ],
      "block": {                          // optionnel, ou null pour effacer
        "reason": "missing_material",     // missing_material | access | skill | missing_info | safety | external
        "note": "Il faut une pièce.",     // obligatoire
        "thread": []                      // optionnel, commentaires (même format)
      }
    }
  ],
  "notifications": [                      // appariées de façon stable (utilisateur + icône + texte + panne)
    {
      "userEmail": "camille@exemple.bf",  // obligation : userEmail OU userId
      "icon": "list",                     // obligatoire
      "text": "Nouvelle panne reçue : FX-2101 Robinet qui fuit", // obligatoire
      "ticketNumber": 2101,               // optionnel, doit exister
      "unread": true,                     // optionnel
      "createdAt": "2026-11-20T08:01:00.000Z" // optionnel
    }
  ]
}
```

Les clés non listées sont refusées. Les références sont résolues **par e-mail** (utilisateurs) et **par nom** (lieux, catégories), avec repli sur l'`ObjectId` quand le champ `...Id` est fourni. Si les deux formes sont présentes, le nom ou l'e-mail est utilisé. Une référence introuvable provoque une erreur explicite (404) : aucune ressource n'est créée à sa place.

## Exemple fictif mais réaliste

À enregistrer dans `api/data/real-data.json` (les valeurs ci-dessous sont inventées pour l'exemple).

```json
{
  "users": [
    {
      "name": "Camille Diallo",
      "email": "camille.diallo@exemple.bf",
      "password": "remplacez-par-un-mot-de-passe-reel",
      "role": "manager",
      "since": "2024-04-01T00:00:00.000Z"
    },
    {
      "name": "Nadia Sanogo",
      "email": "nadia.sanogo@exemple.bf",
      "password": "remplacez-par-un-autre-mot-de-passe-reel",
      "role": "reporter",
      "since": "2025-02-10T00:00:00.000Z"
    }
  ],
  "places": [
    {
      "name": "Bâtiment Nord",
      "kind": "Bâtiment",
      "latitude": 12.3714,
      "longitude": -1.5197,
      "rooms": [
        { "name": "Salle 4", "kind": "Salle de cours" },
        { "name": "Couloir", "kind": "Couloir" }
      ]
    }
  ],
  "categories": [
    { "name": "Eau et plomberie", "icon": "droplet", "art": "water", "order": 2 }
  ],
  "tickets": [
    {
      "number": 2101,
      "title": "Robinet qui fuit dans le couloir",
      "categoryName": "Eau et plomberie",
      "placeName": "Bâtiment Nord",
      "reporterEmail": "nadia.sanogo@exemple.bf",
      "status": "new",
      "priority": "urgent",
      "room": "Couloir",
      "description": "Le robinet goutte en permanence depuis ce matin.",
      "createdAt": "2026-11-20T08:00:00.000Z"
    },
    {
      "number": 2104,
      "title": "Chasse d’eau bloquée en salle 4",
      "categoryName": "Eau et plomberie",
      "placeName": "Bâtiment Nord",
      "reporterEmail": "camille.diallo@exemple.bf",
      "technicianEmail": "nadia.sanogo@exemple.bf",
      "status": "in_progress",
      "createdAt": "2026-11-21T10:30:00.000Z"
    }
  ],
  "notifications": [
    {
      "userEmail": "camille.diallo@exemple.bf",
      "icon": "list",
      "text": "Nouvelle panne reçue : FX-2101 Robinet qui fuit dans le couloir",
      "ticketNumber": 2101,
      "unread": true,
      "createdAt": "2026-11-20T08:01:00.000Z"
    }
  ]
}
```

## Règles

- **E-mails** : obligatoires et uniques pour les utilisateurs ; ils sont normalisés en minuscules. Une référence par e-mail doit correspondre à un utilisateur du fichier ou déjà présent en base.
- **Noms uniques** : lieux et catégories sont identifiés par leur nom (unicité insensible à la casse et aux accents, comme dans l'API).
- **Mot de passe requis** : chaque utilisateur du JSON doit fournir `password`. Il est haché avec bcrypt (coût 10) ; il n'existe **aucun** mot de passe par défaut.
- **Numéros de panne** : l'import fixe le compteur `ticket_number.seq` au plus grand `number` présent en base, afin que le prochain ticket créé par l'API porte `max(number) + 1`.
- **Idempotence** : users par e-mail, places et categories par nom, tickets par `number`, notifications par (utilisateur, icône, texte, panne). Relancer le même fichier ne crée aucun doublon.
- **`--reset`** : supprime d'abord toutes les données des collections concernées, y compris celles qui ne figurent pas dans le fichier. À utiliser avec prudence : les références par `ObjectId` issues de l'ancienne base deviennent invalides, privilégiez alors les noms et e-mails.

> **Ne pas committer le fichier de données réelles s'il contient des informations sensibles** (e-mails nominatifs, mots de passe, etc.). Ajoutez-le au `.gitignore` et transmettez-le hors du dépôt.
