/* ================= Navigation ================= */
const view=$('#view'),layer=$('#layer');
const TABS={r:[['r-home','home','Accueil'],['r-alerts','alert','Alertes'],['profile','user','Profil']],
 t:[['t-home','home','Accueil'],['t-jobs','wrench','Interventions'],['profile','user','Profil']],
 m:[['m-home','home','Accueil'],['m-tickets','list','Signalements'],['profile','user','Profil']]};
const TABSCREENS=['r-home','r-alerts','profile','t-home','t-jobs','m-home','m-tickets'];
const JUMPS={r:[['r-home','Accueil'],['r-alerts','Alertes'],['profile','Profil'],['r-new','Nouveau signalement'],['r-success','Signalement envoyé'],['detail','Détail d’une panne'],['notifs','Notifications'],['r-history','Mon historique']],
 t:[['t-home','Accueil'],['t-jobs','Interventions'],['profile','Profil'],['detail','Détail + blocage'],['notifs','Notifications']],
 m:[['m-home','Accueil'],['m-tickets','Signalements'],['profile','Profil'],['detail','Détail + affectation'],['notifs','Notifications'],['m-techs','Techniciens'],['m-tech','Fiche technicien'],['m-tech-new','Nouveau technicien'],['m-places','Lieux et salles'],['m-cats','Catégories de pannes'],['m-place','Salles d’un lieu'],['m-stats','Statistiques'],['m-roles','Gestion des rôles']]};
const AUTH_JUMPS=[['splash','Démarrage'],['onboard','Introduction'],['welcome','Bienvenue'],['login','Connexion'],['register','Inscription'],['auth-done','Compte créé']];
const DEMO_PARAM={detail:()=>DEMO_ID[S.role||'r'],'r-success':()=>'FX-1054','m-tech':()=>'Issouf Kaboré','m-place':()=>'Bloc A'};
const NOTABS=()=>!TABSCREENS.includes(S.screen)||!S.user;

function go(name,p,opt={}){
  if(name==='r-new'&&!opt.noPush){S.draft=null}
  if(!opt.noPush&&!['splash','onboard'].includes(S.screen)&&!opt.replace&&!opt.reset)S.stack.push({n:S.screen,p:S.param});
  if(opt.reset)S.stack=[];
  S.screen=name;S.param=p;S.q=(opt.keepQ?S.q:'');if(!opt.keepQ&&!opt.noPush)S.filter='all';
  S.sheet=null;S.modal=null;S.drawer=false;render(opt.dir||'fwd');
}
function back(){const x=S.stack.pop();if(!x){go(HOME(),null,{noPush:true,dir:'back',reset:true});return}go(x.n,x.p,{noPush:true,dir:'back',keepQ:true})}
function tabTo(n){S.force=null;S.stack=[];S.filter='all';S.q='';S.seg='mine';S.screen=n;S.param=null;S.sheet=null;S.modal=null;S.drawer=false;S.cat=null;render('fade')}
function render(dir){
  const def=SCREENS[S.screen];let html;
  const needSkel=def.list&&!S.loaded[(S.user?S.user.email:'')+S.screen];
  if(needSkel){html=def.skel();setTimeout(()=>{S.loaded[(S.user?S.user.email:'')+S.screen]=1;if(SCREENS[S.screen]===def)render('')},650)}
  else html=def.html(S.param);
  view.className=(NOTABS()?'':'pad ')+(dir?'in-'+dir:'');
  view.innerHTML=html;if(dir)view.scrollTop=0;
  $('#sb').classList.toggle('dark',['splash','welcome'].includes(S.screen));
  renderTabs();renderLayer();countUp();renderSide();
  if(S.screen==='splash'&&S.boot){S.boot=false;setTimeout(()=>{if(S.screen==='splash')go(S.seenOb?'welcome':'onboard',null,{dir:'fade'})},2600)}
}
function renderTabs(){
  const tb=$('#tabbar'),fab=$('#fab'),hide=NOTABS();tb.classList.toggle('hide',hide);
  fab.classList.toggle('show',!hide&&S.role==='r'&&S.screen!=='profile');
  if(hide)return;
  tb.innerHTML=TABS[S.role].map(([n,i,l])=>`<button class="tb ${S.screen===n?'on':''}" data-tab="${n}" aria-label="${tr(l)}">${ic(i)}<span>${tr(l)}</span></button>`).join('');
}
function renderSide(){
  $('#rolebtns').innerHTML=[['r','user','Demandeur','Aminata · signale les pannes'],['t','wrench','Technicien','Issouf · répare'],['m','users','Responsable','Dr Traoré · organise']].map(([k,i,n,d])=>`<button class="rb ${S.role===k&&!S.guide?'on':''}" data-side="${k}"><span class="dot">${ic(i)}</span><span><b>${n}</b><small>${d}</small></span></button>`).join('')+`<button class="rb ${S.guide?'on':''}" data-side="guide"><span class="dot">${ic('list')}</span><span><b>Guide du développeur</b><small>Rôles, droits, routes, états</small></span></button>`;
  $('#rolebar').innerHTML=['r','t','m'].map(k=>`<button class="${S.role===k&&!S.guide?'on':''}" data-side="${k}">${ROLETXT[k]}</button>`).join('')+`<button class="${S.guide?'on':''}" data-side="guide">Guide</button>`;
  $('#jumpAuth').innerHTML=AUTH_JUMPS.map(([n,l])=>`<button class="${S.screen===n&&!S.guide?'on':''}" data-jump="${n}">${l}</button>`).join('');
  const j=S.role?JUMPS[S.role]:[];
  $('#jump').innerHTML=j.length?j.map(([n,l])=>`<button class="${S.screen===n&&!S.guide?'on':''}" data-jump="${n}">${l}</button>`).join(''):'<span style="font-size:13px;color:var(--mute)">Connectez-vous avec un compte ci-dessus.</span>';
}
function countUp(){document.querySelectorAll('[data-count]').forEach(el=>{const to=+el.dataset.count,t0=performance.now();const f=t=>{const k=Math.min(1,(t-t0)/700);el.textContent=Math.round(to*(1-Math.pow(1-k,3)));if(k<1)requestAnimationFrame(f)};requestAnimationFrame(f)})}
function toast(msg){const bad=/^(Corrigez|Entrez|Choisissez|Ajoutez|Vous devez|E-mail|Écrivez|Indiquez|Ce technicien|Cette)/.test(msg);const e=document.createElement('div');e.className='toast';e.innerHTML=ic(bad?'alert':'check')+`<span>${esc(msg)}</span>`;$('#phone').appendChild(e);setTimeout(()=>e.remove(),2400)}
const fin=()=>{const fn=S.sheet;return fn};

