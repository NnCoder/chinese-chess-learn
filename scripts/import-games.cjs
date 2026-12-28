// Source: https://github.com/jxsword/qp-corpus/tree/main/CGLemon-PGN/wxf/ICCS
const fs=require('node:fs'),{start,moves,play}=require('../server/engine.js')
const source=fs.readFileSync(process.argv[2],'utf8').split('[Game "Chinese Chess"]')
const games=[],seen=new Set(),openings=new Map()
function square(s){return (9-Number(s[1]))*9+s.charCodeAt(0)-65}
for(const game of source){
 const tag=k=>game.match(new RegExp('\\['+k+' "([^"]+)"'))?.[1]
 const result=tag('Result')
 if(!result||!game.trim().endsWith(result)||!tag('FEN')?.startsWith('rnbakabnr/9/1c5c1/p1p1p1p1p/9/9/P1P1P1P1P/1C5C1/9/RNBAKABNR w'))continue
 const body=game.split('[Format "ICCS"]')[1]?.trim()
 if(!body)continue
 const tokens=body.split(/\s+/).filter(s=>!/^\d+\.$/.test(s))
 if(tokens.pop()!==result||tokens.length<28||tokens.length>180||!tokens.every(s=>/^[A-I]\d-[A-I]\d$/.test(s)))continue
 const first=tokens[0],key=tokens.slice(0,10).join('')
 if(seen.has(key)||(openings.get(first)||0)>=14)continue
 let b=start,line=[]
 for(const token of tokens){
  const [i,j]=token.split('-').map(square)
  if(!moves(b,line.length%2?-1:1).some(m=>m[0]===i&&m[1]===j))break
  line.push([i,j]); b=play(b,[i,j])
 }
 if(line.length!==tokens.length)continue
 seen.add(key);openings.set(first,(openings.get(first)||0)+1)
 games.push({red:tag('Red'),black:tag('Black'),event:tag('Event'),result,line})
 if(games.length===60)break
}
console.log(games.length,openings)
if(games.length===60)fs.writeFileSync('client/games.json',JSON.stringify(games))

