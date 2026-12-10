/* ================= Détail d'une panne (selon le rôle) ================= */
const stepper=t=>{const i=FLOW.indexOf(t.st);return `<div class="stepper">${FLOW.map((k,n)=>`<div class="${n<=i?'on':''} ${n===i?'cur':''}"><i>${n<i?ic('check','sm'):n+1}</i><small>${STS[k].n}</small></div>`).join('')}</div>`};
const metaBox=(l,v)=>`<div><small>${l}</small><b>${v}</b></div>`;
function blockPanel(t){
  const b=t.block;if(!b)return '';
  const mine=S.role==='t'||S.role==='m';
  return `<div class="sec"><h3>Blocage <small>${b.reason}</small></h3><div class="blk"><div class="bh">${ic('alert')}<div><b>${b.reason}</b><small>${esc(b.note)}</small></div></div>
  ${mine?`<div class="thread">${chat(b.thread,'Aucun message pour le moment.')}</div>${chatIn('bin','bmsg',t.id,'Écrire au '+(S.role==='t'?'responsable':'technicien')+'…')}${S.role==='m'?`<button class="btn sm ok block" style="margin-top:10px" data-act="unblock" data-v="${t.id}">${ic('check','sm')} Lever le blocage</button>`:`<button class="btn sm ghost block" style="margin-top:10px" data-act="unblock" data-v="${t.id}">Problème réglé, je reprends</button>`}`:`<p class="tiny" style="padding:0;text-align:left;margin-top:8px">Le technicien a signalé un souci. Le responsable s’en occupe.</p>`}</div></div>`}
SCREENS.detail={html(id){
  const t=byId(id);if(!t)return empty('Panne introuvable','Elle a peut-être été supprimée.');
  const R=S.role,mineT=R==='t'&&t.tech===S.user.name;
  const tc=t.tech?USERS.find(u=>u.n===t.tech)||{n:t.tech,sp:''}:null;
  let acts='';
  if(R==='m'&&t.st!=='cloture')acts=`<button class="btn block" data-act="assignsheet" data-v="${t.id}">${ic('users')} ${t.tech?'Réaffecter':'Affecter à un technicien'}</button>`;
  if(mineT&&t.st==='affecte')acts=`<button class="btn block" data-act="start" data-v="${t.id}">${ic('play','sm')} Commencer l’intervention</button>`;
  if(mineT&&t.st==='encours')acts=`${t.block?'':`<button class="btn ghost" data-act="blocksheet" data-v="${t.id}">${ic('alert','sm')} Blocage</button>`}<button class="btn ok" data-act="closesheet2" data-v="${t.id}">${ic('check','sm')} Clôturer</button>`;
  if(R==='r'&&t.by!==S.user.name&&t.st!=='cloture')acts=`<button class="btn navy block" data-act="plusone2" data-v="${t.id}">${ic('plus','sm')} Moi aussi, c’est le même problème</button>`;
  const canTalk=R==='m'||mineT||(R==='r'&&(t.by===S.user.name||t.pub));
  return `<div class="dhero">${art(t.cat)}<button class="iconbtn" style="position:absolute;left:14px;top:14px" data-act="back" aria-label="Retour">${ic('cl')}</button><span class="catlab">${ic(CATS[t.cat].i,'sm')}${esc(catName(t))}</span></div>
  <div class="dcard"><div style="display:flex;justify-content:space-between;align-items:center"><span class="tid">${t.id}</span>${pill(t.st)}</div><h2 style="margin:6px 0 10px">${t.title}</h2>
   ${R==='r'?stepper(t):''}
   <div class="meta">${metaBox('Lieu',ic('building','sm')+t.b)}${metaBox('Salle ou endroit',ic('door','sm')+t.room)}${metaBox('Urgence',prio(t.prio))}${metaBox(R==='r'?'Date':'Signalé par',R==='r'?short(t.when):esc(t.by))}</div>
   <p style="margin-top:12px;color:var(--ink2);font-size:14px;line-height:1.5">${esc(t.desc)}</p>
   ${t.dups?`<div class="dupnote">${ic('users','sm')}${t.dups} autres personnes ont signalé la même panne</div>`:''}</div>
  ${t.gps?`<div class="sec"><h3>Position envoyée <small>${t.b}</small></h3><div class="map">${miniMap(t.b,true)}</div></div>`:''}
  ${tc&&R!=='r'?`<div class="sec"><h3>Technicien</h3><div class="techcard">${av(tc.n,44)}<div><b>${tc.n}</b><small>${tc.sp||'Technicien'}</small></div>${R==='m'?capPill(tc.n):''}</div></div>`:(R==='m'?`<div class="sec"><div class="warn" style="margin:0"><b>${ic('alert')} Pas encore affecté</b><span>Choisissez un technicien disponible.</span></div></div>`:'')}
  ${blockPanel(t)}
  ${R!=='r'?`<div class="sec"><h3>Historique <small>${t.log.length} étapes</small></h3><div class="tl">${[...t.log].reverse().map(l=>`<div><i style="--c:${LOGC[l.k]}">${ic(l.k==='block'?'alert':'check')}</i><span><b>${esc(l.txt)}</b><small>${esc(l.who)} · ${l.when}</small></span></div>`).join('')}</div></div>`:''}
  ${canTalk?`<div class="sec"><h3>Discussion <small>${t.comments.length} message(s)</small></h3>${chat(t.comments,'Aucun message. Écrivez le premier.')}${t.st==='cloture'&&R!=='r'?'':chatIn('cin','comment',t.id,R==='r'?'Ajouter un commentaire…':'Écrire un message…')}${R==='r'?`<div class="chips wrap" style="padding:8px 0 0">${(t.st==='cloture'?['Toujours pas réparé','Le problème est revenu']:['Toujours pas réparé','Ça empire','Merci, c’est réglé']).map(q=>`<button class="chip" data-act="quick" data-v="${q}">${q}</button>`).join('')}</div>`:''}</div>`:''}
  <div style="height:16px"></div>${acts?`<div class="actbar">${acts}</div>`:''}`}};

