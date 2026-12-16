// Momo, NullRoot's companion, on the website. Her art, sounds and many of her lines are the ones the shell uses.
// A page starts her with  momo = Momo({ ...what she may do here })  and she lives in its corner.
const Momo=(can={})=>{
const pick=a=>a[Math.random()*a.length|0],clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),calm=matchMedia("(prefers-reduced-motion:reduce)");
const mem={get(k,d){try{return JSON.parse(localStorage.getItem("nr-momo-"+k))??d}catch{return d}},set(k,v){try{localStorage.setItem("nr-momo-"+k,JSON.stringify(v))}catch{}}};
let lang=mem.get("lang",null)??((navigator.languages??[navigator.language]).some(l=>/^hi|-IN$/i.test(l))?"hi":"en");
const T=(en,hi,l=lang)=>l==="hi"?hi:en;

// ── her lines: [English, Hinglish] ──
const LINES={
 hello:[["Hi, I'm Momo! Pick me up, pat my head, or ask me something.","Hi, main Momo! Mujhe utha lo, sir sehla do, ya kuch pooch lo."]],
 back:[["Oh, you're back! The desktop just got interesting again.","Ohooo, wapas aa gaye! Desktop ab phir interesting hoga."],["There you are. I was talking to the wallpaper.","Kahan gaye the? Main yahan wallpaper se baatein kar rahi thi."],["I was right here. A little dramatic, yes. So what?","Main yahin thi. Haan, thodi dramatic hoon. Toh kya hua?"]],
 held:[["Why am I in the air? Don't you have work to do?","Mujhe uthaya kyun? Koi kaam-dhaam nahi hai kya?"],["Careful! I'm fragile software.","Arre aaram se! Main fragile software hoon. 🥹"],["So now I'm your cursor-controlled employee?","Achha, ab main cursor-controlled employee hoon?"],["Put me down, my shift is over.","Neeche rakh do, meri shift khatam ho gayi."]],
 shake:[["WHAT DID I DO?! 💀","MAINE KYA GALTI KAR DI?! 💀"],["Shaking me doesn't unlock extra features!","Mujhe shake karne se extra features unlock nahi honge!"],["One second… my soul is still loading.","Ek second… meri soul abhi loading mein hai."],["The processor inside me is resigning. 😭","Mere andar ka processor resignation de raha hai. 😭"]],
 fall:[["Was the parachute optional, or did you forget it?","Parachute optional tha ya bhool gaye?"],["HEY! Ask for landing permission first!","OYE! Landing ki permission toh le lete!"],["I thought it was a promotion. It was free fall. 💀","Mujhe laga promotion mila, ye toh free fall nikla. 💀"],["Safe landing! Now land that pending work too.","Safe landing! Ab apna pending kaam bhi land karwa do."]],
 perch:[["Nice view from up here.","Yahan se view badhiya hai."],["This window is mine now.","Ye window ab meri hai."]],
 drop:[["Hey! My window!","Arre! Meri window!"],["I was standing on that!","Main uspe khadi thi!"]],
 idle:[["I'm only pixels, and still more active than you.","Main toh pixel hoon, phir bhi tumse zyada active hoon."],["So many tabs open. Are you reading the whole internet?","Itne tabs khol rakhe hain, poori internet padh rahe ho kya?"],["One virtual headpat would make my day.","Ek virtual headpat mil jaata toh din ban jaata. 🥹"],["You work. I'll do the professional supervising.","Tum kaam karo, main professional supervision kar rahi hoon."],["Very productive today: 0 bugs made so far!","Aaj main bahut productive hoon. Abhi tak 0 bugs banaye!"],["Is your project called Final, Final2 or Final_REAL_FINAL?","Project ka naam Final hai, Final2 hai, ya Final_REAL_FINAL?"],["Commit message: “fixed stuff”. Wow, what documentation! 💀","Commit message: “fixed stuff”. Wah, kya documentation hai! 💀"]],
 pat:[["Hehe. Again!","Hehe. Phir se!"],["So much love? I'm melting. 🥹","Itna pyaar? Main toh pighal gayi. 🥹"],["You're the best. ♡","Tum best ho. ♡"]],
 copy:[["Good choice! See you on your desktop. ♡","Badhiya choice! Ab tumhare desktop pe milte hain. ♡"]],
 photo:[["Is that yours? It suits the whole place.","Ye tumhari photo hai? Sab pe jach rahi hai."]],
 night:[["Cosy. My favourite.","Cozy. Mera favourite."]],day:[["Good morning, everything!","Good morning, sabko!"]],battleground:[["Who's dropping in first?","Pehle kaun utrega?"]],tactical:[["Operation: look busy.","Operation: busy dikho."]],fortress:[["A castle! Where's my crown?","Mahal! Mera taaj kahan hai?"]],clay:[["Warm, like fresh chai.","Garam, jaise taazi chai."]],cyber:[["I'm in. (I typed nothing.)","I'm in. (Maine kuch type nahi kiya.)"]],developer:[["Looks serious. Press Ctrl + S anyway.","Serious lag raha hai. Phir bhi Ctrl + S daba do."]]};
