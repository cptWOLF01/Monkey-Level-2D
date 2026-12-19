// Room paths: A-E lower, F-J middle, K-O upper. First/last are spawn/door.
// Columns after the path: ledge behavior (p spikes, c crumble, m move,
// s solid), crusher targets, decoys. Per-map offsets vary the jump arcs.
const fs = require('fs');
const rooms = [
'AGLCHO pcmc C B',
'FBLHNO mpcp B D',
'AKGMIE scmm G D',
'AGCINLF pcmsm C B',
'ABLMCIO cpmsc B D',
'FLBDNJE pmcmp D G',
'AGLMCDE cpmps C J',
'AKBHDNO mcpmp B I',
'AGMCDJO pcsmp D B',
'ABKHNIE cpmcp B G',
'AKLMNOJEDB pcmscpmp D H',
'AGMNIJE spcmp G B',
'AKBCMNO pcmps B D',
'ABGLMNOJ mpccpm B E',
'ABHDINO cmpmp D J',
'AFLCMIEJ pcmcsp C B',
'AGBMHNO mmcpc B I',
'AKGHNDEJ cpsmpc D B',
'FGKCMNJO pscmcp C D',
'AKLMNIJE cmpmpc I B',
'AGKLCNIE mcpmpc C B',
'ABHLDNOJ pmcmcp D G',
'AGMBHJDE cmpspm B C',
'AFBLCHINO mpcscmp C D',
'AGCHMNO pmcps C B',
'AKGHBDNJ cmpsmp D C',
'ABLHMIJO mcpmcs B D',
'AGKLHCDE pmcpmc C I',
'FGLCMNJE cpmscp B G',
'AGBMHINO smpcmp C D',
'ABLGMIDJO pcmpmcp D H',
'ABGLMNOE mcsmpc B C',
'AKGBCMNO pcmsmp B I',
'ABHLMIDJO cmpspmc D G',
'AGLHCNIE pmcpmc C B',
'ABCHNMLF pcmcps C G',
'AGCINMLKF cpmcpsm C J',
'AKBGLHNDE cmpmpsc B C',
'AKLMNOJDC pcmpmsc D B',
'ABFKLMNOJE mcpscmpc B D',
'AFKLMNOJDC pmcpmcps D B',
'ABFGHLMNOE cpmpcmps B D',
'CGMLHINJ pcmscp D B',
'CGLMIH pmcp G D'
];
if(rooms.length!==44)throw Error(rooms.length);
const variants=[0,0,0,0,0,0,0,0,0,0,6,13,0,0,5,0,1,0,0,0,0,0,0,3,5,2,0,0,2,1,0,4,0,0,0,3,1,0,0,0,0,0,2,1];
const colors=[7,1,95,183,183];
for(let n=1;n<=6;n++)fs.copyFileSync('assets/sample/'+n+'.tmx','assets/maps/'+n+'.tmx');
rooms.forEach((line,index)=>{
 const n=index+7;
 const variant=variants[index];
 const layout=n+variant*103;
 const [path,types,press,decoys]=line.split(' ');
 if(new Set(path).size!==path.length||path.length!==types.length+2)throw Error(n+' '+line);
 const markers=[],terrain=[];
 const flip=n%4===0||n%7===1;
 const mirror=x=>flip?480-x:x;
 const point=k=>{
   const i=k.charCodeAt(0)-65;
   return [mirror(50+i%5*95+Math.round(10*Math.sin(layout*1.34+i*2.4))),190-Math.floor(i/5)*60+Math.round(9*Math.cos(layout*1.87+i*3.64))];
 };
 function obj(name,x,y,w=1,h=1){
   const id=markers.length+1;
   markers.push(`<object id="${id}" name="${name}" x="${x}" y="${y}" width="${w}" height="${h}"/>`);
   return id;
 }
 function island(k,type,marker,w){
   const [x,y]=point(k),left=x-w/2;
   const id=obj(type,left,y,w,14);
   obj(marker,x,y);
   const count=Math.max(3,Math.round(w/16)),h=w>52?15:12;
   const theme=colors[Math.floor((n-1)/10)];
   for(let row=0;row<2;row++)for(let col=0;col<count;col++){
     const gid=theme+row*44+(col===0?0:col===count-1?2:1);
     const a=Math.round(col*w/count),b=Math.round((col+1)*w/count);
     terrain.push(`<object id="${100+terrain.length}" name="ledge-${id}" gid="${gid}" x="${left+a}" y="${y+(row+1)*h}" width="${b-a}" height="${h}"/>`);
   }
 }
 island(path[0],'safe','start',60);
 [...types].forEach((code,i)=>island(path[i+1],({m:'move',p:'pop',c:'crumble',s:'safe'})[code],'fruit'+i,Math.max(54,58+((n+5*i)%9)-Math.floor(n/5))));
 island(path.at(-1),'safe','exit',62);
 [...decoys].forEach((k,i)=>{if(!path.includes(k))island(k,'safe','fake'+i,34)});
 const centers=[...path,...decoys].map(point);
 // Orbit and rail anchors never occupy a landing.
 const positions=[];
 for(let x of [97,192,287,382])for(let y of [94,153,216]){
   const gap=Math.min(...centers.map(([a,b])=>Math.hypot(a-x,b-10-y)));
   if(gap>43)positions.push([x,y]);
 }
 positions.sort(([x,y],[a,b])=>Math.sin(x+y*layout)-Math.sin(a+b*layout));
 const used=[];
 for(const [x,y] of positions){
   if(used.some(([a,b])=>Math.hypot(x-a,y-b)<84))continue;
   const themeHazard=n>=41?'ghost':n>=21&&n<=30?'lava':null;
   obj(themeHazard&&used.length%2===0?themeHazard:(used.length+n)%2?'ball':'saw',x,y,26+(x+n)%10);
   used.push([x,y]);
   if(used.length===(n<14?2:n<36?3:4))break;
 }
 for(const k of press)obj('press',...point(variant ? path[1+variant%types.length] : k),0);
 const bots=n===17?5:n<13?1:n<32?2:3;
 for(let j=0;j<bots;j++)obj('bot',j%2?13:467,[120,92,178,151,61][j],0);
 fs.writeFileSync('assets/maps/'+n+'.tmx',`<?xml version="1.0" encoding="UTF-8"?>
<map version="1.10" orientation="orthogonal" renderorder="right-down" width="30" height="17" tilewidth="16" tileheight="16" nextlayerid="3" nextobjectid="${100+terrain.length}">
<tileset firstgid="1" name="Pixel Frog Terrain" tilewidth="16" tileheight="16" tilecount="242" columns="22"><image source="../images/terrain.png" width="352" height="176"/></tileset>
<objectgroup id="2" name="Terrain" draworder="index">
${terrain.join('\n')}
</objectgroup>
<objectgroup id="1" name="Room" opacity="0.4">
${markers.join('\n')}
</objectgroup></map>\n`);
});

