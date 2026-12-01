#!/usr/bin/env node
// Растеризует арт макета (SVG из Bilerman_stage_5.html) в WebP для приложения.
// SVG с градиентами и clipPath рисует headless Chrome, сжатие — cwebp.
// Устуканы — готовые прозрачные PNG 384×384 из макета, только перекодируются.
//
// Запуск: node tools/design/export_assets.mjs ~/Documents/design-bilerman
// Нужны: Google Chrome, cwebp (brew install webp). Пишет assets/images/** и обновляет
// assets/images/manifest.json (флаг placeholder снимается: это арт макета).
import { spawn, execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), '../..');
const design = (process.argv[2] ?? '~/Documents/design-bilerman').replace(/^~/, os.homedir());
const html = path.join(design, 'Bilerman_stage_5.html');
const chromeBin = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

// Ключ ассета макета → файл приложения и размер растра. Размер — 3× наибольшего
// размера на экранах макета (плотность до 3,0); длинная сторона ≤ 1024 (check_assets.py).
const people = { 'Чоң ата': 'chong_ata', 'Чоң эне': 'chong_ene', Ата: 'ata', Эне: 'ene', Таяке: 'tayake',
  'Күйөө бала': 'kuyoo_bala', Келин: 'kelin', Бала: 'bala' };
const animals = { Жылкы: 'jylky', Кой: 'koy', Эчки: 'echki', Уй: 'uy', Төө: 'too' };
const horses = { Кер: 'ker', Чабдар: 'chabdar', Күрөң: 'kuron', Тору: 'toru', Боз: 'boz', Чаар: 'chaar' };
const food = { Баш: 'bash', Жамбаш: 'jambash', Куйрук: 'kuyruk', Далы: 'daly', 'Кары жилик': 'karjilik',
  'Жото жилик': 'jotojilik', Төш: 'tosh', 'Кашка жилик': 'kashkajilik', Кабырга: 'kabyrga', Моюн: 'moyun' };

const jobs = [
  ...Object.entries(people).map(([k, id]) => ({ key: `Person/${k}`, out: `relatives/${id}.webp`, w: 336 })),
  ...Object.entries(animals).map(([k, id]) => ({ key: `Animal/${k}`, out: `animals/${id}.webp`, w: 660 })),
  ...Object.entries(horses).map(([k, id]) => ({ key: `Horse/${k}`, out: `horses/${id}.webp`, w: 576 })),
  { key: 'Yurt/Боз үй', out: 'yurt/boz_uy.webp', w: 978 },
  { key: 'Icon/horse', out: 'icons/horse.webp', w: 216 },
  { key: 'Icon/sheep', out: 'icons/sheep.webp', w: 216 },
  { key: 'Icon/yurt', out: 'icons/yurt.webp', w: 216 },
];

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function withChrome(fn) {
  const port = 9300 + Math.floor(Math.random() * 600);
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'bilerman-chrome-'));
  const chrome = spawn(chromeBin, ['--headless=new', `--remote-debugging-port=${port}`, '--disable-gpu',
    '--no-first-run', '--no-default-browser-check', `--user-data-dir=${profile}`, 'about:blank'], { stdio: 'ignore' });
  try {
    let target;
    for (let i = 0; i < 100 && !target; i++) {
      try { target = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === 'page'); } catch {}
      if (!target) await sleep(200);
    }
    if (!target) throw new Error('Chrome не запустился');
    const ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((r, e) => { ws.onopen = r; ws.onerror = e; });
    let id = 0;
    const pending = new Map();
    ws.onmessage = (ev) => { const m = JSON.parse(ev.data); pending.get(m.id)?.(m); pending.delete(m.id); };
    const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
    const evaluate = async (expression) => {
      const r = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
      if (r.result?.exceptionDetails) throw new Error(JSON.stringify(r.result.exceptionDetails).slice(0, 500));
      return r.result.result.value;
    };
    await send('Page.enable');
    await fn({ send, evaluate });
    ws.close();
  } finally {
    chrome.kill('SIGKILL');
    fs.rmSync(profile, { recursive: true, force: true });
  }
}

function toWebp(png, out, { lossless = false } = {}) {
  fs.mkdirSync(path.dirname(out), { recursive: true });
  const args = lossless ? ['-lossless', '-z', '9'] : ['-q', '90', '-alpha_q', '100', '-m', '6'];
  execFileSync('cwebp', [...args, '-quiet', png, '-o', out]);
}

await withChrome(async ({ send, evaluate }) => {
  await send('Page.navigate', { url: 'file://' + html });
  for (let i = 0; i < 240; i++) {
    await sleep(500);
    try { if ((await evaluate('document.readyState')) === 'complete' && (await evaluate('typeof ASSETS'))) break; } catch {}
  }
  const assets = await evaluate('JSON.stringify(ASSETS)').then(JSON.parse);
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'bilerman-assets-'));

  // Прозрачный фон снимка.
  await send('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 0 } });
  for (const job of jobs) {
    const svg = assets[job.key];
    if (!svg) throw new Error(`нет ассета ${job.key}`);
    const [, , vw, vh] = svg.match(/viewBox="([^"]+)"/)[1].split(/[ ,]+/).map(Number);
    const w = job.w;
    const h = Math.round((w * vh) / vw);
    await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: false });
    const src = 'data:image/svg+xml;base64,' + Buffer.from(svg).toString('base64');
    await evaluate(`new Promise((resolve) => {
      document.documentElement.innerHTML = '<body style="margin:0;background:transparent"><img id="a" width="${w}" height="${h}"></body>';
      const img = document.getElementById('a'); img.onload = () => resolve(true); img.src = ${JSON.stringify(src)};
    })`);
    await sleep(50);
    const shot = await send('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: w, height: h, scale: 1 } });
    const png = path.join(tmp, path.basename(job.out, '.webp') + '.png');
    fs.writeFileSync(png, Buffer.from(shot.result.data, 'base64'));
    toWebp(png, path.join(root, 'assets/images', job.out));
    console.log(`${job.out}: ${w}×${h}`);
  }

  // Устуканы: PNG из data URI внутри SVG-контейнера Food/*.
  for (const [k, id] of Object.entries(food)) {
    const m = (assets[`Food/${k}`] ?? '').match(/data:image\/png;base64,([A-Za-z0-9+/=]+)/);
    if (!m) throw new Error(`нет PNG для Food/${k}`);
    const png = path.join(tmp, id + '.png');
    fs.writeFileSync(png, Buffer.from(m[1], 'base64'));
    toWebp(png, path.join(root, 'assets/images/ustukans', id + '.webp'));
    console.log(`ustukans/${id}.webp`);
  }
  fs.rmSync(tmp, { recursive: true, force: true });
});

// Манифест: все файлы assets/images/** с флагом placeholder (арт макета — не заглушка).
const manifestPath = path.join(root, 'assets/images/manifest.json');
const old = JSON.parse(fs.readFileSync(manifestPath, 'utf8')).items;
const fresh = new Set([...jobs.map((j) => `assets/images/${j.out}`), ...Object.values(food).map((id) => `assets/images/ustukans/${id}.webp`)]);
const files = execFileSync('find', ['assets/images', '-name', '*.webp'], { cwd: root }).toString().trim().split('\n').sort();
const items = files.map((p) => ({ path: p, placeholder: fresh.has(p) ? false : (old.find((i) => i.path === p)?.placeholder ?? true) }));
fs.writeFileSync(manifestPath, JSON.stringify({ version: 1, items }, null, 2) + '\n');
console.log(`manifest: ${items.length} файлов, заглушек ${items.filter((i) => i.placeholder).length}`);
