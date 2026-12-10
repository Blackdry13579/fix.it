# Architecture de l'application

L'application suit l'organisation du lab du professeur : **par fonctionnalité** (« feature-first »), avec une **Clean Architecture** et **BLoC** pour l'état.

## Les 3 couches d'une fonctionnalité

```
features/<fonctionnalité>/
├── domain/          ← les règles, sans Flutter ni Dio
│   ├── entities/      objets métier (Ticket, AppUser…)
│   ├── repositories/  contrats (interfaces)
│   └── usecases/      une action = une classe (Login, CreateTicket…)
├── data/            ← la communication avec l'API
│   ├── models/        JSON ⇄ entités
│   ├── datasources/   appels Dio
│   └── repositories/  implémentent les contrats du domain
└── presentation/    ← ce que l'on voit
    ├── bloc/          événements, états et le bloc (un fichier par bloc)
    ├── pages/
    └── widgets/
```

Règle : `presentation` connaît `domain`, `data` connaît `domain`, **`domain` ne connaît personne**. On peut donc changer l'API sans toucher aux écrans.

Fonctionnalités : `auth`, `tickets`, `notifications`, `places`, `categories`, `technicians`, `stats`, `profile`. La route `/stats` (7 ou 30 jours) est réservée au responsable.

## Le dossier `core/`

| Dossier | Rôle |
|---|---|
| `config/` | `AppConfig` : mode démo (`USE_MOCK`), adresse de l'API, limite de 3 interventions |
| `network/` | client Dio, intercepteur des jetons, convertisseur d'erreurs, **faux serveur** (`mock/`) |
| `storage/` | stockage des jetons (sécurisé, ou en mémoire en mode démo) |
| `result/`, `error/` | `Result<T>` = `Ok` ou `Err(Failure)` ; erreurs typées |
| `di/` | `get_it` : création de tous les objets au démarrage |
| `router/` | `go_router` : pages et règles de redirection |
| `theme/`, `widgets/`, `icons/` | le design commun (voir `design-system.md`) |
| `responsive/` | adaptation aux tailles d'écran |
| `location/` | `LocationService` (position) |

## Le chemin d'une action

`Page` → `Bloc` (événement) → `UseCase` → `Repository` (contrat) → `RepositoryImpl` → `DataSource` → `Dio` → API.

Au retour, chaque étape renvoie un `Result` : jamais d'exception qui traverse les couches.

## Erreurs

`Failure` (sealed) : `Network`, `Unauthorized`, `Forbidden`, `NotFound`, `Conflict` (409), `Validation` (422, avec les erreurs par champ), `Server`. `mapDioException` convertit les erreurs Dio ; `failureText` donne le texte à afficher.

## Faux serveur (mode démo)

Un `HttpClientAdapter` Dio (`MockApiAdapter` + `MockStore`) répond à la place du réseau. Il applique **les mêmes règles que le vrai serveur** (rôles, limite de 3, transitions, notifications, réponses adaptées au rôle) et sert de référence au comportement de l'API. Désactivation : `USE_MOCK=false`.

## Jetons

`access.<id>` (court) et un jeton de renouvellement **qui change à chaque usage**. `AuthInterceptor` ajoute le jeton, et sur une réponse 401 renouvelle une fois puis rejoue la requête ; si le renouvellement échoue, il envoie `AuthSessionExpired` au `AuthBloc`.

## État global et local

- **Au niveau de l'app** (créés une fois) : `AuthBloc`, `TicketsBloc`, `NotificationsBloc`, `PlacesBloc`, `CategoriesBloc`, `TechniciansBloc`, `SettingsCubit`.
- **Par page** (créés à l'ouverture) : `TicketDetailBloc(ticketId)`, `ReportBloc`, `StatsBloc`.
- À la connexion, l'app charge pannes, notifications, lieux, catégories (et techniciens pour le responsable et l’administrateur). À la déconnexion, tout est remis à zéro.

Les blocs envoient des messages à afficher (`Notice(text, id)`) ; l'`id` change à chaque message pour qu'un même texte s'affiche deux fois si besoin.

## Navigation

`go_router` avec `StatefulShellRoute`. Onglets : demandeur **Accueil · Activité · Profil** (`/home`, `/my-reports`, `/profile`) ; technicien **Accueil · Interventions · Historique · Profil** (`/home`, `/my-reports`, `/history`, `/profile`) ; responsable **Accueil · Signalements · Interventions · Profil** (`/home`, `/my-reports`, `/manager-interventions`, `/profile`), avec le menu burger *Techniciens · Lieux et salles · Catégories de pannes · Statistiques*. L’administrateur partage les onglets du responsable ; son menu propose Gestion des utilisateurs à la place de Techniciens. Un guard par rôle dans le routeur refuse les routes non autorisées ; `/exchanges` redirige vers `/my-reports`. Redirections : non connecté → `/welcome` ; connecté sur une page publique → `/home` (ou `/welcome-done` si le compte vient d'être créé).

## Position GPS

Le mode connecté utilise `GeoLocationService` et le paquet `geolocator` ; le mode démonstration utilise `FakeLocationService`. Les permissions doivent être acceptées sur l'appareil. Le fonctionnement sur un téléphone réel reste à vérifier.

## Tests

`bloc_test` + `mocktail`, dans `app/test/` : on remplace les use cases par des faux et on vérifie la suite d'états.
