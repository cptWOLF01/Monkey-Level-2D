// Local preview of only the compiled web directory.
const http = require('node:http');
const path = require('node:path');
const fs = require('node:fs');
const root = path.resolve(__dirname, '../build/sample');
const types = {'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html','.json':'application/json','.wav':'audio/wav','.png':'image/png','.ttf':'font/ttf','.otf':'font/otf','.tmx':'application/xml'};
http.createServer((req,res)=>{
  let file;
  try {
    const url = new URL(req.url,'http://127.0.0.1');
    file = path.resolve(root, '.'+decodeURIComponent(url.pathname==='/'?'/index.html':url.pathname));
    if(!file.startsWith(root+path.sep)||!fs.statSync(file).isFile()) throw Error();
  } catch {
    res.writeHead(404).end();
    return;
  }
  res.writeHead(200, {'Content-Type':types[path.extname(file)]||'application/octet-stream','Cache-Control':'no-store'});
  fs.createReadStream(file).pipe(res);
}).listen(8146,'127.0.0.1',()=>console.log('http://127.0.0.1:8146'));
