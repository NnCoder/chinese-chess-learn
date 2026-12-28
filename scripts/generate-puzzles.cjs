const fs=require('node:fs')
const {moves,play,check,raw,notation}=require('../server/engine.js')
const original=require('../client/courses.json').slice(0,34)
let seed=718235
const pick=a=>a[Math.floor((seed=(Math.imul(1664525,seed)+1013904223)>>>0)/4294967296*a.length)]
const seq=(n,offset=0)=>Array.from({length:n},(_,i)=>i+offset)
const args=process.argv[2]||'expanded-courses.json'
function solve(b,d,seen=new Set()){
 if(!d||seen.has(b.join()))return
 seen.add(b.join())
 let best
 for(const m of moves(b,1)){
  const c=play(b,m)
  if(!check(c,-1))continue
  const replies=moves(c,-1)
  if(!replies.length)return [m]
  if(replies.length!==1||d===1||best?.length===3)continue
  const tail=solve(play(c,replies[0]),d-1,new Set(seen))
  if(tail&&(!best||tail.length+2<best.length))best=[m,replies[0],...tail]
 }
 return best
}
const topics={
 '马后炮':'马控制将的侧路，炮隔马打将。','重炮':'两炮同线，前炮作架，后炮发力。','闷宫':'利用黑士作炮架，观察将的出路如何被堵住。','挂角马':'马入九宫士角，留意马腿是否畅通。','卧槽马':'马从底象前方将军，其他棋子封住退路。','双将':'最后一手同时形成两路将军。','双车错':'两车交替将军，一车封路，一车进攻。','车杀':'用车控制直线，先看将能否横移。','炮杀':'找准炮架，再封住黑将的退路。','马杀':'先找能跳到的将军点，再检查马腿。','兵杀':'过河兵可以横走，用它控制九宫里的关键格。'}
function classify(b,line){
 let prev
 for(const [i,j] of line){if(b[i]>0)prev=b; b=play(b,[i,j])}
 const k=b.indexOf(-5),att=seq(90).filter(i=>b[i]>0&&raw(b,i).includes(k))
 if(att.length>1)return '双将'
 const i=att[0],p=b[i]
 if(p===6){
  const delta=Math.sign(k-i)*(k%9===i%9?9:1)
  let j=i+delta;while(!b[j])j+=delta
  if(b[j]===6)return '重炮'
  if(b[j]===2&&Math.abs(k-j)===2*Math.abs(delta))return '马后炮'
  if(b[j]===-4&&k===4&&b[3]&&b[5])return '闷宫'
 }
 if(p===2&&[3,5,21,23].includes(i))return '挂角马'
 if(p===2&&[11,15].includes(i))return '卧槽马'
 if(p===1&&line.length>=3&&prev[line.at(-3)[1]]===1&&line.at(-1)[0]!==line.at(-3)[1]&&b[line.at(-3)[1]]===1)return '双车错'
 return ['','车杀','马杀','','','','炮杀','兵杀'][p]
}
const seen=new Set(),counts={},out=[]
for(let attempt=0;attempt<60000&&out.length<300;attempt++){
 const b=Array(90).fill(0)
 function place(p,slots){let i=pick(slots.filter(j=>!b[j]));if(i!==undefined)b[i]=p}
 place(-5,[3,4,4,4,5,12,13,14])
 place(5,[84,85,86])
 for(let i=0,n=pick([0,1,1,2,2]);i<n;i++)place(-4,[3,5,13,21,23])
 if(pick([0,1]))place(-3,[2,6,18,22,26,38,42])
 if(pick([0,1]))place(pick([-1,-2,-6]),seq(40,9))
 const pieces=pick([[1,2],[1,1],[2,6],[6,6],[1,7],[2,7],[6,7],[1,6],[2,2],[7,7]])
 for(const p of pieces)place(p,p===7?seq(27,9):seq(54))
 if(pick([0,1]))place(7,seq(27,9))
 if(check(b,1)||check(b,-1))continue
 const line=solve(b,4)
 if(!line)continue
 const d=(line.length+1)/2,topic=classify(b,line)
 if(!topic)continue
 const key=topic+d
 if((counts[key]||0)>=(out.length>=140?[0,7,10,14,18][d]:['车杀','马杀','炮杀','兵杀'].includes(topic)?7:5))continue
 const mirror=b.map((_,i)=>b[i+8-2*(i%9)])
 if(seen.has(b.join())||seen.has(mirror.join()))continue
 seen.add(b.join())
 counts[key]=(counts[key]||0)+1
 let c=b
 const text=line.map(m=>{const t=notation(c,m);c=play(c,m);return t}).join('，')
 out.push([topic+' · '+d+'步杀 '+String(counts[key]).padStart(2,'0'),'红先，限步将死。',topics[topic]+' 参考走法：'+text+'。',b,...line])
}
console.log(out.length,counts)
fs.writeFileSync(args,JSON.stringify([...original,...out]))

