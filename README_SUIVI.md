# FixIt — suivi des corrections et workflow

Ce fichier suit le dossier de travail `FixIt` (anciennement `FixIt_travail_codex`). Une case est cochée seulement lorsque le résultat a été vérifié ; une fonctionnalité présente dans le code ne suffit pas à valider un parcours complet. Le projet d'origine `FixIt_Flutter_Projet` reste intact jusqu'à intégration validée. Aucun fichier du dossier `Aida` n'est modifié.

## Rôles retenus

- **Demandeur** (`reporter`) : signale une panne et consulte ses signalements et les signalements publics. Il ne voit pas l'identité du technicien affecté dans le détail.
- **Technicien** (`technician`) : consulte et traite ses interventions affectées ; seul le technicien affecté peut clôturer.
- **Responsable** (`manager`) : consulte les techniciens, affecte les interventions, pilote la gestion et consulte les statistiques.
- **Administrateur** (`admin`) : possède les fonctions du responsable et gère les utilisateurs, dont la création des responsables et des techniciens.

Le Project Book décrit trois acteurs métier ; à la demande de l'utilisatrice, l'application comporte en plus un rôle administrateur distinct pour gérer les comptes.

## Organisation

Le coordinateur définit les contrats API/application et vérifie les intégrations. Les agents travaillent sur des dossiers distincts : API, application Flutter et documentation. Chacun rapporte ses modifications, tests et limites ; le coordinateur met ce fichier à jour après vérification. Pour toute dépendance entre API et application, le format est convenu avant les modifications parallèles.

## Lot courant — administrateur distinct

- [x] Confirmer avec l'utilisatrice que l'administrateur et le responsable peuvent tous deux créer des techniciens.
- [x] Ajouter le rôle administrateur, l'initialisation locale du premier compte et les contrôles d'accès aux comptes.
- [x] Ajouter l'espace administrateur avec création de responsables, accès à la création de techniciens et gestion des rôles.
- [x] Afficher le véritable mot de passe provisoire retourné à la création d'un technicien ; retirer le mot de passe fictif affiché précédemment.
- [x] Vérifier le parcours complet sur une API isolée et les tests de l'ensemble du projet.
- [x] Configurer le premier compte administrateur local demandé par l’utilisatrice ; vérifier les quatre profils sur le téléphone reste à faire.

## Lot courant — écrans d'authentification

- [x] Ajouter un événement qui remet à zéro les erreurs du formulaire précédent sans modifier une session ou une connexion en cours ; tests BLoC ciblés réussis.
- [x] Reprendre les pages connexion/inscription selon la référence visuelle et déclencher cette remise à zéro en naviguant.
- [x] Vérifier dans un navigateur à largeur mobile le scénario connexion vide → inscription, puis l'inverse.
- [ ] Confirmer le rendu final et la couleur des erreurs sur le téléphone physique ; il n'était pas connecté lors de cette vérification.

## Étapes et critères

### 1. Rôles et parcours réel
- [x] Comparer les acteurs de T9 aux rôles des deux applications : reporter = demandeur, technician = technicien, manager = responsable.
- [ ] Vérifier les permissions API pour les trois rôles et ajouter les tests manquants.
- [x] Vérifier les libellés et la navigation correspondant à chaque rôle (code et tests ciblés ; rendu visuel manuel encore à vérifier).
- [x] Démarrer API et application avec des données de démonstration : compilation web et connexions des trois rôles vérifiées en navigateur mobile simulé ; l'API utilise MongoDB temporaire.
- [x] Valider localement en navigateur avec la vraie API et Cloudinary : création, affectation, démarrage, clôture et retour du statut au demandeur ; statistiques vérifiées séparément. Le même parcours sur téléphone et API HTTPS déployée reste à tester.
- [x] Tester l'envoi réel d'une photo avec un stockage configuré via l'API et Cloudinary. En l'absence de configuration, la réponse 503 a aussi été vérifiée. Le parcours photo depuis l'interface et un téléphone reste à tester.

### 2. API et sécurité
- [x] Pagination bornée sur les listes exposées et sur les deux listes du détail technicien ; filtres et recherche côté API. Le client charge les pages avec une limite explicite de sécurité.
- [ ] Validation des corps, paramètres et requêtes ; format d'erreur cohérent.
- [ ] Contrôles d'accès par ressource, transitions de statut et tests d'intégration correspondants.
- [ ] Vérifier les index, l'organisation des couches et la documentation des endpoints.
- [x] Lancer typecheck, build et tous les tests API après intégration (76 tests réussis après réorganisation des modules).

