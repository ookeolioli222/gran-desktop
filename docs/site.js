const $ = selector => document.querySelector(selector);
const all = selector => [...document.querySelectorAll(selector)];
const pictures = all('.land img');
const names = ['Tatry', 'Szczyt', 'Drive'];
let current = 0;
function slide(direction) {
  current = (current + direction + pictures.length) % pictures.length;
  pictures.forEach((pic, i) => pic.classList.toggle('show', current === i));
  syncReel();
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
const player = $('dialog video');
const modal = $('dialog');
all('[data-video]').forEach(button => button.onclick = () => {
  player.src = button.dataset.video + '.mp4';
  modal.showModal();
  syncReel();
  player.play().catch(() => {});
});
modal.onclick = event => { if (event.target === modal) modal.close(); };
modal.onclose = () => {
  player.pause();
  player.removeAttribute('src');
  player.load();
  syncReel();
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
  motionLabel();
  const url = new URL(location.href);
  if(lang === 'pl') url.searchParams.set('lang','pl');
  else url.searchParams.delete('lang');
  history.replaceState(null,'',url);
}
const reel = $('#reel');
const motion = $('#motion');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const network = navigator.connection;
const limited = () => reduced.matches || network?.saveData || /2g/.test(network?.effectiveType || '');
let optedIn = false;
let paused = false;
let onScreen = false;
function motionLabel(){
  $('#name').textContent = current ? names[current] : reel.hasAttribute('src') && (optedIn || !limited()) ? 'Desktop' : 'Tatry';
  const pl = document.documentElement.lang === 'pl';
  const playing = !reel.paused;
  motion.textContent = playing ? 'Ⅱ' : '▶';
  motion.title = playing ? (pl?'Wstrzymaj tło':'Pause background') : (pl?'Odtwórz tło':'Play background');
  motion.setAttribute('aria-label',motion.title);
}
function syncReel(){
  motion.hidden = current !== 0;
  const active = !current && !paused && (optedIn || !limited()) &&
    onScreen && !document.hidden && !modal.open;
  if (!active) {
    reel.pause();
    if (current || (!optedIn && limited())) reel.classList.remove('playing');
  } else {
    if (!reel.hasAttribute('src')) reel.src = 'reel.mp4';
    reel.muted = true;
    reel.play().catch(motionLabel);
  }
  motionLabel();
}
motion.onclick = () => {
  paused = !reel.paused;
  optedIn = !paused;
  syncReel();
};
reel.onplaying = () => { reel.classList.add('playing'); motionLabel(); };
reel.onpause = motionLabel;
reel.ontimeupdate = () => {
  if (!reel.paused && !current)
    reel.classList.toggle('playing',reel.duration - reel.currentTime > 0.96);
};
reel.onerror = () => { reel.classList.remove('playing'); motion.hidden = true; };
document.addEventListener('visibilitychange',syncReel);
reduced.addEventListener('change',()=>{optedIn=false;syncReel()});
network?.addEventListener('change',syncReel);
new IntersectionObserver(([entry])=>{
  onScreen = entry.intersectionRatio >= 0.12;
  syncReel();
},{threshold:[0,0.12]}).observe($('.hero'));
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
