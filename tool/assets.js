const fs = require('fs');
// Original short square-wave arpeggios with a soft envelope.
for(const [i,notes] of [...[392,440,494,523,587,659,740,784].map(f=>[f]),[240,400],[320,200,100],[440,660,880,1320],[800,440]].entries()){
 let count=2205*notes.length,b=Buffer.alloc(44+2*count);
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);
 [16,65537,22050,44100,1048578].forEach((x,j)=>b.writeUInt32LE(x,16+4*j));
 b.write('data',36);b.writeUInt32LE(count*2,40);
 for(let t=0;t<count;t++){
  let u=t%2205/2205;
  b.writeInt16LE(Math.round(4200*Math.min(1,u*30)*(1-u)*Math.sign(Math.sin(u*notes[Math.floor(t/2205)]*.2*Math.PI))),44+t*2);
 }
 fs.writeFileSync('assets/audio/'+i+'.wav',b);
}

