// Takes the README screenshots from the real demo app, running in headless Chrome.
//
//   flutter build web --dart-define=DEMO_MODE=true
//   node tool/take_screenshots.mjs build/web docs/screenshots [path-to-chrome]
import { spawn } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { extname, join, normalize } from 'node:path';

const [webDir = 'build/web', outDir = 'docs/screenshots',
  chrome = 'C:/Program Files/Google/Chrome/Application/chrome.exe'] = process.argv.slice(2);
const PHONE = { width: 393, height: 852, deviceScaleFactor: 2, mobile: true };
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png' };

mkdirSync(outDir, { recursive: true });
const server = createServer((request, response) => {
  const path = normalize(new URL(request.url, 'http://x').pathname);
  try {
    const body = readFileSync(join(webDir, path === normalize('/') ? 'index.html' : path));
    response.writeHead(200, { 'Content-Type': TYPES[extname(path)] ?? (path.length < 2 ? 'text/html' : 'application/octet-stream') });
    response.end(body);
  } catch {
    response.writeHead(404).end();
  }
}).listen(0, '127.0.0.1');
await new Promise((done) => server.once('listening', done));
const origin = `http://127.0.0.1:${server.address().port}`;

const browser = spawn(chrome, ['--headless=new', '--remote-debugging-port=0', '--no-first-run',
  `--user-data-dir=${mkdtempSync(join(tmpdir(), 'bolman-shots-'))}`, 'about:blank']);
const browserUrl = await new Promise((done, fail) => {
  let log = '';
  browser.stderr.on('data', (chunk) => {
    log += chunk;
    const match = log.match(/ws:\/\/127\.0\.0\.1:(\d+)/);
    if (match) done(`http://127.0.0.1:${match[1]}`);
  });
  browser.once('exit', () => fail(new Error(log)));
});

const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

async function openPage(locale, dark) {
  const target = await (await fetch(`${browserUrl}/json/new?about:blank`, { method: 'PUT' })).json();
  const socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((done) => socket.addEventListener('open', done, { once: true }));
  let id = 0;
  const waiting = new Map();
  socket.addEventListener('message', ({ data }) => {
    const message = JSON.parse(data);
    waiting.get(message.id)?.(message);
  });
  const send = (method, params = {}) => new Promise((done, fail) => {
    waiting.set(++id, (m) => (m.error ? fail(new Error(`${method}: ${m.error.message}`)) : done(m.result)));
    socket.send(JSON.stringify({ id, method, params }));
  });
  const evaluate = async (expression) => (await send('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true })).result.value;

  await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', PHONE);
  await send('Page.addScriptToEvaluateOnNewDocument', {
    source: `localStorage.setItem('flutter.onboarding_seen','true');localStorage.setItem('flutter.app_locale','"${locale}"');`,
  });
  await send('Page.navigate', { url: origin });

  // Flutter paints on a canvas; its accessibility tree is what can be clicked.
  const find = (text) => evaluate(`(() => {
    document.querySelector('flt-semantics-placeholder')?.click();
    const label = (e) => (e.getAttribute('aria-label') ?? e.textContent ?? '').trim();
    const all = [...document.querySelectorAll('flt-semantics, input, textarea')].filter((e) => label(e).includes(${JSON.stringify(text)}));
    const visible = all.map((e) => e.getBoundingClientRect()).filter((r) => r.width > 0 && r.top >= 0 && r.bottom <= innerHeight + 1);
    const box = visible.sort((a, b) => a.width * a.height - b.width * b.height)[0];
    return box ? { x: box.x + box.width / 2, y: box.y + box.height / 2 } : null;
  })()`);
  const waitFor = async (text, seconds = 60) => {
    for (let i = 0; i < seconds * 4; i++) {
      const point = await find(text);
      if (point) return point;
      await sleep(250);
    }
    const seen = await evaluate(`[...document.querySelectorAll('flt-semantics')].map((e) => e.getAttribute('aria-label') ?? '').filter(Boolean).join(' | ')`);
    throw new Error(`"${text}" never appeared. On screen: ${seen}`);
  };
  const clickAt = async ({ x, y }) => {
    for (const type of ['mousePressed', 'mouseReleased']) {
      await send('Input.dispatchMouseEvent', { type, x, y, button: 'left', clickCount: 1 });
    }
    await sleep(900);
  };
  return {
    waitFor,
    click: async (text) => clickAt(await waitFor(text)),
    type: async (label, text) => {
      await clickAt(await waitFor(label));
      await send('Input.insertText', { text });
      await sleep(300);
    },
    scroll: async (y) => {
      await send('Input.dispatchMouseEvent', { type: 'mouseWheel', x: 196, y: 500, deltaX: 0, deltaY: y });
      await sleep(900);
    },
    shot: async (name) => {
      await sleep(1500);
      const { data } = await send('Page.captureScreenshot', { format: 'png' });
      writeFileSync(join(outDir, `${name}.png`), Buffer.from(data, 'base64'));
      console.log('saved', name);
    },
    close: () => socket.close(),
  };
}

let failed = false;
try {
  const p = await openPage('en');
  await p.waitFor('Continue as passenger', 90);
  await p.shot('login-en');
  await p.click('Continue as passenger');
  await p.type('Describe your trip', 'Aleppo to Damascus tomorrow');
  await p.shot('home-en');
  await p.click('Search');
  await p.waitFor('Search results');
  await p.shot('results-en');
} catch (error) {
  failed = true;
  console.error(error.message);
} finally {
  browser.kill();
  server.close();
}
process.exit(failed ? 1 : 0);
