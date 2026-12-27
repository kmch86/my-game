// Trusted embedder origins only. Add a new HTTPS origin here when moving the notebook.
const notebookSites=new Set(['https://jmgym-eight.vercel.app']);
async function connectNotebook(){
    if(offline || window.parent===window || location.protocol!=='https:')return;
    const params=new URLSearchParams(location.search);
    const kid=params.get('kid'), host=params.get('host');
    if(!kid || !/^[a-f0-9]{12}$/.test(kid) || !notebookSites.has(host) ||
       params.getAll('kid').length!==1 || params.getAll('host').length!==1)return;

    const send=(type,extra={})=>window.parent.postMessage({...extra,type,v:1,kid},host);
    // Before an iframe can be closed, mirror the two async Godot files in one
    // browser write. This is optional on devices blocking third-party storage.
    const ranks=leaderboard(send);
    const localKey='golmok:save:v1:'+kid;
    const cache=json=>{
        ranks.local(JSON.parse(json).arcade);
        try{if(json.length<=48000)localStorage.setItem(localKey,json)}catch{}
    };
    const button=byId('jm'), badge=byId('jm-status'), dialog=byId('notebook');
    let packet='',waiting=false,timer=0;
    const status=(s,detail)=>{button.textContent=s;badge.textContent=detail};
    const receive=event=>{
        if(event.origin!==host || event.source!==window.parent)return;
        const d=event.data;
        if(!d || typeof d!=='object' || d.kid!==kid || (d.v!==undefined && d.v!==1))return;
        if(d.type==='jm-rank-result' && d.v===1 && packet)ranks.receive(d);
        if(d.type==='jm-profile' && d.v===1 && !packet){
            // Null means no save. A missing or corrupt save is not a new player.
            if(!Object.hasOwn(d,'save') || (d.save!==null && (typeof d.save!=='object' || Array.isArray(d.save))))return;
            const str=value=>typeof value==='string'?value.slice(0,24).replace(/[\x00-\x1f]/g,''):'';
            const number=(v,max)=>Number.isInteger(v) && v>=0 && v<=max?v:0;
            const color=v=>typeof v==='string' && /^#[a-f0-9]{6}$/i.test(v)?v:'';
            const belt=b=>color(b?.color)?{name:str(b.name),color:b.color,stripe:color(b.stripe),gr:number(b.gr,4),lv:number(b.lv,100)}:null;
            const profile={
                grants:Array.isArray(d.grants)?[...new Set(d.grants.filter(k=>
                    typeof k==='string' && /^[a-z0-9_]{1,40}$/.test(k)))]:[],
                kid, belt:{mma:belt(d.belt?.mma),hap:belt(d.belt?.hap),jj:belt(d.belt?.jj)},
                tier:{i:number(d.tier?.i,7),n:str(d.tier?.n),stars:number(d.tier?.stars,99),
                    total:number(d.tier?.total,1e9),next:str(d.tier?.next),need:number(d.tier?.need,1e9),pct:number(d.tier?.pct,100)},
                att:{today:d.att?.today===true,week:number(d.att?.week,7),month:number(d.att?.month,31)},
                bday:d.bday===true,adult:d.adult===true,save:d.save
            };
            try{
                if(JSON.stringify(d.save).length>50000)return;
                packet=JSON.stringify(profile);
            }catch{return}
            const {tier,att}=profile;
            byId('jm-tier').textContent=(tier.n || '등급 '+tier.i)+(tier.stars?'  '+ '★'.repeat(Math.min(5,tier.stars)):'');
            byId('jm-next').textContent=tier.next?tier.next+'까지 '+tier.need.toLocaleString('ko-KR')+' XP':'도장 등급';
            byId('jm-track').value=tier.pct;
            byId('jm-att').textContent=(att.today?'오늘 출석 완료':'오늘 출석 전')+'  ·  주 '+att.week+'회  ·  월 '+att.month+'회';
            byId('jm-bday').hidden=!profile.bday;
            resolveReady();
        }
        if(d.type==='jm-save-ok' && waiting){
            waiting=false;clearTimeout(timer);
            ranks.saved();
            status('저장 완료','수첩에서 게임 저장을 확인했어요.');
        }
        if(d.type==='jm-character-ok')byId('jm-photo').textContent='등급 카드에 캐릭터를 저장했어요.';
    };
    let resolveReady,retry,timeout;
    const handshake=new Promise((resolve,reject)=>{
        timeout=setTimeout(()=>reject(new Error('profile timeout')),12000);
        retry=setInterval(()=>send('jm-hello'),2500);
        resolveReady=resolve;
    });
    window.addEventListener('message',receive);
    progress(1,'수련 수첩에서 기록을 확인하는 중');
    send('jm-hello');
    try{await handshake}catch(e){window.removeEventListener('message',receive);throw e}
    finally{clearInterval(retry);clearTimeout(timeout)}
    button.hidden=false;
    button.onclick=()=>{focusGame();pause();dialog.showModal()};
    byId('jm-close').onclick=()=>dialog.close();
    dialog.onclose=focusGame;
    byId('save-tip').textContent='수련 수첩에서 열었습니다. 수첩에 저장이 완료된 뒤 게임을 닫아 주세요.';
    window.GolmokNotebook=Object.freeze({
        read(){const s=packet;packet='used';return s},
        local(){
            try{
                const s=localStorage.getItem(localKey);
                return s && s.length<=48000?s:'';
            }catch{return ''}
        },
        cache,
        info(belt,bonus,perks){
            ranks.enable();
            byId('jm-belt').textContent=belt;
            byId('jm-bonus').textContent=bonus;
            byId('jm-perks').textContent=perks;
        },
        save(json){
            const {data,rec}=JSON.parse(json);
            if(JSON.stringify(data).length>48000 || !Array.isArray(rec.best) || rec.best.length>40 || rec.ach.length>60){
                this.problem('저장 용량을 초과했어요.');return;
            }
            cache(JSON.stringify(data));
            waiting=true;
            ranks.saving();
            clearTimeout(timer);
            status('저장 중','수첩의 저장 확인을 기다리고 있어요.');
            send('jm-save',{data,rec});
            timer=setTimeout(()=>{if(waiting)status('확인 대기','수첩 응답이 없어요. 다시 열면 저장 기록을 비교합니다.')},11000);
        },
        photo(png,guard,punch,kick,win){
            const valid=s=>typeof s==='string' && s.startsWith('iVBORw0KGgo') &&
                s.length<=666668 && s.length/4*3-(s.endsWith('==')?2:s.endsWith('=')?1:0)<=500000;
            if(!valid(png))return;
            const url=s=>'data:image/png;base64,'+s;
            const packet={png:url(png)};
            const extra={guard,punch,kick,win};
            if(Object.values(extra).every(valid)){
                packet.poses=Object.entries(extra).map(([k,s])=>({k,png:url(s)}));
            }
            byId('jm-photo').textContent='등급 카드에 캐릭터를 전송했어요.';
            send('jm-character',packet);
        },
        problem(msg){clearTimeout(timer);waiting=false;status('저장 확인',msg)},
        stop(msg){fail(msg)}
    });
}
