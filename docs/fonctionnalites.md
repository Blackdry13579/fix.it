# Fonctionnalités

## Démarrage
- **Écran d'accueil animé** (logo FixIt, silhouette du campus, ~2,6 s).
- **Présentation** en 3 pages illustrées (Passer / Suivant / Commencer), vue une seule fois.
- **Bienvenue** : 3 avantages, boutons Se connecter / Créer un compte.

## Compte
- **Inscription** : nom, e-mail, mot de passe (8 caractères minimum, indicateur de force), conditions à accepter. Le compte créé est **toujours un demandeur**. Page « Compte créé » ensuite.
- **Connexion** : e-mail + mot de passe, erreurs affichées sous les champs.
- **Profil** : modifier nom et e-mail (sauf technicien), réglage des notifications et déconnexion. L'interface est en français.

Le réglage des notifications est conservé par compte. Le désactiver empêche la création de nouvelles notifications dans l'application ; les anciennes restent consultables. Il ne commande pas les autorisations système ni les notifications push.

## Demandeur
- **Accueil** : bandeau « Signaler une panne », pannes récentes, pannes clôturées.
- **Activité** (`/my-reports`) : onglets « Mes pannes » / « Campus », recherche, filtre par catégorie, filtre par état.
- **Bouton +** : nouveau signalement.
- **Nouveau signalement (3 étapes)**
  1. *Lieu* : « Envoyer ma position » → le lieu le plus proche est trouvé ; sinon choix à la main ; salle facultative.
  2. *Détails* : type de panne (« Autre » demande une précision), titre, explication et une à trois photos choisies ou prises sur l'appareil. En mode connecté, l'envoi utilise Cloudinary configuré côté serveur.
  3. *Vérification* : résumé ; si une panne semblable existe, choix « C'est le même problème » (ajoute une voix) ou « Non, c'est différent ». Confirmation avant envoi.
- **Détail d'une panne** : suivi en 4 étapes, discussion limitée au demandeur propriétaire, au technicien affecté et au responsable (commentaires filtrés par le serveur). L'historique interne est masqué au demandeur, qui voit « Équipe technique » au lieu du nom du technicien.

## Technicien
- **Accueil** : charge (x/3), interventions du jour.
- **Interventions** : à faire, en cours, clôturées.
- **Historique** : ses interventions clôturées et son nombre d'interventions actives.
- **Profil** : notifications et déconnexion ; nom et e-mail non modifiables. L'interface est en français.
- **Sur une panne affectée** : Démarrer → Clôturer (note obligatoire) ou **Signaler un blocage** (6 raisons) avec échange avec le responsable. Le tag « Bloqué » est une information, pas un état.

## Responsable
- **Accueil** : chiffres clés, pannes à affecter.
- **Signalements** : toutes les pannes, filtres, recherche.
- **Interventions** : pannes en cours et suivi des blocages.
- **Profil** : notifications et déconnexion. L'interface est en français.
- **Affecter** : choix d'un technicien (capacité visible ; refus s'il a déjà 3 interventions actives).
- **Blocages** : motif structuré, fil de discussion avec le technicien, lever du blocage.
- **Menu (burger)** : Techniciens (liste, détail, création avec mot de passe provisoire), Lieux et salles, Catégories de pannes, Statistiques (7 ou 30 jours).

## Notifications
Cloche avec pastille, page dédiée, « tout marquer comme lu », un appui ouvre la panne concernée. Les textes sont listés dans `api/README.md`.

## Adaptation aux écrans
Téléphone (< 700 px) : barre en bas, une colonne. Tablette (700–1100 px) : cartes en grille. Large (> 1100 px) : barre latérale, contenu centré.

Un technicien dispose d’un compte distinct créé par le manager ou l’admin ; un demandeur ne peut pas être promu technicien. Le manager ne gère pas les rôles.