### 3. Application Flutter
- [x] Recherche temporisée reliée à l'accueil du demandeur et testée ; elle filtre la liste déjà chargée, pas encore les résultats paginés du serveur.
- [x] Mise à jour optimiste de « Moi aussi » avec retour arrière en cas d'erreur et tests ciblés ; la suite Flutter intégrée réussit également.
- [ ] Cache puis réseau vérifié avec démarrage hors ligne et isolation des données par compte.
- [ ] États de chargement, vide, erreur avec nouvelle tentative et contenu pour chaque écran concerné.
- [ ] Validation des formulaires et affichage des erreurs serveur près des champs.
- [x] Tests de succès et d'échec pour chaque BLoC contenant de la logique ; le Cubit de réglages, sans opération pouvant échouer, est également testé. Certaines mutations ont encore besoin d'une couverture plus approfondie.
- [x] Formater le code, exécuter flutter analyze et flutter test ; activer le contrôle de formatage en CI. Les vérifications devront être relancées après chaque nouveau lot.

### 4. Fonction avancée et livrables
- [x] Valider les statistiques sur les données locales : agrégation MongoDB, page responsable et graphiques ; les chiffres affichés pour 7 jours ont été comparés à la réponse API. D'autres jeux de données et un appareil réel restent à vérifier.
- [ ] Document de conception `docs/design.pdf` de 6 à 10 pages selon le Project Book ; conserver le design system séparément.
- [ ] Compléter le README, la documentation API, le rapport et les diapositives avec des informations exactes.
- [ ] Vérifier le pipeline CI et exécuter les contrôles finaux.
- [ ] Tester une version release sur un vrai téléphone et publier l'API en HTTPS lorsque les accès nécessaires sont disponibles.
- [ ] Vérifier dépôt partagé, historique d'équipe, PR relues, tableau de suivi, vidéo et liens de livraison.
- [ ] Sauvegarder puis appliquer au projet original seulement après validation des travaux applicables.

## Lot courant — notifications, livraison et README

- [x] Vérifier que `.github/` n'est plus exclu ; rendre le wrapper Gradle versionnable sans inclure `.env`.
- [x] Agent notifications : rendre le réglage de notifications en application effectif et conservé par compte ; préciser la distinction avec les notifications push.
- [x] Agent documentation : mettre à jour le README global avec une présentation claire et des éléments visuels compatibles GitHub.
- [x] Agent livraison : examiner CI, APK, documentation et éléments nécessitant l'équipe ou un accès externe.
- [x] Préparer la signature Android de release via `android/key.properties` et vérifier la configuration avec une clé temporaire supprimée après l'essai. Sans clé réelle, l'APK reste signé pour la démo.
- [x] Coordinateur : relire l'intégration, lancer les contrôles adaptés, actualiser l'APK de démonstration si nécessaire et noter les résultats ci-dessous.

## Lot courant — données réelles et authentification externe

- [x] Base MongoDB locale persistante séparée créée vide, API réelle démarrée sur le port local 3017 ; aucun compte ni signalement fictif ajouté.
- [x] Mode API réelle sélectionné par défaut ; message explicite si l'URL n'est pas configurée. Les données fictives sont réservées aux tests explicitement configurés.
- [x] Agent demandeur : améliorer le parcours GPS et le repli manuel ; tests automatisés ciblés réussis.
- [x] Agent technicien : intégrer les parcours Google/Apple dans l'application ; compilation Android et tests automatisés réussis.
- [x] Agent responsable : intégrer et tester la vérification des identités Google/Apple côté API, sans promotion automatique de rôle.
- [ ] Tester en temps réel les parcours demandeur et GPS, technicien et responsable avec téléphone, lieux et comptes réels : appareil non détecté et comptes non encore choisis.
- [ ] Tester les connexions Google et Apple avec les configurations fournisseur effectives ; aucune connexion réelle n'est attestée avant ces essais.
- [ ] Renseigner les vrais lieux, catégories et comptes autorisés avant les tests de bout en bout ; préparation du déploiement à traiter ensuite.
- 2026-12-06 : 83 tests API, typecheck et compilation réussis ; analyse, format et 100 tests Flutter réussis avec données de test isolées ; build Android debug connecté à l'API locale réussi. Base persistante locale toujours vide. L'utilisatrice indique ne pas encore avoir de projet Google Cloud ni de compte Apple Developer et choisira les comptes des trois rôles plus tard. La reconnexion Google après réutilisation potentielle du même jeton doit être vérifiée avec le fournisseur réel. La géolocalisation n'a pas encore été essayée sur appareil et le lieu le plus proche est à confirmer même s'il est éloigné.

