const assert=require('node:assert/strict')
const {start,moves,play}=require('./engine.js')
const {Readable}=require('node:stream')
const {api,config,ask}=require('./coach.cjs')
const cfg=config({DEEPSEEK_API_KEY:'test-only'})
assert.equal(config({}).enabled,false)
assert.equal(config({AI_BASE_URL:'https://example.org/v1',DEEPSEEK_API_KEY:'never-forward',AI_MODEL:'x'}).enabled,false)
const input={kind:'move',level:1,line:[[70,67]]}
let output='{"id":0}',calls=0
async function fake(url,opts){
 calls++
 assert.equal(url.href,'https://api.deepseek.com/chat/completions')
 assert.equal(opts.headers.Authorization,'Bearer test-only')
 const payload=JSON.parse(opts.body)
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
 output='练习开局'
 const report=await invoke({...input,kind:'review',key:0,result:'练习'})
 assert.equal(report.body.text,output)
 assert.equal(moves(start,1).length,44)
 assert.equal(moves(start,1).reduce((n,m)=>n+moves(play(start,m),-1).length,0),1920)
 console.log('Passed: API guards, legal moves, mock model and review')
}
run().catch(e=>{console.error(e);process.exitCode=1})
