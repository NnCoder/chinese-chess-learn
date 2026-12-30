const http=require('node:http')
const fs=require('node:fs')
const path=require('node:path')
const types={mp3:'audio/mpeg',wav:'audio/wav',html:'text/html',js:'text/javascript',css:'text/css',webmanifest:'application/manifest+json',png:'image/png'}
const {config,api}=require('./coach.cjs')
const cfg=config(process.env)
const handle=api(cfg)
const port=Number(process.env.PORT||4180)
const web=fs.existsSync(path.join(__dirname,'web','main.dart.js'))
 ? path.join(__dirname,'web') : path.resolve(__dirname,'../client/build/web')
const flutter=fs.existsSync(path.join(web,'main.dart.js'))
Object.assign(types,{wasm:'application/wasm',json:'application/json',ttf:'font/ttf',otf:'font/otf',svg:'image/svg+xml'})
console.log(flutter?'Flutter Web':'Flutter 桌面端 AI 服务')
console.log(cfg.enabled?'已配置模型 '+cfg.model:'本地模式，未配置模型')
http.createServer((req,res)=>{
 if(req.url==='/api/coach'||req.url==='/api/pikafish')return handle(req,res)
 if(flutter){
  const route=req.url.split('?')[0]
  const file=route==='/'?'index.html':route.slice(1)
  if(!/^[a-zA-Z0-9_./-]+$/.test(file)||file.split('/').some(p=>p.startsWith('.')||!p)){
   res.writeHead(404);res.end();return
  }
  const asset=path.join(web,file)
  if(!fs.statSync(asset,{throwIfNoEntry:false})?.isFile()){
   res.writeHead(404);res.end();return
  }
  res.setHeader('Content-Type',types[path.extname(file).slice(1)]||'application/octet-stream')
  res.setHeader('Cache-Control','no-cache')
  fs.createReadStream(asset).pipe(res)
  return
 }
 res.writeHead(req.url==='/'?200:404,{'Content-Type':'text/plain; charset=utf-8'})
 res.end('弈阶 AI 服务正在运行。请打开客户端，或先构建 Flutter Web 后重启服务。')
}).listen(port,'127.0.0.1',()=>console.log('http://localhost:'+port))