## Historique de vérification

- 2026-12-07 : `.gitignore` préparé pour GitHub : secrets, fichiers générés et paquets mobiles exclus ; workflow GitHub, wrapper Gradle, exemples et `pubspec.lock` inclus. Règles contrôlées dans un dépôt temporaire ; `html_mockup/` reste exclu conformément à la règle existante. Cette copie n'est pas encore un dépôt Git.
- 2026-12-07 : interface demandeur allégée : recherche d'accueil plus compacte, recherche d'activité affichée à partir de six éléments, filtres conservés, cartes et arrondis réduits ; catégories du signalement en deux colonnes sur téléphone. Analyse et 107 tests Flutter réussis, dont une carte sur petit écran avec texte agrandi. Validation visuelle des pages modifiées sur le téléphone encore nécessaire.
- 2026-12-07 : pages d'authentification réorganisées selon la référence, avec trois champs à l'inscription. Navigation après validation vide vérifiée dans les deux sens en navigateur mobile simulé ; les erreurs ne sont pas reprises sur l'autre page. Bordures et textes d'erreur adoucis sans modifier le rouge d'urgence. Format, analyse et 106 tests Flutter réussis ; rendu du dernier changement non vérifié sur téléphone. Google et Apple exigent encore leur configuration ; les options de récupération du mot de passe et de maintien de session ne sont pas branchées.
- 2026-12-06 : ajout du rôle administrateur à la demande de l'utilisatrice. Test HTTP sur API réelle et MongoDB temporaire : initialisation du premier administrateur ; création et connexion d'un responsable et d'un technicien par l'administrateur ; création et connexion d'un autre technicien par le responsable ; création d'un responsable interdite au responsable et accès tickets interdit à l'administrateur. Base temporaire nettoyée. Typecheck, build et 92 tests API ; format, analyse et 103 tests Flutter réussis. Aucun compte réel promu ; installation téléphone interrompue par sa déconnexion.
- 2026-12-06 : essai coordonné par cinq agents sur une API locale et MongoDB en mémoire isolées : inscription de trois demandeurs et d'un lecteur supplémentaire de test ; un demandeur crée une panne publique avec photo Cloudinary réelle, le responsable la voit et l'affecte, le technicien démarre et clôture avec note, les demandeurs voient le statut sans identité du technicien ni journal interne. Restrictions de rôle et notifications du responsable vérifiées. Serveur et données temporaires supprimés ; une image de test reste sur Cloudinary. Tests par HTTP, sans téléphone ni GPS physique. Base persistante vérifiée sans comptes ni tickets de test.
- 2026-12-06 : procédure locale d'initialisation du premier responsable ajoutée pour promouvoir un compte demandeur choisi uniquement si aucun responsable n'existe ; tests d'échec, de réessai et de concurrence réussis. Typecheck, compilation et 86 tests API réussis. Aucun compte réel n'a été promu.
- 2026-12-06 : inscription avec quatre champs, dont confirmation du mot de passe contrôlée avant envoi ; disposition et taille des éléments d'authentification ajustées vers la référence. Analyse et 94 tests Flutter existants réussis. Le téléphone était déconnecté ; le rendu actualisé et la confirmation restent à vérifier manuellement sur appareil.
- 2026-12-06 : pages de connexion et d'inscription réorganisées selon l'image de référence : champs FixIt, logo Google local, options sociales visiblement indisponibles et lien en bas. Rendu des deux pages observé sur Infinix ; analyse et 94 tests Flutter réussis. Google et Apple ne sont pas encore reliés à l'authentification.
- 2026-12-06 : fond général blanc, écran de démarrage blanc, illustrations d'introduction sur fond neutre avec rayon réduit de 32 à 30, accès direct à la connexion après l'introduction, formulaires d'authentification réagencés et zone de sécurité ajoutée à l'accueil demandeur. Analyse et 94 tests Flutter réussis ; version debug installée sur l'Infinix. Le rendu final de chaque écran reste à valider visuellement.
- 2026-12-06 : présentation des trois pages d'introduction et de la page de bienvenue revue ; défilement horizontal ajouté à l'introduction. Analyse Flutter et 94 tests réussis ; la troisième page a été observée sur l'Infinix connecté. Les illustrations vectorielles de la maquette initiale sont conservées ; l'appréciation visuelle reste à valider avec l'utilisatrice.
- 2026-12-06 : préférence de notifications persistée par compte et appliquée aux nouvelles notifications internes ; les anciennes restent visibles. Typecheck, compilation et 77 tests API réussis ; format, analyse et 94 tests Flutter réussis. Image Docker reconstruite et chargement des modules API vérifié. Les notifications système/push restent hors de cette implémentation.
- 2026-12-06 : APK de démonstration reconstruit avec les dernières modifications (`USE_MOCK=true`, signature de débogage) ; pas encore testé sur téléphone. Le build signale notamment une police Cupertino manquante et des avertissements Java de dépendances, à vérifier sur appareil.
- 2026-12-06 : le workflow `.github` et le wrapper Gradle Android ne sont plus exclus ; vérification dans un dépôt Git temporaire avec maintien de l'exclusion de `.env`. Le rapport de signature Gradle reconnaît une clé de test temporaire, supprimée après l'essai. Aucun téléphone n'est actuellement détecté par `adb`.

