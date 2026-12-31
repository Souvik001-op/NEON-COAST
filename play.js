'use strict';
const $ = id => document.getElementById(id);
const params=new URLSearchParams(location.search);
const relay=params.get('mission')==='relay';
const pad = window.ncPad = {
  mission:relay?'relay':'flight', gates:0, seconds:90, result:'',
  touch: matchMedia('(pointer:coarse)').matches, x:0, y:0, dx:0, dy:0, run:false, brake:false,
  enter:false, jump:false, recover:false, restart:false, muted:false, stage:0, alert:0, searching:false, inCar:false,
  ready:false, paused:true, quality:'low', rain:false, skipTime:false, period:'Sunset'
};
if(relay){
  document.title='NEON COAST • Midnight Relay';
  $('edition').textContent='MIDNIGHT RELAY';
  $('other').textContent='Play Last Flight';
  $('other').href='?mission=flight';
  $('brief').textContent='Collect the signal case. Lose the patrol and stop at Aura Skyport.';
  $('play').href='?drive=1&mission=relay';
}
const icon = paths=>'<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'+paths+'</svg>';
const icons = {
  fullscreen:icon('<path d="M4 9V4h5m6 0h5v5m0 6v5h-5m-6 0H4v-5"/>'),
  sound:icon('<path d="M3 9h4l5-4v14l-5-4H3ZM16 9q3 3 0 6m3-9q6 6 0 12"/>'),
  quiet:icon('<path d="M3 9h4l5-4v14l-5-4H3ZM16 10l5 5m0-5-5 5"/>'),
  keyboard:icon('<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M6 9h.1M10 9h.1M14 9h.1M18 9h.1M6 12h.1M10 12h.1M14 12h.1M18 12h.1M8 15h8"/>'),
  location:icon('<path d="M12 21s7-7 7-12A7 7 0 1 0 5 9c0 5 7 12 7 12Z"/><circle cx="12" cy="9" r="2"/>'),
  play:icon('<path fill="currentColor" stroke-width="1" d="M6 3v18l14-9Z"/>'),
  pause:icon('<path stroke-width="4" d="M8 6v12m8-12v12"/>'),
  close:icon('<path d="M5 5l14 14M19 5 5 19"/>'),
  turn:icon('<path d="m15 5-7 7 7 7"/>'),
  gas:icon('<path d="m5 14 7-7 7 7m-14 5 7-7 7 7"/>'),
  down:icon('<path d="M12 3v12l-5-5m5 5 5-5M5 17v3h14v-3"/>')
};
const canvas=$('canvas'), info=$('info');
let playing=false, requested=new URLSearchParams(location.search).get('drive')==='1', failure=false, pressed=new Set(), look=null;
const controls=['left','right','stop','go','action','aux'];
function refresh(){
  document.body.classList.toggle('touch',pad.touch);
  $('sound').innerHTML=pad.muted?icons.quiet:icons.sound;
  $('sound').setAttribute('aria-label',pad.muted?'Unmute audio':'Mute audio');
  $('mute').textContent=pad.muted?'Unmute':'Mute';
  const names={low:'Low',medium:'Medium',high:'High'};
  $('quality').textContent='Graphics · '+names[pad.quality];
  $('graphics').value=pad.quality;
  $('weather').textContent=pad.rain?'Rain · On':'Rain · Off';
  $('weather').setAttribute('aria-pressed',String(pad.rain));
  $('clock').textContent=pad.period+'  ›';
  $('enter').textContent=pad.stage<0 || relay&&pad.stage===4&&!pad.inCar?'Restart':pad.inCar?'Exit':'Enter';
  $('action').textContent=pad.inCar?'Drift':'Jump';
  $('aux').textContent=pad.inCar?'Recover':'Run';
  $('keys').hidden=pad.touch;
  $('touchhelp').hidden=!pad.touch;
  $('pad').hidden=!playing||!pad.touch||pad.paused||!!pad.result;
  $('tools').hidden=!playing||!!pad.result;
  if(pad.result){release(); if(document.pointerLockElement)document.exitPointerLock()}
  if(!relay)$('brief').textContent=(pad.touch?'Tap ENTER':'Press E')+' by the turquoise Vela GT to start the 90-second clock. Pass Pier 6, Solaris and Coast 07 in order. Lose the patrol and reach Aura Skyport.';
}
function update(){
  pad.x=Number(pressed.has('right'))-Number(pressed.has('left'));
  pad.y=Number(pressed.has('go'))-Number(pressed.has('stop'));
  pad.run=pressed.has('aux');
  pad.brake=pressed.has('action');
}
function release(){
  pressed.clear();look=null;pad.dx=pad.dy=0;update();
}
function play(){
  if(failure){location.reload();return;}
  requested=true;
  if(!pad.ready){$('playlabel').textContent='Starting…';$('meter').hidden=false;return;}
  if(info.open)return;
  if(relay&&!playing&&!pad.inCar&&pad.stage===0)pad.enter=true;
  playing=true;pad.paused=false;
  $('home').hidden=true;$('tools').hidden=false;
  document.body.classList.add('playing');
  refresh(); canvas.focus({preventScroll:true});
}
function menu(){
  if(info.open)return;
  release();
  if(playing){
    pad.paused=true;
    if(document.pointerLockElement)document.exitPointerLock();
  }
  $('heading').textContent=playing?'Paused':'Controls';
  $('reset').hidden=!playing;
  $('back').textContent=playing?'Resume':'Back';
  refresh();info.showModal();
}
function back(){
  info.close();
  if(playing || requested)play();
}
$('play').onclick=e=>{e.preventDefault();play()};
$('help').onclick=$('pause').onclick=menu;
$('close').onclick=$('back').onclick=back;
info.oncancel=e=>{e.preventDefault();back()};
$('reset').onclick=()=>{pad.restart=true;back()};
$('quality').onclick=()=>{pad.quality=({low:'medium',medium:'high',high:'low'})[pad.quality];refresh()};
$('graphics').onchange=()=>{pad.quality=$('graphics').value; refresh()};
$('weather').onclick=()=>{pad.rain=!pad.rain; refresh()};
$('clock').onclick=()=>{pad.skipTime=true};
$('mute').onclick=$('sound').onclick=()=>{pad.muted=!pad.muted;refresh()};
if(!document.fullscreenEnabled)$('full').hidden=true;
$('full').onclick=()=>{if(!document.fullscreenElement)document.documentElement.requestFullscreen().catch(()=>{});else document.exitFullscreen()};
document.addEventListener('keydown',e=>{
  if(e.repeat)return;
  if(pad.touch && ['KeyW','KeyD','KeyS','KeyA','KeyE'].includes(e.code)){pad.touch=false;release();refresh()}
  if(e.code==='KeyP'&&playing&&!pad.result){e.preventDefault();info.open?back():menu()}
  if(!playing && !info.open && (e.code==='Enter'||e.code==='Space')&&e.target.tagName!=='BUTTON'){e.preventDefault();play()}
},true);
document.addEventListener('visibilitychange',()=>{if(document.hidden&&playing&&!pad.result)menu()});
window.addEventListener('blur',release);
window.addEventListener('pointerdown',e=>{
  if(e.pointerType==='touch' && !pad.touch){pad.touch=true;refresh()}
  if(!playing||pad.paused||pad.result||e.pointerType!=='touch'||e.target!==canvas)return;
  look={id:e.pointerId,x:e.clientX,y:e.clientY};
},true);
window.addEventListener('pointermove',e=>{
  if(!look||look.id!==e.pointerId)return;
  pad.dx+=e.clientX-look.x;pad.dy+=e.clientY-look.y;look.x=e.clientX;look.y=e.clientY;
});
window.addEventListener('pointerup',e=>{if(look&&look.id===e.pointerId)look=null});
for(const id of controls){
  const el=$(id);
  el.onpointerdown=e=>{
    e.preventDefault();el.setPointerCapture(e.pointerId);pressed.add(id);
    if(id==='action'&&!pad.inCar)pad.jump=true;
    if(id==='aux'&&pad.inCar)pad.recover=true;
    update();
  };
  el.onpointerup=el.onpointercancel=el.onlostpointercapture=()=>{pressed.delete(id);update()};
}
$('enter').onclick=()=>{if($('enter').textContent==='Restart')pad.restart=true;else pad.enter=true};
refresh();
function fail(e){
  failure=true;
  $('playlabel').textContent='Retry';
  $('home').hidden=false;
  $('tools').hidden=true;
  $('status').textContent=String(e.message||e);
  $('meter').hidden=true;
  console.error(e);
}
async function boot(){
  if(typeof Engine==='undefined')throw Error('Engine download failed. Click Retry or use Download game.');
  $('meter').hidden=false;
  if(requested)play();
  const missing=Engine.getMissingFeatures({threads:false});
  if(missing.length)throw Error('Enable WebGL 2 in a recent browser. Missing '+missing.join(', '));
  const engine=new Engine(window.ncConfig);
  await engine.startGame({canvas,focusCanvas:false,onProgress:(n,total)=>{
    const pct=total?Math.min(99,Math.floor(100*n/total)):0;
    $('progress').style.width=pct+'%';
    $('status').textContent=pct>=98?'Starting the engine…':'Loading the waterfront   '+pct+'%';
  }});
  const timer=setInterval(()=>{
    if(!pad.ready)return;
    document.title='NEON COAST • '+(relay?'Midnight Relay':'Last Flight');
    clearInterval(timer);
    $('meter').hidden=true;
    $('status').textContent=pad.touch&&innerWidth<innerHeight?'Turn sideways for touch controls.':(relay?'Ready to drive. Choose Play or press Enter.':(pad.touch?'Play, then tap ENTER by the Vela GT.':'Play, then press E to collect the Vela GT.'));
    if(requested)play();
    let prior='';
    setInterval(()=>{
      const state=[pad.muted,pad.inCar,pad.stage,pad.touch,pad.paused,pad.quality,pad.period,pad.rain,pad.result].join();
      if(prior!==state){prior=state;refresh()}
    },140);
  },100);
}
const slowLoad=setTimeout(()=>{
  if(!pad.ready&&!failure)$('status').textContent='Still loading. If it stalls, reload or choose Download game.';
},35000);
canvas.addEventListener('webglcontextlost',()=>fail(Error('Graphics interrupted. Click Retry to reload.')));
boot().catch(fail);
