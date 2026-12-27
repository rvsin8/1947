// Run with Node 22+ against the Godot template or a supplied exported index.html.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';
import { gzipSync } from 'node:zlib';

const html = readFileSync(process.argv[2] || 'web/page.html', 'utf8')
	.replace('$GODOT_CONFIG', '{}').replace('$GODOT_THREADS_ENABLED', 'false');
const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m => m[1]);
assert.equal(scripts.length, 2);

async function boot({ protocol = 'http:', missing = [], engine = true, fail = false } = {}) {
	const clock = new Map();
	const elements = {};
	for (const name of ['front', 'words', 'track', 'bar', 'again', 'canvas', 'local']) {
		elements[name] = { style: {}, hidden: name === 'again' || name === 'local', classList: new Set(),
			addEventListener(key, fn) { this[key] = fn; }, focus() { this.focused = true; } };
	}
	const page = {
		location: { protocol, reload() { page.reloaded = true; } },
		document: { getElementById: key => elements[key], addEventListener() {} },
		navigator: {}, console: { error() {} }, addEventListener() {},
		setTimeout(fn, delay) { clock.set(delay, fn); return delay; },
		clearTimeout(delay) { clock.delete(delay); },
		fetch: async path => { page.path = path; return page.response; },
		ReadableStream, Response, DecompressionStream
	};
	if (engine) {
		page.Engine = class {
			static getMissingFeatures() { return missing; }
			startGame(opts) {
				if (fail) { throw new Error('Startup failed'); }
				page.progress = opts.onProgress;
				return Promise.resolve();
			}
		};
	}
	page.window = page;
	for (const script of scripts) { runInNewContext(script, page); }
	await new Promise(resolve => setImmediate(resolve));
	return { page, clock, ...elements };
}

for (const [options, message, retry] of [
	[{ protocol: 'file:' }, /PLAY.txt/, false],
	[{ engine: false }, /index.js/, true],
	[{ missing: ['WebGL 2'] }, /hardware acceleration/, false],
	[{ fail: true }, /Startup failed/, true],
]) {
	const ui = await boot(options);
	assert.match(ui.words.textContent, message);
	assert.equal(ui.local.hidden, options.protocol !== "file:");
	assert.equal(ui.again.hidden, !retry);
	assert.equal(ui.track.hidden, true);
	assert(!ui.clock.has(40000));
}

const ui = await boot();
ui.page.progress(1, 0);
ui.page.progress(1, 2);
assert.equal(ui.bar.style.width, '50.0%');
ui.clock.get(40000)();
ui.page.progress(1, 2);
assert(!ui.front.hidden && !ui.again.hidden && !ui.canvas.focused);
ui.page.gameIsReady();
ui.clock.get(750)();
assert(ui.front.hidden && ui.again.hidden && ui.canvas.focused);
ui.canvas.webglcontextlost();
ui.page.progress(2, 2);
assert.match(ui.words.textContent, /picture/);
assert(!ui.front.hidden && !ui.again.hidden);
ui.again.click();
assert(ui.page.reloaded);

const data = Buffer.from('GDPC test payload');
for (const bytes of [data, gzipSync(data)]) {
	ui.page.response = new Response(new ReadableStream({
		start(to) {
			to.enqueue(bytes.subarray(0, 1));
			to.enqueue(bytes.subarray(1));
			to.close();
		}
	}));
	const result = await ui.page.fetch('index.pck?v=3');
	assert.equal(ui.page.path, 'index.pck.gz?v=3');
	assert.deepEqual(Buffer.from(await result.arrayBuffer()), data);
}
ui.page.response = new Response('', { status: 404 });
await assert.rejects(ui.page.fetch('index.wasm'), /HTTP 404/);
ui.page.response = new Response(new Uint8Array([31]));
await assert.rejects(ui.page.fetch('index.pck'), /Incomplete/);
for (const type of ['wasm', 'pck']) {
	for (const wrong of ['<!doctype html>', gzipSync('index fallback')]) {
		ui.page.response = new Response(wrong);
		await assert.rejects(ui.page.fetch('index.' + type), /Expected game data/);
	}
}
const wasm = Buffer.from([0, 97, 115, 109, 1, 0, 0, 0]);
for (const bytes of [wasm, gzipSync(wasm)]) {
	ui.page.response = new Response(new ReadableStream({
		start(to) {
			for (const byte of bytes) to.enqueue(Uint8Array.of(byte));
			to.close();
		}
	}));
	const reply = await ui.page.fetch('index.wasm');
	assert.equal(reply.headers.get('content-type'), 'application/wasm');
	assert.deepEqual(Buffer.from(await reply.arrayBuffer()), wasm);
}
console.log('Web loader scenarios passed');