- 2026-12-04 : état initial de la copie avant ce workflow : 60 tests API et 51 tests Flutter réussis ; analyse Flutter propre. Le formatage global, le document de conception, les parcours réels et plusieurs exigences restent incomplets. Ces résultats seront réactualisés après les modifications.
- 2026-12-04 : API de démonstration sur MongoDB temporaire : connexion des trois rôles, interdiction d'affecter pour le demandeur (403), affectation par le responsable, masquage du technicien et de l'historique au demandeur, démarrage et clôture par le technicien affecté et lecture des agrégats de statistiques. Une panne existante a été utilisée ; l'interface et la création avec photo réelle restent à vérifier. Sans configuration du stockage, la signature répond bien 503 `UPLOADS_UNAVAILABLE`.
- 2026-12-04 : correction de la modification de rôle d'un technicien ayant des interventions actives et ajout de tests de rôle ; validation complète après intégration encore nécessaire.
- 2026-12-04 : un brouillon de `docs/design.pdf` fait 10 pages. Il reste à valider en équipe et à compléter les noms, responsabilités et le lien du tableau de suivi.
- 2026-12-04 : pour corriger l'acceptation d'une simple URL, l'API vérifie désormais l'existence et les métadonnées de chaque image auprès de Cloudinary. Les tests utilisent un fournisseur simulé ; un essai avec une configuration réelle reste nécessaire et les limites de configuration sont documentées dans `api/README.md`.
- 2026-12-04 : listes principales paginées côté API et récupération des pages côté Flutter ; contrôles CORS ajoutés. Les deux listes imbriquées du détail d'un technicien sont encore en cours de correction.
- 2026-12-04 : vérification HTTP réelle de deux pages distinctes de signalements, avec total et en-têtes accessibles au navigateur. La pagination du détail technicien a été ajoutée côté API ; adaptation Flutter et intégration en cours.
- 2026-12-04 : vérification intégrée après premier lot : typecheck, compilation et 66 tests API réussis ; 60 tests Flutter réussis, format et analyse propres. Ces chiffres devront être réactualisés après les modifications suivantes.
- Point découvert : le redémarrage hors ligne perdait la session en cas d'échec réseau sur `/auth/me`. La correction est testée au niveau du code ; la validation sur un appareil réel reste ouverte.
- 2026-12-04 : brouillons `docs/report.pdf` (10 pages) et `docs/slides.pdf` (10 diapositives) préparés avec sources modifiables. Les illustrations sont identifiées comme des maquettes ; noms, contributions, liens, résultats définitifs et validation de l'équipe restent à compléter.
- 2026-12-04 : isolation du cache par compte et rôle, restauration de profil en cas de panne réseau, et test d'une écriture interrompue par déconnexion ajoutés. La vérification sur appareil réel et celle d'une interruption brutale restent ouvertes. L'intégration Flutter passe 69 tests, l'analyse et le format ; la CI a une étape de formatage.
- 2026-12-04 : tests des BLoC catégories, lieux, notifications, statistiques, techniciens et réglages ajoutés. Le marquage des notifications restaure l'état et affiche un message si l'API échoue ; concurrence et déconnexion sont couvertes par des tests. L'intégration Flutter passe 86 tests, ainsi que l'analyse et le contrôle de format. Les mutations ne sont pas toutes couvertes et le message reste à vérifier visuellement.
- 2026-12-04 : le serveur Flutter de développement produisait une page blanche lors d'un essai automatisé. La version web compilée s'affiche, l'onboarding et la connexion sont accessibles, et les trois comptes de démonstration ouvrent chacun leur accueil avec une réponse HTTP 200. Les autres parcours d'écran restent à vérifier.
- 2026-12-04 : la vérification fournisseur des photos et la pagination des listes du profil technicien passent les tests API ; dernière suite intégrée : 68 tests réussis, typecheck et compilation propres. Nouvelles validations API en cours.
- 2026-12-04 : validation des paramètres de chemin, filtres et coordonnées renforcée ; dernière suite API intégrée : 71 tests réussis, typecheck et compilation propres. Toutes les routes ne sont pas encore auditées contre l'exigence A4.
- 2026-12-04 : page statistiques ouverte dans la version web compilée après connexion du responsable. Les valeurs affichées (13 pannes, 15 %, 24,3 h et répartition par bâtiment) correspondent à la réponse de l'API et les graphiques sont visibles pour les données de démonstration.
- 2026-12-05 : reprise et vérification des changements interrompus : typecheck, build et 75 tests API réussis ; analyse et 86 tests Flutter réussis avant le lot suivant. Le tableau des routes et `api/requests.http` sont présents ; ils restent à relire intégralement.
- 2026-12-05 : correction d'un blocage du formulaire : la photo était obligatoire sans contrôle de sélection. Ajout de la sélection galerie/appareil photo, aperçu, retrait, limite de taille et mode démo ; les erreurs 422 des champs principaux sont affichées à leur étape. Les photos reçues de l'API sont aussi affichées dans le détail et conservées dans le cache. Analyse, contrôle de format et 88 tests Flutter réussis ; la sélection sur un vrai téléphone et l'envoi réel Cloudinary restent à tester.
- 2026-12-05 : les agents se sont arrêtés avant leur rapport final lors du lot sur les autorisations et les écrans ; leurs modifications présentes ont été reprises et vérifiées, mais la couverture complète de F7, F10 et A12 n'est pas certifiée.
- 2026-12-05 : version web compilée en mode démo : connexion du demandeur, ouverture du formulaire, sélection d'un lieu, choix d'une image locale et affichage de l'aperçu, puis arrivée à l'étape de récapitulatif vérifiés dans un navigateur mobile simulé. Un essai répété de sélection a expiré ; la confirmation finale n'a pas été validée par cet essai. Le vrai upload et le test sur téléphone restent ouverts.
- 2026-12-05 : test d'intégration sur un seul signalement : création par le demandeur, affectation par le responsable, démarrage et clôture par le technicien affecté, refus de clôture par un autre technicien et consultation du statut clôturé par le demandeur sans technicien ni historique interne. La réponse Cloudinary est simulée ; ce test ne prouve pas l'envoi réel d'une photo ni le parcours complet dans l'interface.
- 2026-12-05 : après confirmation de la fenêtre « Envoyer le signalement ? », l'écran « Signalement envoyé » apparaît bien dans la version web de démonstration avec une image locale. La suite complète API passe 76 tests. Le parcours des trois rôles dans l'interface et le stockage Cloudinary réel restent à vérifier ; l'API a été testée avec une réponse fournisseur simulée.
- 2026-12-05 : parcours du même signalement FX-1055 testé dans l'interface web en mode démo : création avec image locale, apparition chez le responsable, affectation à Issouf, démarrage et clôture avec note par ce technicien, puis reconnexion du demandeur et affichage du statut « Clôturé » dans ses signalements. Données et stockage simulés ; le même parcours avec vraie API et Cloudinary reste à valider.
- 2026-12-06 : version web reliée à l'API réelle locale : connexion et sélection d'une photo testées sans configuration Cloudinary ; l'API renvoie 503 et l'application indique que le stockage est indisponible. L'icône du message d'erreur a été corrigée ; le rendu de cette dernière correction reste à contrôler.
- 2026-12-06 : index ajoutés pour les statistiques et plusieurs listes triées (tickets, notifications, utilisateurs et catégories) ; typecheck, build et 76 tests API réussis. La recherche partielle par expression régulière ne dispose pas d'un index texte MongoDB.
- 2026-12-06 : fichier local `api/.env` préparé sans afficher ses secrets, et `.gitignore` ajouté pour exclure les configurations privées. Les paramètres Cloudinary restent à renseigner par la propriétaire du compte ; aucun secret ne doit être communiqué dans le chat.
- 2026-12-06 : contrôle de `.gitignore` dans un dépôt temporaire : `api/.env` est ignoré et `api/.env.example` reste versionnable. Correction du type d'icône pour les erreurs du formulaire ; test d'échec photo ajouté. Format, analyse et 89 tests Flutter réussis.
- 2026-12-06 : premier essai Cloudinary réel : signature de l'API acceptée, mais le fournisseur indique que le nom du cloud est inconnu et refuse l'envoi (401). Aucune image créée. Le nom doit être corrigé localement avant de reprendre le test. Un refus du fournisseur est désormais présenté comme un problème de stockage, sans être confondu avec l'expiration de la session FixIt ; format, analyse et 91 tests Flutter réussis.
- 2026-12-06 : après correction du nom du cloud, la signature API fonctionne et la lecture des informations du stockage renvoie 200. Cloudinary refuse toutefois l'envoi avec 403 et indique que la permission « create » manque ; aucun fichier de test n'a été créé. Les droits de la clé ou du dossier doivent être vérifiés dans le compte Cloudinary avant de poursuivre.
- 2026-12-06 : après correction des droits, envoi réel d'une image de test à Cloudinary réussi (200), création d'un signalement dans MongoDB temporaire (201), affectation, démarrage et clôture réussis, puis statut clôturé visible au demandeur sans technicien ni historique interne. La photo de test est conservée sur le compte Cloudinary. Le test est réalisé par le client HTTP, pas par l'interface Flutter ni sur téléphone.
- 2026-12-06 : depuis Flutter web relié à l'API locale réelle, sélection d'une image, signature API (200), envoi Cloudinary (200) et création d'un signalement fictif avec affichage de « Signalement envoyé » vérifiés en navigateur mobile simulé. Des images de test restent sur le compte Cloudinary ; aucun essai sur téléphone physique ni parcours complet des trois rôles dans l'interface connectée à la vraie API n'a encore été effectué.
- 2026-12-06 : Dockerfile corrigé pour compiler TypeScript avec Node 24. Image Docker construite ; API et MongoDB lancés temporairement dans des conteneurs, réponse `/health` vérifiée, puis conteneurs et réseau de test supprimés. Pas de déploiement public effectué.
- 2026-12-06 : APK Android de démonstration construit et signature de débogage vérifiée. Il utilise les données fictives ; il n'est pas une version finale signée ni connectée à une API HTTPS. Aucun téléphone ni émulateur n'était connecté pour l'installation.
- 2026-12-06 : typecheck, compilation et 76 tests API réussis après correction de la libération d'un verrou d'affectation ; format, analyse et 91 tests Flutter réussis. Vérification textuelle des secrets actifs : aucune occurrence trouvée hors fichiers `.env` dans les sources locales parcourues ; l'historique Git ne peut pas être vérifié dans cette copie non versionnée.
- 2026-12-06 : l'URL de la vraie API doit désormais être fournie par `--dart-define=API_BASE_URL` ; le mode démo fonctionne sans URL réelle. Un test de connexion en mode démo a été ajouté : format, analyse et 92 tests Flutter réussis. L'APK démo est en cours d'actualisation après cette modification.
- 2026-12-06 : parcours complet validé en navigateur mobile simulé avec la vraie API et Cloudinary : création d'un même signalement avec image, affectation à Issouf, démarrage, clôture avec note et reconnexion du demandeur montrant le statut « Clôturé ». Les réponses de création, d'affectation, de démarrage et de clôture ont été vérifiées sur le même identifiant. La base était temporaire ; images de test conservées sur Cloudinary.
- 2026-12-06 : routes, contrôleurs et services séparés pour les modules principaux ; les documents et captures ont été actualisés. Après renommage du dossier de travail en `FixIt`, typecheck, build et 76 tests API, ainsi que format, analyse et 92 tests Flutter, passent de nouveau. Les PDF de conception et de rapport comportent chacun 10 pages ; ils restent à relire et à compléter par l'équipe.
- Correction ultérieure : `.github/` et le wrapper Gradle ne sont plus exclus ; `.env` reste exclu.
- Point fonctionnel restant : les notifications système/push ne sont pas prises en charge. Aucun test sur téléphone réel, déploiement HTTPS, exécution CI hébergée ou vérification de l'historique Git d'équipe n'est encore attesté.
- 2026-12-06 : image Docker reconstruite après séparation des contrôleurs et services ; ses modules se chargent correctement. Configuration Compose vérifiée. Les PDF de conception, rapport et diapositives ont été régénérés (10 pages chacun) ; les informations d'équipe et les liens restent à compléter. Les captures Flutter locales sont identifiées séparément des maquettes.
- 2026-12-06 : vérification sur la nouvelle API et MongoDB temporaires d'une panne existante : affectation par le responsable, démarrage et clôture par le technicien affecté, puis consultation du statut par le demandeur sans identité du technicien ni historique interne. Le test d'un nouveau signalement avec vraie photo reste bloqué par la configuration Cloudinary.

