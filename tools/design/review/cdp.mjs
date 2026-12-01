// Minimal CDP driver: node cdp.mjs <url> <script.js-file-with-steps>
import { spawn } from 'node:child_process';
import fs from 'node:fs';
const [,, url, stepsFile] = process.argv;
const port = 9333 + Math.floor(Math.random()*500);
const chrome = spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', [
  '--headless=new', `--remote-debugging-port=${port}`, '--disable-gpu', '--no-first-run', '--no-default-browser-check',
  `--user-data-dir=${(await import('node:os')).tmpdir()}/bilerman-chrome-${port}`, '--window-size=1400,1000', 'about:blank'], { stdio: 'ignore' });
const sleep = ms => new Promise(r => setTimeout(r, ms));
let target;
for (let i = 0; i < 50; i++) { try { const r = await fetch(`http://127.0.0.1:${port}/json/list`); const l = await r.json(); target = l.find(t => t.type === 'page'); if (target) break; } catch {} await sleep(200); }
const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise(r => ws.onopen = r);
let id = 0; const pending = new Map();
ws.onmessage = ev => { const m = JSON.parse(ev.data); if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); } };
const send = (method, params = {}) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const ev = async (expr) => { const r = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true }); if (r.result?.exceptionDetails) throw new Error(JSON.stringify(r.result.exceptionDetails).slice(0, 800)); return r.result?.result?.value; };
const shot = async (file, clip) => { const r = await send('Page.captureScreenshot', { format: 'png', clip: clip ? { ...clip, scale: 1 } : undefined, captureBeyondViewport: true }); fs.writeFileSync(file, Buffer.from(r.result.data, 'base64')); };
await send('Page.enable'); await send('Runtime.enable');
await send('Emulation.setDeviceMetricsOverride', { width: 1400, height: 1000, deviceScaleFactor: 1, mobile: false });
await send('Page.navigate', { url });
for (let i = 0; i < 120; i++) { await sleep(500); try { if (await ev('document.readyState') === 'complete') break; } catch {} }
await sleep(1500);
const steps = (await import(stepsFile)).default;
try { await steps({ ev, shot, sleep, send }); } catch (e) { console.error('STEP ERROR', e.message); }
ws.close(); chrome.kill('SIGKILL');
process.exit(0);
