/* ================= Icônes ================= */
const ICONS={
home:'M3 11l9-8 9 8v10a1 1 0 0 1-1 1h-5v-7H9v7H4a1 1 0 0 1-1-1z',plus:'M12 5v14M5 12h14',
bell:'M6 8a6 6 0 1 1 12 0c0 7 3 9 3 9H3s3-2 3-9M10.3 21a1.9 1.9 0 0 0 3.4 0',
user:'M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2M12 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8',
search:'M11 19a8 8 0 1 0 0-16 8 8 0 0 0 0 16M21 21l-4.3-4.3',
zap:'M13 2L4 14h7l-1 8 9-12h-7z',droplet:'M12 2.7s6 6.2 6 10.8a6 6 0 0 1-12 0C6 8.9 12 2.7 12 2.7z',
monitor:'M3 4h18v12H3zM8 20h8M12 16v4',snow:'M12 2v20M4.9 7l14.2 10M4.9 17L19.1 7',
door:'M5 21V4a1 1 0 0 1 1-1h12a1 1 0 0 1 1 1v17M3 21h18M15 12h.01',
wifi:'M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M12 20h.01M2 9a15 15 0 0 1 20 0',
pin:'M12 22s7-6.2 7-12a7 7 0 0 0-14 0c0 5.8 7 12 7 12zM12 12.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5',
camera:'M3 8a2 2 0 0 1 2-2h2l2-2h6l2 2h2a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM12 17a4 4 0 1 0 0-8 4 4 0 0 0 0 8',
clock:'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20M12 6v6l4 2',check:'M4 12.5l5 5L20 6.5',
cr:'M9 5l7 7-7 7',cl:'M15 5l-7 7 7 7',x:'M6 6l12 12M18 6L6 18',
wrench:'M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.8-3.8a6 6 0 0 1-7.9 7.9l-6.9 6.9a2.1 2.1 0 0 1-3-3l6.9-6.9a6 6 0 0 1 7.9-7.9z',
users:'M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8M23 21v-2a4 4 0 0 0-3-3.9M16 3.1a4 4 0 0 1 0 7.8',
chart:'M3 3v18h18M7 15v3M12 9v9M17 5v13',list:'M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01',
alert:'M12 9v4M12 17h.01M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z',
send:'M22 2L11 13M22 2l-7 20-4-9-9-4z',
building:'M4 21V4a1 1 0 0 1 1-1h9a1 1 0 0 1 1 1v17M15 9h4a1 1 0 0 1 1 1v11M2 21h20M8 7h3M8 11h3M8 15h3',
calendar:'M3 6a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM16 2v4M8 2v4M3 10h18',
logout:'M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9',
star:'M12 2l3 6.6 7 .8-5.2 4.8 1.5 7L12 17.6 5.7 21.2l1.5-7L2 9.4l7-.8z',
msg:'M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z',play:'M6 4l14 8-14 8z',
flag:'M4 22V4M4 4h13l-2 4 2 4H4',copy:'M9 9h11v11H9zM5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1',
lock:'M5 11h14v10H5zM8 11V7a4 4 0 0 1 8 0v4',mail:'M3 5h18v14H3zM3 7l9 6 9-6',
refresh:'M21 12a9 9 0 1 1-3-6.7L21 8M21 3v5h-5',cloud:'M7 18a5 5 0 1 1 1-9.9A6 6 0 0 1 20 10a4 4 0 0 1-1 8zM3 3l18 18',
eye:'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6',arrowr:'M5 12h14M13 6l6 6-6 6',
menu:'M4 6h16M4 12h16M4 18h16',
target:'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20M12 16a4 4 0 1 0 0-8 4 4 0 0 0 0 8M12 2v3M12 19v3M2 12h3M19 12h3',
edit:'M12 20h9M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z',
globe:'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20M2 12h20M12 2a15 15 0 0 1 0 20M12 2a15 15 0 0 0 0 20',
trash:'M3 6h18M8 6V4h8v2M6 6l1 15h10l1-15M10 11v6M14 11v6',
key:'M21 2l-2 2m-7.6 7.6a5.5 5.5 0 1 1-7.8 7.8 5.5 5.5 0 0 1 7.8-7.8zM15.5 7.5l3 3L22 7l-3-3',
filter:'M3 5h18l-7.5 8.5V20l-3-1.5v-5z',
info:'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20M12 16v-4M12 8h.01'
};
document.getElementById('sprite').innerHTML=Object.entries(ICONS).map(([k,d])=>`<symbol id="i-${k}" viewBox="0 0 24 24"><path d="${d}"/></symbol>`).join('');
const ic=(n,c='')=>`<svg class="ic ${c}" aria-hidden="true"><use href="#i-${n}"/></svg>`;
const $=s=>document.querySelector(s);
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));