### Refonte des écrans demandeur — décembre 2026

- [x] Écran de démarrage : fond blanc, motif d'outils et logo vectoriel animé.
- [x] Accueil : bannière photographique locale, recherche accessible par icône, section campus et illustration d'état vide.
- [x] Activité : onglets, recherche permanente, menu de filtre par statut et catégorie, compteur et état vide.
- [x] Profil : présentation compacte, préférence de notification existante, politique d'information, fenêtre de langue et déconnexion ; les feuilles utilisent le navigateur racine pour passer devant le bouton flottant.
- [x] Modification du mot de passe avec vérification du mot de passe actuel côté API et test d'intégration.
- [ ] Internationalisation complète : la préférence de langue est conservée et certains libellés changent, mais toutes les pages, erreurs et notifications ne sont pas encore traduites ; ne pas considérer l'anglais comme terminé.
- [ ] Comparer les quatre écrans sur le téléphone avec les références, y compris clavier, fenêtres, petits écrans et anglais.
- [ ] Compléter et faire valider la politique de confidentialité avec les coordonnées et les durées de conservation effectives.

Vérifications : analyse Flutter sans erreur ; tests Flutter avec `USE_MOCK=true` : 107 réussis ; tests API d'authentification : 14 réussis (y compris le changement de mot de passe). Les tests automatisés n'établissent pas la fidélité visuelle ni le parcours manuel sur appareil.