/* ================= Fenêtres : feuille du bas, boîte de dialogue, menu burger ================= */
const sset=(k,v)=>{S.sheet[k]=v;renderLayer()};
const optChips=(arr,cur,k)=>`<div class="chips wrap" style="padding:0">${arr.map(v=>`<button class="chip ${cur===v?'on':''}" data-act="sset" data-k="${k}" data-v="${esc(v)}">${v}</button>`).join('')}</div>`;
const sfield=(k,ph,val,rows)=>`<div class="field" style="margin:0">${rows?`<textarea data-in="s.${k}" rows="${rows}" placeholder="${ph}" aria-label="${ph}">${esc(val||'')}</textarea>`:`<input data-in="s.${k}" placeholder="${ph}" value="${esc(val||'')}" aria-label="${ph}">`}</div>`;
function sheetHTML(){
  const s=S.sheet,t=s.id?byId(s.id):null;let h='';
  if(s.type==='assign'){const L=techs();h=`<h3>Affecter ${t.id}</h3><p class="sub">${t.title} · ${t.b}</p>${L.map(u=>{const ok=avail(u.n),cur=t.tech===u.n;return `<button class="opt ${ok?'':'off'}" ${ok?`data-act="assign" data-v="${t.id}" data-t="${esc(u.n)}"`:'disabled'}>${av(u.n,42)}<div><b>${u.n}${cur?' · actuel':''}</b><small>${u.sp}</small></div>${capPill(u.n)}</button>`}).join('')}<p class="tiny" style="padding:0">Un technicien occupé a déjà ${MAX_ACTIVE} interventions actives.</p>`}
  if(s.type==='block'){h=`<h3>Signaler un blocage</h3><p class="sub">Le responsable est prévenu. Le statut reste « En cours ».</p><div class="lab" style="margin:0">Raison</div>${optChips(REASONS,s.reason,'reason')}<div class="lab" style="margin:0">Explication</div>${sfield('note','Que se passe-t-il ?',s.note,3)}<button class="btn navy block" data-act="doblock" data-v="${t.id}">${ic('send','sm')} Envoyer au responsable</button>`}
  if(s.type==='close'){h=`<h3>Clôturer l’intervention</h3><p class="sub">${t.id} · ${t.title}</p>${sfield('note','Qu’avez-vous fait ? Ex. Lampe remplacée.',s.note,3)}<button class="btn ok block" data-act="doclose" data-v="${t.id}">${ic('check')} Confirmer la clôture</button>`}
  if(s.type==='edit'){h=`<h3>Modifier mes informations</h3><div class="lab" style="margin:0">Nom complet</div>${sfield('name','Nom complet',s.name)}<div class="lab" style="margin:0">Adresse e-mail</div>${sfield('email','prenom.nom@campus.bf',s.email)}<button class="btn block" data-act="saveprofile">Enregistrer</button>`}
  if(s.type==='place'){h=`<h3>${s.edit?'Modifier le lieu':'Nouveau lieu'}</h3><p class="sub">Un bâtiment, une résidence, un restaurant…</p>${sfield('name','Nom du lieu',s.name)}<div class="lab" style="margin:0">Type</div>${optChips(PLACE_KINDS,s.kind,'kind')}<button class="btn block" data-act="saveplace">${s.edit?'Enregistrer':'Ajouter le lieu'}</button>`}
  if(s.type==='cat'){h=`<h3>${s.id?'Modifier la catégorie':'Nouvelle catégorie'}</h3><p class="sub">Les demandeurs la verront dans le formulaire de signalement.</p>${sfield('name','Nom de la catégorie',s.name)}<div class="lab" style="margin:0">Icône</div><div class="icopick">${CAT_ICONS.map(i=>`<button class="${s.icon===i?'on':''}" data-act="sset" data-k="icon" data-v="${i}" aria-label="${i}">${ic(i)}</button>`).join('')}</div><button class="btn block" data-act="savecat">${s.id?'Enregistrer':'Ajouter la catégorie'}</button>`}
  if(s.type==='room'){h=`<h3>${s.edit?'Modifier la salle':'Nouvelle salle'}</h3><p class="sub">Dans : ${s.id}</p>${sfield('name','Nom de la salle ou de l’endroit',s.name)}<div class="lab" style="margin:0">Type</div>${optChips(ROOM_KINDS,s.kind,'kind')}<button class="btn block" data-act="saveroom">${s.edit?'Enregistrer':'Ajouter la salle'}</button>`}
  return `<div class="ov" data-act="closelayer"><div class="sheet"><div class="grab"></div>${h}</div></div>`}