/* ================= Règles et vocabulaire ================= */
const CATS0={
  elec:{n:'Électricité',i:'zap',c:'#FFC400'},eau:{n:'Eau et plomberie',i:'droplet',c:'#0B0B0C'},
  mat:{n:'Matériel',i:'monitor',c:'#6B6B66'},clim:{n:'Climatisation',i:'snow',c:'#B38900'},
  porte:{n:'Portes et fenêtres',i:'door',c:'#A8A8A0'},net:{n:'Internet',i:'wifi',c:'#3A3A36'},
  autre:{n:'Autre',i:'info',c:'#6B6B66',other:true}};
const CATS_INIT=JSON.parse(JSON.stringify(CATS0));
/* catégories modifiables par le responsable ; une catégorie supprimée retombe sur « Autre » */
const CATS=new Proxy(CATS0,{get:(o,k)=>(k in o||typeof k!=='string')?o[k]:{n:'Autre',i:'info',c:'#6B6B66'}});
const catName=t=>t.cat==='autre'&&t.other?'Autre : '+t.other:CATS[t.cat].n;
const CAT_ICONS=['zap','droplet','monitor','snow','door','wifi','wrench','alert','building','key','home','target'];
/* Un seul cycle : Nouveau, Affecté, En cours, Clôturé. Le blocage n'est PAS un statut. */
const FLOW=['nouveau','affecte','encours','cloture'];
const STS={nouveau:{n:'Nouveau',c:'#0B0B0C'},affecte:{n:'Affecté',c:'#6B6B66'},encours:{n:'En cours',c:'#FFC400',t:'#6B4F00',ti:'#0B0B0C'},cloture:{n:'Clôturé',c:'#1E9E62'}};
const PRIOS={urgent:{n:'Urgent',c:'#D93636'},moyen:{n:'Moyen',c:'#8A6700'},faible:{n:'Faible',c:'#6B6B66'}};
const REASONS=['Matériel manquant','Accès','Compétence','Informations manquantes','Sécurité','Externe'];
const ROOM_KINDS=['Salle de cours','Laboratoire','Bureau','Toilettes','Couloir','Autre'];
const PLACE_KINDS=['Bâtiment','Résidence','Restaurant','Bibliothèque','Extérieur'];
const ROLES={r:{n:'Demandeur',home:'r-home'},t:{n:'Technicien',home:'t-home'},m:{n:'Responsable',home:'m-home'}};
const MAX_ACTIVE=3;
const LOGC={nouveau:'#0B0B0C',affecte:'#6B6B66',encours:'#FFC400',cloture:'#1E9E62',block:'#D93636'};

/* ================= Données inventées ================= */
const seedPlaces=()=>[
 {n:'Bloc A',k:'Bâtiment',rooms:[['Salle 1','Salle de cours'],['Salle 2','Salle de cours'],['Salle 3','Salle de cours'],['Couloir 1er étage','Couloir'],['Toilettes 2e étage','Toilettes']]},
 {n:'Bloc B',k:'Bâtiment',rooms:[['Salle 7','Salle de cours'],['Salle 9','Salle de cours'],['Salle 12','Salle de cours'],['Labo info','Laboratoire'],['Labo chimie','Laboratoire']]},
 {n:'Bibliothèque',k:'Bibliothèque',rooms:[['Salle de lecture','Salle de cours'],['Accueil','Bureau'],['Salle des postes','Bureau']]},
 {n:'Résidence',k:'Résidence',rooms:[['Chambre 114','Autre'],['Toilettes RDC','Toilettes'],['Toilettes 1er étage','Toilettes'],['Couloir RDC','Couloir']]},
 {n:'Restaurant U',k:'Restaurant',rooms:[['Entrée principale','Autre'],['Cuisine','Autre'],['Salle à manger','Salle de cours']]}];
