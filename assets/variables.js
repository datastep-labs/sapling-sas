// Progressive enhancement. All decisions and links are present without JavaScript.
(() => {
  const panel = document.querySelector('.field-search');
  if (!panel) return;
  const input = panel.querySelector('#field-query');
  const status = panel.querySelector('[role=status]');
  const cards = Array.from(document.querySelectorAll('.field-entry'));
  const words = s => s.toLowerCase().replace(/[%.\s]+/g,' ').trim();
  const options = cards.map(c => [c, words(c.textContent), words(c.querySelector('p').textContent)]);
  const groups = new Set(['adsl','adae','advs','adlb','checks']);
  const filter = () => {
    const terms = words(input.value).split(' ');
    let count = 0;
    for (const [card, text, label] of options) {
      card.hidden = !terms.every(w => groups.has(w) ? label.includes(w) : text.includes(w));
      if (!card.hidden) count++;
    }
    const ids = new Set(cards.filter(c=>c.hidden).map(c=>c.querySelector('h2').id));
    for (const a of document.querySelectorAll('a[href^="#adam-"]')) {
      const row = a.closest('.md-nav__item, .outline li');
      if (row) row.hidden = ids.has(a.hash.slice(1));
    }
    status.textContent = count ? count+' of '+cards.length+' variable groups' : 'No matches. Try a variable name, part of a word or a source column.';
  };
  panel.hidden = false;
  panel.addEventListener('click', e => {
    const b = e.target.closest('button');
    if (!b) return;
    input.value = b.classList.contains('field-clear') ? '' : b.textContent;
    filter();
    input.focus();
  });
  input.addEventListener('input', filter);
  const target = location.hash ? document.getElementById(location.hash.slice(1)) : null;
  if (!target) input.value = (new URLSearchParams(location.search).get('field') || '').slice(0,100);
  filter();
})();