function modalHTML(){
  const m=S.modal;let ico='alert',t='',p='',btns='';
  if(m.type==='logout'){ico='logout';t='Se déconnecter ?';p='Vous devrez saisir à nouveau votre e-mail et votre mot de passe.';btns=`<button class="btn ghost" data-act="closelayer">Annuler</button><button class="btn navy" data-act="logoutok">Se déconnecter</button>`}
  if(m.type==='send'){ico='send';t='Envoyer le signalement ?';p='Le responsable le recevra tout de suite'+(S.draft&&S.draft.geo&&S.draft.geo!=='loading'?' avec votre position.':'.');btns=`<button class="btn ghost" data-act="closelayer">Modifier</button><button class="btn" data-act="sendnew">Envoyer</button>`}
  if(m.type==='promote'){ico='users';t='Passer en technicien ?';p=`${m.id} pourra recevoir des interventions (3 au maximum en même temps).`;btns=`<button class="btn ghost" data-act="closelayer">Annuler</button><button class="btn" data-act="promote" data-v="${esc(m.id)}">Confirmer</button>`}
  if(m.type==='demote'){ico='alert';t='Retirer le rôle ?';p=active(m.id)?`${m.id} a encore ${active(m.id)} intervention(s) active(s). Réaffectez-les d’abord.`:`${m.id} redeviendra simple demandeur.`;btns=active(m.id)?`<button class="btn" data-act="closelayer">Compris</button>`:`<button class="btn ghost" data-act="closelayer">Annuler</button><button class="btn navy" data-act="demote" data-v="${esc(m.id)}">Retirer</button>`}
  if(m.type==='rmplace'){ico='trash';t='Supprimer ce lieu ?';p=`${m.id} et ses salles ne seront plus proposés aux demandeurs.`;btns=`<button class="btn ghost" data-act="closelayer">Annuler</button><button class="btn navy" data-act="rmplaceok" data-v="${esc(m.id)}">Supprimer</button>`}
  if(m.type==='rmcat'){ico='trash';t='Supprimer cette catégorie ?';p=`« ${CATS0[m.id].n} » ne sera plus proposée. Les pannes déjà signalées gardent leur historique.`;btns=`<button class="btn ghost" data-act="closelayer">Annuler</button><button class="btn navy" data-act="rmcatok" data-v="${m.id}">Supprimer</button>`}
  if(m.type==='techok'){ico='check';t='Technicien créé';p=`${m.id} peut se connecter avec son e-mail et le mot de passe provisoire FixIt-2026.`;btns=`<button class="btn block" data-act="techdone" data-v="${esc(m.id)}">Voir sa fiche</button>`}
  if(m.type==='info'){ico=m.ico||'info';t=m.t;p=m.p;btns=`<button class="btn block" data-act="closelayer">OK</button>`}
  return `<div class="ov c" data-act="closelayer"><div class="dlg"><span class="di ${m.type==='techok'||m.ok?'ok':''}">${ic(ico,'lg')}</span><h3>${t}</h3><p>${p}</p><div class="dbtn">${btns}</div></div></div>`}