/* ================= Notifications ================= */
SCREENS.notifs={html(){const L=myNotifs();
  return `${topbar('Notifications',L.some(n=>n.un)?`<button class="lnk" data-act="readall" style="font-size:13px">Tout lire</button>`:'')}
  ${L.length?`<div class="list">${L.map((n,i)=>`<button class="notif ${n.un?'new':''}" style="animation-delay:${Math.min(i,8)*40}ms" data-act="opennotif" data-v="${i}"><span class="ico">${ic(n.i)}</span><span><b>${esc(n.txt)}</b><small>${n.when}</small></span>${n.un?'<i class="ndot"></i>':''}</button>`).join('')}</div>`:empty('Tout est à jour','Vous n’avez aucune notification.')}`}};

/* ================= Profil ================= */
const tgl=(on)=>`<span class="tgl ${on?'on':''}" role="switch" aria-checked="${on}"><i></i></span>`;
SCREENS.profile={html(){const u=S.user,R=S.role;const mine=T.filter(t=>t.tech===u.n),done=mine.filter(t=>t.st==='cloture').length;
  const canEdit=R!=='t';const row=(i,l,r,act,go)=>`<button ${go?`data-go="${go}"`:`data-act="${act}"`}><span class="ico">${ic(i)}</span>${l}${r||ic('cr','sm')}</button>`;
  return `<header class="hd"><div><h1>${tr('Profil')}</h1></div>${bell()}</header>
  <div class="profile">${av(u.n,84)}<h2 style="font-family:var(--display)">${u.n}</h2><small style="color:var(--ink2)">${u.email}</small><span class="pill" style="--c:#0B0B0C;margin-top:4px">${ROLETXT[R]}</span></div>
  ${R==='t'?`<div class="kpis"><div class="kpi"><div class="kt">Charge<span>${ic('wrench','sm')}</span></div><b>${active(u.n)}/${MAX_ACTIVE}</b><small>${capTxt(u.n)}</small></div><div class="kpi"><div class="kt">Clôturées<span>${ic('check','sm')}</span></div><b data-count="${done}">0</b><small>${u.sp||''}</small></div></div>`:''}
  <div class="menu">${canEdit?row('edit',tr('Modifier mes informations'),'','editsheet'):''}
   <button data-act="tnotif"><span class="ico">${ic('bell')}</span>${tr('Notifications')}${tgl(S.notifOn)}</button>
   <button data-act="tlang"><span class="ico">${ic('globe')}</span>${tr('Langue')}<span class="langtag"><b class="${S.lang==='fr'?'on':''}">FR</b><b class="${S.lang==='en'?'on':''}">EN</b></span></button>
   ${R==='r'?row('clock',tr('Mon historique de signalements'),'','', 'r-history'):''}
   ${R==='t'?row('check','Mes interventions clôturées','','', 't-jobs'):''}</div>
  <div class="menu">${row('logout',tr('Se déconnecter'),'','logoutask')}</div>
  <p class="tiny" style="margin:0 0 24px">FixIt 1.0 · Maquette</p>`}};