- 2026-12-07 : création automatique du premier administrateur à partir de la configuration locale, sans écraser les comptes existants. Connexion administrateur vérifiée sur l’API locale ; l’identifiant est documenté dans README_COMPTES_LOCAUX.md, ignoré par Git.

- 2026-12-07 : refonte administrateur en cours ; suivi détaillé dans WORKFLOW_ADMIN.md.

- 2026-12-07 : compte manager réel demandé créé ; connexion vérifiée. Refonte admin intégrée, avec navigation partagée et gestion des utilisateurs. Détails et vérifications restantes : WORKFLOW_ADMIN.md.

### Dashboard manager et admin — maquette v32

- [x] Nouveau dashboard commun : recherche, aperçu des signalements et liste compacte reliés aux données chargées.
- [x] États chargement, erreur, absence de données et blocages conditionnels ; affectés et en cours regroupés dans « En cours », blocages affichés séparément sans double comptage dans le graphique.
- [x] Boutons d’affectation et de gestion des techniciens/utilisateurs, lien statistiques et navigation vers les nouveaux signalements.
- [x] Menu latéral compact adapté au rôle, icônes vectorielles et barre inférieure sans libellés pour manager et admin.
- [x] Analyse Flutter ; 112 tests Flutter, y compris deux tests de disposition à 320 et 412 pixels.
- [ ] Comparaison visuelle et parcours manager/admin sur téléphone réel : appareil indisponible pendant cette modification.
- [ ] Dans la maquette, la photo est facultative ; les règles de création actuelles l’exigent encore. À traiter explicitement dans le parcours et l’API avant de considérer ce point terminé.
- [ ] Traduction anglaise complète de l’application : seule une partie existe actuellement.

