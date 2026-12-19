// Five original 8-bar chiptune loops. MIDI notes, 16 steps per bar.
const fs=require('fs');
const scores=[
 [126,[48,53,55,52,45,53,50,55],[0,4,7,12,9,7,4,2]],
 [101,[45,41,43,40,45,38,41,40],[0,3,7,10,7,3,2,7]],
 [142,[40,40,43,38,40,36,43,35],[0,7,3,0,12,7,6,3]],
 [110,[50,45,46,48,50,53,48,45],[12,7,3,7,10,14,12,7]],
 [94,[42,38,39,37,42,45,38,37],[0,1,7,3,12,7,1,3]]
];
const rate=22050;
const hz=n=>440*Math.pow(2,(n-69)/12);
const wave=(n,t)=>hz(n)*t%1;
for(const [id,[tempo,bass,mel]] of scores.entries()){
 const beat=15/tempo,N=Math.round(128*beat*rate);
 const out=Buffer.alloc(44+2*N);
 out.write('RIFF');out.writeUInt32LE(out.length-8,4);out.write('WAVEfmt ',8);
 [16,65537,rate,rate*2,1048578].forEach((x,j)=>out.writeUInt32LE(x,16+4*j));
 out.write('data',36);out.writeUInt32LE(N*2,40);
 let seed=22;
 for(let i=0;i<N;i++){
  const step=i*128/N,bar=Math.floor(step/16),j=Math.floor(step)%16;
  const root=bass[bar],pulse=step%2,t=pulse*beat;
  const env=Math.min(1,t*180)*Math.pow(1-pulse/2,1.6);
  const lead=root+24+mel[(Math.floor(j/2)+(bar%2)*3)%8];
  const arp=root+12+mel[[0,2,1,2][j%4]];
  const noise=(seed=seed*16807%2147483647)/1073741824-1;
  const tick=step%1;
  const tri=(note,sec)=>4*Math.abs(wave(note,sec)-.5)-1;
  let v=.32*tri(root,t)*env;
  if(j<12||bar%2)v+=.12*((wave(lead,t)<.32?1:-1)+.36)*env;
  v+=.11*tri(arp,tick*beat)*Math.sin(Math.PI*tick);
  if(j%8===0||j===10)v+=.25*Math.sin(65*tick-24*tick*tick)*(1-tick)**5;
  if(j%4===2||j%8===4)v+=noise*(j%8===4?.12:.048)*(1-tick)**7;
  out.writeInt16LE(Math.round(24600*v),44+i*2);
 }
 fs.writeFileSync('assets/audio/world'+id+'.wav',out);
}
