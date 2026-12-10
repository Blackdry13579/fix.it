function guideHTML(){
const ck='<td class="y">✓</td>',no='<td class="n">–</td>';
const row=(a,...c)=>`<tr><td><b>${a}</b></td>${c.map(x=>x===1?ck:x===0?no:`<td>${x}</td>`).join('')}</tr>`;
const nd=(c,n,l,s,tc)=>`<div class="n" style="--c:${c};--tc:${tc||'#fff'}"><b>${n}</b><small><strong>${l}</strong><br>${s}</small></div>`;
const A='<div class="a">→</div>';
const route=(r,ro,d)=>`<tr><td><code>${r}</code></td><td>${ro}</td><td>${d}</td></tr>`;
return `<h1>Guide du développeur FixIt</h1><p class="lead">Ce guide explique à qui sert chaque écran, ce que chaque personne a le droit de faire, et comment l’app Flutter doit réagir. La maquette est la référence : si un écran n’est pas ici, il n’existe pas.</p>

<h2><em>1</em> Les trois rôles</h2>
<div class="g3">
<div class="gc"><h4>${ic('user')} Demandeur</h4><p>Étudiant, enseignant ou personnel. On devient demandeur en s’inscrivant.</p><ul><li>Signale une panne, avec sa position</li><li>Voit ses signalements et ceux du campus (publics)</li><li>Écrit dans la discussion d’une panne</li><li class="no">Ne voit pas l’historique des étapes</li><li class="no">Ne voit pas les blocages</li></ul></div>
<div class="gc"><h4>${ic('wrench')} Technicien</h4><p>Créé par le responsable, jamais par inscription.</p><ul><li>Voit seulement ses interventions</li><li>Commence, signale un blocage, clôture</li><li>Discute avec le responsable en cas de blocage</li><li class="no">Maximum ${MAX_ACTIVE} interventions actives</li><li class="no">Ne peut pas s’affecter une panne</li></ul></div>
<div class="gc"><h4>${ic('users')} Responsable</h4><p>Organise tout le travail du campus.</p><ul><li>Voit tout et affecte les techniciens</li><li>Crée les techniciens, gère les lieux, les salles et les catégories de pannes</li><li>Répond aux blocages, lève le blocage</li><li>Statistiques et gestion des rôles (menu burger)</li><li class="no">Ne clôture pas à la place du technicien</li></ul></div></div>

<h2><em>2</em> Connexion : e-mail et mot de passe seulement</h2>
<table class="gt"><tr><th>Appel</th><th>Quand</th><th>À retenir</th></tr>
<tr><td><code>POST /auth/register</code></td><td>Inscription</td><td>Nom, e-mail, mot de passe. Le rôle est toujours « demandeur ».</td></tr>
<tr><td><code>POST /auth/login</code></td><td>Connexion</td><td>Renvoie un jeton d’accès et un jeton de renouvellement.</td></tr>
<tr><td><code>POST /auth/refresh</code></td><td>Jeton expiré</td><td>L’app renouvelle sans demander le mot de passe.</td></tr>
<tr><td><code>POST /auth/logout</code></td><td>Déconnexion</td><td>Efface les jetons de l’appareil.</td></tr>
<tr><td><code>GET /auth/me</code></td><td>Après la connexion</td><td>Donne le rôle. Le jeton ne contient que l’identifiant (<code>sub</code>). L’app choisit alors la bonne page d’accueil.</td></tr></table>
<p style="font-size:13.5px;color:var(--ink2)">Il n’y a pas de choix de rôle sur l’écran, pas de matricule, pas de QR code, pas de code SMS. Comptes de test : tous les mots de passe sont <code>motdepasse</code>.</p>

<h2><em>3</em> Un seul cycle de statuts</h2>
<div class="flow">${nd('#0B0B0C','1','Nouveau','Le demandeur vient d’envoyer')}${A}${nd('#6B6B66','2','Affecté','Le responsable a choisi un technicien')}${A}${nd('#FFC400','3','En cours','Le technicien a commencé','#0B0B0C')}${A}${nd('#1E9E62','4','Clôturé','Seul le technicien affecté peut clôturer')}</div>
<p style="margin-top:10px;font-size:13.5px;color:var(--ink2)"><b>Le blocage n’est pas un statut.</b> C’est une information ajoutée à une panne « En cours » : une raison parmi 6 (${REASONS.join(', ')}), une explication et une discussion technicien ↔ responsable. Quand le blocage est levé, la panne continue normalement.</p>

<h2><em>4</em> Règles que le serveur doit vérifier</h2>
<ul style="padding-left:20px;line-height:1.8;font-size:14px;color:var(--ink2)">
<li>Un technicien a <b>3 interventions actives au maximum</b> (Affecté + En cours). À 3, il est « Occupé (3/3) » et on ne peut plus lui en affecter.</li>
<li>Passages permis : Nouveau → Affecté → En cours → Clôturé. Aucun retour en arrière, sauf une réaffectation tant que la panne n’est pas clôturée.</li>
<li>Seul le technicien affecté peut passer à « En cours » et « Clôturé ». La clôture demande une courte note.</li>
<li>Seul le responsable affecte, crée des techniciens, des lieux et des salles, et change les rôles.</li>
<li>Un demandeur ne reçoit que ses signalements et les signalements publics. Un signalement peut être privé.</li>
<li>Signalement semblable (même type, même bâtiment, pas clôturé) : l’app propose « C’est le même problème » qui ajoute une voix au lieu d’un doublon.</li>
<li>Chaque changement s’écrit dans l’historique (qui, quoi, quand). Cet historique n’est jamais envoyé au demandeur.</li></ul>

<h2><em>5</em> Qui voit quoi</h2>
<table class="gt"><tr><th></th><th>Demandeur</th><th>Technicien</th><th>Responsable</th></tr>
${row('Ses propres signalements',1,0,1)}${row('Signalements publics du campus',1,0,1)}${row('Interventions qui lui sont affectées',0,1,1)}${row('Tous les signalements',0,0,1)}
${row('Suivi simple (4 étapes)',1,1,1)}${row('Historique détaillé',0,1,1)}${row('Position GPS d’une panne',1,1,1)}${row('Blocage : raison et discussion',0,1,1)}
${row('Discussion de la panne',1,1,1)}${row('Liste et fiche des techniciens',0,0,1)}${row('Lieux et salles (créer, supprimer)',0,0,1)}${row('Statistiques',0,0,1)}</table>

<h2><em>6</em> Navigation par rôle</h2>
<table class="gt"><tr><th>Rôle</th><th>Barre du bas</th><th>Haut de l’écran</th><th>Particularité</th></tr>
<tr><td><b>Demandeur</b></td><td>Accueil · Alertes · Profil</td><td>Nom, cloche, barre de recherche sous le nom</td><td>Bouton flottant <b>+</b> pour signaler</td></tr>
<tr><td><b>Technicien</b></td><td>Accueil · Interventions · Profil</td><td>Nom, cloche, recherche</td><td>Carte « Charge actuelle n/3 »</td></tr>
<tr><td><b>Responsable</b></td><td>Accueil · Signalements · Profil</td><td>Menu burger, nom, cloche</td><td>Burger : Techniciens, Lieux et salles, Catégories de pannes, Statistiques, Gestion des rôles</td></tr></table>
<p style="font-size:13.5px;color:var(--ink2)">« Alertes » liste les signalements (les siens et ceux du campus, avec filtres). La cloche en haut ouvre les <b>notifications</b>. Si le nom prête à confusion, renommez l’onglet « Signalements » : rien d’autre ne change.</p>

<h2><em>7</em> Toutes les routes</h2>
<table class="gt"><tr><th>Route</th><th>Rôle</th><th>Contenu</th></tr>
${route('/splash','tous','Fond illustré et logo, 2,5 s')}${route('/onboarding','tous','3 pages d’introduction, une seule fois')}${route('/welcome','tous','Se connecter ou créer un compte')}${route('/login','tous','E-mail et mot de passe')}${route('/register','tous','Nom, e-mail, mot de passe, conditions')}${route('/register/done','demandeur','Compte créé, animation')}
${route('/home','demandeur','Catégories, bouton de signalement, signalements du campus')}${route('/alerts','demandeur','Mes signalements / Campus, filtres par statut')}${route('/report/new','demandeur','3 étapes : position (lieu détecté), photo et description, vérification')}${route('/report/success','demandeur','Succès animé, « Retour à l’accueil »')}${route('/history','demandeur','Tous mes signalements')}
${route('/home','technicien','Charge n/3 et interventions à faire')}${route('/jobs','technicien','Toutes mes interventions, filtres')}
${route('/home','responsable','Chiffres, blocages, nouveaux à affecter')}${route('/tickets','responsable','Tous les signalements, filtres')}${route('/technicians','responsable','Liste avec charge')}${route('/technicians/:id','responsable','Fiche : en cours et terminées')}${route('/technicians/new','responsable','Création avec mot de passe provisoire')}${route('/places','responsable','Lieux : ajouter, modifier, supprimer ; puis salles de chaque lieu')}${route('/categories','responsable','Catégories de pannes : ajouter, modifier, supprimer')}${route('/stats','responsable','Par bâtiment, par catégorie, taux, délai')}${route('/roles','responsable','Passer un demandeur en technicien')}
${route('/ticket/:id','tous','Détail adapté au rôle')}${route('/notifications','tous','Liste, « Tout lire »')}${route('/profile','tous','Infos, notifications, langue, déconnexion')}</table>

<h2><em>8</em> Notifications</h2>
<table class="gt"><tr><th>Événement</th><th>Reçu par</th></tr>
<tr><td>Nouvelle panne signalée</td><td>Responsable</td></tr><tr><td>Panne affectée</td><td>Technicien choisi + demandeur</td></tr><tr><td>Intervention commencée</td><td>Demandeur</td></tr>
<tr><td>Blocage signalé</td><td>Responsable</td></tr><tr><td>Message sur un blocage</td><td>L’autre personne (technicien ↔ responsable)</td></tr><tr><td>Blocage levé</td><td>Technicien ou responsable</td></tr>
<tr><td>Panne clôturée</td><td>Demandeur + responsable</td></tr><tr><td>Message dans la discussion</td><td>Les autres personnes concernées</td></tr></table>
<p style="font-size:13.5px;color:var(--ink2)">Pastille jaune sur la cloche tant qu’il reste une notification non lue. Toucher une notification ouvre la panne.</p>

<h2><em>9</em> Position et photos</h2>
<ul style="padding-left:20px;line-height:1.8;font-size:14px;color:var(--ink2)"><li>À l’étape 1, « Utiliser ma position » demande l’autorisation, puis envoie latitude, longitude et précision. <b>Le serveur trouve le lieu le plus proche</b> : le demandeur n’a pas à choisir de salle (il peut la préciser, c’est facultatif). Si la position est refusée, il choisit le lieu à la main.</li>
<li>Type de panne : une liste gérée par le responsable, plus « Autre » qui laisse le demandeur écrire sa propre panne.</li>
<li>La <b>photo</b> de la panne est obligatoire (fonction de base du sujet T9). Dans la maquette, elle est remplacée par une illustration.</li></ul>

<h2><em>10</em> États à prévoir sur chaque liste</h2>
<div class="g4"><div class="state"><b>Chargement</b>Blocs gris animés (squelettes), 0,6 s</div><div class="state"><b>Vide</b>Icône, phrase, bouton utile</div><div class="state"><b>Erreur</b>« Pas de connexion » et bouton Réessayer</div><div class="state"><b>Normal</b>Liste qui apparaît avec un léger décalage</div></div>
<p style="font-size:13px;color:var(--mute);margin-top:8px">Dans la maquette, la colonne de gauche a des boutons « Tester les états ».</p>

<h2><em>11</em> Animations</h2>
<div class="anim"><div>${ic('arrowr')}<span><b>Changement de page</b>Glissement 0,3 s ; fondu pour les onglets</span></div><div>${ic('check')}<span><b>Succès</b>Cercle noir, coche qui se dessine, étincelles</span></div><div>${ic('plus')}<span><b>Bouton flottant</b>Apparaît en rebond, s’enfonce au toucher</span></div><div>${ic('list')}<span><b>Listes</b>Cartes qui montent une par une (45 ms)</span></div><div>${ic('chart')}<span><b>Chiffres et barres</b>Compteur 0,7 s, barres qui grandissent</span></div><div>${ic('alert')}<span><b>Erreurs</b>Champ qui tremble + message rouge</span></div><div>${ic('menu')}<span><b>Menu burger</b>Glisse depuis la gauche, fond assombri</span></div><div>${ic('target')}<span><b>Position</b>Cercle qui pulse sur la carte</span></div></div>
<p style="font-size:13px;color:var(--mute);margin-top:8px">Si l’appareil demande « moins d’animations », tout s’affiche sans mouvement.</p>

<h2><em>12</em> Style Flutter</h2>
<table class="gt"><tr><th>Élément</th><th>Valeur</th></tr>
<tr><td>Noir / Jaune / Fond</td><td><code>#0B0B0C</code> · <code>#FFC400</code> · <code>#F5F5F1</code> (cartes blanches)</td></tr><tr><td>Texte second / discret / ligne</td><td><code>#4A4A46</code> · <code>#8C8C86</code> · <code>#E7E7E1</code></td></tr>
<tr><td>Vert (Clôturé seulement)</td><td><code>#1E9E62</code></td></tr><tr><td>Rouge (urgence, erreur, blocage)</td><td><code>#D93636</code></td></tr>
<tr><td>Polices</td><td>Sora (titres, 600-800), DM Sans (texte)</td></tr><tr><td>Rayons</td><td>Cartes 20, boutons 16, champs 16, fenêtres 28, pastilles 99</td></tr>
<tr><td>Hauteurs</td><td>Boutons 52, champs 50, barre du bas 82, bouton flottant 58</td></tr></table>

<h2><em>13</em> Découpage conseillé (Flutter)</h2>
<table class="gt"><tr><th>BLoC</th><th>Rôle</th></tr><tr><td><code>AuthBloc</code></td><td>register, login, refresh, logout, me</td></tr><tr><td><code>TicketsBloc</code></td><td>liste filtrée selon le rôle, détail, création, doublons</td></tr><tr><td><code>WorkflowBloc</code></td><td>affecter, commencer, clôturer, blocage et lever</td></tr><tr><td><code>ChatBloc</code></td><td>discussion de panne et discussion de blocage</td></tr><tr><td><code>NotificationsBloc</code></td><td>liste, non lues, tout lire</td></tr><tr><td><code>TechniciansBloc</code></td><td>liste, fiche, création, charge, rôles</td></tr><tr><td><code>PlacesBloc</code></td><td>lieux et salles</td></tr><tr><td><code>StatsBloc</code></td><td>par bâtiment, par catégorie, taux, délai</td></tr><tr><td><code>ProfileBloc</code></td><td>infos, notifications, langue</td></tr></table>
<p style="font-size:13.5px;color:var(--ink2);margin-top:8px">Composants à écrire une fois : <code>StatusPill</code>, <code>PriorityTag</code>, <code>TicketCard</code>, <code>CategoryArt</code>, <code>CapacityPill</code>, <code>StepperTracker</code>, <code>ChatBubble</code>, <code>BottomSheet</code>, <code>ConfirmDialog</code>, <code>EmptyState</code>, <code>SkeletonList</code>, <code>FloatingReportButton</code>.</p>`}
