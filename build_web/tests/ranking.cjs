// Usage: node build_web/tests/ranking.cjs python [capture-output] [demo-folder]
const {chromium}=require('playwright'),assert=require('node:assert/strict'),cp=require('node:child_process'),path=require('node:path'),fs=require('node:fs');
const demo=process.argv[4]||path.resolve(__dirname,'../demo');
const app=cp.spawn(process.argv[2]||'python',['-I','-u',path.join(demo,'demo.py'),'--no-browser'],{windowsHide:true,stdio:['ignore','pipe','inherit']});
const lines=require('node:readline').createInterface({input:app.stdout});
let browser;
async function main(){
 const url=await new Promise((resolve,reject)=>{lines.once('line',resolve);app.once('exit',c=>reject(Error(String(c))))});
 browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader','--disable-background-timer-throttling']});
 const errors=[];
 async function device(){
   const page=await browser.newPage({viewport:{width:854,height:765}});
   page.on('pageerror',e=>errors.push(e.message));
   page.on('console',m=>{if(m.type()==='error'||m.text().includes('SCRIPT ERROR'))errors.push(m.text().slice(0,200))});
   page.on('request',r=>{if(!/^(http:\/\/127\.0\.0\.1:|blob:|data:)/.test(r.url()))errors.push('unexpected URL')});
   await page.goto(url);
   return page;
 }
 async function frame(p){
    await p.waitForFunction(()=>document.querySelector('#photo').naturalWidth===480,null,{timeout:85000});
    const f=p.frames()[1];
    await f.waitForFunction(()=>document.querySelector('#jm').textContent==='저장 완료',null,{timeout:30000});
    return f;
 }
 async function board(f,n){
    await f.locator('#rank-open').click();
    await f.waitForFunction(n=>document.querySelectorAll('#rank-list .line').length===n,n,{timeout:10000});
    const rows=await f.locator('#rank-list').innerText();
    assert(!/a00000000001|b00000000002|sample-|학생 [AB]/.test(rows));
 }
 const a=await device(),f=await frame(a);
 await board(f,4);
 assert.deepEqual(await f.locator('.line b').allTextContents(),['1위','2위','2위','4위']);
 assert.equal(await f.locator('#rank-game option').count(),40);
 await f.locator('#rank-game').selectOption({index:4});
 await f.getByText('8.300초',{exact:false}).first().waitFor({timeout:8000});
 assert.equal(await f.locator('#rank-mode option').count(),9);
 await f.locator('#rank-mode').selectOption({index:2});
 await f.getByText('12.300초',{exact:false}).first().waitFor({timeout:8000});
 await f.locator('#rank-game').selectOption({index:35});
 await f.getByText('득실 +2',{exact:false}).first().waitFor({timeout:8000});
 console.log('PASS tied ranks, time, saved mode key and penalty');
 await f.locator('#rank-close').click();
 await f.locator('#canvas').focus();
 await a.keyboard.press('1');
 await f.waitForFunction(()=>document.body.dataset.screen==='ready');
 await a.keyboard.press('Enter');
 await f.waitForFunction(()=>document.body.dataset.screen==='over',null,{timeout:65000});
 await a.waitForFunction(()=>document.querySelector('#played').innerText==='1');
 await board(f,5);
 await f.locator('.mine').waitFor();
 const mine=await f.locator('.mine span').textContent();
 assert.match(mine,/나 · 별 [0-9]+/);
 assert.match(await f.locator('#rank-self').innerText(),/내 순위/);
 if(process.argv[3]){
   fs.mkdirSync(process.argv[3],{recursive:true});
   await f.locator('#ranking').screenshot({path:path.join(process.argv[3],'rank.png')});
   await a.screenshot({path:path.join(process.argv[3],'rank-demo.png')});
 }
 console.log('PASS actual runner finish and personal rank');
 const b=await device();await b.locator('#b').click();
 const fb=await frame(b);await board(fb,5);
 assert((await fb.locator('#rank-list').innerText()).includes(mine.split('· ')[1]));
 assert.equal(await fb.locator('.mine').count(),0);
 await fb.locator('#rank-close').click();
 await b.locator('#two').click();await b.locator('#a').click();
 const fa=await frame(b);await board(fa,5);
 assert.equal(await fa.locator('.mine span').innerText(),mine);
 await fa.locator('#rank-game').selectOption({index:33});
 await fa.getByText('아직 등록된 기록이 없어요.').waitFor({timeout:8000});
 assert.deepEqual(errors,[]);
 console.log('PASS second browser, other member, same member, anonymous shared records, empty board');
}
main().catch(e=>{console.error(e.stack?.slice(0,900));process.exitCode=1}).finally(async()=>{if(browser)await browser.close();lines.close();app.kill()})