const withName=u=>(Object.defineProperty(u,'name',{get(){return this.n},set(v){this.n=v}}),u);
const seedUsers=()=>[
 {n:'Aminata Ouédraogo',email:'aminata.ouedraogo@campus.bf',pw:'motdepasse',role:'r'},
 {n:'Paul Zongo',email:'paul.zongo@campus.bf',pw:'motdepasse',role:'r'},
 {n:'Kevin Tapsoba',email:'kevin.tapsoba@campus.bf',pw:'motdepasse',role:'r'},
 {n:'Awa Kaboré',email:'awa.kabore@campus.bf',pw:'motdepasse',role:'r'},
 {n:'Prof. Ilboudo',email:'prof.ilboudo@campus.bf',pw:'motdepasse',role:'r'},
 {n:'Issouf Kaboré',email:'issouf.kabore@campus.bf',pw:'motdepasse',role:'t',sp:'Électricité · Portes',since:'mars 2025'},
 {n:'Mariam Sawadogo',email:'mariam.sawadogo@campus.bf',pw:'motdepasse',role:'t',sp:'Eau et plomberie',since:'janv. 2024'},
 {n:'Harouna Zongo',email:'harouna.zongo@campus.bf',pw:'motdepasse',role:'t',sp:'Matériel · Général',since:'sept. 2024'},
 {n:'Fatoumata Compaoré',email:'fatoumata.compaore@campus.bf',pw:'motdepasse',role:'t',sp:'Internet · Matériel',since:'juin 2025'},
 {n:'Dr. Salif Traoré',email:'salif.traore@campus.bf',pw:'motdepasse',role:'m'}].map(withName);
