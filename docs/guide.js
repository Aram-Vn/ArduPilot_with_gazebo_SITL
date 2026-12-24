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
    b.type = 'button'; b.className = 'clear'; b.textContent = 'Clear ticks';
    b.onclick = () => { for (const c of document.querySelectorAll('.done input')) { c.checked = false; c.onchange(); } };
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
    dlg.querySelector('.scroll').replaceChildren(b.querySelector('svg').cloneNode(true));
    dlg.showModal();
  };

  // Mark the section being read in the menu.
  const links = [...document.querySelectorAll('nav a')];
  const seen = new IntersectionObserver(es => {
    for (const e of es) if (e.isIntersecting) for (const a of links) {
      const on = a.hash === '#' + e.target.id;
      if (on) { a.setAttribute('aria-current', 'true'); const n = a.parentNode; n.scrollLeft = a.offsetLeft - n.clientWidth / 2; }
      else a.removeAttribute('aria-current');
    }
  }, { rootMargin: '-30% 0px -65% 0px' });
  document.querySelectorAll('section[id]').forEach(s => seen.observe(s));
}