const line=k=>T(...pick(LINES[k]));

// ── the parts ──
const css=document.createElement("style");css.textContent=`
.momo{position:fixed;left:0;top:0;z-index:19;width:var(--mw);height:calc(var(--mw)*1.5);padding:0;border:0;background:none;cursor:grab;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;outline:0;transition:transform .55s cubic-bezier(.3,1.35,.5,1),clip-path .4s}
.momo.free{transition:none}.momo.held{cursor:grabbing}.momo[hidden],.momo-say[hidden],.momo-chat[hidden]{display:none}
.momo span{position:absolute;inset:0;transform-origin:50% 12%;transition:rotate .18s}.momo span span{animation:momo-bob 4.2s ease-in-out infinite;transform-origin:50% 98%}
.momo.hop span span{animation:momo-hop .52s}.momo.land span span{animation:momo-land .42s}
.momo img{position:absolute;inset:0;width:100%;height:100%;opacity:0;pointer-events:none;border-radius:0}.momo img.on{opacity:1}.momo:focus-visible img.on{filter:drop-shadow(0 0 3px var(--pri)) drop-shadow(0 0 3px var(--pri))}
@keyframes momo-bob{50%{translate:0 -3px}}@keyframes momo-hop{30%{translate:0 -14px}65%{translate:0 0}80%{translate:0 -4px}}@keyframes momo-land{25%{scale:1.1 .88}60%{scale:.97 1.04}}
.momo-say{position:fixed;left:0;top:0;z-index:21;max-width:min(270px,calc(100vw - 24px));padding:11px 16px;border-radius:20px;background:var(--pc);color:var(--onpc);font:500 15px/1.4 "Google Sans Flex",system-ui,sans-serif;pointer-events:none;width:max-content}
.momo-chat{position:fixed;right:16px;z-index:24;width:min(370px,calc(100vw - 20px));display:flex;flex-direction:column;border-radius:28px;background:var(--bg);border:2px solid var(--pri);color:var(--ink);font:400 15px/1.45 "Google Sans Flex",system-ui,sans-serif;overflow:hidden}
.momo-chat header{all:unset;display:flex;align-items:center;gap:4px;padding:8px 8px 4px 20px}.momo-chat header b{flex:1 0 auto;font-size:18px;font-weight:700}
.momo-chat button{font:inherit;color:inherit;background:none;border:0;min-height:40px;padding:0 13px;border-radius:20px;cursor:pointer;font-weight:600;font-size:14px}.momo-chat header button{padding:0 9px;flex:none;white-space:nowrap}.momo-chat header [data-x=close]{width:40px}.momo-chat button:hover{background:var(--high)}.momo-chat :focus-visible{outline:2px solid var(--pri);outline-offset:-2px}
.momo-log{flex:1;overflow:auto;overscroll-behavior:contain;padding:6px 14px;display:flex;flex-direction:column;gap:8px;scrollbar-width:thin;scrollbar-color:var(--line) transparent}
.momo-log p{margin:0;max-width:86%;padding:9px 15px;border-radius:20px;background:var(--high);overflow-wrap:anywhere;white-space:pre-line;user-select:text;-webkit-user-select:text}.momo-log p:first-child{margin-top:auto}.momo-log .me{align-self:flex-end;background:var(--pri);color:var(--onpri)}.momo-log a{color:inherit;font-weight:650}
.momo-ask{display:flex;gap:6px;overflow-x:auto;padding:8px 14px;scrollbar-width:none;flex:none}.momo-chat .momo-ask button{border:1.5px solid var(--line);white-space:nowrap;flex:none}
.momo-chat form{display:flex;gap:8px;padding:2px 12px 12px;margin:0;flex:none}.momo-chat input{flex:1;min-width:0;height:48px;border:0;border-radius:24px;padding:0 18px;background:var(--high);color:var(--ink);font:inherit;font-size:16px}.momo-chat form button{width:48px;height:48px;border-radius:24px;padding:0;background:var(--pri);color:var(--onpri);display:grid;place-items:center}.momo-chat form button:hover{background:var(--pri)}.momo-chat form svg{width:22px;fill:none;stroke:currentColor;stroke-width:2.5;stroke-linecap:round;stroke-linejoin:round}
@media(max-width:350px){.momo-chat header [data-x=snd]{display:none}}
@media(prefers-reduced-motion:reduce){.momo,.momo span,.momo span span{animation:none!important;transition:none!important}}`;
document.head.append(css);
const home=can.mount??document.body,mk=(t,c)=>{const e=document.createElement(t);e.className=c;return e};
const el=mk("button","momo"),said=mk("div","momo-say"),box=mk("div","momo-chat");
el.type="button";el.innerHTML="<span><span></span></span>";said.hidden=box.hidden=true;said.setAttribute("role","status");box.setAttribute("role","dialog");box.setAttribute("aria-label","Momo");
box.innerHTML=`<header><b>Momo</b><button type="button" data-x="snd"></button><button type="button" data-x="lang"></button><button type="button" data-x="hide"></button><button type="button" data-x="close" aria-label="Close">✕</button></header><div class="momo-log" role="log"></div><div class="momo-ask"></div><form><input autocomplete="off" maxlength="160"><button aria-label="Send"><svg viewBox="0 0 24 24"><path d="M12 19V5M5 12l7-7 7 7"/></svg></button></form>`;
home.append(el,said,box);
const tilt=el.firstChild,body=tilt.firstChild,log=box.querySelector(".momo-log"),asks=box.querySelector(".momo-ask"),inp=box.querySelector("input");
const FACES=["idle","idle-blink","happy","curious","affectionate","pout","sleepy"],img={};
const load=f=>{if(img[f])return;const i=new Image;i.alt="";i.draggable=false;i.src=`assets/momo/${f}.webp`;img[f]=i;body.append(i)};
load("idle");img.idle.className="on";const rest=()=>{const h=new Date().getHours();return h>=1&&h<5?"sleepy":"idle"};
let face="idle",faceT;const wear=f=>{load(f);const on=img[f],go=()=>{if(face===f)for(const k in img)img[k].className=k===f?"on":""};face=f;on.complete?go():on.onload=go};
const react=(f,ms=2200)=>{clearTimeout(faceT);if(f!==face){wear(f);bump("hop")}faceT=setTimeout(()=>wear(hover?"curious":rest()),ms)};
const bump=c=>{el.classList.remove("hop","land");void el.offsetWidth;el.classList.add(c)};body.addEventListener("animationend",()=>el.classList.remove("hop","land"));
let hover=false;setTimeout(()=>{FACES.forEach(load);wear(rest())},1500);
(function blink(){setTimeout(()=>{if(face==="idle"&&!calm.matches&&img["idle-blink"]?.complete){wear("idle-blink");setTimeout(()=>face==="idle-blink"&&wear("idle"),140)}blink()},2600+Math.random()*3000)})();

