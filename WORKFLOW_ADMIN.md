# FixIt — Workflow de refonte administrateur

## Objectif validé
L’administrateur utilise les mêmes écrans et capacités opérationnelles que le responsable, avec en plus la gestion des utilisateurs et la création des responsables. Le technicien affecté reste le seul à démarrer, bloquer ou clôturer son intervention ; le demandeur conserve ses restrictions de confidentialité.

## Architecture et coordination
- Flutter : organisation par fonctionnalité, couches data/domain/presentation, BLoC et navigation GoRouter existants.
- API : routes → contrôleurs → services → modèles, contrôles d’accès au serveur et règles métier conservées.
- Travail parallèle : API/droits, gestion des utilisateurs, écrans opérationnels ; intégration navigation, vérification et documentation coordonnées au niveau du projet.
- Ne pas inventer de comptes, bâtiments ou données. Les données de test sont isolées et nettoyées.

## Matrice des droits à appliquer
| Fonction | Demandeur | Technicien | Manager | Admin |
| --- | --- | --- | --- | --- |
| Inscription, création de signalement | Oui | Non | Non | Non |
| Voir signalements | Si autorisé, sans données internes | Affectés uniquement | Oui | Oui |
| Affecter ou réaffecter | Non | Non | Oui | Oui |
| Démarrer, bloquer ou clôturer | Non | Affecté uniquement | Non | Non |
| Suivi et échanges de blocage | Non | Affecté uniquement | Oui | Oui |
| Lieux, salles, catégories, statistiques | Consultation permise selon fonction | Selon fonction | Gestion | Gestion |
| Créer techniciens (compte distinct) | Non | Non | Oui | Oui |
| Transformer un demandeur en technicien | Jamais | Jamais | Jamais | Jamais |
| Créer responsables, gérer rôles manager | Non | Non | Non | Oui |
| Liste complète des utilisateurs | Non | Non | Limitée selon droits existants | Oui |

## Écrans et liens
- [x] Onglets admin : Accueil · Signalements · Interventions · Profil, mêmes écrans que le manager.
- [x] Menu admin : Gestion des utilisateurs · Lieux et salles · Catégories · Statistiques ; garder les fonctions technicien accessibles depuis les utilisateurs.
- [x] Gestion des utilisateurs : liste, recherche/filtres, infos disponibles, création responsable/technicien, fiche technicien, modification de rôle avec confirmation.
- [x] Accueil / signalements / interventions → détail du ticket → affectation, suivi, échanges, blocages selon permissions.
- [x] Création et modification des utilisateurs synchronisées avec les listes et l’affectation ; actions refusées si elles violent les règles métier.
- [x] Pas de suppression/désactivation de compte sans règles métier validées.

## Avancement et validation
- [x] Structure et restrictions existantes examinées ; matrice rédigée.
- [x] API : routes, services, visibilité, données et notifications admin alignés sur manager.
- [x] Flutter : navigation et chargement des données admin.
- [x] Flutter : actions partagées manager/admin.
- [x] Flutter : gestion des utilisateurs intégrée.
- [x] Tests API des droits, des refus, et du cycle demandeur → admin/manager → technicien.
- [ ] Tests Flutter des routes, actions et synchronisation des données.
- [x] Analyse Flutter et compilation / typecheck API.
- [ ] Contrôle visuel et parcours réels sur téléphone ; signaler ce qui ne peut pas être vérifié.
- [x] Mettre à jour la documentation globale et les règles de rôles.

## Journal
- 2026-12-07 : périmètre validé avec l’utilisatrice ; travaux parallèles API, page utilisateurs et écrans partagés lancés.

- 2026-12-07 : navigation admin et page utilisateurs intégrées ; accès API admin vérifié en lecture seule sur serveur local ; scénario d’affectation admin et clôture technicien validé sur base temporaire. 109 tests Flutter ; 97 tests API, puis 27 tests ciblés après ajout du scénario. La validation manuelle complète sur téléphone reste ouverte.

- 2026-12-07 : décision de l’utilisatrice : le manager n’a pas de gestion des rôles ; un compte demandeur ne devient jamais technicien. Les comptes techniciens sont créés séparément par le manager ou l’admin.
