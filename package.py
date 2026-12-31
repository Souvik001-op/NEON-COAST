"""Run after a Godot 4.4.1 Web release export. Standard Python 3 only."""
import base64, gzip, json, shutil, zipfile
from pathlib import Path
here = Path(__file__).resolve().parent
game = here.parent
out = game.parent / 'output'
site = out / 'web'
for name in ['cover.webp','display.ttf','mark.svg','font-license.txt','game.css','play.js']:
    shutil.copyfile(here / name, site / name)
for name in ['index.wasm','index.pck','index.js']:
    (site / (name+'.gz')).write_bytes(gzip.compress((site/name).read_bytes(), compresslevel=6,mtime=0))

# Inline the same exported engine, shaders, assets and audio worklets. Blob
# URLs keep audio module loads local, even in a browser opened via file://.
def b64(file):
    return base64.b64encode((site/file).read_bytes()).decode()
def uri(file, kind):
    return 'data:'+kind+';base64,'+b64(file)
def script(source):
    return '<script>'+source.replace('</script','<\\/script')+'</script>'

doc = (site/'index.html').read_text()
doc = doc.replace('<link rel="preload" href="cover.webp" as="image">','')
doc = doc.replace('href="mark.svg"','href="'+uri('mark.svg','image/svg+xml')+'"')
css = (site/'game.css').read_text().replace('cover.webp',uri('cover.webp','image/webp')).replace('display.ttf',uri('display.ttf','font/ttf'))
doc = doc.replace('<link rel="stylesheet" href="game.css">','<style>'+css+'</style>')
engine = (site/'index.js').read_text()
if 'return fetch(file).then' not in engine:
    raise RuntimeError('Unexpected loader. Use the official Godot 4.4.1 Web template.')
loader = """
const offlineFiles = %s;
async function readEmbedded(name){
 const key=name.endsWith('.wasm')?'wasm':'pck';
 const text=atob(offlineFiles[key]);
 const data=new Uint8Array(text.length);
 for(let i=0;i<text.length;i++)data[i]=text.charCodeAt(i);
 const st=new Blob([data]).stream().pipeThrough(new DecompressionStream('gzip'));
 return new Response(st,{headers:{'Content-Type':key==='wasm'?'application/wasm':'application/octet-stream'}});
}
""" % json.dumps({k:b64('index.'+k+'.gz') for k in ('pck','wasm')})
engine=engine.replace('return fetch(file).then','return readEmbedded(file).then')
for audio in ['audio.worklet.js','audio.position.worklet.js']:
    filename='index.'+audio
    token='return `${loadPath}.'+audio+'`;'
    assert token in engine
    engine=engine.replace(token,"return URL.createObjectURL(new Blob(["+json.dumps((site/filename).read_text())+"],{type:'text/javascript'}));")
doc=doc.replace('<script src="index.js" defer></script>',script(loader+engine))
doc=doc.replace('src="mark.svg"','src="'+uri('mark.svg','image/svg+xml')+'"')
doc=doc.replace('href="font-license.txt"','href="'+uri('font-license.txt','text/plain')+'"')
import re
doc=re.sub(r'<a href="NEON-COAST.zip".*?</a>','<span>OFFLINE</span>',doc)
js=(site/'play.js').read_text().replace('src="mark.svg"','src="'+uri('mark.svg','image/svg+xml')+'"')
js=js.replace('href="font-license.txt"','href="'+uri('font-license.txt','text/plain')+'"')
js=js.replace('<a href="NEON-COAST.zip" download>${icons.down} Download game</a>','<span>OFFLINE</span>')
doc=doc.replace('<script src="play.js" defer></script>',script(js))
offline=out/'NEON-COAST.html'
offline.write_text(doc)
with zipfile.ZipFile(out/'NEON-COAST.zip','w',compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
    z.write(offline,offline.name)
    for path in sorted(game.rglob('*')):
        if path.is_file() and not any(k in path.parts for k in ['.godot','.git','__pycache__']):
            z.write(path,path.relative_to(game.parent))
shutil.copyfile(out/'NEON-COAST.zip',site/'NEON-COAST.zip')
print('Created the hosted build, offline HTML and source archive in',out)