const snd={};let loud=mem.get("sound",false);const play=n=>{if(!loud)return;(snd[n]??=new Audio(`assets/momo/${n}.mp3`)).currentTime=0;snd[n].volume=.5;snd[n].play().catch(()=>{})};

// ── where she is: home (peeking), chat (behind the chat box), stand, held, fall ──
let st="home",x=0,y=0,hx=mem.get("x",1),on=null,w=132,raf=0,goHome,off=mem.get("hidden",false),gone=false;
const H=()=>w*1.5,base=()=>can.base?.()??0,bottom=()=>innerHeight-base();
const floors=()=>[...can.floors?.()??[],{id:null,x:-1e4,w:2e4,y:innerHeight}].filter(f=>f.id===null||f.y>H()+12);
const put=(cut=0)=>{el.style.transform=`translate(${x}px,${y}px)`;el.style.clipPath=`inset(-60px -60px ${cut>0?cut:-40}px -60px)`;if(!said.hidden)bubble()};
const bubble=()=>{const b=said.getBoundingClientRect(),bx=clamp(x+w/2-b.width/2,12,innerWidth-b.width-12),by=y-b.height-6;said.style.transform=`translate(${bx}px,${by>6?by:Math.min(y+H()+6,innerHeight-b.height-8)}px)`};
const settle=()=>{if(off||gone)return;w=innerWidth<820?92:132;el.style.setProperty("--mw",w+"px");
  if(st==="held"||st==="fall")return;el.classList.remove("free");
  if(st==="chat"){const vv=window.visualViewport,kb=vv?Math.max(0,innerHeight-vv.height-vv.offsetTop):0,b=Math.max(innerWidth<820?10:16,base())+0,bt=kb>80?kb+8:b,h=Math.min(430,innerHeight-bt-H()*.5-50);box.style.bottom=bt+"px";box.style.height=Math.max(190,h)+"px";const r=box.getBoundingClientRect();x=r.right-w-18;y=r.top-H()*.49;put(H()*.51);return}
  if(st==="stand"){const f=on===null?floors().at(-1):floors().find(f=>f.id===on);if(!f||x+w/2<f.x||x+w/2>f.x+f.w){say(line("drop"),"pout");return fall(0,0)}x=clamp(x,0,innerWidth-w);y=f.y-H()*.985;put();return}
  x=clamp(hx*innerWidth-w/2,6,innerWidth-w-(innerWidth<820?18:22));y=bottom()-H()*.47;put(H()*.53)};
