const start=[-1,-2,-3,-4,-5,-4,-3,-2,-1,...Array(10).fill(0),-6,0,0,0,0,0,-6,0,-7,0,-7,0,-7,0,-7,0,-7]
start.push(...Array(18).fill(0),...start.slice().reverse().map(x=>-x))
const X=i=>i%9,Y=i=>Math.floor(i/9),nameOf=p=>(p>0?' 車馬相仕帥炮兵':' 車馬象士將砲卒')[Math.abs(p)]
const dirs=[[1,0],[-1,0],[0,1],[0,-1]]
function raw(b,i){
 const p=b[i],s=Math.sign(p),x=X(i),y=Y(i),out=[]
 function add(a,c){
  if(a>=0&&a<9&&c>=0&&c<10&&s*b[c*9+a]<=0)out.push(c*9+a)
 }
 for(const [u,v] of dirs){
  const a=x+u,c=y+v,d=u+9*v
  switch(Math.abs(p)){
   case 1: case 6:{
    let screen=false
    for(let h=a,k=c;h>=0&&h<9&&k>=0&&k<10;h+=u,k+=v){
     if(b[h+k*9]){
      if(Math.abs(p)==1||screen){add(h,k);break}
      screen=true
     }else if(!screen)add(h,k)
    }
    break
   }
   case 2: if(!b[i+d])for(let t of [-1,1])add(x+2*u+t*v,y+2*v+t*u)
    break
   case 3: if(!b[i+d+u*9-v]&&(y+2*(v+u)-4.5)*s>0)add(x+2*(u-v),y+2*(v+u))
    break
   case 4: case 5:{
    let h=a,k=c
    if(Math.abs(p)==4){h-=v;k+=u}
    if(h>=3&&h<=5&&(k-4.5)*s>=2.5)add(h,k)
    if(Math.abs(p)==5&&v==-s)for(let j=i+d;j>=0&&j<90;j+=d)if(b[j]){
     if(b[j]==-p)out.push(j)
     break
    }
    break
   }
   case 7: if(v==-s||(!v&&(y-4.5)*s<0))add(a,c)
  }
 }
 return out
}
function check(b,s){
 const king=b.indexOf(5*s)
 if(king<0)return true
 for(let i=0;i<90;i++)if(b[i]*s<0&&raw(b,i).includes(king))return true
 return false
}
function play(b,[i,j]){
 const n=b.slice()
 n[j]=n[i];n[i]=0
 return n
}
function moves(b,s){
 const m=[]
 for(let i=0;i<90;i++)if(b[i]*s>0)for(const j of raw(b,i)){
  if(!check(play(b,[i,j]),s))m.push([i,j])
 }
 return m
}
function value(b){
 let v=0
 b.forEach((p,i)=>{
  if(!p)return
  const t=Math.abs(p),s=Math.sign(p),r=s>0?9-Y(i):Y(i)
  v+=s*([0,900,410,210,210,10000,450,100][t]+(t==7?r*7+(r>=5?80:0):[1,2,6].includes(t)?Math.min(r,4)*5-Math.abs(X(i)-4)*4:0))
 })
 return v
}
// 在搜索边界继续检查同一格上的回吃，避免把兑子误判为白赚。
function exchange(b,s,j,depth=2){
 let best=s*value(b)
 if(!depth)return best
 for(let i=0;i<90;i++){
  if(b[i]*s<=0||!raw(b,i).includes(j))continue
  const next=play(b,[i,j])
  if(!check(next,s))best=Math.max(best,-exchange(next,-s,j,depth-1))
 }
 return best
}
function search(b,s,d,alpha=-Infinity,beta=Infinity,capture=-1){
 if(!d){
  if(check(b,s)){
   const replies=moves(b,s)
   if(!replies.length)return -50000
   return Math.max(...replies.map(m=>s*value(play(b,m))))
  }
  return capture<0?s*value(b):exchange(b,s,capture)
 }
 let best=-50000-d
 for(const m of moves(b,s).sort((a,c)=>Math.abs(b[c[1]])-Math.abs(b[a[1]]))){
  best=Math.max(best,-search(play(b,m),-s,d-1,-beta,-alpha,b[m[1]]?m[1]:-1))
  alpha=Math.max(alpha,best)
  if(alpha>=beta)break
 }
 return best
}
function rank(b,s,d=2){
 return moves(b,s).map(m=>({m,v:-search(play(b,m),-s,d-1,-Infinity,Infinity,b[m[1]]?m[1]:-1)})).sort((a,c)=>c.v-a.v)
}
function choose(b,l){
 const list=rank(b,-1,l>=3?3:2)
 const pool=list.filter(a=>a.v>=list[0].v-[700,310,110,35,0][l])
 // 新手档偶尔放过战术机会，但仍然必须应将。
 if(l<=1&&Math.random()<(l===0?.65:.28))return list[Math.floor(Math.random()*list.length)].m
 return pool[Math.floor(Math.random()**(1+l)*pool.length)].m
}
if(typeof importScripts==='function'){
 self.onmessage=({data})=>self.postMessage(choose(data.board,data.level))
}
if(typeof module!=='undefined')module.exports={start,play,moves,rank,notation,nameOf,check,raw}
function notation(b,[i,j]){
 const p=b[i],s=Math.sign(p),num=n=>s>0?'零一二三四五六七八九'[n]:String(n),file=k=>num(s>0?9-X(k):X(k)+1)
 const peers=b.map((v,k)=>p==v&&X(k)==X(i)?k:-1).filter(k=>k>=0)
 if(s<0)peers.reverse()
 const a=peers.indexOf(i)
 const prefix=peers.length==1?nameOf(p)+file(i):(a==0?'前':a==peers.length-1?'后':peers.length==3?'中':num(a+1))+nameOf(p)
 const dy=(Y(i)-Y(j))*s
 return prefix+(dy>0?'进':dy<0?'退':'平')+(X(i)==X(j)?num(Math.abs(dy)):file(j))
}