### Autres écrans manager et admin — maquette v32

- [x] Listes de signalements et d’interventions : onglets, recherche, filtres combinables et cartes reliées aux données réelles, y compris les interventions bloquées et clôturées.
- [x] Fiche de signalement adaptée pour la gestion, en conservant les actions et les échanges existants.
- [x] Pages techniciens, bâtiments, salles et catégories réorganisées ; les actions disponibles restent reliées aux opérations existantes.
- [x] Statistiques et profil réorganisés ; navigation et menu accessibles sur les pages secondaires de gestion.
- [x] Analyse Flutter sans erreur ; 117 tests Flutter réussis avec la configuration de test `USE_MOCK=true`, dont les filtres, les onglets et la navigation.
- [ ] Comparer chaque écran, détail et fenêtre avec la maquette sur téléphone et ajuster les écarts visuels ; aucun appareil disponible pendant cette intervention.
- [ ] La modification et la suppression des techniciens montrées dans la maquette nécessitent des fonctions API adaptées ; elles ne sont pas simulées.
- [ ] Finaliser les différences restantes, notamment les options de période et les représentations des statistiques, avec des données réellement disponibles.
- [x] Formulaire de création du technicien et champs des feuilles de gestion rendus plus compacts ; indications anticipées sur le mot de passe retirées, affichage après création conservé pour transmettre les identifiants.
- [x] Fenêtre de création du responsable allégée ; icône de signalements distincte de la cloche ; illustration ajoutée aux listes de gestion vides.
- [ ] Comparer ces ajustements et les autres états vides à la maquette sur téléphone.
- [x] Création du responsable et du technicien ouverte dans une feuille animée depuis le bas, avec annulation et validation ; présentation des identifiants conservée après création.
- [ ] Vérifier manuellement les deux parcours de création et les animations sur téléphone.

