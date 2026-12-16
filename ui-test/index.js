const {chromium} = require('playwright-core')
const {DefaultArtifactClient} = require('@actions/artifact')
const {execFileSync} = require('node:child_process')
const fs = require('node:fs')
const crypto = require('node:crypto')
const client = new DefaultArtifactClient()
const delay = ms => new Promise(resolve => setTimeout(resolve,ms))
const randomPassword = () => 'Test!a9' + crypto.randomBytes(16).toString('hex')
const secrets = {ADMIN:randomPassword(),DEV:randomPassword(),INITIAL:'password'}
const env = {PATH:process.env.PATH,HOME:process.env.HOME,ART_PASSWORD:secrets.ADMIN,DEV_PASSWORD:secrets.DEV}
const local = 'http://localhost:8082'
const dir = 'observations'
fs.mkdirSync(dir,{recursive:true})
const safe = str => Object.values(secrets).reduce((s,p)=>s.replaceAll(p,'***'),String(str))
const run = (cmd,args) => execFileSync(cmd,args,{encoding:'utf8',timeout:85000,env,stdio:['ignore','pipe','pipe']})
let batch = 0
async function test(page, actions) {
  let notes = []
  async function shot(path) {
    await page.mouse.move(1000,3)
    await delay(250)
    await page.screenshot({path,mask:[page.locator('input[type=password]:visible')]})
  }
  for(const [cmd,...args] of actions){
    const [a,b,c]=args
    const f=()=>page.frames().filter(fr=>fr.url().startsWith(local))[c||0]||page
    try {
      if(cmd==='open' && /^\/ui(\/|$)/.test(a)) await page.goto(local+a,{waitUntil:'domcontentloaded'})
      else if(cmd==='wait') await delay(Math.min(a,13000))
      else if(cmd==='click') await page.mouse.click(a,b)
      else if(cmd==='dbl') await page.mouse.dblclick(a,b)
      else if(cmd==='move') await page.mouse.move(a,b)
      else if(cmd==='scroll') await page.mouse.wheel(a,b)
      else if(cmd==='key') await page.keyboard.press(a)
      else if(cmd==='text') await f().getByText(a,{exact:true}).filter({visible:true}).nth(b||0).click()
      else if(cmd==='contains') await f().getByText(a).filter({visible:true}).nth(b||0).click()
      else if(cmd==='css') await f().locator(a).filter({visible:true}).nth(b||0).click()
      else if(cmd==='fill') await f().locator(a).filter({visible:true}).first().fill(b)
      else if(cmd==='type') await page.keyboard.insertText(a)
      else if(cmd==='secret' && Object.hasOwn(secrets,a)){
        const field=f().locator('input[type=password]:visible').nth(b||0)
        if(new URL(f().url()).origin!==local)throw Error('wrong origin')
        await field.fill(secrets[a])
      }
      else if(cmd==='refresh') await page.reload({waitUntil:'domcontentloaded'})
      else if(cmd==='shot' && /^(task(03|04|08|11)|pro06)$/.test(a)) await shot('results/'+a+'.png')
      else if(cmd==='basic' && ['first','release','checks'].includes(a)) notes.push(run('./basic.sh',[a]))
      else if(cmd==='pro' && args.every(x=>/^0[1-9]$/.test(x))) notes.push(run('./pro.sh',args))
      else if(cmd==='repos') notes.push(run('curl',['-fsS','-u','admin:'+secrets.ADMIN,'http://localhost:8081/artifactory/api/repositories']))
      else if(cmd==='end') return true
      else throw Error('Unsupported test step')
      await delay(240)
    } catch(e) {notes.push([cmd,safe(e.message).slice(0,600),safe(e.stdout||'').slice(-1600),safe(e.stderr||'').slice(-500)].join(' '));break}
  }
  await delay(1550)
  for(const fr of page.frames()){
    try {
      if(!fr.url().startsWith(local))continue
      notes.push(new URL(fr.url()).pathname)
      notes.push(await fr.locator('body').innerText({timeout:2000}))
      notes.push(await fr.locator('input:visible, textarea:visible, [contenteditable=true]:visible').evaluateAll(nodes=>nodes.map(e=>[e.type,e.name,e.id,e.placeholder,Math.round(e.getBoundingClientRect().x),Math.round(e.getBoundingClientRect().y)].join(' ')).join('\n')))
    }catch{}
  }
  console.log('Этап',batch, safe(notes.join('\n')).slice(0,600))
  fs.writeFileSync(dir+'/state.txt',safe(notes.join('\n')))
  await shot(dir+'/screen.png')
  await client.uploadArtifact('view-'+batch,[dir+'/state.txt',dir+'/screen.png'],dir,{retentionDays:1})
  return false
}
async function main(){
  const browser=await chromium.launch({channel:'chrome',headless:true})
  const page=await browser.newPage({viewport:{width:1440,height:950},locale:'en-US'})
  await page.route('**/*',route=>{
    const url=new URL(route.request().url())
    return url.origin===local||url.origin==='http://localhost:8081'||url.protocol==='data:' ? route.continue():route.abort()
  })
  page.setDefaultTimeout(4500)
  page.setDefaultNavigationTimeout(32000)
  try {
    await test(page,[['open','/ui/'],['wait',7500]])
    // Воспроизводим очередную последовательность проверок на уже запущенном стенде.
    const end=Date.now()+46*60*1000
    while(Date.now()<end){
      await delay(3500)
      let suite
      try{
        run('git',['fetch','-q','--depth=1','origin','refs/heads/stand'])
        suite=JSON.parse(run('git',['show','FETCH_HEAD:cases.json']))
      }catch{continue}
      if(suite.number!==batch+1)continue
      ++batch
      if(await test(page,suite.steps))return
    }
    throw Error('Время проверки истекло')
  } finally {await browser.close()}
}
main().catch(e=>{console.error(safe(e.message));process.exitCode=1})
