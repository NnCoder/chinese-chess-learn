const {start,play,moves,rank,candidates,notation,nameOf}=require('./engine.js')
const official='https://api.deepseek.com'
const pikafish=require('./pikafish.cjs')
function config(env){
 const base=(env.AI_BASE_URL||official).replace(/\/+$/,'')
 const url=new URL(base+'/chat/completions')
 if(url.protocol!=='https:'&&!['localhost','127.0.0.1'].includes(url.hostname))throw Error('请使用 HTTPS 接口')
 const ds=url.origin===official
 const key=ds?env.DEEPSEEK_API_KEY:env.AI_API_KEY
 const model=env.AI_MODEL||(ds?'deepseek-flash':'')
 return {url,ds,key,model,enabled:Boolean(key&&model)}
}
function ensure(condition){
 if(!condition)throw Error('棋局参数无效')
}
function diagram(b){
 return Array.from({length:10},(_,y)=>b.slice(y*9,y*9+9).map(p=>p?(p>0?'红':'黑')+nameOf(p):'·').join(' '))
}
function prepare({kind,line,level,key,result,preferred}){
 ensure(['move','review'].includes(kind)&&Array.isArray(line)&&line.length>0&&line.length<=240)
 ensure(Number.isInteger(level)&&level>=0&&level<=4)
 const notationList=[]
 let board=start,keyBoard
 for(const [i,m] of line.entries()){
  if(i===key)keyBoard=board
  ensure(Array.isArray(m)&&m.length===2&&moves(board,i%2?-1:1).some(a=>a[0]===m[0]&&a[1]===m[1]))
  notationList.push(notation(board,m))
  board=play(board,m)
 }
 const context={难度:['启蒙','入门','初级','进阶','熟练'][level],红先黑后:notationList}
 if(kind==='move'){
  ensure(line.length%2===1)
  if(preferred)ensure(Array.isArray(preferred)&&preferred.length===2&&
    moves(board,-1).some(([a,b])=>a===preferred[0]&&b===preferred[1]))
  const allowed=preferred?[{m:preferred}]:candidates(board,level)
  ensure(allowed.length)
  // 初级陪练减少主动抢子，避免把普通练习变成连续强攻。
  const quiet=allowed.filter(a=>!board[a.m[1]])
  const pool=(level<2&&quiet.length>=3?quiet:allowed).slice(0,16)
  context.当前局面=diagram(board)
  context.候选=pool.map(({m},id)=>({id,走法:notation(board,m)}))
  return {context,pool,instruction:'你执黑陪练。按难度从候选中选一着，启蒙和入门优先平稳出子，进阶以上争取优势。结合红方刚走的一步，用一句不超过26字的中文指导红方。入门讲保护和出子，高手讲次序和攻守。称红方为你，不报回合，不虚构威胁，不直接给出下一步。只输出 JSON {"id":整数,"comment":"点评"}。'}
 }
 ensure(keyBoard&&key%2===0&&Number.isInteger(key))
 ensure(['红胜','黑胜','和棋','练习'].includes(result))
 if(preferred)ensure(Array.isArray(preferred)&&preferred.length===2&&
   moves(keyBoard,1).some(([a,b])=>a===preferred[0]&&b===preferred[1]))
 const best=preferred?{m:preferred}:rank(keyBoard,1)[0]
 Object.assign(context,{结果:result,关键手数:key+1,关键回合:key/2+1,关键步之前:diagram(keyBoard),红方实战:notationList[key],引擎参考:notation(keyBoard,best.m)})
 return {context,instruction:'你是中国象棋教练。给红方写简体中文复盘，约200字，结合具体回合说明优点、关键步风险和改进走法，按实际走到的阶段指出最值得练的一项，推荐一段相关开局或杀法及练习方法。区分推测和实战，不虚构未走的招法或胜负。输出纯文本。红黑各走一手为一回合，红方为奇数手，黑方为偶数手。末尾另起一行严格按格式写「演示第N手：走法 走法｜具体理由」，N用从1起的全局手数，走法从该手之前局面开始，第一步采用引擎参考，最多4手。再另起一行写「学谱：走法 走法」，从标准初始局面红先推荐相关合法开局，只写中文记谱，空格分隔。'}
}
async function ask(input,cfg,signal,send=fetch){
 const {context,instruction,pool}=prepare(input)
 const body={model:cfg.model,stream:false,max_tokens:pool?128:1200,messages:[
  {role:'system',content:instruction+' 棋盘从黑方底线到红方底线，列从红方视角左至右。'},
  {role:'user',content:JSON.stringify(context)}
 ]}
 if(cfg.ds)body.thinking={type:'disabled'}
 if(pool&&cfg.ds)body.response_format={type:'json_object'}
 const response=await send(cfg.url,{method:'POST',redirect:'error',signal,
  headers:{Authorization:'Bearer '+cfg.key,'Content-Type':'application/json'},body:JSON.stringify(body)})
 if(!response.ok)throw Error(({401:'密钥无效',402:'账户余额不足',429:'请求过于频繁'})[response.status]||'模型服务不可用')
 const content=(await response.json()).choices?.[0]?.message?.content
 if(typeof content!=='string'||!content.trim())throw Error('模型没有返回内容')
 if(!pool)return {text:content.trim().slice(0,2500),model:cfg.model}
 const {id,comment}=JSON.parse(content.trim().replace(/^```(?:json)?\s*|\s*```$/g,''))
 if(!Number.isInteger(id)||!pool[id])throw Error('模型选招无效')
 return {move:pool[id].m,model:cfg.model,...(typeof comment==='string'?{comment}:{})}
}
function api(cfg,send){
 let active=0
 return async function handle(req,res){
  const reply=(status,data)=>{
   res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store'})
   res.end(JSON.stringify(data))
  }
  const host=req.headers.host
  if(!['localhost','127.0.0.1'].some(h=>host===h+':'+req.socket.localPort)||
     req.headers['x-yijie']!=='1'||(req.headers.origin&&req.headers.origin!=='http://'+host))return reply(403,{})
  const engine=req.url==='/api/pikafish'
  if(engine&&!pikafish.available)return reply(503,{error:'未安装 Pikafish'})
  if(req.method==='GET'&&!engine)return reply(200,{enabled:cfg.enabled,model:cfg.model,provider:cfg.url.hostname})
  if(!engine&&!cfg.enabled)return reply(503,{error:'服务器未配置模型'})
  if(req.method!=='POST'||req.headers['content-type']!=='application/json')return reply(400,{})
  if(active>=3)return reply(429,{error:'请稍后再试'})
  active++
  const controller=new AbortController()
  res.on('close',()=>controller.abort())
  try{
   let raw=''
   req.setEncoding('utf8')
   for await(const chunk of req){
    raw+=chunk
    if(raw.length>8192)return reply(413,{})
   }
   const input=JSON.parse(raw)
   if(engine){
    const deadline=AbortSignal.any([controller.signal,AbortSignal.timeout(4000)])
    return reply(200,await pikafish.analyze(input,deadline))
   }
   const signal=AbortSignal.any([controller.signal,AbortSignal.timeout(input.kind==='move'?15000:45000)])
   reply(200,await ask(input,cfg,signal,send))
  }catch(e){
   const safe=['密钥无效','账户余额不足','请求过于频繁','棋局参数无效','模型选招无效','模型没有返回内容']
   reply(502,{error:safe.includes(e.message)?e.message:e.name==='TimeoutError'?'模型响应超时':'模型请求失败'})
  }finally{active--}
 }
}
module.exports={config,api,ask}