### Page Utilisateurs — maquette administrateur

- [x] Cartes, recherche, filtre animé, modification dépliable et feuille de création responsable/technicien.
- [x] Actions serveur réservées à l’administrateur : création avec mot de passe choisi, modification et désactivation conservant les données historiques ; compte admin protégé et technicien ayant une mission active non désactivable.
- [x] Navigation de gestion à capsule animée ; analyse Flutter, tests de la page sur 320, 360 et 412 dp, et tests API d’administration réussis.
- [ ] Comparaison manuelle de la page et des transitions sur téléphone ; tester les parcours complets réels avec clavier et comptes de démonstration choisis par l’équipe.
- [ ] La barre de navigation est actuellement reconstruite au passage entre le cadre des pages secondaires et le cadre principal ; vérifier et harmoniser cette transition si elle est visible.
- [ ] Avant un déploiement sur plusieurs instances API, remplacer le verrou d’affectation local au processus par une coordination partagée en base.
- [x] Statistiques : périodes aujourd'hui, semaine, mois, année, toutes les dates et plage personnalisée ; calculs serveur sur la date de création des signalements, y compris la répartition et l'équipe.
- [ ] Vérifier le sélecteur et le calendrier manuellement sur téléphone. L'onglet équipe utilise le technicien actuellement affecté, sans reconstituer les réaffectations passées.
- [x] Menu latéral à entrée et sortie animées, coins droits arrondis ; filtre utilisateurs ancré à droite, en-tête espacé et transitions des filtres et cartes ralenties.
- [x] Animation progressive de la capsule de navigation, y compris avant la sortie des pages secondaires ; contrôle du positionnement du filtre sur trois largeurs.
- [ ] Valider le ressenti des animations sur le téléphone et ajuster si nécessaire.
- [x] Refonte technicien : accueil compact et recherche conservée, listes actives/bloquées/clôturées, cartes avec photo réelle ou icône de catégorie, fiche détaillée et profil harmonisés.
- [x] Navigation technicien avec icônes adaptées ; contrôle des états de liste sur trois tailles et des actions selon le statut de la mission.
- [ ] Comparer les écrans technicien et les fenêtres d'action sur un téléphone connecté avec un vrai compte technicien, et valider leur traduction complète.

### Préparation GitHub

- [x] Dépôt Git local initialisé sur `main` ; fichiers de configuration locale, secrets, dépendances et compilations exclus.
- [x] Maquettes, GitHub Actions, wrapper Gradle et fichiers de verrouillage inclus ; documentation de configuration après clonage complétée.
- [x] Vérifications locales : analyse Flutter sans erreur, 121 tests Flutter et 100 tests API réussis ; typecheck et build API réussis.
- [ ] Créer ou choisir le dépôt GitHub, puis effectuer le premier commit et le push après revue des fichiers. Le scan local de secrets est une aide et ne garantit pas l'absence de toutes données sensibles.
