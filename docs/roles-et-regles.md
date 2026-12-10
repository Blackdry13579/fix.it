# Rôles et règles métier

## Quatre rôles
| Rôle | Peut faire |
|---|---|
| **Demandeur** (`reporter`) | Signaler, voir ses pannes et les pannes publiques du campus, ajouter une voix, commenter (même sur une panne clôturée), modifier son profil |
| **Technicien** (`technician`) | Voir **seulement** les pannes qui lui sont affectées, démarrer / clôturer / bloquer, commenter. **Ne peut pas** modifier son profil |
| **Responsable** (`manager`) | Voir les signalements, affecter, lever un blocage, gérer lieux, salles, catégories et techniciens, voir les statistiques |
| **Administrateur** (`admin`) | Toutes les fonctions du responsable ; crée les responsables et techniciens et gère les utilisateurs et leurs rôles |

L’inscription crée **toujours** un demandeur : un demandeur ne peut jamais être promu technicien. Le manager ou l’admin crée un compte technicien distinct et lui transmet ses identifiants. La gestion des rôles est réservée à l’admin.
L'administrateur et le responsable peuvent créer des techniciens ; seul l'administrateur peut créer des responsables ou attribuer ce rôle. L'administrateur ne peut pas être promu ou modifié par l'API des rôles.

## Cycle de vie (un seul cycle)

```
Nouveau ──affecter──▶ Affecté ──démarrer──▶ En cours ──clôturer──▶ Clôturé
```

- **Le blocage n'est pas un état.** C'est une information posée sur une panne « En cours » : 6 raisons (matériel manquant, accès, compétence, informations manquantes, sécurité, externe) + un fil de discussion technicien ↔ responsable. Le lever la retire.
- Seul le **technicien affecté** démarre, clôture ou bloque.
- Clôturer demande une **note** (ce qui a été fait).
- On peut **réaffecter** tant que la panne n'est pas clôturée.

## Capacité
Un technicien a **3 interventions actives au maximum** (affecté + en cours). Au-delà : erreur 409 `TECHNICIAN_BUSY`. Retirer le rôle de technicien est refusé s'il lui reste des interventions actives.

## Signalement
- Une à trois photos sont demandées ; en mode connecté elles sont envoyées vers Cloudinary et vérifiées par l'API. La position est facultative mais recommandée.
- Le lieu est détecté depuis la position (lieu le plus proche) ; la salle est facultative.
- Catégorie « Autre » : texte libre obligatoire. « Autre » ne peut être ni modifiée ni supprimée et reste toujours la dernière.
- Détection de doublon : même catégorie + même lieu + panne publique non clôturée.
- La priorité est « moyen » à la création.

## Visibilité (appliquée par le serveur)
- Le demandeur ne reçoit **jamais** : technicien, historique interne, blocage. Les messages d'un technicien lui sont montrés sous le nom « Équipe technique ».
- Le technicien ne voit que ses pannes.
- L’administrateur et le responsable ont la même visibilité de gestion sur les signalements.
- Une panne qu'on n'a pas le droit de voir répond 404 (pas 403).

## Notifications
Voir la liste des textes dans `api/README.md`.