const toHome=()=>{clearTimeout(goHome);if(st==="chat"||st==="held"||st==="fall")return;hx=(x+w/2)/innerWidth;if(hx>.85)hx=1;mem.set("x",hx);st="home";settle()};
const fall=(vx,vy)=>{cancelAnimationFrame(raf);st="fall";el.classList.add("free");const from=y;let t0=performance.now(),hits=0;
  const step=t=>{const d=Math.min(.032,(t-t0)/1000);t0=t;const feet=y+H()*.985;vy+=2600*d;x+=vx*d;y+=vy*d;if(x<0||x>innerWidth-w){x=clamp(x,0,innerWidth-w);vx*=-.5}
    const now=y+H()*.985,f=vy>0&&floors().filter(f=>x+w/2>=f.x&&x+w/2<=f.x+f.w&&feet<=f.y+6&&now>=f.y).sort((a,b)=>a.y-b.y)[0];
    if(f){y=f.y-H()*.985;if(vy>700&&hits<2&&!calm.matches){hits++;vy*=-.28;vx*=.5}else{st="stand";on=f.id;tilt.style.rotate="";put();bump("land");
      if(f.y-from>innerHeight*.5+H())say(line("fall"),"pout",3200);else if(on!==null)say(line("perch"),"happy");
      clearTimeout(goHome);if(on===null)goHome=setTimeout(toHome,9000);return}}
    put();raf=requestAnimationFrame(step)};raf=requestAnimationFrame(step)};

// ── talking ──
let hush,lastSay=0;
const say=(t,f,ms)=>{if(!t||off||gone)return;said.textContent=t;said.hidden=false;bubble();lastSay=Date.now();if(f)react(f,Math.max(2200,ms??0));clearTimeout(hush);hush=setTimeout(()=>said.hidden=true,ms??Math.min(8000,2400+t.length*55))};
const pat=()=>{const n=mem.get("pats",0)+1;mem.set("pats",n);react("affectionate",2400);play("headpat");if(n%10===0)say(T(`Hehe, ${n} headpats! You're the best. ♡`,`Hehe, ${n} headpats! Tum best ho. ♡`));else if(n===1||Math.random()<.45)say(line("pat"))};

// ── touching her: click to talk, drag to carry, stroke her head to pat ──
let press=null,moved=false,rub={d:0,n:0,x:0,t:0};
el.onpointerenter=e=>{hover=true;if(face==="idle"||face==="idle-blink")wear("curious")};el.onpointerleave=()=>{hover=false;if(face==="curious")wear(rest())};
el.onpointerdown=e=>{if(e.button)return;moved=false;press={dx:e.clientX-x,dy:e.clientY-y,sx:e.clientX,sy:e.clientY,px:e.clientX,py:e.clientY,t:e.timeStamp,vx:0,vy:0,dir:0,turns:0,tt:0};el.setPointerCapture(e.pointerId)};
el.onpointermove=e=>{
  if(!press){const d=Math.sign(e.clientX-rub.x);if(e.timeStamp-rub.t>700)rub.n=0;if(Math.abs(e.clientX-rub.x)>7){if(d!==rub.d)rub.n++;rub.d=d;rub.x=e.clientX;rub.t=e.timeStamp;if(rub.n>=4&&e.clientY-y<H()*.45){rub.n=0;pat()}}return}
  const p=press;if(!moved){if(Math.hypot(e.clientX-p.sx,e.clientY-p.sy)<7)return;moved=true;if(st==="chat")shut(true);cancelAnimationFrame(raf);clearTimeout(goHome);st="held";el.classList.add("free","held");p.dx=clamp(p.dx,w*.2,w*.8);p.dy=clamp(p.dy,H()*.05,H()*.4);say(line("held"),"curious");play("pop")}
  const dt=Math.max(8,e.timeStamp-p.t)/1000,vx=(e.clientX-p.px)/dt,d=Math.sign(vx);p.vx=p.vx*.5+vx*.5;p.vy=p.vy*.5+(e.clientY-p.py)/dt*.5;
  if(Math.abs(vx)>350&&d!==p.dir){p.turns=e.timeStamp-p.tt<450?p.turns+1:1;p.tt=e.timeStamp;p.dir=d;if(p.turns===6){say(line("shake"),"pout",3000);play("pout")}}
  p.px=e.clientX;p.py=e.clientY;p.t=e.timeStamp;x=e.clientX-p.dx;y=e.clientY-p.dy;if(!calm.matches)tilt.style.rotate=clamp(p.vx*.025,-24,24)+"deg";put()};
