const $ = selector => document.querySelector(selector);
const all = selector => [...document.querySelectorAll(selector)];
const pictures = all('.land img');
const names = ['Tatry', 'Szczyt', 'Drive'];
let current = 0;
function slide(direction) {
  current = (current + direction + pictures.length) % pictures.length;
  pictures.forEach((pic, i) => pic.classList.toggle('show', current === i));
  $('#index').textContent = '0' + (current + 1);
  $('#name').textContent = names[current];
  $('.track div').style.transform = 'translateX(' + current * 100 + '%)';
}
$('#next').onclick = () => slide(1);
$('#prev').onclick = () => slide(-1);
for (let i=0; i<65; i++) {
  const star = document.createElement('i');
  star.style.cssText = 'left:' + Math.random()*100 + '%;top:' + Math.random()*100 + '%;opacity:' + Math.random();
  $('.stars').append(star);
}
const player = $('video');
const modal = $('dialog');
all('[data-video]').forEach(button => button.onclick = () => {
  player.src = button.dataset.video + '.mp4';
  modal.showModal();
  player.play().catch(() => {});
});
modal.onclick = event => { if (event.target === modal) modal.close(); };
modal.onclose = () => {
  player.pause();
  player.removeAttribute('src');
  player.load();
};
const texts = all('[data-pl]');
const labels = all('[data-label]');
texts.forEach(el => el.dataset.en = el.textContent);
labels.forEach(el => el.dataset.default = el.ariaLabel);
function language(lang) {
  document.documentElement.lang = lang;
  texts.forEach(el => el.textContent = el.dataset[lang]);
  labels.forEach(el => el.setAttribute('aria-label',lang === 'pl' ? el.dataset.label : el.dataset.default));
  for (const id of ['pl','en']) $('#'+id).setAttribute('aria-pressed',String(lang === id));
  const url = new URL(location.href);
  if(lang === 'pl') url.searchParams.set('lang','pl');
  else url.searchParams.delete('lang');
  history.replaceState(null,'',url);
}
$('#pl').onclick = () => language('pl');
$('#en').onclick = () => language('en');
if (new URL(location.href).searchParams.get('lang') === 'pl') language('pl');
$('#copy').onclick = async function() {
  try {
    await navigator.clipboard.writeText($('code').textContent);
    this.textContent = document.documentElement.lang === 'pl' ? 'Skopiowano' : 'Copied';
    setTimeout(() => this.textContent = this.dataset[document.documentElement.lang], 1600);
  } catch {
    const range = document.createRange();
    range.selectNodeContents($('code'));
    getSelection().removeAllRanges();
    getSelection().addRange(range);
  }
};