SCREENS['r-history'].back=true;

/* ================= Technicien ================= */
const myJobs=()=>T.filter(t=>t.tech===S.user.name);
SCREENS['t-home']={list:true,skel:skelPage,
  items(){const L=srch(myJobs().filter(t=>t.st==='affecte'||t.st==='encours')).sort((a,b)=>(a.prio==='urgent'?-1:0)-(b.prio==='urgent'?-1:0));
    return withForce(L,empty('Aucune intervention','Le responsable vous en affectera bientôt.'))},
  html(){const n=active(S.user.name),pct=n/MAX_ACTIVE*100,done=myJobs().filter(t=>t.st==='cloture').length;
  return `${logoHd()}${searchBar('Chercher une intervention…')}
  <div class="hero" style="margin-top:14px"><h3>Charge actuelle</h3><p>${n} intervention${n>1?'s':''} sur ${MAX_ACTIVE} possibles</p>
   <div class="capbar"><i style="width:${pct}%"></i></div><div class="row"><div><b data-count="${n}">0</b><span>Actives</span></div><div><b data-count="${done}">0</b><span>Clôturées</span></div><div style="margin-left:auto;align-self:center"><span class="stt cap" style="--c:${avail(S.user.name)?'#1E9E62':'#FF6B6B'}">${capTxt(S.user.name)}</span></div></div></div>
  <div class="sec"><h3>Mes interventions <small>à faire maintenant</small></h3></div><div id="items">${this.items()}</div>`}};
SCREENS['t-jobs']={list:true,skel:skelPage,
  items(){let L=myJobs();if(S.filter!=='all')L=L.filter(t=>t.st===S.filter);L=srch(L).sort((a,b)=>+b.id.slice(3)-+a.id.slice(3));return withForce(L,empty('Aucune intervention','Aucun résultat avec ce filtre.'))},
  html(){return `<header class="hd"><div><h1>${tr('Interventions')}</h1></div>${bell()}</header>${searchBar('Chercher…')}${chips(FILT.filter(f=>f[0]!=='nouveau'),S.filter)}<div id="items">${this.items()}</div>`}};

