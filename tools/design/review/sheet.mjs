// usage: node sheet.mjs out.png cols scale files...
import fs from 'node:fs'; import path from 'node:path'; import { execFileSync } from 'node:child_process';
const [,, out, cols, scale, ...files] = process.argv;
const html = `<html><body style="margin:0;background:#bbb;font:11px sans-serif"><div style="display:grid;grid-template-columns:repeat(${cols},auto);gap:6px;width:max-content">` +
  files.map(f => `<div><div style="height:14px;overflow:hidden;width:${Math.round(390*scale)}px">${path.basename(f).slice(0,60)}</div><img src="file://${path.resolve(f)}" style="width:${Math.round(390*scale)}px"></div>`).join('') + `</div></body></html>`;
const hp = path.resolve(out + '.html'); fs.writeFileSync(hp, html);
fs.writeFileSync(hp + '.mjs', `export default async ({ ev, shot, sleep, send }) => { await sleep(500); const r = await ev('(()=>{const g=document.body.firstChild.getBoundingClientRect();return {w:g.width,h:g.height}})()'); await send('Emulation.setDeviceMetricsOverride',{width:Math.ceil(r.w),height:Math.ceil(r.h),deviceScaleFactor:1,mobile:false}); await sleep(300); await shot(${JSON.stringify(path.resolve(out))}, {x:0,y:0,width:Math.ceil(r.w),height:Math.ceil(r.h)}); };`);
execFileSync('node', [new URL('./cdp.mjs', import.meta.url).pathname, 'file://' + hp, hp + '.mjs'], { stdio: 'inherit' });
