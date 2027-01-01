"""Packs the web build into one HTML file that opens with a double click. For testing only: itch.io gets the ZIP.

    python3 tools/one_file.py builds/web builds/play.html
"""
import base64, gzip, pathlib, re, sys
src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
b64 = lambda data: base64.b64encode(data).decode()
html = (src / "index.html").read_text()
files = ["index.wasm", "index.pck", "index.audio.worklet.js", "index.audio.position.worklet.js"]
blobs = "".join(f'<script type="text/plain" id="f:{f}">{b64(gzip.compress((src / f).read_bytes(), 9))}</script>\n' for f in files)
shim = """<script>
const packed = {}, types = {wasm: 'application/wasm', js: 'text/javascript', pck: 'application/octet-stream'};
function unpack(name) {
  return packed[name] ??= (async () => {
    const raw = await (await realFetch('data:application/gzip;base64,' + document.getElementById('f:' + name).textContent)).blob();
    const data = await new Response(raw.stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
    return new Blob([data], {type: types[name.split('.').pop()]});
  })();
}
const nameOf = url => String(url.url || url).split('/').pop().split('?')[0];
const has = name => document.getElementById('f:' + name);
const realFetch = window.fetch.bind(window);
window.fetch = async (url, options) => {
  const name = nameOf(url);
  if (String(url).startsWith('data:') || !has(name)) return realFetch(url, options);
  const blob = await unpack(name);
  return new Response(blob, {headers: {'Content-Type': blob.type, 'Content-Length': blob.size}});
};
if (window.AudioWorklet) {
  const add = AudioWorklet.prototype.addModule;
  AudioWorklet.prototype.addModule = async function (url, options) {
    const name = nameOf(url);
    return add.call(this, has(name) ? 'data:text/javascript;base64,' + btoa(await (await unpack(name)).text()) : url, options);
  };
}
</script>
"""
engine = (src / "index.js").read_text().replace("</script", "<\\/script")
html = html.replace('"ensureCrossOriginIsolationHeaders":true', '"ensureCrossOriginIsolationHeaders":false')
tag = '<script src="index.js"></script>'
assert tag in html
html = html.replace(tag, blobs + shim + "<script>" + engine + "</script>")
for name in re.findall(r'(?:src|href)="(index[^"]*\.png)"', html):
    html = html.replace(f'"{name}"', f'"data:image/png;base64,{b64((src / name).read_bytes())}"')
out.write_text(html)
print(out, round(out.stat().st_size / 1e6, 1), "MB")