/* ================= Responsable ================= */
SCREENS['m-home']={list:true,skel:skelPage,
  items(){const L=srch(T.filter(t=>t.st==='nouveau'));return withForce(L,empty('Rien à affecter','Tous les signalements ont un technicien.'))},
  html(){const nw=T.filter(t=>t.st==='nouveau').length,bl=T.filter(t=>t.block).length,en=T.filter(t=>t.st==='encours').length,cl=T.filter(t=>t.st==='cloture').length;
  const blocks=T.filter(t=>t.block);
  return `${logoHd(burger())}${searchBar('Chercher un signalement…')}
  <div class="hero" style="margin-top:14px"><h3>Aujourd’hui sur le campus</h3><p>${nw} panne${nw>1?'s':''} à affecter${bl?' · '+bl+' blocage'+(bl>1?'s':''):''}</p>
   <div class="row stats4"><div><b data-count="${nw}">0</b><span>À affecter</span></div><div><b data-count="${bl}">0</b><span>Blocages</span></div><div><b data-count="${en}">0</b><span>En cours</span></div><div><b data-count="${cl}">0</b><span>Clôturés</span></div></div></div>
  ${blocks.length?`<div class="sec"><h3>Blocages à traiter</h3><div style="display:grid;gap:10px">${blocks.map(t=>`<button class="blkrow" data-go="detail" data-p="${t.id}">${ic('alert')}<span><b>${t.id} · ${t.title}</b><small>${t.block.reason} · ${t.tech}</small></span>${ic('cr','sm')}</button>`).join('')}</div></div>`:''}
  <div class="sec"><h3>Nouveaux signalements <small>à affecter</small></h3></div><div id="items">${this.items()}</div>`}};
SCREENS['m-tickets']={list:true,skel:skelPage,
  items(){let L=T.slice();if(S.filter!=='all')L=L.filter(t=>t.st===S.filter);L=srch(L).sort((a,b)=>+b.id.slice(3)-+a.id.slice(3));return withForce(L,empty('Aucun signalement','Aucun résultat avec ce filtre.'))},
  html(){return `<header class="hd"><div><h1>Signalements</h1></div>${bell()}</header>${searchBar('Chercher…')}${chips(FILT.map(f=>[f[0],f[1],f[0]==='all'?T.length:T.filter(t=>t.st===f[0]).length]),S.filter)}<div id="items">${this.items()}</div>`}};
SCREENS['m-techs']={html(){const L=techs().filter(u=>!S.q||u.n.toLowerCase().includes(S.q.toLowerCase()));
  return `${topbar('Techniciens',`<button class="iconbtn navy" data-go="m-tech-new" aria-label="Ajouter un technicien">${ic('plus')}</button>`)}${searchBar('Chercher un technicien…')}
  <div class="list" style="margin-top:12px" id="items">${L.map(u=>`<button class="tcard" data-go="m-tech" data-p="${esc(u.n)}">${av(u.n,48)}<div class="info"><b>${u.n}</b><small>${u.sp}</small><div class="load"><i style="width:${active(u.n)/MAX_ACTIVE*100}%;background:${avail(u.n)?'var(--ok)':'var(--bad)'}"></i></div></div>${capPill(u.n)}</button>`).join('')||empty('Aucun technicien','Créez le premier avec le bouton +.')}</div>`}};
SCREENS['m-tech']={html(n){const u=USERS.find(x=>x.n===n);if(!u)return empty('Introuvable','Ce technicien n’existe plus.');
  const all=T.filter(t=>t.tech===n),cur=all.filter(t=>t.st!=='cloture'),dn=all.filter(t=>t.st==='cloture'),L=S.techTab==='cours'?cur:dn;
  return `${topbar('Fiche technicien')}<div class="profile">${av(u.n,84)}<h2 style="font-family:var(--display)">${u.n}</h2><small style="color:var(--ink2)">${u.email}</small>${capPill(u.n)}<small style="color:var(--mute)">${u.sp} · depuis ${u.since}</small></div>
  <div class="kpis"><div class="kpi"><div class="kt">En cours<span>${ic('wrench','sm')}</span></div><b>${active(n)}/${MAX_ACTIVE}</b><small>${capTxt(n)}</small></div><div class="kpi"><div class="kt">Terminées<span>${ic('check','sm')}</span></div><b data-count="${dn.length}">0</b><small>depuis son arrivée</small></div></div>
  <div class="seg"><button class="${S.techTab==='cours'?'on':''}" data-act="ttab" data-v="cours">En cours (${cur.length})</button><button class="${S.techTab==='fini'?'on':''}" data-act="ttab" data-v="fini">Terminées (${dn.length})</button></div>
  <div style="margin-top:10px">${L.length?`<div class="list">${L.map(card).join('')}</div>`:empty('Rien ici','Aucune intervention dans cette liste.')}</div>
  <div class="foot col"><button class="btn ghost block" data-act="demoteask" data-v="${esc(n)}">Retirer le rôle de technicien</button></div>`}};