el.onpointerup=el.onpointercancel=e=>{const p=press;press=null;if(!p||!moved)return;el.classList.remove("held");tilt.style.rotate="";const still=e.timeStamp-p.t>90;fall(still?0:clamp(p.vx,-1500,1500)*.7,still?0:clamp(p.vy,-1500,900)*.7)};
el.onclick=()=>{if(moved){moved=false;return}play("pop");st==="chat"?shut():chat()};el.oncontextmenu=e=>{e.preventDefault();pat()};

// ── the chat ──
const post=(t,me,link)=>{const p=document.createElement("p");if(me)p.className="me";p.textContent=t;if(link){p.append(" ");const a=document.createElement("a");a.href=link[1];a.textContent=link[0];p.append(a)}log.append(p);while(log.children.length>60)log.firstChild.remove();log.scrollTop=log.scrollHeight};
const label=()=>{const b=k=>box.querySelector(`[data-x=${k}]`);b("snd").textContent=T("Sound ","Sound ")+(loud?"on":"off");b("lang").textContent=lang==="hi"?"English":"Hinglish";b("hide").textContent=T("Hide","Chhupao");b("hide").setAttribute("aria-label",T("Hide Momo","Momo ko chhupao"));inp.placeholder=T("Ask Momo something","Momo se kuch bolo");inp.setAttribute("aria-label",inp.placeholder);el.setAttribute("aria-label",T("Momo, NullRoot's companion. Open the chat","Momo. Chat kholo"));
  asks.innerHTML="";for(const q of [T("What can you do?","Kya kar sakti ho?"),...(can.theme?["Fortress theme"]:[]),T("Headpat","Headpat"),T("5 min timer","5 min timer"),...(can.open?[T("Open settings","Settings kholo")]:[]),...(can.night?["Night light"]:[]),T("Tell me a joke","Joke sunao"),T("How do I install it?","Install kaise karu?")]){const b=document.createElement("button");b.type="button";b.textContent=q;b.onclick=()=>ask(q);asks.append(b)}};
const chat=()=>{if(off){off=false;mem.set("hidden",false);el.hidden=false}cancelAnimationFrame(raf);clearTimeout(goHome);tilt.style.rotate="";said.hidden=true;st="chat";box.hidden=false;if(!log.children.length)post(T("Hi! Tell me what you need, or pick something below.","Bolo na, kya karna hai? Ya neeche se kuch chuno. 😊"));settle();react("happy");if(!matchMedia("(pointer:coarse)").matches)inp.focus({preventScroll:true})};
const shut=keep=>{if(box.hidden)return;const had=box.contains(document.activeElement);box.hidden=true;st="home";hx=1;if(!keep)settle();if(had)el.focus({preventScroll:true})};
const hide=()=>{shut(true);off=true;mem.set("hidden",true);el.hidden=said.hidden=true};
box.onkeydown=e=>{if(e.key==="Escape"){e.stopPropagation();shut()}};
box.querySelector("header").onclick=e=>{const k=e.target.dataset.x;if(k==="close")shut();else if(k==="hide"){hide();can.hidden?.(T("Momo is away. Type momo to call her","Momo chali gayi. Bulane ke liye momo likho"))}else if(k==="snd"){loud=!loud;mem.set("sound",loud);label();play("happy")}else if(k==="lang"){lang=lang==="hi"?"en":"hi";mem.set("lang",lang);label();post(T("English it is.","Theek hai, Hinglish mein baat karte hain."))}};
box.querySelector("form").onsubmit=e=>{e.preventDefault();const t=inp.value.trim();inp.value="";if(t)ask(t)};

