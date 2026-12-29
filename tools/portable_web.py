#!/usr/bin/env python3
"""Bundle an ordinary, single-threaded Godot 4.8 web export into one offline HTML file.

Usage: python3 tools/portable_web.py build/web Crossing.html
The standard export, decompressor, and game bytes stay intact. No server, CDN or
third-party Python modules required. Open the downloaded file in desktop Chrome.
"""
import argparse
import base64
import gzip
import hashlib
import html
import json
import re
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[1]
BOOT = r"""<script>
(() => {
    const makers = new Map();
    for (const block of document.querySelectorAll('script[data-crossing]')) {
        const key = block.dataset.crossing;
        if (!makers.has(key)) makers.set(key, []);
        makers.get(key).push(block);
    }
    const decode = block => {
        const encoded = block.textContent;
        if (Uint8Array.fromBase64) return Uint8Array.fromBase64(encoded);
        const bytes = atob(encoded);
        const buf = new Uint8Array(bytes.length);
        for (let i = 0; i < bytes.length; i++) buf[i] = bytes.charCodeAt(i);
        return buf;
    };
    const media = {};
    for (const [key, blocks] of makers) {
        if (!key.endsWith('.js')) continue;
        media[key] = URL.createObjectURL(new Blob(blocks.map(decode), {type:'text/javascript'}));
        blocks.forEach(block => block.remove());
        makers.delete(key);
    }
    window.crossingWorklets = media;
    window.fetch = async resource => {
        const name = new URL(resource.url || resource, document.baseURI).pathname.split('/').pop();
        const blocks = makers.get(name);
        if (!blocks) throw new Error('Missing offline resource ' + name);
        let i = 0;
        return new Response(new ReadableStream({
            pull(controller) {
                if (i >= blocks.length) { controller.close(); return; }
                const block = blocks[i++];
                controller.enqueue(decode(block));
                block.remove();
                if (i === blocks.length) makers.delete(name);
            }
        }));
    };
})();
</script>"""


def one(text, before, after):
    if text.count(before) != 1:
        raise ValueError("Unexpected Godot template. Expected exactly one " + before)
    return text.replace(before, after)


def notices():
    files = [SOURCE / "assets/CREDITS.md", SOURCE / "docs/cast/PROVENANCE.md"]
    files.extend(sorted((SOURCE / "data/licenses").glob("*.txt")))
    files.extend(sorted((SOURCE / "assets/fonts").glob("*OFL.txt")))
    if len(files) < 10:
        raise ValueError("Incomplete license texts")
    return "\n\n".join(str(f.relative_to(SOURCE)) + "\n\n" + f.read_text(encoding="utf8") for f in files)


def pack(web, output):
    if output.suffix.lower() != ".html" or output.resolve() == (web / "index.html").resolve():
        raise ValueError("Choose a separate output HTML file")
    page = (web / "index.html").read_text(encoding="utf8")
    if "threads: false" not in page or "const campaignFiles = []" not in page:
        raise ValueError("Use the unsplit, single-threaded release export")
    engine = (web / "index.js").read_text(encoding="utf8")
    streams = ["index.wasm.gz", "index.pck.gz"]
    expected = json.loads(re.search(r'"fileSizes":(\{[^}]*\})', page).group(1))
    for name in streams:
        data = gzip.decompress((web / name).read_bytes())
        if len(data) != expected[name[:-3]]:
            raise ValueError("Wrong uncompressed size for " + name)
        print(name[:-3], len(data), hashlib.sha256(data).hexdigest())
    del data
    for part in (".audio.worklet.js", ".audio.position.worklet.js"):
        streams.append("index" + part)
        engine = one(engine, "return `${loadPath}" + part + "`;",
                     "return window.crossingWorklets[" + json.dumps("index" + part) + "];")
    for icon in ("index.icon.png", "index.apple-touch-icon.png"):
        inline = base64.b64encode((web / icon).read_bytes()).decode("ascii")
        page = one(page, 'href="' + icon + '"', 'href="data:image/png;base64,' + inline + '"')
    engine = re.sub(r"</script", lambda m: "<\\/" + m.group()[2:], engine, flags=re.I)
    page = one(page, '<script src="index.js"></script>', '<script>\n' + engine + '\n</script>')
    page = one(page, "</body>", '<pre hidden id="licenses">' + html.escape(notices()) + '</pre>\n</body>')
    before, rest = page.split("<script>", 1)
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("w", encoding="utf8", newline="\n") as out:
        out.write(before)
        for name in streams:
            with (web / name).open("rb") as file:
                while chunk := file.read(192 * 1024):
                    out.write('<script type="application/octet-stream" data-crossing="' + name + '">')
                    out.write(base64.b64encode(chunk).decode("ascii"))
                    out.write("</script>\n")
        out.write(BOOT + "\n<script>" + rest)
    print(output, output.stat().st_size, hashlib.sha256(output.read_bytes()).hexdigest())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("web", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    pack(args.web, args.output)