const SPECS=['Électricité','Eau et plomberie','Matériel','Climatisation','Portes','Internet'];
SCREENS['m-tech-new']={html(){const f=S.nt||(S.nt={name:'',email:'',sp:[],err:{}});const e=f.err;
  return `${topbar('Nouveau technicien')}<p class="qs">Le technicien se connectera avec l’e-mail et le mot de passe provisoire ci-dessous.</p>
  <div class="lab">Nom complet</div>${fld('user','n-name','n.name',f.name,'Ex. Ousmane Sanou','text',e.name)}
  <div class="lab">Adresse e-mail</div>${fld('mail','n-email','n.email',f.email,'prenom.nom@campus.bf','email',e.email)}
  <div class="lab">Spécialités</div><div class="chips wrap" style="padding-top:0">${SPECS.map(s=>`<button class="chip ${f.sp.includes(s)?'on':''}" data-act="tsp" data-v="${s}">${s}</button>`).join('')}</div>${e.sp?`<p class="ferr">${e.sp}</p>`:''}
  <div class="demo"><b>${ic('key','sm')} Mot de passe provisoire</b><small>Généré automatiquement : <strong>FixIt-2026</strong>. Le technicien pourra le changer dans son profil.</small></div>
  <div class="foot"><button class="btn block" data-act="tcreate">Créer le technicien ${ic('check')}</button></div>`}};
SCREENS['m-places']={html(){const L=PLACES.filter(p=>!S.q||p.n.toLowerCase().includes(S.q.toLowerCase()));
  return `${topbar('Lieux et salles',`<button class="iconbtn navy" data-act="placesheet" aria-label="Ajouter un lieu">${ic('plus')}</button>`)}<p class="qs">Ce que les demandeurs peuvent choisir quand ils signalent une panne.</p>${searchBar('Chercher un lieu…')}
  <div class="list" style="margin-top:12px" id="items">${L.map(p=>`<button class="place" data-go="m-place" data-p="${esc(p.n)}"><span class="ico">${ic(p.k==='Résidence'?'home':'building')}</span><div><b>${p.n}</b><small>${p.k} · ${p.rooms.length} salle${p.rooms.length>1?'s':''}</small></div>${ic('cr','sm')}</button>`).join('')}</div>`}};
SCREENS['m-place']={html(n){const p=PLACES.find(x=>x.n===n);if(!p)return empty('Introuvable','Ce lieu n’existe plus.');
  return `${topbar(p.n,`<span style="display:flex;gap:6px"><button class="iconbtn" data-act="placeedit" data-v="${esc(n)}" aria-label="Modifier le lieu">${ic('edit')}</button><button class="iconbtn navy" data-act="roomsheet" data-v="${esc(n)}" aria-label="Ajouter une salle">${ic('plus')}</button></span>`)}<p class="qs">${p.k} · ${p.rooms.length} salle${p.rooms.length>1?'s':''} ou endroits</p>
  <div class="menu">${p.rooms.map((r,i)=>`<div class="rrow"><span class="ico">${ic('door')}</span><div><b>${r[0]}</b><small>${r[1]}</small></div><button class="iconbtn sm" data-act="roomedit" data-v="${esc(n)}" data-i="${i}" aria-label="Modifier ${esc(r[0])}">${ic('edit','sm')}</button><button class="iconbtn sm" data-act="rmroom" data-v="${esc(n)}" data-i="${i}" aria-label="Supprimer ${esc(r[0])}">${ic('trash','sm')}</button></div>`).join('')||'<p style="padding:16px;color:var(--mute)">Aucune salle. Ajoutez la première.</p>'}</div>
  <div class="foot col"><button class="btn ghost block" data-act="rmplace" data-v="${esc(n)}">${ic('trash','sm')} Supprimer ce lieu</button></div>`}};
