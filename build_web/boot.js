(() => {
'use strict';
const byId = name=>document.getElementById(name);
const canvas=byId('canvas'), stage=byId('cover'), guide=byId('guide');
const offline=@@OFFLINE@@;
const config=@@CONFIG@@;
let currentScreen='', engine, watchdog, nextFrame=0;
const fit=()=>{
    const r=canvas.getBoundingClientRect();
    if(!r.width||!r.height)return;
    const dpr=Math.min(window.devicePixelRatio||1,3,2560/Math.max(r.width,r.height),Math.sqrt(3200000/(r.width*r.height)));
    const w=Math.max(1,Math.round(r.width*dpr)), h=Math.max(1,Math.round(r.height*dpr));
    if(canvas.width!==w)canvas.width=w;
    if(canvas.height!==h)canvas.height=h;
};
const resize=()=>{cancelAnimationFrame(nextFrame);nextFrame=requestAnimationFrame(fit)};
fit();
new ResizeObserver(resize).observe(canvas);
window.addEventListener('resize',resize);
window.visualViewport?.addEventListener('resize',resize);
const full=byId('full');
if(!document.fullscreenEnabled||!document.documentElement.requestFullscreen)full.hidden=true;
const toggleFullscreen=async()=>{
    try{
        if(document.fullscreenElement)await document.exitFullscreen();
        else await document.documentElement.requestFullscreen();
    }catch(e){console.warn(e)}
    canvas.focus({preventScroll:true});
};
full.addEventListener('click',toggleFullscreen);
document.addEventListener('fullscreenchange',()=>{
    const label=document.fullscreenElement?'전체 화면 종료':'전체 화면';
    full.setAttribute('aria-label',label);
    full.querySelector('span').textContent=label;
    resize();canvas.focus({preventScroll:true});
});
window.addEventListener('keydown',e=>{
    if(e.code==='F11'&&!full.hidden&&!guide.open){
        e.preventDefault();
        e.stopImmediatePropagation();
        if(!e.repeat)toggleFullscreen();
    }
},true);
canvas.addEventListener('pointerdown',()=>canvas.focus({preventScroll:true}));
const pause=()=>{
    if(currentScreen!=='play')return;
    for(const type of ['keydown','keyup'])canvas.dispatchEvent(new KeyboardEvent(type,{code:'KeyP',key:'p',keyCode:80,bubbles:true,cancelable:true}));
};
// Store the canvas as the native dialog's return target, including on Escape.
const focusGame=()=>canvas.focus({preventScroll:true});
byId('help').onclick=()=>{focusGame();pause();guide.showModal()};
byId('close').onclick=()=>{guide.close();focusGame()};
guide.onclose=()=>{if(!guide.open)focusGame()};
document.addEventListener('visibilitychange',()=>{if(document.hidden)pause();else resize()});
byId('retry').onclick=()=>location.reload();
const progress=(percent,label)=>{
    if(document.body.dataset.ready!=='0')return;
    byId('fill').style.width=percent+'%';
    byId('pct').textContent=percent+'%';
    byId('message').textContent=label;
};
const fail=(message,e)=>{
    clearTimeout(watchdog);
    document.body.dataset.ready='error';
    stage.hidden=false;
    byId('pct').hidden=true;
    byId('track').hidden=true;
    byId('message').textContent=message;
    byId('retry').hidden=false;
    if(e)console.error(e);
};
const ready=()=>{
    if(document.body.dataset.ready==='error')return;
    clearTimeout(watchdog);
    progress(100,'준비 완료');
    stage.hidden=true;
    document.body.dataset.ready='1';
    if(!guide.open)canvas.focus({preventScroll:true});
};
const onPrint=(...args)=>{
    const s=args.join(' ');
    if(s.startsWith('GOLMOK_SCREEN ')){
        const [name,id]=s.slice(14).trim().split(' ');
        currentScreen=name;
        document.body.dataset.screen=currentScreen;
        document.body.dataset.game=id;
    }else if(s.includes('GOLMOK_READY'))ready();
    else console.log(...args);
};
@@NOTEBOOK@@
// Start on the last used character files while the engine loads (models/parts.gd).
function earlyParts(){
    let names=['hair-Jin.res','kit-JinArt.res','kit-Jin2.res'];
    try{const saved=JSON.parse(localStorage.getItem('golmok:parts'));if(Array.isArray(saved)&&saved.length<=6)names=saved}catch{}
    window.golmokParts={};
    for(const name of names){
        if(typeof name!=='string' || !/^(kit|hair)-[A-Za-z0-9]+\.res$/.test(name))continue;
        fetch('parts/'+name).then(r=>r.ok?r.arrayBuffer():null).then(data=>{if(data)window.golmokParts[name]=data}).catch(()=>{});
    }
}
async function begin(){
    if(!offline&&location.protocol==='file:')return fail('이 폴더는 웹 서버용입니다. 오프라인에서는 단일 HTML 파일을 열어 주세요.');
    if(typeof Engine==='undefined')return fail('게임 엔진을 불러오지 못했습니다. 파일과 연결 상태를 확인해 주세요.');
    if(offline&&typeof DecompressionStream==='undefined')return fail('압축 해제를 지원하는 최신 브라우저로 열어 주세요.');
    const missing=Engine.getMissingFeatures({threads:false});
    if(missing.length)return fail('이 브라우저에서 WebGL 2 또는 필수 기능을 사용할 수 없습니다. 그래픽 가속을 켜고 다시 열어 주세요.');
    if(!offline)earlyParts();
    try{await connectNotebook()}catch{return fail('수첩 응답이 없어요. 기록을 보호하기 위해 연결을 멈췄습니다. 다시 시도해 주세요.')}
    progress(2,'40가지 게임을 불러오는 중');
    const reset=()=>{clearTimeout(watchdog);if(document.body.dataset.ready==='0')watchdog=setTimeout(()=>fail('로딩이 오래 걸리고 있습니다. 파일 또는 인터넷 연결을 확인해 주세요.'),120000)};
    reset();
    engine=new Engine({...config,canvas,locale:'ko',canvasResizePolicy:0,focusCanvasOnStart:true,
        onExit:()=>fail('게임이 종료되었습니다.'),
        onPrint,
        onPrintError:(...args)=>console.error(...args),
        onProgress:(n,total)=>{
            reset();
            if(total>0)progress(Math.min(98,Math.max(2,Math.round(n/total*98))),n>=total?'캐릭터와 로비를 준비하는 중':'40가지 게임을 불러오는 중');
        }
    });
    engine.startGame().catch(e=>fail('게임 파일을 열지 못했습니다. 새로고침 후 다시 시도해 주세요.',e));
}
begin().catch(e=>fail('브라우저에서 게임을 시작할 수 없습니다. 최신 브라우저로 다시 열어 주세요.',e));
})();
