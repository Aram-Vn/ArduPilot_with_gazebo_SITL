{
  for (const box of document.querySelectorAll('.cmd')) {
    const pre = box.querySelector('pre'), b = document.createElement('button');
    b.type = 'button'; b.textContent = 'Copy'; b.setAttribute('aria-label', 'Copy ' + pre.textContent);
    b.onclick = async () => {
      try { await navigator.clipboard.writeText(pre.textContent); b.textContent = 'Copied'; }
      catch { getSelection().selectAllChildren(pre); b.textContent = 'Selected'; }
      setTimeout(() => b.textContent = 'Copy', 1500);
    };
    box.append(b);
  }

  // Ticked steps are remembered in this browser only.
  const load = () => { try { return JSON.parse(localStorage.getItem('sim-guide-steps')) || {}; } catch { return {}; } };
  const ticks = load();
  for (const c of document.querySelectorAll('.done input')) {
    c.checked = !!ticks[c.id];
    c.onchange = () => { const t = load(); t[c.id] = c.checked; try { localStorage.setItem('sim-guide-steps', JSON.stringify(t)); } catch {} };
  }
  const list = [...document.querySelectorAll('.walk')].pop();
  if (list) {
    const b = document.createElement('button');
    b.type = 'button'; b.className = 'clear'; b.textContent = 'Untick all steps';
    const boxes = [...document.querySelectorAll('.done input')];
    // Only offered when there is something to untick.
    const show = () => { b.hidden = !boxes.some(c => c.checked); };
    b.onclick = () => { for (const c of boxes) { c.checked = false; c.onchange(); } (b.parentNode.querySelector('.go') || boxes[0]).focus(); show(); };
    for (const c of boxes) c.addEventListener('change', show);
    show();
    const onward = list.nextElementSibling;
    if (onward?.matches('.onward')) onward.append(b); else list.after(b);
  }

  // Click a screenshot to enlarge it.
  const dlg = document.createElement('dialog');
  dlg.innerHTML = '<form method="dialog"><p></p><button>Close</button></form><div class="scroll"></div>';
  document.body.append(dlg);
  dlg.onclick = e => { if (e.target === dlg) dlg.close(); };
  for (const b of document.querySelectorAll('.shot button')) b.onclick = () => {
    dlg.querySelector('p').textContent = b.parentNode.querySelector('figcaption').textContent;
    const svg = b.querySelector('svg').cloneNode(true), shot = svg.querySelector('image');
    // Some pictures are cropped on the page. Enlarged, they show the whole window.
    svg.setAttribute('viewBox', `0 0 ${shot.getAttribute('width')} ${shot.getAttribute('height')}`);
    dlg.querySelector('.scroll').replaceChildren(svg);
    dlg.showModal();
  };

  // Clips play while they are on screen. Anyone can pause them, and they wait for Play when the system asks for less motion.
  const calm = matchMedia('(prefers-reduced-motion:reduce)');
  for (const f of document.querySelectorAll('.clip')) {
    const v = f.querySelector('video'), b = document.createElement('button');
    let wanted = !calm.matches, seen = false;
    const run = () => { if (wanted && seen) v.play().catch(() => {}); else v.pause(); };
    const show = () => { b.textContent = v.paused ? 'Play' : 'Pause'; b.setAttribute('aria-label', b.textContent + ' clip: ' + f.querySelector('figcaption').textContent); };
    v.controls = false; v.onplay = v.onpause = show;
    b.type = 'button'; b.onclick = () => { wanted = v.paused; seen = true; run(); };
    calm.addEventListener('change', () => { wanted = !calm.matches; run(); });
    new IntersectionObserver(([e]) => { seen = e.isIntersecting; run(); }).observe(v);
    show(); f.append(b);
  }

  // Contents: always open beside the text, folded on small screens.
  const toc = document.querySelector('.toc');
  if (toc) {
    const wide = matchMedia('(min-width:1000px)');
    const fit = () => { toc.open = wide.matches; };
    fit(); wide.onchange = fit;
    document.addEventListener('click', e => { if (!wide.matches && (e.target.closest('.toc a') || !toc.contains(e.target))) toc.open = false; });

    // Mark the section being read. Short last sections never reach the top, so at
    // the end of the page take the one that was asked for, or the last one.
    const links = [...toc.querySelectorAll('a')], parts = links.map(a => document.querySelector(a.hash));
    const mark = () => {
      let n = Math.max(0, parts.findLastIndex(p => p.getBoundingClientRect().top < innerHeight * .35));
      if (innerHeight + scrollY >= document.documentElement.scrollHeight - 2) {
        const asked = links.findIndex(a => a.hash === location.hash);
        n = asked >= n ? asked : parts.length - 1;
      }
      links.forEach((a, i) => i === n ? a.setAttribute('aria-current', 'true') : a.removeAttribute('aria-current'));
    };
    mark();
    for (const e of ['scroll', 'resize', 'hashchange']) addEventListener(e, mark, { passive: true });
  }
}