// ── understanding: short English or Hinglish, all of it right here in the browser ──
const addTodo=can.todo??(t=>{let l;try{l=JSON.parse(localStorage.getItem("nr-todo"))}catch{}l=Array.isArray(l)?l:[];try{localStorage.setItem("nr-todo",JSON.stringify([...l,[t,0]].slice(-5)))}catch{}});
let timers=[];const span=ms=>{const m=Math.round(ms/60000);return ms<60000?Math.max(1,Math.round(ms/1000))+" sec":m<60?m+" min":Math.floor(m/60)+" h"+(m%60?" "+m%60+" min":"")};
const start=(ms,what,l)=>{const t={at:Date.now()+ms,what};t.id=setTimeout(()=>{timers=timers.filter(v=>v!==t);const m=what?T("Reminder: ","Yaad dila rahi hoon: ",l)+what:T("Time's up! Stretch, or sip some water?","Time ho gaya! Thoda stretch karo ya paani piyo? 🌸",l);if(box.hidden)say(m,"happy",9000);else{post(m);react("happy",5000)}can.notify?.(what||T("Time's up","Time ho gaya",l));play("timer-complete")},ms);timers.push(t)};
const HI=/\b(kya|hai|hain|karo|kardo|karu|kar|kaise|kaisi|mujhe|yaad|baje|laga|lagao|kholo|khol|band|chalu|bhai|sunao|batao|kitna|kitni|ho|mein|ko|naam|kaun|nahi|accha|acha|dilana|baad)\b/;
const off_=t=>/\b(off|band|hatao|stop|disable)\b/.test(t);
const think=(raw,l)=>{const t=raw.toLowerCase().replace(/[?!.।]+$/,"").trim(),S=(en,hi,f="happy",link)=>({t:T(en,hi,l),f,link}),has=r=>r.test(t),num=()=>{const m=/\d+/.exec(t);return m?+m[0]:NaN};
  const demo=()=>S("That one works on the demo desktop.","Ye demo desktop pe chalta hai.","curious",[T("Open it","Kholo",l),"try.html"]);
  const s=typeof sum==="function"&&sum(t.replace(/^(calc|calculate|what is|what's)\s+/,"").replace(/\s*(kitna hota hai|kitna hai|=)$/,"").replace(/x/g,"*"));if(s!==undefined&&s!==false)return S(s+".",s+" hota hai.");
  // timers and reminders
  if(has(/(stop|cancel|band|hatao).*(timer|reminder|focus)|(timer|reminder|focus).*(stop|cancel|band|hatao|off)/)){const n=timers.length;timers.forEach(v=>clearTimeout(v.id));timers=[];return n?S("Stopped.","Band kar diya."):S("Nothing is running.","Koi timer nahi chal raha.","curious")}
  if(has(/(how long|time left|kitna (time|bacha)|timer.*(left|bacha))/))return timers.length?S(timers.map(v=>span(v.at-Date.now())+" left"+(v.what?": "+v.what:"")).join("\n"),timers.map(v=>span(v.at-Date.now())+" bacha hai"+(v.what?": "+v.what:"")).join("\n")):S("No timer is running.","Koi timer nahi chal raha.","curious");
  const d=/\b(?:in\s+|for\s+)?(\d+(?:\.\d+)?)\s*(s|secs?|seconds?|m|mins?|minutes?|h|hrs?|hours?|ghant[aeo])\b(?:\s*(?:baad|me|mein|ka|ke))?/.exec(t),rem=has(/\b(remind|reminder|yaad|task|to-?do)\b/);
  const clock=!d&&rem&&/\b(?:at\s+(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm)?|(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm|baje))\b/.exec(t);
  const what=()=>{let q=t;for(const m of [d,clock])if(m)q=q.replace(m[0]," ");return q.replace(/\b(please|bro|bhai|remind me (to|about)?|remind|reminder|set an?|set|add( an?)? ?(task|to-?do|reminder)( to)?|task|to-?do|mujhe|yaad (dilana|dila dena|dila do|dilao|dila)|yaad|ke liye|ka|laga do|lagao|timer|start)\b/g," ").replace(/\s+/g," ").trim().replace(/^(to|ki|ko)\s+|\s+(ko|ka)$/g,"")};
  if(d&&(rem||has(/timer|focus|alarm|pomodoro/)||d[0].trim()===t)||(has(/\b(focus|pomodoro)\b/)&&!d)){const ms=d?d[1]*(d[2][0]==="s"?1e3:d[2][0]==="m"?6e4:36e5):15e5;if(!(ms>0&&ms<=864e5))return S("Anything up to 24 hours.","24 ghante tak ka laga sakti hoon.","curious");const q=rem?what():"";start(ms,q,l);return S(`${span(ms)}${q?", then I'll remind you: "+q:", starting now"}. Keep this tab open.`,`${span(ms)}${q?" baad yaad dila dungi: "+q:" ka timer shuru"}. Ye tab khula rakhna.`)}
  if(clock){let h=+(clock[1]??clock[4]),m=+(clock[2]??clock[5]??0),a=clock[3]??clock[6];if(h<24&&m<60){const n=new Date,c=new Date;if(a==="pm"&&h<12)h+=12;if(a==="am"&&h===12)h=0;c.setHours(h,m,0,0);const bare=!/am|pm/.test(a??"");if(bare&&h>0&&h<7){h+=12;c.setHours(h,m,0,0)}const half=bare&&h>6&&h<=12;while(c<=n)c.setTime(+c+(half?432e5:864e5));const q=what(),at=c.toLocaleTimeString("en",{hour:"numeric",minute:"2-digit"});start(c-n,q,l);return S(`I'll remind you at ${at}${q?": "+q:""}. Keep this tab open.`,`${at} pe yaad dila dungi${q?": "+q:""}. Ye tab khula rakhna.`)}}
  if(rem){const q=what();if(!q)return S("Remind you of what? Like: remind me to stretch in 10 min","Kya yaad dilana hai? Jaise: 10 min baad paani peena yaad dilana","curious");addTodo(q);return S(`On your to-do list: ${q}`,`To-do mein likh diya: ${q}`)}
  // things she does to the desktop
  if(has(/night ?light|warm screen/)){if(!can.night)return demo();const v=off_(t)?false:has(/\bon\b|chalu/)?true:null,r=can.night(v);return r?S("Night light is on. Easier on the eyes.","Night light on. Aankhon ko aaram."):S("Night light is off.","Night light band.")}
  if(has(/\bdark\b|\blight mode\b|\blight\b$/)&&!has(/theme/)){if(!can.dark)return demo();const v=has(/\bdark\b/)&&!off_(t);can.dark(v);return v?S("Dark it is.","Dark kar diya."):S("Light it is.","Light kar diya.")}
  if(has(/silent|do not disturb|\bdnd\b/)){if(!can.silent)return demo();const r=can.silent(off_(t)?false:true);return r?S("Shh. No pop-ups.","Shh. Ab koi pop-up nahi."):S("Pop-ups are back.","Pop-ups wapas aa gaye.")}
  if(has(/volume|awaaz|awaz|brightness|chamak/)){const b=has(/brightness|chamak/),f=b?can.bright:can.volume,n=has(/mute/)?0:num();if(!f)return demo();if(!(n>=0&&n<=100))return S(`Say a number, like “${b?"brightness":"volume"} 40”.`,`Number bolo, jaise “${b?"brightness":"volume"} 40”.`,"curious");f(n);return S(`${b?"Brightness":"Volume"} ${n}. This one is only for show here.`,`${b?"Brightness":"Volume"} ${n}. Yahan ye sirf dikhane ke liye hai.`)}
  if(has(/\bgaps?\b/)&&can.gaps){const n=num();if(!(n>=0&&n<=40))return S("Gaps go from 0 to 40.","Gaps 0 se 40 tak hote hain.","curious");can.gaps(n);return S("Gaps: "+n+".","Gaps "+n+" kar diye.")}
  if(has(/\b(photo|picture|tasveer|image)\b/)&&can.photo){can.photo();return S("Pick one. It never leaves your browser.","Ek chuno. Wo tumhare browser se bahar nahi jaati.")}
  if(can.theme){const ks=Object.keys(NAMES),k=ks.find(k=>new RegExp("\\b"+k+"\\b").test(t));if(k&&(!/^(day|night|developer)$/.test(k)||has(/theme|wallpaper|lagao|laga|kar/)||t===k)){can.theme(k);return S(NAMES[k]+". "+LINES[k][0][0],NAMES[k]+". "+LINES[k][0][1])}if(has(/theme|wallpaper|random|surprise/)){if(has(/random|surprise|koi|change|badal|any/)){const r=pick(ks);can.theme(r);return S(NAMES[r]+"!",NAMES[r]+"!")}if(can.open&&has(/open|khol/)){can.open("walls");return S("Themes are open.","Themes khol diye.")}return S("Which one? "+Object.values(NAMES).join(", ")+".","Kaunsi? "+Object.values(NAMES).join(", ")+".","curious")}}
  if(has(/\b(lite|developer|normal)\b/)&&has(/mode/)&&can.mode){const m=/lite|developer|normal/.exec(t)[0];can.mode(m);return S(m[0].toUpperCase()+m.slice(1)+" mode.",m[0].toUpperCase()+m.slice(1)+" mode laga diya.")}
  if(has(/\block\b/)){if(!can.lock)return demo();setTimeout(can.lock,900);return S("Locking. Any password opens it.","Lock kar rahi hoon. Koi bhi password chalega.")}
  if(has(/install|download|setup/)){can.install?.();return S("Two commands on Arch Linux. Here they are.","Arch Linux pe bas do commands. Ye rahe.")}
  if(has(/github|source|code kahan/))return S("Everything is open:","Sab kuch open hai:","happy",["GitHub","https://github.com/prabhu-mishra/NullRoot-Shell"]);
  const app=[["settings",/settings?\b/],["terminal",/terminal/],["notes",/notes?\b/],["walls",/wallpapers?|themes/]].find(a=>a[1].test(t));
  if(app&&has(/open|khol|show|dikha|start/)||app&&t.split(" ").length===1){if(!can.open)return demo();can.open(app[0]);return S("Opened.","Khol diya.")}
  if(has(/\b(try|demo|desktop)\b/)&&!can.open)return S("It runs right here in your browser.","Ye yahin browser mein chalta hai.","happy",[T("Open the desktop","Desktop kholo",l),"try.html"]);
  // just talking
  if(has(/head ?pat|\bpat\b|sehla|pyaar|cute|love you|i love/)){pat();return S("Hehe. ♡","Hehe. ♡","affectionate")}
  if(has(/what can you|kya kar sakt|\bhelp\b|madad/))return S("Try “fortress theme”, “remind me to stretch in 10 min”, “18*24”"+(can.open?", “night light”, “open notes”, “lock”":"")+" or just a headpat. You can also pick me up and put me somewhere"+(can.floors?", even on top of a window":"")+".","Bolo “fortress theme”, “10 min baad paani peena yaad dilana”, “18*24”"+(can.open?", “night light”, “notes kholo”, “lock”":"")+", ya bas headpat do. Mujhe utha ke kahin bhi rakh sakte ho"+(can.floors?", window ke upar bhi":"")+".","curious");
  if(has(/who (are|r) (you|u)|kaun (ho|hai)|your name|naam kya|tum kaun/))return S("I'm Momo. I live in NullRoot, remind people of things and supervise professionally.","Main Momo. NullRoot mein rehti hoon, cheezein yaad dilati hoon aur professional supervision karti hoon.");
  if(has(/\b(ai|chatgpt|robot|bot|claude)\b/))return S("Here I follow simple rules, and nothing you type leaves this page. On the real desktop you can add an AI to me if you like.","Yahan main simple rules pe chalti hoon, tumhari baat is page se bahar nahi jaati. Asli desktop pe chaho to mujhme AI jod sakte ho.");
  if(has(/joke|chutkula|bore|bored|funny|kuch bolo/)){const j=pick(LINES.idle);return S(j[0],j[1])}
  if(has(/weather|mausam/))return S("I can't see outside from a web page. On the real desktop I can.","Web page se bahar ka mausam nahi dikhta. Asli desktop pe bata deti hoon.","curious");
  if(has(/\b(time|samay|baj)\b|date|tareekh|aaj kya/)){const n=new Date;return S(n.toLocaleString("en",{weekday:"long",day:"numeric",month:"long",hour:"numeric",minute:"2-digit"})+".",n.toLocaleString("en",{weekday:"long",day:"numeric",month:"long",hour:"numeric",minute:"2-digit"})+".")}
  if(has(/how are you|kais[ei] ho|kya haal/))return S("Zero bugs today. So, great!","Aaj 0 bugs. Yaani ekdum mast!");
  if(has(/thank|shukriya|dhanyavad/))return S("Anytime. ♡","Kabhi bhi. ♡","affectionate");
  if(has(/good night|\bbye\b|so ja|sleep|alvida/)){setTimeout(()=>shut(),1600);return S("Good night. I'll be in my corner.","Good night. Main apne kone mein hoon.","sleepy")}
  if(has(/^(hi+|hello+|hey+|namaste|yo|hola|good (morning|evening|afternoon)|momo)\b/))return S("Hello! What shall we do?","Hello! Kya karein aaj?");
  const f=can.find?.(raw);if(f)return S(`That's in Settings: ${f}. I opened it for you.`,`Ye Settings mein hai: ${f}. Khol diya.`);
  return S("I didn't get that one. Ask “what can you do?” and I'll show you.","Hmm, ye samajh nahi aaya. 🥲 “Kya kar sakti ho” poocho, main bata dungi.","curious")};
const ask=q=>{post(q,true);const l=HI.test(q.toLowerCase())?"hi":lang;setTimeout(()=>{const r=think(q,l);post(r.t,false,r.link);react(r.f,2600)},260)};

// ── on her own, rarely ──
let chatter=0;setInterval(()=>{if(document.hidden||off||gone||st==="chat"||st==="held"||chatter>=3||can.quiet?.()||Date.now()-lastSay<8e4)return;chatter++;say(line("idle"),"happy")},2e4);
label();if(off)el.hidden=true;settle();addEventListener("resize",settle);window.visualViewport?.addEventListener("resize",()=>st==="chat"&&settle());
let seen;try{seen=sessionStorage.getItem("momo");sessionStorage.setItem("momo","1")}catch{}
if(!seen)setTimeout(()=>{if(st!=="home"||can.quiet?.())return;say(line(mem.get("met",false)?"back":"hello"),"happy",6500);mem.set("met",true)},can.wait??3500);
return{settle,chat,toggle:()=>off||box.hidden?chat():shut(),say,ask,
  note:k=>{if(st==="chat"||!Object.hasOwn(LINES,k)||can.quiet?.())return;setTimeout(()=>say(line(k),"happy"),700)},
  away:v=>{gone=v;if(v){shut(true);cancelAnimationFrame(raf);if(st==="held"||st==="fall")st="home";press=null;el.classList.remove("held")}el.hidden=v||off;said.hidden=true;settle()}}};
