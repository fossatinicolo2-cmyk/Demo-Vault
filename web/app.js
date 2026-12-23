"use strict";
const $ = id => document.getElementById(id);
const audio = $("audio");
let db, albums = [], selected = null, editing = null, cover = null, playing = null, objectURL = null, query = "";
let layout = "grid", playingAlbum = null, optionTrack = null;
const icons = {
  backup:'<path d="M12 3v12m-5-5 5 5 5-5"/><path d="M4 16v4h16v-4"/>',
  plus:'<path d="M12 5v14M5 12h14"/>',
  search:'<circle cx="10.5" cy="10.5" r="6.5"/><path d="m16 16 5 5"/>',
  grid:'<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
  list:'<path d="M8 6h13M8 12h13M8 18h13M3 6h1M3 12h1M3 18h1"/>',
  back:'<path d="m15 5-7 7 7 7"/>',
  down:'<path d="m5 9 7 7 7-7"/>',
  close:'<path d="m6 6 12 12M18 6 6 18"/>',
  play:'<path d="m8 5 12 7-12 7z" fill="currentColor" stroke="none"/>',
  pause:'<path d="M8 5v14m8-14v14" stroke-width="4"/>',
  prev:'<path d="M5 5v14M19 5 8 12l11 7z" fill="currentColor"/>',
  next:'<path d="M19 5v14M5 5l11 7-11 7z" fill="currentColor"/>',
  more:'<circle cx="5" cy="12" r="1.5" fill="currentColor"/><circle cx="12" cy="12" r="1.5" fill="currentColor"/><circle cx="19" cy="12" r="1.5" fill="currentColor"/>',
  music:'<path d="M9 18V5l11-2v13M9 8l11-2"/><ellipse cx="6" cy="18" rx="3" ry="2"/><ellipse cx="17" cy="16" rx="3" ry="2"/>'
};
function icon(name) { return '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'+icons[name]+'</svg>'; }
const colors = [["#c7fa52","#304c22"],["#ff7950","#62282b"],["#a18aff","#30255c"],["#55c4df","#154358"],["#ffae61","#65341e"],["#ef77b8","#59233d"]];
const uid = () => crypto.randomUUID ? crypto.randomUUID() : Date.now().toString(36) + Math.random().toString(36).slice(2);
const fmt = s => { const n = Math.max(0, Math.floor(Number.isFinite(s) ? s : 0)); return Math.floor(n / 60) + ":" + String(n % 60).padStart(2,"0"); };
function transaction(store, mode, action) {
  return new Promise((resolve,reject) => {
    const tx = db.transaction(store,mode), req = action(tx.objectStore(store));
    tx.oncomplete = () => resolve(req.result);
    tx.onerror = tx.onabort = () => reject(tx.error || Error("Errore di archiviazione"));
  });
}
const read = (store,key) => transaction(store,"readonly",s=>s.get(key));
const put = (store,value) => transaction(store,"readwrite",s=>s.put(value));
const del = (store,key) => transaction(store,"readwrite",s=>s.delete(key));
async function reload() {
  albums = (await transaction("albums","readonly",s=>s.getAll())).sort((a,b)=>b.created-a.created);
  render();
}
function escapeHTML(s) { return String(s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c])); }
function art(album) {
  if (album.cover) return '<img alt="Copertina" src="' + blobURL(album.cover) + '">';
  const [a,b] = colors[(album.color || 0) % colors.length];
  let paths = "";
  for(let n=0;n<40;n++) {
    let d="";
    for(let i=0;i<=80;i++) {
      const x=i/80, t=n/39, y=.14+t*.72+Math.sin(x*5.7+t*2.4+(album.color||0)*.45)*(.12+.1*Math.sin(t*Math.PI));
      d+=(i?"L":"M")+(x*400).toFixed(1)+" "+(y*400).toFixed(1)+" ";
    }
    paths+='<path d="'+d+'" fill="none" stroke="#101218" stroke-opacity=".48" stroke-width="1.5"/>';
  }
  const id="g"+(album.color||0);
  return '<svg viewBox="0 0 400 400" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><defs><linearGradient id="'+id+'" x2="1" y2="1"><stop stop-color="'+a+'"/><stop offset="1" stop-color="'+b+'"/></linearGradient></defs><rect width="400" height="400" fill="url(#'+id+')"/>'+paths+'</svg>';
}
const urls = new WeakMap();
function blobURL(blob) { if(!urls.has(blob)) urls.set(blob,URL.createObjectURL(blob)); return urls.get(blob); }
function current() { return albums.find(a=>a.id===selected); }
function render() {
  const main=$("main"), a=current();
  main.className = a ? "detail-view" : "library-view";
  void main.offsetWidth;
  main.classList.add("view-enter");
  if(a) {
    main.innerHTML='<button data-action="home" class="back-button">'+icon("back")+' Libreria</button>'+
      '<div class="project-hero"><div class="project-halo">'+art(a)+'</div><div class="project-cover">'+art(a)+'</div></div>'+
      '<div class="project-heading"><div class="eyebrow">PROGETTO</div><h1>'+escapeHTML(a.name)+'</h1><p>'+a.tracks.length+' tracce · '+fmt(a.tracks.reduce((n,t)=>n+(t.duration||0),0))+'</p></div>'+
      '<div class="project-actions"><button class="primary" data-action="play-first" '+(a.tracks.length?'':'disabled')+'>'+icon("play")+' Riproduci</button><button data-action="edit" class="secondary">Modifica</button><button data-action="delete-album" class="icon-button" aria-label="Elimina album">'+icon("close")+'</button></div>'+
      '<div class="section"><h2>Tracce <span class="count">'+a.tracks.length+'</span></h2><button class="secondary compact" data-action="import">'+icon("plus")+' Importa</button></div>'+
      (a.tracks.length ? '<div class="track-list">'+a.tracks.map((t,i)=>'<div class="track '+(playing===t.id?'active-track':'')+'"><button class="round" data-action="play" data-id="'+t.id+'" aria-label="Riproduci '+escapeHTML(t.title)+'">'+icon(playing===t.id&&!audio.paused?"pause":"play")+'</button><div class="title"><strong>'+escapeHTML(t.title)+'</strong><small>Traccia '+(i+1)+' · '+fmt(t.duration)+'</small></div><button class="quiet track-menu" data-action="track-menu" data-id="'+t.id+'" aria-label="Opzioni traccia">'+icon("more")+'</button></div>').join("")+'</div>' : '<div class="panel"><div class="empty-icon">'+icon("music")+'</div><h3>Nessuna traccia</h3><p>Importa i file audio dall’app File.</p></div>');
  } else {
    selected=null;
    main.innerHTML='<div class="library-heading"><div class="eyebrow">LA TUA MUSICA</div><div class="heading-row"><h1>Libreria</h1><button class="primary add-button" data-action="new" aria-label="Nuovo album">'+icon("plus")+'</button></div><p>Le tue idee, tutte in un posto.</p></div>'+
      (albums.length ? '<div class="search-wrap">'+icon("search")+'<input id="search" placeholder="Cerca progetti" value="'+escapeHTML(query)+'"></div><div class="section"><h2>Progetti <span class="count">'+albums.length+'</span></h2><div class="layout-switch"><button data-action="grid" class="'+(layout==="grid"?"chosen":"")+'" aria-label="Griglia">'+icon("grid")+'</button><button data-action="list" class="'+(layout==="list"?"chosen":"")+'" aria-label="Lista">'+icon("list")+'</button></div></div><div class="'+layout+'" id="grid"></div>' :
      '<div class="welcome"><div class="welcome-art">'+art({color:2})+'</div><div class="welcome-copy"><div class="eyebrow">PRIMO PROGETTO</div><h2>Raccogli le tue demo</h2><p>Crea un album, scegli una copertina e aggiungi le tue tracce.</p><button class="primary" data-action="new">'+icon("plus")+' Crea album</button></div></div>');
    if(albums.length) {
      $("search").oninput=e=>{query=e.target.value; renderGrid();};
      renderGrid();
    }
  }
}
function renderGrid() {
  const grid=$("grid"); if(!grid) return;
  const matches=albums.filter(a=>a.name.toLocaleLowerCase().includes(query.toLocaleLowerCase()));
  grid.innerHTML=matches.map((a,i)=>'<button class="album" style="--i:'+Math.min(i,8)+'" data-action="open" data-id="'+a.id+'"><div class="art">'+art(a)+'</div><span class="album-meta"><strong>'+escapeHTML(a.name)+'</strong><small>'+a.tracks.length+' tracce</small></span></button>').join("") || '<p>Nessun album trovato.</p>';
}
function editor(a) {
  editing=a ? a.id : null; cover=a ? a.cover : null;
  $("editor-title").textContent=a ? "Modifica album" : "Nuovo album";
  $("album-name").value=a ? a.name : ""; $("cover-file").value="";
  $("cover-preview").innerHTML=art({cover,color:a ? a.color : albums.length%6});
  $("editor").showModal();
}
$("cover-file").onchange=()=>{
  const f=$("cover-file").files[0]; if(!f) return;
  cover=f; $("cover-preview").innerHTML=art({cover});
};
$("reset-cover").onclick=()=>{cover=null; $("cover-file").value=""; $("cover-preview").innerHTML=art({color:editing ? current().color : albums.length%6});};
$("cancel").onclick=()=>$("editor").close();
$("edit-form").onsubmit=async e=>{
  e.preventDefault(); const name=$("album-name").value.trim(); if(!name)return;
  try {
    const a=editing ? current() : {id:uid(),color:albums.length%6,tracks:[],created:Date.now()};
    if(!a)return; a.name=name; a.cover=cover;
    await put("albums",a); $("editor").close(); await reload();
  } catch(err){fail(err);}
};
function fail(err) { alert("Operazione non riuscita: "+(err.message||err)); }
document.addEventListener("click",async e=>{
  const b=e.target.closest("[data-action]"); if(!b)return;
  const action=b.dataset.action, id=b.dataset.id, a=current();
  try {
    if(action==="new") editor(null);
    if(action==="open"){selected=id; render(); window.scrollTo(0,0);}
    if(action==="home"){selected=null; render(); window.scrollTo(0,0);}
    if(action==="edit" && a) editor(a);
    if((action==="grid" || action==="list") && !a){layout=action; render();}
    if(action==="import") $("audio-files").click();
    if(action==="play-first" && a && a.tracks.length) await play(a.tracks[0]);
    if(action==="play" && a) await play(a.tracks.find(t=>t.id===id));
    if(action==="track-menu" && a){
      optionTrack=id;
      $("option-title").textContent=a.tracks.find(t=>t.id===id).title;
      $("track-options").showModal();
    }
    if(action==="rename" && a){
      const t=a.tracks.find(t=>t.id===id), name=prompt("Nome della traccia",t.title);
      if(name && name.trim()){t.title=name.trim(); await put("albums",a); if(playing===id)$("playing-title").textContent=t.title; await reload();}
    }
    if(action==="delete-track" && a && confirm("Eliminare questa traccia?")){
      if(playing===id) stop(); a.tracks=a.tracks.filter(t=>t.id!==id); await put("albums",a); await del("files",id); await reload();
    }
    if(action==="delete-album" && a && confirm("Eliminare l’album e tutte le sue tracce?")){
      if(a.tracks.some(t=>t.id===playing))stop();
      await del("albums",a.id); for(const t of a.tracks) await del("files",t.id);
      selected=null; await reload();
    }
  } catch(err){fail(err);}
});
$("cancel-option").onclick=()=>$("track-options").close();
$("rename-option").onclick=async()=>{
  $("track-options").close();
  const a=current(), t=a?.tracks.find(t=>t.id===optionTrack);
  if(!t)return;
  const name=prompt("Nome della traccia",t.title);
  if(name && name.trim()){
    try {t.title=name.trim(); await put("albums",a); if(playing===t.id)updatePlayer(t,a); await reload();} catch(err){fail(err);}
  }
};
$("delete-option").onclick=async()=>{
  $("track-options").close();
  const a=current();
  if(!a || !confirm("Eliminare questa traccia?"))return;
  try {
    if(playing===optionTrack)stop();
    a.tracks=a.tracks.filter(t=>t.id!==optionTrack);
    await put("albums",a); await del("files",optionTrack); await reload();
  } catch(err){fail(err);}
};
$("audio-files").onchange=async()=>{
  const a=current(), files=Array.from($("audio-files").files); $("audio-files").value="";
  if(!a)return;
  try {
    for(const f of files){
      const id=uid(), duration=await audioDuration(f);
      await put("files",fRecord(id,f));
      a.tracks.push({id,title:f.name.replace(/\.[^.]+$/,""),duration});
      await put("albums",a);
    }
    await reload();
  } catch(err){await reload(); fail(err);}
};
function fRecord(id,blob){return {id,blob};}
function audioDuration(blob){
  return new Promise(resolve=>{
    const el=new Audio(), url=URL.createObjectURL(blob);
    const finish=d=>{clearTimeout(timer); el.removeAttribute("src"); el.load(); URL.revokeObjectURL(url); resolve(Number.isFinite(d)?d:0);};
    const timer=setTimeout(()=>finish(0),10000);
    el.onloadedmetadata=()=>finish(el.duration); el.onerror=()=>finish(0); el.src=url;
  });
}
async function play(track){
  if(!track)return;
  if(playing===track.id){ if(audio.paused) await audio.play(); else audio.pause(); return; }
  const record=await read("files",track.id); if(!record)throw Error("File audio mancante");
  stop(false); playing=track.id;
  const album=albums.find(a=>a.tracks.some(t=>t.id===track.id));
  playingAlbum=album?.id;
  objectURL=URL.createObjectURL(record.blob); audio.src=objectURL;
  updatePlayer(track,album);
  $("player").hidden=false;
  document.body.classList.add("has-player");
  drawWaveform(record.blob,track.id);
  await audio.play();
}
function stop(close=true){
  audio.pause(); audio.removeAttribute("src"); audio.load();
  if(objectURL)URL.revokeObjectURL(objectURL);
  objectURL=null; playing=null; playingAlbum=null; $("player").hidden=true;
  document.body.classList.remove("has-player","is-playing");
  if(close && $("now-playing").open)$("now-playing").close();
}
function updatePlayer(track,album){
  $("playing-title").textContent=track.title;
  $("playing-album").textContent=album?.name || "Demo Vault";
  $("now-title").textContent=track.title;
  $("now-album").textContent=album?.name || "Demo Vault";
  $("mini-art").innerHTML=art(album||{color:0});
  $("now-art").innerHTML=art(album||{color:0});
  $("player-glow").innerHTML=art(album||{color:0});
  $("total").textContent=fmt(track.duration);
  $("elapsed").textContent="0:00";
  $("seek").value=0;
  updateQueue();
}
function updateQueue(){
  const tracks=albums.find(a=>a.id===playingAlbum)?.tracks || [];
  const i=tracks.findIndex(t=>t.id===playing);
  $("previous").disabled=i<=0;
  $("next").disabled=i<0 || i>=tracks.length-1;
}
async function stepTrack(delta){
  const tracks=albums.find(a=>a.id===playingAlbum)?.tracks || [];
  const i=tracks.findIndex(t=>t.id===playing);
  if(i>=0 && tracks[i+delta]){
    const expanded=$("now-playing").open;
    await play(tracks[i+delta]);
    if(expanded && !$("now-playing").open)$("now-playing").showModal();
  }
}
async function togglePlayback(){
  try {if(audio.paused)await audio.play(); else audio.pause();} catch(err){fail(err);}
}
function syncPlayback(){
  const state=!audio.paused && !!playing;
  document.body.classList.toggle("is-playing",state);
  $("toggle").innerHTML=icon(state?"pause":"play");
  $("big-toggle").innerHTML=icon(state?"pause":"play");
  document.querySelectorAll('[data-action="play"]').forEach(b=>{
    b.innerHTML=icon(b.dataset.id===playing && state?"pause":"play");
    b.closest(".track")?.classList.toggle("active-track",b.dataset.id===playing);
  });
}
$("toggle").onclick=togglePlayback;
$("big-toggle").onclick=togglePlayback;
$("close-player").onclick=()=>stop();
$("expand-player").onclick=()=>{if(playing && !$("now-playing").open)$("now-playing").showModal();};
$("collapse-player").onclick=()=>$("now-playing").close();
$("previous").onclick=()=>stepTrack(-1).catch(fail);
$("next").onclick=()=>stepTrack(1).catch(fail);
audio.onplay=syncPlayback;
audio.onpause=syncPlayback;
audio.onended=()=>{syncPlayback(); stepTrack(1).catch(fail);};
audio.onloadedmetadata=()=>{$("total").textContent=fmt(audio.duration); syncTime();};
audio.ontimeupdate=syncTime;
function syncTime(){
  const ratio=Number.isFinite(audio.duration)&&audio.duration>0 ? audio.currentTime/audio.duration : 0;
  $("seek").max=Number.isFinite(audio.duration)&&audio.duration>0 ? audio.duration : 1;
  $("seek").value=audio.currentTime || 0;
  $("elapsed").textContent=fmt(audio.currentTime);
  $("mini-progress-fill").style.width=(ratio*100)+"%";
  $("waveform").style.setProperty("--progress",(ratio*100)+"%");
  const bars=$("waveform").children;
  for(let i=0;i<bars.length;i++) bars[i].classList.toggle("heard",i/bars.length<ratio);
}
$("seek").oninput=()=>{if(Number.isFinite(audio.duration))audio.currentTime=Number($("seek").value);};
const waveCache=new Map();
async function drawWaveform(blob,id){
  const target=$("waveform");
  target.innerHTML=""; target.classList.remove("no-wave");
  try {
    let peaks=waveCache.get(id);
    if(!peaks){
      const AudioContextClass=window.AudioContext||window.webkitAudioContext;
      if(!AudioContextClass || blob.size>32*1024*1024)throw Error("Forma d’onda non disponibile");
      const ctx=new AudioContextClass();
      try {
        const decoded=await ctx.decodeAudioData(await blob.arrayBuffer());
        const channel=decoded.getChannelData(0), count=72, block=Math.max(1,Math.floor(channel.length/count));
        peaks=Array.from({length:count},(_,i)=>{
          let peak=0;
          for(let j=i*block;j<Math.min((i+1)*block,channel.length);j+=Math.max(1,Math.floor(block/150)))peak=Math.max(peak,Math.abs(channel[j]));
          return peak;
        });
        const max=Math.max(...peaks,0.001);
        peaks=peaks.map(p=>p/max);
        if(waveCache.size>=8)waveCache.delete(waveCache.keys().next().value);
        waveCache.set(id,peaks);
      } finally {ctx.close().catch(()=>{});}
    }
    if(playing!==id)return;
    target.innerHTML=peaks.map(p=>'<i style="height:'+Math.max(5,p*100)+'%"></i>').join("");
    syncTime();
  } catch(err){if(playing===id)target.classList.add("no-wave");}
}
function asDataURL(blob) {
  return new Promise((resolve,reject)=>{const r=new FileReader(); r.onload=()=>resolve(r.result); r.onerror=()=>reject(r.error); r.readAsDataURL(blob);});
}
async function fromDataURL(value) {
  if(typeof value!=="string" || !/^data:(audio\/|image\/|application\/octet-stream)/i.test(value)) throw Error("File di backup non valido");
  return (await fetch(value)).blob();
}
$("backup").onclick=()=>$("backup-dialog").showModal();
$("close-backup").onclick=()=>$("backup-dialog").close();
$("export").onclick=async()=>{
  try {
    const data=[];
    for(const a of albums) {
      const tracks=[];
      for(const t of a.tracks) {
        const f=await read("files",t.id);
        if(!f)throw Error("Traccia mancante: "+t.title);
        tracks.push({...t,audio:await asDataURL(f.blob)});
      }
      data.push({...a,cover:a.cover ? await asDataURL(a.cover) : null,tracks});
    }
    const url=URL.createObjectURL(new Blob([JSON.stringify({version:1,albums:data})],{type:"application/json"}));
    const link=document.createElement("a"); link.href=url; link.download="DemoVault-backup.json"; link.click();
    setTimeout(()=>URL.revokeObjectURL(url),60000);
  } catch(err){fail(err);}
};
$("restore").onchange=async()=>{
  const file=$("restore").files[0]; $("restore").value=""; if(!file)return;
  try {
    const data=JSON.parse(await file.text());
    if(data.version!==1 || !Array.isArray(data.albums))throw Error("Backup non valido");
    for(const src of data.albums) {
      if(typeof src.name!=="string" || !Array.isArray(src.tracks))throw Error("Album non valido");
      const a={id:uid(),name:src.name,color:Math.abs(Number(src.color)||0)%6,created:Date.now(),cover:src.cover ? await fromDataURL(src.cover) : null,tracks:[]};
      for(const t of src.tracks) {
        const id=uid(), blob=await fromDataURL(t.audio);
        await put("files",fRecord(id,blob));
        a.tracks.push({id,title:String(t.title||"Demo"),duration:Number(t.duration)||0});
      }
      await put("albums",a);
    }
    $("backup-dialog").close(); await reload();
  } catch(err){await reload(); fail(err);}
};
const request=indexedDB.open("DemoVault",1);
request.onupgradeneeded=()=>{const d=request.result; d.createObjectStore("albums",{keyPath:"id"}); d.createObjectStore("files",{keyPath:"id"});};
request.onerror=()=>fail(request.error);
request.onsuccess=async()=>{db=request.result; try{await reload();}catch(err){fail(err);}};
if("serviceWorker" in navigator && window.isSecureContext) {
  navigator.serviceWorker.register("./sw.js").catch(()=>{});
}
$("backup").innerHTML=icon("backup");
$("collapse-player").innerHTML=icon("down");
$("close-player").innerHTML=icon("close");
$("previous").innerHTML=icon("prev");
$("next").innerHTML=icon("next");
syncPlayback();