SCREENS['m-stats']={html(){const d=STATS[S.period],mx=Math.max(...Object.values(d.b)),tot=Object.values(d.c).reduce((a,b)=>a+b,0);let acc=0;
  const grad=Object.entries(d.c).map(([k,v],i)=>{const a=acc/tot*100;acc+=v;const col=['#0B0B0C','#FFC400','#6B6B66','#B38900','#A8A8A0','#3A3A36'][i];return `${col} ${a}% ${acc/tot*100}%`}).join(',');
  const cols=['#0B0B0C','#FFC400','#6B6B66','#B38900','#A8A8A0','#3A3A36'];
  return `${topbar('Statistiques')}<div class="seg"><button class="${S.period===7?'on':''}" data-act="period" data-v="7">7 jours</button><button class="${S.period===30?'on':''}" data-act="period" data-v="30">30 jours</button></div>
  <div class="kpis"><div class="kpi"><div class="kt">Taux de résolution<span>${ic('check','sm')}</span></div><b data-count="${d.rate}">0</b><small>% clôturés</small></div><div class="kpi"><div class="kt">Temps moyen<span>${ic('clock','sm')}</span></div><b>${d.time}</b><small>pour clôturer</small></div></div>
  <div class="panel"><h3>Pannes par bâtiment <small>${Object.values(d.b).reduce((a,b)=>a+b,0)} au total</small></h3><div class="bars">${Object.entries(d.b).map(([k,v])=>`<div class="bar"><span>${k}</span><div class="tr"><i style="--w:${v/mx*100}%"></i></div><b>${v}</b></div>`).join('')}</div></div>
  <div class="panel"><h3>Par catégorie</h3><div class="donut"><div class="ring" style="--g:conic-gradient(${grad})"><div><span><b>${tot}</b><small>pannes</small></span></div></div><div class="legend">${Object.entries(d.c).map(([k,v],i)=>`<span><i style="--c:${cols[i]}"></i>${CATS[k].n}<b>${v}</b></span>`).join('')}</div></div></div>`}};
SCREENS['m-roles']={html(){const L=USERS.filter(u=>u.role!=='m'&&(!S.q||u.n.toLowerCase().includes(S.q.toLowerCase())));
  return `${topbar('Gestion des rôles')}<p class="qs">Un compte créé par inscription est un demandeur. Vous pouvez en faire un technicien.</p>${searchBar('Chercher une personne…')}
  <div class="list" style="margin-top:12px" id="items">${L.map(u=>`<div class="tcard">${av(u.n,44)}<div class="info"><b>${u.n}</b><small>${u.email}</small></div>${u.role==='r'?`<button class="btn sm navy" data-act="promoteask" data-v="${esc(u.n)}">Technicien</button>`:`<span class="pill" style="--c:#6B6B66">Technicien</span>`}</div>`).join('')}</div>`}};

SCREENS['m-cats']={html(){const L=Object.entries(CATS0);
  return `${topbar('Catégories de pannes',`<button class="iconbtn navy" data-act="catsheet" data-v="" aria-label="Ajouter une catégorie">${ic('plus')}</button>`)}<p class="qs">Ce que les demandeurs peuvent cocher. « Autre » leur laisse écrire eux-mêmes la panne.</p>
  <div class="menu">${L.map(([k,v])=>{const n=T.filter(t=>t.cat===k).length;return `<div class="rrow"><span class="ico">${ic(v.i)}</span><div><b>${v.n}</b><small>${n} panne${n>1?'s':''}${v.other?' · saisie libre':''}</small></div>${v.other?'':`<button class="iconbtn sm" data-act="catsheet" data-v="${k}" aria-label="Modifier ${esc(v.n)}">${ic('edit','sm')}</button><button class="iconbtn sm" data-act="rmcat" data-v="${k}" aria-label="Supprimer ${esc(v.n)}">${ic('trash','sm')}</button>`}</div>`}).join('')}</div>`}};
