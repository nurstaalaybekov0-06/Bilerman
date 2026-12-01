import fs from 'node:fs';
export default async ({ ev, shot, sleep }) => {
  const out = process.env.OUT; fs.mkdirSync(out, { recursive: true });
  const lang = process.env.LANG_UI || 'ru';
  await ev(`(() => { const b = document.querySelector('[data-canvas-language="${lang}"]') || document.querySelector('[data-lang="${lang}"]'); if (b) b.click(); return !!b; })()`);
  await sleep(1500);
  const list = await ev(`(() => { const specs=[...document.querySelectorAll('.spec')]; return specs.map((s,i)=>{ const ph=[...s.querySelectorAll('*')].find(e=>{const r=e.getBoundingClientRect(); return (Math.round(r.width)===390&&Math.round(r.height)===844)||(Math.round(r.width)===360&&Math.round(r.height)===640)}); const r=(ph||s).getBoundingClientRect(); const lab=(s.querySelector('.spec-label,.label,h3,figcaption')||s).innerText.split('\\n')[0]; return {i, lab, x:r.left+scrollX, y:r.top+scrollY, w:r.width, h:r.height}; }); })()`);
  console.log('items', list.length);
  const only = process.env.ONLY ? new RegExp(process.env.ONLY) : null;
  let n = 0;
  for (const it of list) {
    if (only && !only.test(it.lab)) continue;
    const name = String(it.i).padStart(3, '0') + '_' + it.lab.replace(/[^\p{L}\p{N}]+/gu, '_').slice(0, 70) + '.png';
    await shot(`${out}/${name}`, { x: it.x, y: it.y, width: it.w, height: it.h });
    n++;
  }
  fs.writeFileSync(`${out}/index.json`, JSON.stringify(list, null, 1));
  console.log('shots', n);
};