const MGR='Dr. Salif Traoré';
const mk=(id,title,cat,b,room,prio,st,by,tech,when,desc,o={})=>({id,title,cat,b,room,prio,st,by,tech,when,desc,pub:o.pub!==false,dups:o.dups||0,gps:!!o.gps,other:o.other||'',comments:o.c||[],log:null,block:o.block||null});
const seedTickets=()=>{
 const T=[
  mk('FX-1054','Lumière du couloir qui grésille','elec','Bloc A','Couloir 1er étage','faible','nouveau','Paul Zongo',null,'Aujourd’hui, 09:05','La lampe grésille depuis ce matin et s’éteint par moments.',{gps:true}),
  mk('FX-1053','Interrupteur cassé à l’entrée','elec','Bloc A','Salle 3','moyen','encours','Kevin Tapsoba','Issouf Kaboré','Aujourd’hui, 08:40','L’interrupteur reste enfoncé, la salle ne s’allume plus.',{gps:true,c:[{who:'Issouf Kaboré',role:'t',txt:'Je remplace l’interrupteur, j’ai la pièce.',when:'Il y a 40 min'}]}),
  mk('FX-1052','Robinet qui goutte','eau','Bloc A','Toilettes 2e étage','faible','nouveau','Kevin Tapsoba',null,'Aujourd’hui, 08:20','Le robinet goutte sans arrêt depuis hier.'),
  mk('FX-1051','Lampe grillée dans le couloir','elec','Bloc A','Couloir 1er étage','moyen','nouveau','Aminata Ouédraogo',null,'Aujourd’hui, 08:12','Deux lampes sont éteintes. Le couloir est très sombre le soir.',{gps:true,dups:2}),
  mk('FX-1050','Fenêtre cassée','porte','Bloc B','Salle 7','moyen','nouveau','Awa Kaboré',null,'Aujourd’hui, 07:50','Une vitre est fissurée, le vent entre en classe.'),
  mk('FX-1049','Fuite d’eau sous le lavabo','eau','Résidence','Toilettes RDC','urgent','encours','Aminata Ouédraogo','Mariam Sawadogo','Hier, 17:20','L’eau coule sur le sol et le couloir devient glissant.',{gps:true,dups:4,c:[{who:'Aminata Ouédraogo',role:'r',txt:'La fuite continue, merci de venir vite.',when:'Hier, 17:40'},{who:'Mariam Sawadogo',role:'t',txt:'Je suis sur place. Il faut changer le joint.',when:'Il y a 20 min'}]}),
  mk('FX-1046','Projecteur qui ne s’allume pas','mat','Bloc B','Salle 12','moyen','affecte','Prof. Ilboudo','Harouna Zongo','Hier, 11:03','Le voyant reste rouge. Cours de 14 h menacé.'),
  mk('FX-1045','Prise électrique hors service','elec','Bloc B','Salle 9','moyen','affecte','Kevin Tapsoba','Harouna Zongo','Hier, 10:12','Aucune prise ne fonctionne dans le fond de la salle.'),
  mk('FX-1044','Climatisation en panne','clim','Bibliothèque','Salle de lecture','urgent','affecte','Aminata Ouédraogo','Issouf Kaboré','Hier, 09:30','Il fait très chaud, les étudiants quittent la salle.',{gps:true,dups:6,c:[{who:MGR,role:'m',txt:'Issouf passe cet après-midi, il apporte une pièce de rechange.',when:'Il y a 3 h'}]}),
  mk('FX-1043','Imprimante en panne','mat','Bibliothèque','Accueil','moyen','encours','Awa Kaboré','Harouna Zongo','Hier, 08:45','L’imprimante affiche une erreur de papier bloqué.'),
  mk('FX-1040','Porte qui ne ferme plus','porte','Restaurant U','Entrée principale','faible','cloture','Awa Kaboré','Issouf Kaboré','Sam. 22 nov.','La serrure bloque et la porte reste ouverte la nuit.'),
  mk('FX-1037','Wi‑Fi coupé au laboratoire','net','Bloc B','Labo info','urgent','encours','Prof. Ilboudo','Fatoumata Compaoré','Ven. 21 nov.','Plus d’internet dans tout le labo depuis 2 jours.',{gps:true,dups:3,block:{reason:'Matériel manquant',note:'Le routeur du labo est grillé, il en faut un nouveau.',thread:[{who:'Fatoumata Compaoré',role:'t',txt:'Il me faut un nouveau routeur pour continuer.',when:'Il y a 2 h'},{who:MGR,role:'m',txt:'Je commande un routeur, je te confirme demain matin.',when:'Il y a 1 h'}]}}),
  mk('FX-1031','Prise électrique arrachée','elec','Résidence','Chambre 114','moyen','cloture','Aminata Ouédraogo','Issouf Kaboré','Mar. 18 nov.','La prise pend du mur et fait des étincelles.',{pub:false}),
  mk('FX-1028','Chasse d’eau cassée','eau','Résidence','Toilettes 1er étage','moyen','cloture','Aminata Ouédraogo','Mariam Sawadogo','Lun. 17 nov.','La chasse d’eau ne se remplit plus.'),
  mk('FX-1026','Néon cassé au labo','elec','Bloc B','Labo chimie','faible','cloture','Paul Zongo','Issouf Kaboré','Ven. 14 nov.','Un néon est tombé du plafond.')];
 T.forEach(t=>{const l=[{k:'nouveau',txt:'Signalement envoyé',who:t.by,when:t.when}];
  if(t.tech)l.push({k:'affecte',txt:'Affecté à '+t.tech,who:MGR,when:'1 h après'});
  if(t.st==='encours'||t.st==='cloture')l.push({k:'encours',txt:'Intervention démarrée',who:t.tech,when:'Plus tard'});
  if(t.st==='cloture')l.push({k:'cloture',txt:'Intervention clôturée',who:t.tech,when:'Même jour'});
  if(t.block)l.push({k:'block',txt:'Blocage signalé : '+t.block.reason,who:t.tech,when:'Il y a 2 h'});
  t.log=l});
 return T};