function drawerHTML(){const u=S.user;
  const it=(i,l,go,n)=>`<button data-act="dgo" data-v="${go}"><span class="ico">${ic(i)}</span>${l}${n?`<b>${n}</b>`:''}${ic('cr','sm')}</button>`;
  return `<div class="ov l" data-act="closelayer"><aside class="drawer"><div class="dh">${av(u.n,52)}<div><b>${u.n}</b><small>${ROLETXT[S.role]}</small></div></div>
  <nav>${it('users','Techniciens','m-techs',techs().length)}${it('building','Lieux et salles','m-places',PLACES.length)}${it('list','Catégories de pannes','m-cats',Object.keys(CATS0).length-1)}${it('chart','Statistiques','m-stats')}${it('key','Gestion des rôles','m-roles')}</nav>
  <button class="dout" data-act="logoutask">${ic('logout')} Se déconnecter</button></aside></div>`}
function renderLayer(){let h='';if(S.drawer)h+=drawerHTML();if(S.sheet)h+=sheetHTML();if(S.modal)h+=modalHTML();layer.innerHTML=h}

/* ================= Actions ================= */
function enter(u){S.user=u;S.role=u.role;S.loaded={};S.stack=[];S.force=null;S.seg='mine';S.filter='all';S.q='';S.cat=null;S.guide=false;$('#phone').style.display='';$('#guide').style.display='none';go(HOME(),null,{reset:true,dir:'fade'})}
function renameUser(a,b){T.forEach(t=>{if(t.by===a)t.by=b;if(t.tech===a)t.tech=b;t.comments.forEach(c=>{if(c.who===a)c.who=b});t.log.forEach(l=>{if(l.who===a)l.who=b});if(t.block)t.block.thread.forEach(c=>{if(c.who===a)c.who=b})});N.forEach(n=>{if(n.who===a)n.who=b})}
function newMsg(t,txt){return {who:S.user.name,role:S.role,txt,when:'À l’instant'}}
function others(t){const L=[];if(S.role!=='m')L.push(['m',null]);if(t.tech&&S.user.name!==t.tech)L.push(['t',t.tech]);if(S.user.name!==t.by)L.push(['r',t.by]);return L}
const ACT={
 back,closelayer(d,e){if(e.target===e.currentTarget||e.currentTarget.tagName==='BUTTON'){S.sheet=null;S.modal=null;S.drawer=false;renderLayer()}},
 splashgo(){go(S.seenOb?'welcome':'onboard',null,{dir:'fade'})},
 obnext(){if(S.slide<2){S.slide++;render('fwd')}else ACT.obskip()},
 obskip(){S.seenOb=true;go('welcome',null,{dir:'fwd'})},
 showpw(){const i=$('#pw');if(i)i.type=i.type==='password'?'text':'password'},
 login(){const a=S.auth;a.err={};if(!okMail(a.email))a.err.email='Entrez une adresse e-mail valide.';if(!a.pw)a.err.pw='Entrez votre mot de passe.';
  if(!Object.keys(a.err).length){const u=USERS.find(x=>x.email===a.email.trim().toLowerCase()&&x.pw===a.pw);if(!u)a.err.global='E-mail ou mot de passe incorrect.';else{enter(u);toast('Bienvenue '+u.n.split(' ')[0]);return}}
  render('');toast('Corrigez les champs en rouge')},
 terms(){S.reg.terms=!S.reg.terms;S.reg.err.terms='';render('')},
 register(){const r=S.reg;r.err={};if(r.name.trim().length<3)r.err.name='Entrez votre nom complet.';if(!okMail(r.email))r.err.email='Entrez une adresse e-mail valide.';else if(USERS.some(u=>u.email===r.email.trim().toLowerCase()))r.err.email='Cet e-mail a déjà un compte.';
  if(r.pw.length<8)r.err.pw='8 caractères au minimum.';if(!r.terms)r.err.terms='Vous devez accepter les conditions.';
  if(Object.keys(r.err).length){render('');toast('Corrigez les champs en rouge');return}
  const u=withName({n:r.name.trim(),email:r.email.trim().toLowerCase(),pw:r.pw,role:'r'});USERS.push(u);S.user=u;S.role='r';S.stack=[];S.loaded={};go('auth-done',null,{reset:true,dir:'fwd'})},
 homeback(){S.stack=[];S.draft=null;go(HOME(),null,{reset:true,dir:'back'})},
 logoutask(){S.drawer=false;S.sheet=null;S.modal={type:'logout'};renderLayer()},
 logoutok(){S.user=null;S.role=null;S.stack=[];S.auth={email:'',pw:'',err:{}};go('welcome',null,{reset:true,dir:'fade'});toast('À bientôt')},
 seg(d){S.seg=d.v;render('')},flt(d){S.filter=d.v;render('')},hometab(d){S.homeTab=d.v;render('')},
 catgo(d){S.cat=d.v||null;render('')},ftoggle(){S.fopen=!S.fopen;render('')},clearcat(){S.cat=null;render('')},
 retry(){S.force=null;S.loaded[S.user.email+S.screen]=0;render('')},
 state(d){S.force=null;if(d.v==='loading')S.loaded={};else if(d.v!=='normal')S.force=d.v;S.stack=[];if(S.role){S.screen=HOME();S.param=null;render('fade')}},
 period(d){S.period=+d.v;render('')},ttab(d){S.techTab=d.v;render('')},
 /* nouveau signalement */
 dcat(d){S.draft.cat=d.v;render('')},manual(){S.draft.manual=true;render('')},
 dbuild(d){S.draft.b=d.v;S.draft.room=null;S.draft.autoPlace=false;render('')},droom(d){S.draft.room=d.v;render('')},dphoto(){S.draft.photo=!S.draft.photo;render('');if(S.draft.photo)toast('Photo ajoutée')},
 locate(){const dr=S.draft;dr.geo='loading';render('');setTimeout(()=>{if(S.draft===dr){dr.geo={lat:12.3714,lng:-1.5197,acc:6+Math.floor(Math.random()*8)};if(PLACES.length&&(!dr.b||dr.autoPlace)){dr.b=PLACES[Math.floor(Math.random()*PLACES.length)].n;dr.room=null;dr.autoPlace=true;dr.manual=false}if(S.screen==='r-new')render('');toast(dr.autoPlace?'Lieu détecté : '+dr.b:'Position envoyée')}},1300)},
 newback(){if(S.draft&&S.draft.step>1){S.draft.step--;render('back')}else{S.draft=null;back()}},
 newnext(){const d=S.draft;
  if(d.step===1){if(!d.b){toast('Envoyez votre position ou choisissez le lieu');return}d.step=2;render('fwd');return}
  if(d.step===2){if(!d.cat){toast('Choisissez le type de panne');return}if(d.cat==='autre'&&!(d.other||'').trim()){const f=$('#fother');f.classList.add('shake');f.querySelector('input').focus();toast('Indiquez quelle est la panne');setTimeout(()=>f.classList.remove('shake'),500);return}if(!d.photo){toast('Ajoutez une photo de la panne');return}if(!d.title.trim()){const f=$('#ftitle');f.classList.add('shake');f.querySelector('input').focus();toast('Ajoutez un titre court');setTimeout(()=>f.classList.remove('shake'),500);return}d.step=3;render('fwd');return}
  S.modal={type:'send'};renderLayer()},
 sendnew(){const d=S.draft,id=nextId();const t=mk(id,d.title.trim(),d.cat,d.b,d.room||'Lieu non précisé',d.prio,'nouveau',S.user.name,null,'Aujourd’hui, 09:41',d.desc||'Pas d’explication.',{gps:!!(d.geo&&d.geo!=='loading'),other:d.cat==='autre'?d.other.trim():''});
  t.log=[{k:'nouveau',txt:'Signalement envoyé',who:S.user.name,when:'À l’instant'}];T.unshift(t);notify('m','list','Nouvelle panne reçue : '+id+' '+t.title,id);S.draft=null;S.stack=[];S.modal=null;go('r-success',id,{replace:true,dir:'fwd'});S.modal={type:'info',ok:1,ico:'send',t:'Signalement envoyé',p:'Le responsable a été prévenu. Vous serez notifié à chaque étape.'};renderLayer()},
 ignoredup(){S.draft.ignoreDup=true;render('')},
 plusone(d){const t=byId(d.v);t.dups++;S.draft=null;S.stack=[];toast('Merci, votre voix est ajoutée');go('detail',t.id,{replace:true})},
 plusone2(d){const t=byId(d.v);t.dups++;render('');toast('Votre voix est ajoutée')},
 /* discussion */
 comment(d){const i=$('#cin');if(!i.value.trim()){i.focus();toast('Écrivez un message');return}const t=byId(d.v);t.comments.push(newMsg(t,i.value.trim()));
  others(t).forEach(([r,w])=>notify(r,'msg','Nouveau message sur '+t.id+' : '+t.title,t.id,w));render('');view.scrollTop=view.scrollHeight;toast('Commentaire envoyé')},
 quick(d){const i=$('#cin');if(i){i.value=d.v;i.focus()}},
 bmsg(d){const i=$('#bin');if(!i.value.trim()){i.focus();toast('Écrivez un message');return}const t=byId(d.v);t.block.thread.push(newMsg(t,i.value.trim()));
  if(S.role==='t')notify('m','msg','Message de '+S.user.name+' sur le blocage '+t.id,t.id);else notify('t','msg','Le responsable a répondu sur '+t.id,t.id,t.tech);render('');view.scrollTop=view.scrollHeight},
 /* responsable */
 assignsheet(d){S.sheet={type:'assign',id:d.v};renderLayer()},
 assign(d){const t=byId(d.v),first=!t.tech;if(!avail(d.t)){toast('Ce technicien est occupé');return}
  t.tech=d.t;if(t.st==='nouveau')t.st='affecte';addLog(t,'affecte',(first?'Affecté à ':'Réaffecté à ')+d.t,S.user.name);
  notify('t','alert','Nouvelle intervention affectée : '+t.id+' '+t.title,t.id,d.t);notify('r','users',t.id+' a été affecté à un technicien',t.id,t.by);
  S.sheet=null;S.modal={type:'info',ok:1,ico:'users',t:'Technicien prévenu',p:d.t+' a reçu la notification. Le demandeur est aussi informé.'};render('')},
 unblock(d){const t=byId(d.v);t.block=null;addLog(t,'encours','Blocage levé',S.user.name);if(S.role==='m')notify('t','check','Blocage levé sur '+t.id,t.id,t.tech);else notify('m','check','Blocage réglé sur '+t.id,t.id);S.modal={type:'info',ok:1,ico:'check',t:'Blocage levé',p:S.role==='m'?'Le technicien est prévenu et peut reprendre.':'Le responsable est prévenu.'};render('')},
 /* technicien */
 start(d){const t=byId(d.v);t.st='encours';addLog(t,'encours','Intervention démarrée',S.user.name);notify('r','wrench',t.id+' est en cours : l’intervention a commencé',t.id,t.by);notify('m','wrench',t.id+' : '+S.user.name+' a commencé l’intervention',t.id);S.modal={type:'info',ok:1,ico:'play',t:'Intervention commencée',p:'Le demandeur et le responsable sont prévenus.'};render('')},
 blocksheet(d){S.sheet={type:'block',id:d.v,reason:null,note:''};renderLayer()},
 doblock(d){const s=S.sheet,t=byId(d.v);if(!s.reason){toast('Choisissez une raison');return}if(!s.note.trim()){toast('Ajoutez une explication');return}
  t.block={reason:s.reason,note:s.note.trim(),thread:[newMsg(t,s.note.trim())]};addLog(t,'block','Blocage signalé : '+s.reason,S.user.name);notify('m','alert','Blocage sur '+t.id+' : '+s.reason+' ('+S.user.name+')',t.id);S.sheet=null;S.modal={type:'info',ok:1,ico:'alert',t:'Responsable prévenu',p:'Il va vous répondre dans la discussion du blocage.'};render('')},
 closesheet2(d){S.sheet={type:'close',id:d.v,note:''};renderLayer()},
 doclose(d){const s=S.sheet,t=byId(d.v);if(!s.note.trim()){toast('Indiquez ce que vous avez fait');return}
  t.st='cloture';t.block=null;addLog(t,'cloture','Intervention clôturée : '+s.note.trim(),S.user.name);notify('r','check',t.id+' est clôturé',t.id,t.by);notify('m','check',t.id+' a été clôturé par '+S.user.name,t.id);S.sheet=null;
  S.modal={type:'info',ok:1,ico:'check',t:'Intervention clôturée',p:'Bravo ! Le demandeur et le responsable sont prévenus.'};render('')},
 /* notifications */
 readall(){myNotifs().forEach(n=>n.un=0);render('')},
 opennotif(d){const n=myNotifs()[+d.v];n.un=0;if(n.tid&&byId(n.tid))go('detail',n.tid);else render('')},
 /* profil */
 tnotif(){S.notifOn=!S.notifOn;render('');toast(S.notifOn?'Notifications activées':'Notifications coupées')},
 tlang(){S.lang=S.lang==='fr'?'en':'fr';render('');toast(S.lang==='fr'?'Langue : français':'Language: English')},
 editsheet(){S.sheet={type:'edit',name:S.user.name,email:S.user.email};renderLayer()},
 saveprofile(){const s=S.sheet;if(s.name.trim().length<3){toast('Entrez votre nom complet');return}if(!okMail(s.email)){toast('Entrez une adresse e-mail valide');return}
  const old=S.user.name;S.user.name=s.name.trim();S.user.email=s.email.trim().toLowerCase();renameUser(old,S.user.name);S.sheet=null;render('');toast('Informations enregistrées')},
 sset(d){sset(d.k,d.v)},
 /* responsable : menu et gestion */
 drawer(){S.drawer=true;renderLayer()},
 dgo(d){S.drawer=false;go(d.v)},
 tsp(d){const f=S.nt,i=f.sp.indexOf(d.v);i<0?f.sp.push(d.v):f.sp.splice(i,1);f.err.sp='';render('')},
 tcreate(){const f=S.nt;f.err={};if(f.name.trim().length<3)f.err.name='Entrez le nom complet.';if(!okMail(f.email))f.err.email='Entrez une adresse e-mail valide.';else if(USERS.some(u=>u.email===f.email.trim().toLowerCase()))f.err.email='Cet e-mail a déjà un compte.';if(!f.sp.length)f.err.sp='Choisissez au moins une spécialité.';
  if(Object.keys(f.err).length){render('');toast('Corrigez les champs en rouge');return}
  USERS.push(withName({n:f.name.trim(),email:f.email.trim().toLowerCase(),pw:'FixIt-2026',role:'t',sp:f.sp.join(' · '),since:'nov. 2026'}));S.modal={type:'techok',id:f.name.trim()};S.nt=null;render('')},
 techdone(d){S.modal=null;S.stack=[{n:'m-home',p:null},{n:'m-techs',p:null}];go('m-tech',d.v,{noPush:true,dir:'fwd'})},
 placesheet(){S.sheet={type:'place',name:'',kind:'Bâtiment'};renderLayer()},
 catsheet(d){const c=d.v?CATS0[d.v]:null;S.sheet={type:'cat',id:d.v||null,name:c?c.n:'',icon:c?c.i:'wrench'};renderLayer()},
 savecat(){const s=S.sheet,nm=s.name.trim();if(!nm){toast('Entrez le nom de la catégorie');return}if(Object.entries(CATS0).some(([k,v])=>v.n.toLowerCase()===nm.toLowerCase()&&k!==s.id)){toast('Cette catégorie existe déjà');return}
  if(s.id){CATS0[s.id].n=nm;CATS0[s.id].i=s.icon;toast('Catégorie modifiée')}else{const au=CATS0.autre;delete CATS0.autre;CATS0['c'+Date.now()]={n:nm,i:s.icon,c:'#3A3A36'};CATS0.autre=au;toast('Catégorie ajoutée')}
  S.sheet=null;render('')},
 rmcat(d){S.modal={type:'rmcat',id:d.v};renderLayer()},
 rmcatok(d){delete CATS0[d.v];S.modal=null;render('');toast('Catégorie supprimée')},
 placeedit(d){const p=PLACES.find(x=>x.n===d.v);S.sheet={type:'place',edit:true,id:p.n,name:p.n,kind:p.k};renderLayer()},
 saveplace(){const s=S.sheet;if(!s.name.trim()){toast('Entrez le nom du lieu');return}if(PLACES.some(p=>p.n.toLowerCase()===s.name.trim().toLowerCase()&&p.n!==s.id)){toast('Ce lieu existe déjà');return}
  if(s.edit){const p=PLACES.find(x=>x.n===s.id),nn=s.name.trim();T.forEach(t=>{if(t.b===p.n)t.b=nn});p.n=nn;p.k=s.kind;S.sheet=null;S.param=nn;render('');toast('Lieu modifié');return}
  PLACES.push({n:s.name.trim(),k:s.kind,rooms:[]});S.sheet=null;go('m-place',s.name.trim(),{noPush:true});S.stack.push({n:'m-places',p:null});toast('Lieu ajouté')},
 roomedit(d){const p=PLACES.find(x=>x.n===d.v),r=p.rooms[+d.i];S.sheet={type:'room',edit:true,id:d.v,idx:+d.i,name:r[0],kind:r[1]};renderLayer()},
 roomsheet(d){S.sheet={type:'room',id:d.v,name:'',kind:'Salle de cours'};renderLayer()},
 saveroom(){const s=S.sheet,p=PLACES.find(x=>x.n===s.id);if(!s.name.trim()){toast('Entrez le nom de la salle');return}if(s.edit){const old=p.rooms[s.idx][0];T.forEach(t=>{if(t.b===p.n&&t.room===old)t.room=s.name.trim()});p.rooms[s.idx]=[s.name.trim(),s.kind];S.sheet=null;render('');toast('Salle modifiée');return}
  p.rooms.push([s.name.trim(),s.kind]);S.sheet=null;render('');toast('Salle ajoutée')},
 rmroom(d){const p=PLACES.find(x=>x.n===d.v);p.rooms.splice(+d.i,1);render('');toast('Salle supprimée')},
 rmplace(d){S.modal={type:'rmplace',id:d.v};renderLayer()},
 rmplaceok(d){PLACES=PLACES.filter(p=>p.n!==d.v);S.modal=null;S.stack.pop();go('m-places',null,{noPush:true,dir:'back'});toast('Lieu supprimé')},
 promoteask(d){S.modal={type:'promote',id:d.v};renderLayer()},
 promote(d){const u=USERS.find(x=>x.n===d.v);u.role='t';u.sp='Général';u.since='nov. 2026';S.modal=null;render('');toast(u.n.split(' ')[0]+' est maintenant technicien')},
 demoteask(d){S.modal={type:'demote',id:d.v};renderLayer()},
 demote(d){const u=USERS.find(x=>x.n===d.v);u.role='r';S.modal=null;S.stack.pop();go('m-techs',null,{noPush:true,dir:'back'});toast('Rôle retiré')}
};
document.addEventListener('click',e=>{
  const a=e.target.closest('[data-act]');
  if(a&&ACT[a.dataset.act]){if(a.dataset.act==='closelayer'){if(a.classList.contains('ov')&&e.target!==a)return;ACT.closelayer(a.dataset,{target:e.target,currentTarget:a});return}ACT[a.dataset.act](a.dataset,e);return}
  const g=e.target.closest('[data-go]');if(g){go(g.dataset.go,g.dataset.p||null,{replace:!!g.dataset.replace,reset:!!g.dataset.reset});return}
  const tb=e.target.closest('[data-tab]');if(tb){tabTo(tb.dataset.tab);return}
  const sd=e.target.closest('[data-side]');if(sd){sideTo(sd.dataset.side);return}
  const jp=e.target.closest('[data-jump]');if(jp){jumpTo(jp.dataset.jump)}
});
document.addEventListener('input',e=>{
  const t=e.target,k=t.dataset.in;if(!k)return;
  if(k==='q'){S.q=t.value;const def=SCREENS[S.screen];if(def.items&&def.list){$('#items').innerHTML=def.items.call(def)}else{const p=t.selectionStart;render('');const i=view.querySelector('[data-in=q]');if(i){i.focus();i.setSelectionRange(p,p)}}return}
  if(k.startsWith('d.'))S.draft[k.slice(2)]=t.value;
  if(k.startsWith('s.')&&S.sheet)S.sheet[k.slice(2)]=t.value;
  if(k.startsWith('n.')){S.nt[k.slice(2)]=t.value;delete S.nt.err[k.slice(2)]}
  if(k.startsWith('a.')){S.auth[k.slice(2)]=t.value;if(S.auth.err)delete S.auth.err[k.slice(2)];if(S.auth.err)delete S.auth.err.global}
  if(k.startsWith('r.')){S.reg[k.slice(2)]=t.value;delete S.reg.err[k.slice(2)];if(k==='r.pw'){const m=$('#meter');if(m)m.innerHTML=meterHTML(t.value)}}
});
document.addEventListener('keydown',e=>{
  if(e.key==='Enter'&&(e.target.id==='cin'||e.target.id==='bin')){const b=e.target.parentElement.querySelector('button');b&&b.click();return}
  if(e.key==='Enter'&&e.target.tagName==='INPUT'&&/^(a|r)\./.test(e.target.dataset.in||'')){const b=document.querySelector('.foot .btn[data-act]');b&&b.click()}
  if(e.key==='Escape'&&(S.sheet||S.modal||S.drawer)){S.sheet=null;S.modal=null;S.drawer=false;renderLayer()}
});
function sideTo(k){
  if(k==='guide'){S.guide=true;$('#phone').style.display='none';const g=$('#guide');g.style.display='block';g.innerHTML=guideHTML();g.scrollTop=0;renderSide();return}
  const u=USERS.find(x=>x.email===DEMO_USER[k]);S.guide=false;S.homeTab='recent';enter(u);
}
function jumpTo(n){
  if(S.guide){S.guide=false;$('#phone').style.display='';$('#guide').style.display='none'}
  const isAuth=AUTH_JUMPS.some(a=>a[0]===n);
  if(isAuth){S.user=null;S.role=null;if(n==='auth-done'){S.user=USERS[0];S.role='r'}}
  else if(!S.user){S.user=USERS.find(x=>x.email===DEMO_USER.r);S.role='r'}
  S.stack=[];S.force=null;S.sheet=null;S.modal=null;S.drawer=false;S.screen=n;S.filter='all';S.q='';S.seg='mine';S.cat=null;
  S.param=DEMO_PARAM[n]?DEMO_PARAM[n]():null;if(n==='r-new')S.draft=null;if(n==='onboard')S.slide=0;if(n==='login')S.auth={email:DEMO_USER.r,pw:'motdepasse',err:{}};if(n==='m-tech-new')S.nt=null;
  S.loaded[(S.user?S.user.email:'')+n]=1;render('fade');
}
$('#reset').addEventListener('click',()=>{Object.keys(CATS0).forEach(k=>delete CATS0[k]);Object.assign(CATS0,JSON.parse(JSON.stringify(CATS_INIT)));T=seedTickets();USERS=seedUsers();PLACES=seedPlaces();N=seedNotifs();S.draft=null;S.loaded={};S.force=null;S.sheet=null;S.modal=null;S.nt=null;S.user=S.user?USERS.find(u=>u.email===S.user.email)||USERS[0]:null;toast('Données remises à zéro');if(S.user){S.stack=[];S.screen=HOME();render('fade')}});
$('#sidetests').addEventListener('click',e=>{const b=e.target.closest('[data-st]');if(b)ACT.state({v:b.dataset.st})});
$('#sb').classList.add('dark');render('');
