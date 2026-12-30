const assert=require('node:assert/strict')
const {start,moves,play,rank,candidates}=require('./engine.js')
const opening=play(start,[70,67])
const full=rank(opening,-1,3)
for(const [level,margin] of [[3,35],[4,0]]){
 const expected=full.filter(a=>a.v>=full[0].v-margin)
 assert.deepEqual(new Set(candidates(opening,level)),new Set(expected))
}
const trap=Array(90).fill(0)
trap[4]=-5
trap[84]=5
trap[12]=trap[23]=1
assert.equal(rank(trap,1,1).find(({m})=>m[0]===23&&m[1]===14).v,50000)
const {Readable}=require('node:stream')
const {api,config,ask}=require('./coach.cjs')
const cfg=config({DEEPSEEK_API_KEY:'test-only'})
assert.equal(config({}).enabled,false)
assert.equal(config({AI_BASE_URL:'https://example.org/v1',DEEPSEEK_API_KEY:'never-forward',AI_MODEL:'x'}).enabled,false)
const input={kind:'move',level:1,line:[[70,67]]}
let output='{"id":0}',calls=0,lastPayload
async function fake(url,opts){
 calls++
 assert.equal(url.href,'https://api.deepseek.com/chat/completions')
 assert.equal(opts.headers.Authorization,'Bearer test-only')
 const payload=JSON.parse(opts.body)
 lastPayload=payload
 assert.equal(payload.model,'deepseek-flash')
 assert(!opts.body.includes('test-only'))
 return {ok:true,json:async()=>({choices:[{message:{content:output}}]})}
}
const handle=api(cfg,fake)
async function invoke(payload,origin='http://localhost:4180'){
 const req=Readable.from(payload?[JSON.stringify(payload)]:[])
 req.headers={host:'localhost:4180',origin,'x-yijie':'1','content-type':'application/json'}
 req.socket={localPort:4180}
 req.method=payload?'POST':'GET'
 let status,body
 await handle(req,{on(){},writeHead(n){status=n},end(s){body=JSON.parse(s)}})
 return {status,body}
}
async function run(){
 assert.equal((await invoke(input,'https://example.org')).status,403)
 assert.equal((await invoke({...input,line:[[0,8]]})).status,502)
 assert.equal(calls,0)
 assert(!(JSON.stringify(await invoke())).includes('test-only'))
 output='{"id":999}'
 await assert.rejects(ask(input,cfg,null,fake),/选招无效/)
 output='{"id":0}'
 const {status,body}=await invoke(input)
 assert.equal(status,200)
 assert(moves(play(start,input.line[0]),-1).some(m=>String(m)===String(body.move)))
 assert.deepEqual((await invoke({...input,preferred:[7,24]})).body.move,[7,24])
 assert.equal((await invoke({...input,preferred:[0,8]})).status,502)
 output='练习开局'
 const report=await invoke({...input,kind:'review',key:0,result:'练习'})
 assert.equal(report.body.text,output)
 const enriched={...input,kind:'review',key:0,result:'练习',preferred:[82,65],
  verified:{losses:[180],points:[{index:0,pv:[[82,65]],reply:[[7,24]]}]}}
 assert.equal((await invoke(enriched)).status,200)
 const context=JSON.parse(lastPayload.messages[1].content)
 assert.equal(context.重点回合[0].分差,180)
 assert.equal(context.重点回合[0].推荐变化[0],context.引擎参考)
 assert.equal(context.重点回合[0].实战后可能应对.length,1)
 assert.match(lastPayload.messages[0].content,/训练建议/)
 enriched.verified.points[0].reply=[[0,8]]
 assert.equal((await invoke(enriched)).status,502)
 assert.equal(moves(start,1).length,44)
 assert.equal(moves(start,1).reduce((n,m)=>n+moves(play(start,m),-1).length,0),1920)
 console.log('Passed: API guards, legal moves, mock model and review')
}
run().catch(e=>{console.error(e);process.exitCode=1})
