// Run with Node 18+ and Python 3: node --test tools/test_split_web.mjs
// No browser, network, Godot installation, or game assets needed.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { randomBytes, createHash, webcrypto } from 'node:crypto';
import { mkdtempSync, mkdirSync, readFileSync, writeFileSync, existsSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { after, test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { gzipSync } from 'node:zlib';

const root = mkdtempSync(join(tmpdir(), 'crossing-test-'));
after(() => rmSync(root, {recursive: true, force: true}));
const source = join(root, 'web'), out = join(root, 'split');
const script = fileURLToPath(new URL('split_web.py', import.meta.url));
const template = readFileSync(new URL('../web/page.html', import.meta.url), 'utf8');
const marker = 'onloadprogress(reader, controller).then(function () {';
const run = (dest = out) => execFileSync('python3', [script, source, dest], {stdio: 'pipe'});
const size = 1024 * 1024;
const payloads = {pck: randomBytes(2 * size + 473), wasm: randomBytes(size + 257)};
mkdirSync(source);
writeFileSync(join(source, 'index.html'), template);
writeFileSync(join(source, 'index.js'), marker + ' controller.close(); });');
writeFileSync(join(source, 'NOTICES.txt'), 'test notice');
for (const [type, data] of Object.entries(payloads)) {
	writeFileSync(join(source, 'index.' + type + '.gz'), gzipSync(data, {level: 1}));
}
run();
const page = readFileSync(join(out, 'index.html'), 'utf8');
const manifest = label => JSON.parse(page.split('const ' + label + 'Files = ')[1].split(';')[0]);
const campaign = manifest('campaign'), engine = manifest('engine');
const chunk = name => readFileSync(join(out, name));

// Run the production fetch interceptor. Substitute only the network, timers and page globals.
function loader(fetchPart, html = page, crypto = webcrypto) {
	const block = html.slice(html.indexOf("let campaignError = ''"), html.indexOf('</script>', html.indexOf("let campaignError = ''")));
	const window = {fetch: (url, opts) => fetchPart(new URL(url, 'https://game.test/').pathname.split('/').pop(), opts)};
	const messages = [];
	const timers = (fn, ms) => setTimeout(fn, ms === 60000 ? 100 : 1);
	const start = new Function('window', 'document', 'setTimeout', 'crypto', 'globalThis', 'display',
		block + '\nshowDownloadError = display;');
	start(window, {baseURI: 'https://game.test/'}, timers, crypto, {crypto}, text => messages.push(text));
	return {fetch: window.fetch, messages};
}
const content = async response => Buffer.from(await response.arrayBuffer());
const noReply = signal => new Promise((_, reject) =>
	signal.addEventListener('abort', () => reject(signal.reason), {once: true}));

test('build preserves archive bytes, notices, runtime fix and 1 MiB part hashes', () => {
	for (const [label, type, files] of [['engine', 'wasm', engine], ['campaign', 'pck', campaign]]) {
		assert.ok(files.length > 1);
		const parts = files.map(({name, size: bytes, sha256}, i) => {
			const body = chunk(name);
			assert.equal(name, label + '-' + String(i).padStart(2, '0') + '-' + sha256.slice(0, 16) + '.bin');
			assert.equal(body.length, bytes);
			assert.equal(createHash('sha256').update(body).digest('hex'), sha256);
			assert.ok(bytes > 0 && bytes <= size);
			if (i + 1 < files.length) assert.equal(bytes, size);
			return body;
		});
		const archive = 'index.' + type + '.gz';
		assert.deepEqual(Buffer.concat(parts), readFileSync(join(source, archive)));
		assert.ok(!existsSync(join(out, archive)));
	}
	assert.equal(chunk('NOTICES.txt').toString(), 'test notice');
	assert.ok(chunk('index.js').toString().includes('return ' + marker));
	assert.throws(() => run(), /empty directory/);
	writeFileSync(join(source, 'index.js'), 'unfamiliar runtime');
	assert.throws(() => run(join(root, 'other')), /Review the progress reader/);
});

test('both streams recover from broken, truncated, corrupt, delayed and HTTP 503 parts', async () => {
	const calls = new Map();
	const {fetch, messages} = loader(async (name, {signal, cache}) => {
		const count = (calls.get(name) || 0) + 1;
		calls.set(name, count);
		const body = chunk(name);
		if (count === 1) {
			if (name === campaign[0].name) throw new TypeError('network down');
			if (name === campaign[1].name) return new Response(body.subarray(0, 19));
			if (name === campaign[2].name) return new Response(null, {status: 503});
			if (name === engine[0].name) { body[12] ^= 1; return new Response(body); }
			if (name === engine[1].name) return noReply(signal);
		}
		assert.equal(cache, 'reload');
		return new Response(body);
	});
	await Promise.all(Object.entries(payloads).map(async ([type, bytes]) => {
		const response = await fetch('index.' + type + '?revision=1');
		assert.equal(response.headers.get('Content-Type'), type === 'pck' ? 'application/octet-stream' : 'application/wasm');
		assert.deepEqual(await content(response), bytes);
	}));
	for (const {name} of [...campaign, ...engine]) assert.equal(calls.get(name), 2);
	assert.deepEqual(messages, []);
});

test('permanent failure reports the part and cancels outstanding engine downloads', async () => {
	let aborted = false;
	const {fetch, messages} = loader(async (name, {signal}) => {
		if (name === engine[0].name) {
			signal.addEventListener('abort', () => { aborted = true; });
			return noReply(signal);
		}
		if (name === campaign[1].name) return new Response(null, {status: 404});
		return new Response(chunk(name));
	});
	const responses = await Promise.all([fetch('index.wasm'), fetch('index.pck')]);
	const result = await Promise.allSettled(responses.map(content));
	assert.deepEqual(result.map(r => r.status), ['rejected', 'rejected']);
	assert.equal(aborted, true);
	assert.equal(messages.length, 1);
	assert.match(messages[0], /story part 2 .*404/);
});

test('repeated checksum failures stop at three attempts', async () => {
	let calls = 0;
	const {fetch, messages} = loader(async name => {
		calls++;
		const data = chunk(name);
		data[1] ^= 1;
		return new Response(data);
	});
	await assert.rejects(content(await fetch('index.wasm')), /Checksum mismatch/);
	assert.equal(calls, 3);
	assert.match(messages[0], /engine part 1/);
});

test('caller cancellation stops retries', async () => {
	const abort = new AbortController();
	let calls = 0;
	const {fetch, messages} = loader((_, {signal}) => { calls++; return noReply(signal); });
	const response = await fetch('index.pck', {signal: abort.signal});
	const result = assert.rejects(content(response), {name: 'AbortError'});
	await delay(1);
	abort.abort();
	await result;
	assert.equal(calls, 1);
	assert.deepEqual(messages, []);
});

test('unsplit and offline loaders still accept gzip or already-decoded bodies', async () => {
	const {fetch} = loader(async name => {
		if (name === 'index.wasm.gz') return new Response(payloads.wasm);
		if (name === 'index.pck.gz') return new Response(gzipSync(payloads.pck));
		return new Response('other');
	}, template, null);
	for (const [kind, data] of Object.entries(payloads)) assert.deepEqual(await content(await fetch('index.' + kind)), data);
	assert.equal(await (await fetch('other.txt')).text(), 'other');
});

test('split build refuses unchecked parts without secure web crypto', async () => {
	const {fetch} = loader(() => { throw new Error('unexpected fetch'); }, page, null);
	await assert.rejects(fetch('index.wasm'), /HTTPS/);
});
