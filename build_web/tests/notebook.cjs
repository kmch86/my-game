// Browser integration with a simulated parent. All HTTPS requests are fulfilled
// from the local web export. No network access and no real student data.
const {chromium}=require('playwright'), fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const dir=process.argv[3]||fs.mkdtempSync(path.join(require('node:os').tmpdir(),'golmok-qa-'));
const web=process.argv[2]||path.resolve(__dirname,'../../web');
fs.mkdirSync(dir,{recursive:true});
console.log('Test output',dir);
const host='https://jmgym-eight.vercel.app',game='https://my-game-ruby-two.vercel.app';
const idA='a00000000001', idB='b00000000002';
let browser,ctx,page,f,errors=[],logs=[],blocked=[];
const sample={type:'jm-profile',v:1,belt:{mma:{name:'4급 파란띠',color:'#1f5fbf',stripe:'',lv:2},jj:{name:'그레이화이트 4그랄',color:'#8d9196',stripe:'#f4f3ef',gr:4},hap:null},tier:{i:3,n:'파이터',stars:2,total:1870,next:'워리어',need:630,pct:40},att:{today:true,month:5,week:2},bday:true,adult:false,save:null};
async function device(){
 if(ctx)await ctx.close();
 ctx=await browser.newContext({viewport:{width:360,height:684},serviceWorkers:'block'});
 await ctx.route('**/*',r=>{
  const u=new URL(r.request().url());
  if(u.origin===host && u.pathname==='/preview')return r.fulfill({contentType:'text/html',body:'<!doctype html><html><body style="margin:0"><iframe style="border:0;width:360px;height:684px"></iframe></body></html>'});
  if(u.origin===game){
   const name=u.pathname==='/'?'index.html':u.pathname.slice(1);
   if(name==='favicon.ico')return r.fulfill({status:204});
   if((/^[a-z.]+$/.test(name)||/^parts\/(kit|hair)-[A-Za-z0-9]+\.res$/.test(name))&&fs.existsSync(path.join(web,name))){
    const ext=path.extname(name);
    return r.fulfill({path:path.join(web,name),contentType:{'.html':'text/html;charset=utf-8','.js':'application/javascript','.wasm':'application/wasm','.pck':'application/octet-stream'}[ext]||'application/octet-stream'})
   }
  }
  blocked.push(u.pathname);return r.abort()
 });
 // Chromium's audio worklets do not pass through Playwright's page routes.
 // Use the same local JS bytes as the offline HTML, even on the virtual sites.
 await ctx.addInitScript(files=>{
   if(!window.Worklet)return;
   const add=Worklet.prototype.addModule;
   Worklet.prototype.addModule=function(url,opts){
     const script=files[new URL(url,location.href).pathname.slice(1)];
     if(script)return add.call(this,'data:text/javascript;base64,'+script,opts);
     return add.call(this,url,opts);
   };
 },Object.fromEntries(['index.audio.worklet.js','index.audio.position.worklet.js'].map(n=>[n,fs.readFileSync(path.join(web,n)).toString('base64')])));
 page=await ctx.newPage();
 page.on('console',m=>{let t=m.text().slice(0,320);if(m.type()==='error'||t.includes('SCRIPT ERROR')){errors.push(t);console.log('ERROR',t)}else if(logs.length<60)logs.push(t)});
 page.on('pageerror',e=>{errors.push(e.message);console.log('page error',e.message)});
 await page.goto(host+'/preview');
 await page.evaluate(({game})=>{
  const frame=document.querySelector('iframe');
  window.messages=[];
  window.addEventListener('message',e=>{
   if(e.source!==frame.contentWindow||e.origin!==game)return;
   const d=e.data;
   if(!d?.type?.startsWith('jm-'))return;
   window.messages.push(d);
   const reply=m=>e.source.postMessage(m,game);
   if(d.type==='jm-hello' && window.response){
    reply({...window.response,kid:'000000000000',save:{bad:true}});
    reply({...window.response,v:9,save:{bad:true}});
    reply(window.response);
   }
   if(['jm-save','jm-character'].includes(d.type))reply({type:d.type+'-ok',kid:d.kid});
  })
 },{game})
}
const wait=n=>page.waitForTimeout(n);
const all=()=>page.evaluate(()=>window.messages);
const until=(type,count=1)=>page.waitForFunction(({type,count})=>window.messages.filter(m=>m.type===type).length>=count,{type,count},{timeout:20000});
const click=async(x,y)=>{const box=await f.locator('#canvas').boundingBox();await page.mouse.click(box.x+x,box.y+y)};
async function load(id,profile=sample,address=host,expected='1'){
 await page.evaluate(({game,id,profile,address})=>{
  window.messages=[]; window.response=profile?{...profile,kid:id}:null;
  document.querySelector('iframe').src=game+'/?kid='+id+'&host='+encodeURIComponent(address);
 },{game,id,profile,address});
 await wait(280);
 f=page.frames().find(x=>x.url().startsWith(game));
 await f.waitForFunction(exp=>document.body.dataset.ready===exp,expected,{timeout:60000});
 console.log('OPEN',expected,await f.locator('#jm').isVisible());
 if(expected==='1')await wait(550)
}
function image(m,file){
 assert.equal(m.v,1);
 assert.deepEqual(m.poses.map(p=>p.k),['guard','punch','kick','win']);
 const shots=[{k:'base',png:m.png},...m.poses];
 assert.equal(new Set(shots.map(p=>p.png)).size,5);
 for(const {k,png} of shots){
  assert.match(png,/^data:image\/png;base64,iVBORw0KGgo/);
  const b=Buffer.from(png.split(',')[1],'base64');
  assert(b.length<=500000);assert.equal(b.readUInt32BE(16),480);assert.equal(b.readUInt32BE(20),640);assert.equal(b[25],6);
  fs.writeFileSync(path.join(dir,file+(k==='base'?'':'-'+k)+'.png'),b);
 }
}
async function checkTiers(){
 await device();
 const basic={...sample,tier:{i:0,n:'입문'}};
 const tier2={...sample,tier:{i:2,n:'파이터'}};
 const screen=name=>f.waitForFunction(n=>document.body.dataset.screen===n,name,{timeout:20000});
 async function snap(name){await wait(650);await page.screenshot({path:path.join(dir,name+'.png')})}
 await load(idA,basic);await until('jm-save');await until('jm-character');
 const first=(await all()).find(m=>m.type==='jm-save').data;
 assert.equal(first.arcade.game_tier,0);
 await screen('lobby');await page.keyboard.press('Enter');await screen('menu');
 await click(130,81);await snap('tier0');
 await page.keyboard.press('2');await screen('locked');await snap('locked');
 await page.keyboard.press('Enter');await screen('menu');
 await click(225,30);await screen('collection');await snap('collection');
 await click(182,168);await screen('locked');await click(160,552);await screen('collection');
 await load(idA,{...tier2,save:first});await screen('promotion');await until('jm-save');
 const cloud=(await all()).find(m=>m.type==='jm-save').data;
 assert.equal(cloud.arcade.game_tier,2);
 await snap('promotion1');await click(180,550);await snap('promotion2');
 await click(180,550);await screen('lobby');await page.keyboard.press('Enter');await screen('menu');
 await click(130,81);await snap('tier2');await page.keyboard.press('2');await screen('ready');
 await page.keyboard.press('Enter');await screen('play');
 await device();await load(idA,{...basic,save:cloud});await screen('lobby');
 await page.keyboard.press('Enter');await screen('menu');await click(130,81);await wait(350);
 await page.keyboard.press('2');await screen('ready');
 assert.deepEqual(errors,[]);assert.deepEqual(blocked,[]);
 console.log('PASS unlock, keyboard, collection, two reward pages, new device and demotion');
}
async function main(){
 browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader','--disable-background-timer-throttling']});
 await device();
 await load(idA,{...sample,grants:['gi_reinforced','gi_reinforced','future_gear','backpack',null,7,{},'BAD']});
 await until('jm-save');await until('jm-character');
 await wait(500);
 let first=await all();console.log('FIRST',first.map(m=>m.type));
 const saved=first.find(m=>m.type==='jm-save');
 assert.equal(saved.data.coins,120);assert.equal(saved.data.styles[0].slots[9],53);
 assert.equal(saved.rec.best.length,0);assert(!('kid' in saved.data));assert(!('belt' in saved.data));
 assert(!('grants' in saved.data));assert(!saved.data.owned.includes(52));assert(!saved.data.owned.includes(5));
 image(first.find(m=>m.type==='jm-character'),'jin');
 await page.screenshot({path:path.join(dir,'home.png')});
 await f.locator('#jm').click();await wait(200);
 await page.screenshot({path:path.join(dir,'status.png')});
 await f.locator('#jm-close').click();
 await click(226,484);
 await until('jm-character',2);await until('jm-save',2);
 let latest=await all();
 const second=latest.filter(m=>m.type==='jm-save').pop();
 assert.equal(second.data.sex,1);
 image(latest.filter(m=>m.type==='jm-character').pop(),'mina');
 await click(326,30);await until('jm-save',3);
 const cloud=(await all()).filter(m=>m.type==='jm-save').pop().data;
 assert(cloud.arcade.mute);assert.equal((await all()).filter(m=>m.type==='jm-character').length,2);
 console.log('PASS switch and mute; bytes',JSON.stringify(cloud).length);
 await wait(1800);
 await load(idB,{...sample,belt:{jj:sample.belt.jj},att:{today:false},tier:{i:7,n:'레전드'},bday:false});
 await until('jm-save');await until('jm-character');
 let b=await all();
 assert(b.every(m=>m.kid===idB));let bdata=b.find(m=>m.type==='jm-save').data;
 assert.equal(bdata.coins,100);assert.equal(bdata.sex,0);assert.equal(bdata.styles[0].slots[9],54);
 image(b.find(m=>m.type==='jm-character'),'jj');
 console.log('PASS siblings');
 await load(idA);
 await until('jm-save');await until('jm-character');
 let restored=(await all()).find(m=>m.type==='jm-save').data;
 assert.equal(restored.sex,1);assert.equal(restored.coins,120);assert(restored.arcade.mute);
 console.log('PASS local reload and daily limit');
 await device();
 await load(idA,{...sample,save:cloud});
 await until('jm-character');
 assert.equal((await all()).filter(m=>m.type==='jm-save').length,0);
 await click(326,30);await until('jm-save');
 const remote=(await all()).find(m=>m.type==='jm-save').data;
 assert.equal(remote.sex,1);assert.equal(remote.coins,120);assert.equal(remote.arcade.mute,false);
 console.log('PASS new device');
 await page.keyboard.press('1');
 await f.waitForFunction(()=>document.body.dataset.screen==='ready');
 await page.keyboard.press('Enter');
 await f.waitForFunction(()=>document.body.dataset.screen==='over',null,{timeout:30000});
 await until('jm-save',2);
 const finished=(await all()).filter(m=>m.type==='jm-save').pop();
 assert.equal(finished.rec.played,1);assert.equal(finished.rec.coins,133);
 assert.equal(finished.rec.best.length,1);assert.equal(finished.rec.best[0].s,finished.data.arcade.records['runner/2'][0]);
 assert.equal((await all()).filter(m=>m.type==='jm-character').length,1);
 await device();await load(idA,{...sample,save:finished.data});
 await until('jm-character');await click(326,30);await until('jm-save');
 const replay=(await all()).filter(m=>m.type==='jm-save').pop();
 assert.deepEqual(replay.rec,finished.rec);assert.deepEqual(replay.data.arcade.records,finished.data.arcade.records);
 console.log('PASS runner finish, summary and record restore');
 await f.locator('#rank-open').click();
 await until('jm-rank-get');
 const rank=(await all()).filter(m=>m.type==='jm-rank-get').pop();
 assert.equal(rank.board,'runner/2');
 await page.evaluate(({rank,game})=>{
   const send=fields=>document.querySelector('iframe').contentWindow.postMessage({...rank,type:'jm-rank-result',total:0,rows:[],me:null,...fields},game);
   send({kid:'000000000000'});send({request:rank.request+1});send({board:'4/0'});
 },{rank,game});
 await f.locator('#rank-state').getByText(/응답이 없어요/).waitFor({timeout:12000});
 assert((await f.locator('#rank-self').innerText()).includes(String(finished.rec.best[0].s)+'점'));
 await f.locator('#rank-close').click();
 console.log('PASS old notebook fallback and ignored mismatched replies');
 await load(idA,null,host,'error');
 assert((await all()).every(m=>m.type==='jm-hello'));assert((await all()).length>=2);
 console.log('PASS no profile, no overwrite');
 await load(idA,{...sample,save:{oops:true}},host,'error');
 assert(!(await all()).some(m=>m.type==='jm-save'));
 console.log('PASS corrupt save protected');
 await load('BAD');
 assert.equal(await f.locator('#rank-open').isVisible(),false);
 assert.equal((await all()).length,0);assert.equal(await f.locator('#jm').isVisible(),false);
 await load(idA,sample,'https://untrusted.invalid');
 assert.equal((await all()).length,0);
 console.log('PASS invalid and untrusted');
 assert.deepEqual(errors,[]);assert.deepEqual(blocked,[]);
 // Restore a granted outfit from cloud, then remove it with an empty list.
 await device();
 const outfit=structuredClone(saved.data);
 outfit.styles[0].slots[8]=52;
 outfit.styles[0].slots[2]=5;
 await load(idA,{...sample,save:outfit,grants:['gi_reinforced','backpack','backpack','not_yet_added']});
 await until('jm-character');await click(326,30);await until('jm-save');
 const kept=(await all()).filter(m=>m.type==='jm-save').pop().data;
 assert.equal(kept.styles[0].slots[8],52);assert.equal(kept.styles[0].slots[2],5);
 assert.deepEqual(kept.owned,outfit.owned);
 await load(idA,{...sample,save:kept,grants:[]});
 await until('jm-save');await until('jm-character');
 const revoked=(await all()).filter(m=>m.type==='jm-save').pop().data;
 for(const j of [2,8,9])assert.equal(revoked.styles[0].slots[j],-1);
 assert.deepEqual(revoked.owned,kept.owned);
 assert.deepEqual(errors,[]);assert.deepEqual(blocked,[]);
 console.log('PASS notebook and grants');
 await checkTiers();
}
main().catch(async e=>{
 console.error(e.message,e.stack?.slice(0,650),logs.slice(-7));
 if(page)console.error('events',(await all()).map(m=>m.type));
 if(page)await page.screenshot({path:path.join(dir,'failed.png')}).catch(()=>{});
 process.exitCode=1
}).finally(async()=>{if(browser)await browser.close()})
