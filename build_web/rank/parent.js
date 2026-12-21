// Install once per notebook iframe and dispose on close/account change.
// readBoard(board) must use the notebook's authenticated server session.
function connectGolmokRanks(frame,gameOrigin,kid,readBoard){
    let active=true;
    async function receive(e){
        const d=e.data;
        if(!active || e.source!==frame.contentWindow || e.origin!==gameOrigin ||
           d?.type!=='jm-rank-get' || d.v!==1 || d.kid!==kid ||
           !Number.isSafeInteger(d.request) || typeof d.board!=='string' || d.board.length>24)return;
        const base={type:'jm-rank-result',kid,v:1,request:d.request,board:d.board};
        const reply=payload=>{
            if(active && frame.contentWindow===e.source)e.source.postMessage({...base,...payload},gameOrigin);
        };
        const row=r=>({alias:r.alias,place:r.place,values:r.values});
        try{
            const result=await readBoard(d.board);
            reply({total:result.total,me:result.me?row(result.me):null,rows:result.rows.slice(0,20).map(row)});
        }catch{reply({error:true})}
    }
    window.addEventListener('message',receive);
    return ()=>{active=false;window.removeEventListener('message',receive)};
}
