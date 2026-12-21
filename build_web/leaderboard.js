// No account identifiers or arbitrary user-supplied names in rendered rows.
function leaderboard(send){
    const boards=@@BOARDS@@;
    const el=name=>byId('rank-'+name);
    const dialog=byId('ranking'),game=el('game'),mode=el('mode'),list=el('list');
    let snapshot={},sequence=0,pending=null,timer,dirty=false;
    const selected=()=>boards[game.selectedIndex];
    const key=()=>selected().modes[mode.selectedIndex].key;
    const unit=u=>u.replace(/^-/,'');
    const label=(u,n)=>{
        const name=unit(u);
        if(name==='결과')return ['패배','무승부','승리'][n];
        if(name==='득실')return '득실 '+(n>0?'+':'')+n;
        if(name==='초'||name==='첫 충돌'||name==='안정')
            return (name==='초'?'':name+' ')+(n/1000).toFixed(3)+'초';
        if(['점','px','타','회','칸','kg','실점','층','ms','단계','마리','연쇄'].includes(name))return n+name;
        if(name==='차점')return '차점 '+n+'px';
        return name+' '+n;
    };
    const desc=values=>values.map((n,i)=>label(selected().units[i],n)).join(' · ');
    const own=()=>snapshot.records?.[key()];
    function personal(title,place,detail){
        const box=el('self');
        box.replaceChildren();
        append('span',title,box).className='stub';
        const record=append('div','',box);
        record.className='record';
        if(place)append('strong',place,record);
        append('span',detail,record);
        return record;
    }
    const mine=()=>own()?personal('내 최고','',desc(own())):personal('내 기록','','기록 없음 · 첫 도전 후 등록돼요');
    const integer=(n,min=0,max=2147483647)=>Number.isInteger(n)&&n>=min&&n<=max;
    const valid=row=>row && integer(row.place,1) && integer(row.alias,1,99999999) &&
        Array.isArray(row.values) && row.values.length===selected().units.length &&
        row.values.every((n,i)=>integer(n,unit(selected().units[i])==='득실'?-8:0,
            unit(selected().units[i])==='결과'?2:2147483647));
    function append(tag,txt,parent){
        const node=document.createElement(tag);node.textContent=txt;parent.append(node);return node;
    }
    function cancel(){clearTimeout(timer);pending=null}
    function message(s){el('state').textContent=s}
    function load(){
        cancel();list.replaceChildren();list.scrollTop=0;
        const units=selected().units;
        el('rule').textContent=units.map((u,i)=>(i?'동점 시 ':'')+unit(u)+(u.startsWith('-')?' ↓':' ↑')).join('　·　');
        mine();
        message(dirty?'기록 저장 중 · 완료되면 갱신합니다':'도장 기록을 불러오는 중…');
        pending={request:++sequence,board:key()};
        send('jm-rank-get',pending);
        timer=setTimeout(()=>{cancel();message('수첩의 랭킹 응답이 없어요. 내 기록만 표시합니다.')},6000);
    }
    function receive(d){
        if(!dialog.open||!pending||d.request!==pending.request||d.board!==pending.board)return;
        cancel();
        if(d.error||!integer(d.total)||!Array.isArray(d.rows)||d.rows.length!==Math.min(d.total,20)||
           !d.rows.every(r=>valid(r)&&r.place<=d.total)||
           (d.me!==null&&(!valid(d.me)||d.me.place>d.total))){
            message('순위를 확인할 수 없어요. 잠시 후 다시 시도해 주세요.');return;
        }
        const me=d.me;
        const record=me?personal('내 순위',me.place+'위','/ '+d.total+'명'):null;
        if(me)append('div',desc(me.values),record);
        else if(!own())personal('내 순위','','미참가 · 기록을 남겨 보세요');
        const newer=own()&&(!me||JSON.stringify(me.values)!==JSON.stringify(own()));
        if(newer && me)append('div','기기 기록　'+desc(own()),record);
        message(dirty?'저장 완료 후 갱신합니다':newer?'수첩과 기기 기록이 달라요. 저장 후 새로고침하세요.':
            d.total?'참가 '+d.total+'명 · 상위 '+d.rows.length+'명 · 동점은 공동 순위':'아직 등록된 기록이 없어요.');
        list.replaceChildren();
        for(const r of d.rows){
            const isMe=me?.alias===r.alias;
            const line=append('div','',list);line.className='line'+(isMe?' mine':'');
            line.dataset.place=r.place;
            append('b',r.place+'위',line);
            append('span',(isMe?'나 · ':'')+'별 '+String(r.alias).padStart(4,'0'),line);
            const score=append('strong',label(selected().units[0],r.values[0]),line);
            append('small',r.values.slice(1).map((n,i)=>label(selected().units[i+1],n)).join(' · '),score);
        }
    }
    function choose(){
        mode.replaceChildren(...selected().modes.map(m=>new Option(m.label)));
        mode.hidden=mode.options.length===1;
        mode.selectedIndex=snapshot.modes?.[game.selectedIndex]??0;
        if(mode.selectedIndex<0)mode.selectedIndex=0;
        load();
    }
    game.replaceChildren(...boards.map((g,i)=>new Option(String(i+1).padStart(2,'0')+'　'+g.name)));
    game.onchange=choose;mode.onchange=load;el('refresh').onclick=load;
    el('open').onclick=()=>{
        focusGame();pause();
        if(['ready','play','paused','over','locked'].includes(currentScreen))game.selectedIndex=Number(document.body.dataset.game);
        if(game.selectedIndex<0)game.selectedIndex=0;
        dialog.showModal();choose();
    };
    el('close').onclick=()=>dialog.close();
    dialog.onclose=()=>{cancel();focusGame()};
    return {
        receive,
        enable(){el('open').hidden=false},
        local(arcade){snapshot=arcade||{}},
        saving(){dirty=true},
        saved(){dirty=false;if(dialog.open)load()}
    };
}