const seedNotifs=()=>[
 {to:'r',who:'Aminata Ouédraogo',i:'wrench',txt:'FX-1049 est en cours : l’intervention a commencé',when:'Il y a 20 min',un:1,tid:'FX-1049'},
 {to:'r',who:'Aminata Ouédraogo',i:'users',txt:'FX-1044 a été pris en charge',when:'Il y a 3 h',un:1,tid:'FX-1044'},
 {to:'r',who:'Aminata Ouédraogo',i:'check',txt:'FX-1031 est clôturé',when:'Il y a 4 jours',un:0,tid:'FX-1031'},
 {to:'t',who:'Issouf Kaboré',i:'alert',txt:'Intervention urgente affectée : FX-1044 Climatisation en panne',when:'Il y a 10 min',un:1,tid:'FX-1044'},
 {to:'t',who:'Issouf Kaboré',i:'msg',txt:'Nouveau message sur FX-1053 : Interrupteur cassé',when:'Il y a 1 h',un:0,tid:'FX-1053'},
 {to:'m',i:'alert',txt:'Blocage sur FX-1037 : Matériel manquant (Fatoumata Compaoré)',when:'Il y a 5 min',un:1,tid:'FX-1037'},
 {to:'m',i:'list',txt:'Nouvelle panne reçue : FX-1054 Lumière du couloir qui grésille',when:'Il y a 30 min',un:1,tid:'FX-1054'},
 {to:'m',i:'check',txt:'FX-1040 a été clôturé par Issouf Kaboré',when:'Hier',un:0,tid:'FX-1040'}];
let T=seedTickets(),USERS=seedUsers(),PLACES=seedPlaces(),N=seedNotifs();
const STATS={
 7:{b:{'Bloc A':6,'Bloc B':9,'Bibliothèque':3,'Résidence':5,'Restaurant U':2},c:{elec:7,eau:5,mat:4,clim:3,porte:3,net:3},rate:84,time:'1,8 j'},
 30:{b:{'Bloc A':21,'Bloc B':34,'Bibliothèque':12,'Résidence':27,'Restaurant U':9},c:{elec:28,eau:22,mat:15,clim:12,porte:13,net:13},rate:91,time:'2,3 j'}};
const DEMO_USER={r:'aminata.ouedraogo@campus.bf',t:'issouf.kabore@campus.bf',m:'salif.traore@campus.bf'};
const DEMO_ID={r:'FX-1049',t:'FX-1053',m:'FX-1037'};

/* ================= Aides ================= */
const byId=id=>T.find(t=>t.id===id);
const techs=()=>USERS.filter(u=>u.role==='t');
const active=n=>T.filter(t=>t.tech===n&&(t.st==='affecte'||t.st==='encours')).length;
const avail=n=>active(n)<MAX_ACTIVE;
const capTxt=n=>avail(n)?'Disponible':`Occupé (${active(n)}/${MAX_ACTIVE})`;
const capPill=n=>`<span class="stt" style="--c:${avail(n)?'#1E9E62':'#D93636'}">${capTxt(n)}</span>`;
const short=w=>w.replace('Aujourd’hui, ','').replace('Hier, ','Hier ');
const nextId=()=>'FX-'+(Math.max(...T.map(t=>+t.id.slice(3)))+1);
function notify(to,i,txt,tid,who){N.unshift({to,who,i,txt,when:'À l’instant',un:1,tid})}
const myNotifs=()=>N.filter(n=>n.to===S.role&&(!n.who||n.who===S.user.name));
const unread=()=>S.user?myNotifs().filter(n=>n.un).length:0;
function addLog(t,k,txt,who){t.log.push({k,txt,who,when:'À l’instant'})}
const EN={'Accueil':'Home','Alertes':'Alerts','Profil':'Profile','Interventions':'Interventions','Historique':'History','Signalements':'Reports','Bonjour':'Hello','Modifier mes informations':'Edit my information','Notifications':'Notifications','Langue':'Language','Se déconnecter':'Log out','Mon historique de signalements':'My report history','Informations':'Information','Charge actuelle':'Current load'};
const tr=s=>S.lang==='en'&&EN[s]?EN[s]:s;
