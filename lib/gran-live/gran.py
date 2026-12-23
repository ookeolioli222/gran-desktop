#!/usr/bin/python3
import dbus,dbus.service,dbus.mainloop.glib
from gi.repository import GLib,Gio
from pathlib import Path
import os,json,time,sqlite3,subprocess,threading,signal,math
from urllib.parse import urlparse,unquote,urlencode
from xml.etree import ElementTree as ET
def mains():
 supplies=Path('/sys/class/power_supply')
 sources=[p for p in supplies.glob('*/online') if read(p.parent/'type') in ('Mains','USB','USB_C','USB_PD')]
 if sources:return '1' if any(read(p)=='1' for p in sources) else '0'
 return '0' if any(read(p)=='Discharging' for p in supplies.glob('BAT*/status')) else '1'
H=Path.home()
CFG=H/'.config/gran-live.json'
BUS='org.gran.desktop.GranLive'
def load(p,default):
 try:return json.loads(p.read_text())
 except Exception:return default
def paths():
 out={}
 def add(s,tag):
  if not isinstance(s,str):return
  u=urlparse(s)
  if u.scheme!='file' or u.netloc:return
  p=Path(unquote(u.path))
  if not p.is_absolute() or p.suffix.lower() in ('.desktop','.sh','.service','.exe','.appimage','.bash','.py','.js'):return
  if any(k.startswith('.') for k in p.parts) or not p.is_relative_to(H):return
  try:
   if not p.exists() or (p.is_file() and os.access(p,os.X_OK)):return
   if tag=='Kod' and not p.is_dir() and p.suffix!='.code-workspace':tag='Plik'
   if p.is_dir() and tag!='Kod':tag='Folder'
   if str(p) not in out:out[str(p)]=tag
  except (OSError,ValueError):pass
 for base in [H/'.var/app/com.visualstudio.code/config/Code',H/'.config/Code',H/'.config/VSCodium']:
  d=base/'User/globalStorage'
  if not d.exists():continue
  try:
   with sqlite3.connect((d/'state.vscdb').as_uri()+'?mode=ro',uri=True,timeout=.1) as conn:
    row=conn.execute("select value from ItemTable where key='history.recentlyOpenedPathsList'").fetchone()
    for e in (json.loads(row[0]).get('entries',[]) if row else [])[:40]:
     add(e.get('folderUri') or e.get('workspace',{}).get('configPath') or e.get('fileUri'),'Kod')
  except Exception:pass
  try:
   data=load(d/'storage.json',{})
   for e in data.get('profileAssociations',{}).get('workspaces',{}):add(e,'Kod')
   for e in data.get('backupWorkspaces',{}).get('folders',[]):add(e.get('folderUri'),'Kod')
  except Exception:pass
 try:
  items=ET.parse(H/'.local/share/recently-used.xbel').getroot().findall('bookmark')
  for e in sorted(items,key=lambda e:e.get('modified',''),reverse=True)[:80]:
   if not any(n.tag.endswith('}private') for n in e.iter()): add(e.get('href'),'Plik')
 except Exception:pass
 for p in (H/'Documents',H/'Downloads',H/'Pictures',H/'Pobrane',H/'Dokumenty'):
  add(p.as_uri(),'Folder')
 return out
def read(p,default=''):
 try:return Path(p).read_text().strip()
 except OSError:return default
TCTL=next((p.parent/'temp1_input' for p in Path('/sys/class/hwmon').glob('*/name') if read(p)=='k10temp'),'/nonexistent')
def battery():
 d=next(Path('/sys/class/power_supply').glob('BAT*'),Path('/nonexistent'))
 def n(x):return int(read(d/x,'0') or '0')
 full=n('energy_full');p=n('power_now');state=read(d/'status')
 remaining=n('energy_now') if state=='Discharging' else max(0,full-n('energy_now'))
 return dict(status=state,level=n('capacity'),watts=round(p/1e6,1),health=round(100*full/max(1,n('energy_full_design')),1),cycles=n('cycle_count'),full=round(full/1e6,1),temp=round(int(read(TCTL,'0'))/1000),minutes=round(remaining*60/p) if p>500000 and state in ('Discharging','Charging') else 0)
def sky(code):
 if code in [45,48]:return 'fog'
 if code in [71,73,75,77,85,86]:return 'snow'
 if code>=51:return 'rain'
 return 'cloud' if code>=2 else 'clear'
def get(host,args):
 from urllib.request import urlopen
 with urlopen('https://'+host+'?'+urlencode(args),timeout=7) as f:return json.loads(f.read(100000))
def forecast(city):
 a=get('api.open-meteo.com/v1/forecast',dict(latitude=city['lat'],longitude=city['lon'],timezone='auto',current='temperature_2m,weather_code,wind_speed_10m',daily='weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',forecast_days=4))
 c=a['current'];d=a['daily']
 return dict(mode=sky(c['weather_code']),temp=round(c['temperature_2m']),wind=round(c['wind_speed_10m']),stamp=time.time(),days=[dict(date=date,lo=round(lo),hi=round(hi),mode=sky(code),rain=rain or 0) for date,lo,hi,code,rain in zip(d['time'],d['temperature_2m_min'],d['temperature_2m_max'],d['weather_code'],d['precipitation_probability_max'])])
FEEDS=[
 ('TVN24','https://tvn24.pl/swiat.xml','https://tvn24.pl/','https://tvn24.pl/_e/i/'),
 ('RMF24','https://www.rmf24.pl/fakty/swiat/feed','https://www.rmf24.pl/fakty/swiat/','https://rmf.rmffm.pl/news/'),
 ('Polsat News','https://www.polsatnews.pl/rss/swiat.xml','https://www.polsatnews.pl/wiadomosc/','https://ipla.pluscdn.pl/dituel/')]
FEEDS.extend([
 ('The Hacker News','https://feeds.feedburner.com/TheHackersNews','https://thehackernews.com/','https://blogger.googleusercontent.com/'),
 ('Sekurak','https://sekurak.pl/feed/','https://sekurak.pl/','https://sekurak.pl/wp-content/'),
 ('CERT Polska','https://cert.pl/rss.xml','https://cert.pl/posts/','https://cert.pl/'),
 ('Google News','https://news.google.com/rss/search?q=%22bug+bounty%22+when:30d&hl=en-US&gl=US&ceid=US:en','https://news.google.com/rss/articles/','https://news.google.com/'),
])
PHOTO_DIR=H/'.cache/gran-live/world-v1'
def download(url,limit):
 from urllib.request import build_opener,Request,HTTPRedirectHandler
 class Direct(HTTPRedirectHandler):
  def redirect_request(self,*args):return None
 with build_opener(Direct).open(Request(url,headers={'User-Agent':'GranLive/1.0 RSS Reader'}),timeout=4) as response:
  raw=response.read(limit+1)
 if len(raw)>limit:raise ValueError()
 return raw
def channel(source,feed,prefix,images):
 from email.utils import parsedate_to_datetime
 raw=download(feed,350000)
 if b'<!DOCTYPE' in raw.upper() or b'\x00' in raw:raise ValueError()
 rows=[]
 for item in ET.fromstring(raw).findall('./channel/item'):
  url=item.findtext('link','').strip()
  title=' '.join(item.findtext('title','').split())[:240]
  if not url.startswith(prefix) or not title:continue
  try:date=parsedate_to_datetime(item.findtext('pubDate')).astimezone()
  except (TypeError,ValueError,OverflowError):continue
  photos=[e.get('url') for e in item if e.get('url','').startswith(images) and (e.get('medium')=='image' or e.get('type','').startswith('image/'))]
  publisher=source
  if source=='Google News':
   publisher=item.findtext('source') or source
   title=title.removesuffix(' - '+publisher)
   if 'bug bounty' not in title.lower().replace('-',' '):continue
  rows.append(dict(title=title,url=url,date=date.strftime('%d.%m  %H:%M'),source=publisher[:45],stamp=date.timestamp(),image=photos[0] if photos else ''))
  if len(rows)>=15:break
 return sorted(rows,key=lambda a:-a["stamp"])
def thumb(url):
 import hashlib,io
 key=hashlib.sha256(url.encode()).hexdigest()
 path=PHOTO_DIR/(key+'.png')
 if not path.exists():
  from PIL import Image,ImageOps,ImageDraw
  raw=download(url,420000)
  with Image.open(io.BytesIO(raw),formats=['JPEG','WEBP','PNG']) as im:
   if im.width*im.height>6000000:raise ValueError()
   im.draft('RGB',(224,144))
   small=ImageOps.fit(im.convert('RGB'),(224,144),method=Image.Resampling.BILINEAR)
   mask=Image.new('L',small.size,0)
   ImageDraw.Draw(mask).rounded_rectangle((0,0,223,143),radius=20,fill=255)
   small.putalpha(mask)
   tmp=path.with_suffix('.tmp')
   small.save(tmp,'PNG',compress_level=2)
   tmp.replace(path)
 else:path.touch()
 return path.as_uri()
def bounty_news():
 import re,datetime
 html=download('https://www.yeswehack.com/blog',500000).decode()
 data=json.loads(re.search(r'<script id="__NEXT_DATA__"[^>]*>(.*?)</script>',html)[1])
 rows=[]
 for a in data['props']['pageProps']['data']['articles']:
  try:
   kind=a['categories'][0]['slug']['current']
   slug=a['slug']['current']
   if kind not in ('news','community') or not re.fullmatch('[a-z0-9-]+',slug):continue
   path='/'+kind+'/'+slug
   if 'href="'+path+'"' not in html:continue
   date=datetime.datetime.fromisoformat(a['publishedAt']).astimezone()
   if time.time()-date.timestamp()>30*86400:continue
   img=re.fullmatch(r'image-([a-f0-9]+-\d+x\d+)-(png|jpg|webp)',a['image']['asset']['_ref'])
   if not img:continue
   photo='https://cdn.sanity.io/images/d51e1jt0/production/'+img[1]+'.'+img[2]+'?w=256&fm=jpg'
   rows.append(dict(topic=3,title=a['title'][:240],url='https://www.yeswehack.com'+path,date=date.strftime('%d.%m  %H:%M'),source='YesWeHack',stamp=date.timestamp(),image=photo))
  except (IndexError,KeyError,ValueError,TypeError):continue
 return rows[:2]
def illustration(title,topic):
 import re
 s=title.casefold()
 for key,pattern in [
  ('ai',r'\b(ai|llm|gpt|openai|chatgpt|claude)\b|machine learning|sztuczn|artificial intelligence'),
  ('mail',r'phishing|e-?mail|poczt|sms|oszust|scam'),
  ('lock',r'encrypt|szyfr|password|credential|hasł|logow|ransomware|authentication|passkey'),
  ('data',r'wyciek|leak|breach|baz[ay] danych|database|data theft'),
  ('weather',r'weather|tornad|huragan|burz|sztorm|powód|powodz|śnieg|earthquake|trzęsienie'),
  ('bank',r'bank|kurs walut|inwest|bitcoin|crypto|giełd|finans'),
  ('bug',r'cve|podatno|zero[- ]day|vulnerab|exploit|sandbox|luk[aię]|malware'),
  ('prize',r'bounty|nagrod|rewards?'),
  ('shield',r'hack|atak|cyber|bezpieczeń|attack')]:
  if re.search(pattern,s):return key
 return {1:'world',2:'shield',3:'prize'}[topic]
def localize(rows):
 import re
 for row in rows:row['art']=illustration(row['title'],row['topic'])
 english=[r for r in rows if (r['topic']==3 or r['source']=='The Hacker News') and not re.search('[ąćęłńóśźż]',r['title'],re.I)]
 cache=PHOTO_DIR/'translations.json'
 saved=load(cache,{})
 pending=[r['title'] for r in english if r['title'] not in saved]
 if pending and (H/'.local/share/gran-live/translate/bin/python').exists():
  try:
   python=H/'.local/share/gran-live/translate/bin/python'
   proc=subprocess.run([str(python),'-B',str(Path(__file__).with_name('translate.py'))],input=json.dumps(pending),text=True,capture_output=True,timeout=22,check=True)
   for title,pl in zip(pending,json.loads(proc.stdout),strict=True):
    if isinstance(pl,str) and 4<=len(pl)<=420 and pl!=title and '<unk>' not in pl:saved[title]=pl
   tmp=cache.with_suffix('.tmp')
   tmp.write_text(json.dumps(dict(list(saved.items())[-400:]),ensure_ascii=False));tmp.replace(cache)
  except Exception as exc:print('Gran PL:',type(exc).__name__,flush=True)
 for r in english:
  if r['title'] in saved:r['original']=r['title'];r['title']=saved[r['title']]
def country(city):
 import re
 city=city or {}
 code=city.get('country') or city.get('label','').split(', ')[-1]
 if re.fullmatch('[A-Z]{2}',code):return code
 for key in ('LC_ALL','LC_ADDRESS','LC_TIME','LANG'):
  match=re.search(r'[_-]([A-Za-z]{2})(?:[.@]|$)',os.getenv(key,''))
  if match:return match[1].upper()
 return ''

def regional(code):
 def tv(name,feed,host,photo=None):
  return (name,'https://'+feed,'https://'+host+'/',('https://'+photo+'/') if photo else ())
 bbc=tv('BBC','feeds.bbci.co.uk/news/world/rss.xml','www.bbc.co.uk','ichef.bbci.co.uk')
 sky=tv('Sky News','feeds.skynews.com/feeds/rss/world.xml','news.sky.com','e3.365dm.com')
 def france(lang):return tv('France 24','www.france24.com/'+lang+'/rss','www.france24.com','s.france24.com')
 if code=='PL':return [*FEEDS[:3],bbc,sky]
 local={
  'GB':tv('BBC UK','feeds.bbci.co.uk/news/uk/rss.xml','www.bbc.co.uk','ichef.bbci.co.uk'),
  'US':tv('CBS News','www.cbsnews.com/latest/rss/us','www.cbsnews.com'),
  'DE':tv('ARD','www.tagesschau.de/infoservices/alle-meldungen-100~rss2.xml','www.tagesschau.de'),
  'FR':france('fr'),'ES':france('es'),
  'IE':tv('RTÉ','www.rte.ie/feeds/rss/?index=/news/','www.rte.ie','www.rte.ie'),
  'NL':tv('NOS','feeds.nos.nl/nosnieuwsalgemeen','nos.nl','images.cdn.nos.nl'),
  'IT':tv('Rai News','www.rainews.it/rss/tutti','www.rainews.it','www.rainews.it'),
  'CH':tv('SRF','www.srf.ch/news/bnf/rss/1646','www.srf.ch'),
  'AU':tv('ABC News','www.abc.net.au/news/feed/51120/rss.xml','www.abc.net.au'),
  'SG':tv('CNA','www.channelnewsasia.com/api/v1/rss-outbound-feed?_format=xml','www.channelnewsasia.com','dam.mediacorp.sg'),
  'CA':tv('CBC','www.cbc.ca/webfeed/rss/rss-topstories','www.cbc.ca')
 }.get(code)
 result=[local] if local else []
 for feed in [bbc,sky,france('en')]:
  if feed[2] not in [f[2] for f in result]:result.append(feed)
 return result

def headlines(code=''):
 import itertools
 groups=[[],[],[]]
 for topic,feed in [(0,f) for f in regional(code)]+[(1,f) for f in FEEDS[3:6]]+[(2,f) for f in FEEDS[6:]]:
  try:entries=channel(*feed)
  except Exception:continue
  for entry in entries:entry['topic']=topic+1
  groups[topic].append(entries)
 try:groups[2].insert(0,bounty_news())
 except Exception:pass
 def alternate(streams):
  return [r for group in itertools.zip_longest(*streams) for r in group if r]
 rows=[];seen=set()
 for row in alternate([alternate(g) for g in groups]):
  key=''.join(c for c in row['title'].casefold() if c.isalnum())
  if key in seen:continue
  seen.add(key);rows.append(row)
  if len(rows)>=18:break
 if not rows:raise ValueError()
 try:PHOTO_DIR.mkdir(parents=True,exist_ok=True,mode=0o700)
 except OSError:pass
 deadline=time.monotonic()+18
 for row in rows:
  url=row.pop('image')
  row['photo']=''
  if url and time.monotonic()<deadline:
   try:row['photo']=thumb(url)
   except Exception:pass
 try:
  for path in sorted(PHOTO_DIR.glob('[a-f0-9]'*64+'.png'),key=lambda f:f.stat().st_mtime,reverse=True)[36:]:path.unlink()
 except OSError:pass
 localize(rows)
 return rows
class Gran(dbus.service.Object):
 def __init__(self,bus):
  self.bus=bus
  self.name=dbus.service.BusName(BUS,bus,do_not_queue=True)
  super().__init__(bus,'/Gran')
  self.cfg=load(CFG,{})
  self.pins=self.cfg.get('pins',[])
  self.mode='auto'
  self.city=self.cfg.get('city')
  self.sky=self.cfg.get('sky','clear')
  self.weather=self.cfg.get('weather',{})
  self.cities=[];self.info='';self.pending=False;self.epoch=0
  self.completed=0;self.breakStarted=0;self.time=1500; self.session=1500;self.end=0;self.alarm=0;self.cookie=0;self.auto=False
  self.files={};self.expire=0;self.width=0;self.device='';self.until=0
  self.names={}
  self.headlines=[];self.lastNews=0;self.loadingNews=False;self.newsError=False
  self.vols=Gio.VolumeMonitor.get()
  self.vols.connect('mount-added',lambda *_:self.notice('Podłączono nośnik'))
  self.vols.connect('mount-removed',lambda *_:self.notice('Odłączono nośnik'))
  self.ac=mains()
  GLib.timeout_add_seconds(30,self.refresh)
  if self.city:GLib.timeout_add_seconds(8,self.first)
 def news(self):
  if self.loadingNews or time.time()-self.lastNews<(300 if self.newsError else 1800):return
  self.loadingNews=True;self.lastNews=time.time()
  code=country(self.city)
  def finish(rows):
   self.loadingNews=False;self.newsError=not rows
   if code!=country(self.city):
    self.lastNews=0;self.news();return False
   if rows:self.headlines=rows
   return False
  def work():
   try:rows=headlines(code)
   except Exception:rows=[]
   GLib.idle_add(finish,rows)
  threading.Thread(target=work,daemon=True).start()
 def first(self):self.refresh();return False
 def refresh(self):
  if self.city and not self.pending and time.time()-self.weather.get('stamp',0)>1800 and time.time()>getattr(self,'retry',0):self.fetch()
  return True
 def notice(self,t):
  self.device=t;self.until=time.time()+5
 def toggle(self,key,on):
  name=BUS+'.'+key
  if on and key not in self.names:self.names[key]=dbus.service.BusName(name,self.bus,do_not_queue=True)
  elif not on and key in self.names:del self.names[key]
 def save(self):
  p=CFG.with_suffix('.tmp')
  p.write_text(json.dumps(dict(city=self.city,weather=self.weather,sky=self.sky,pins=self.pins,mode=self.mode)));os.chmod(p,0o600);os.replace(p,CFG)
 def fetch(self,query=''):
  if self.pending:return
  self.epoch+=1;seq=self.epoch;city=self.city
  self.pending=True;self.info='Pobieranie…'
  def done(data,err):
   if seq!=self.epoch:return False
   self.pending=False;self.info=err;self.retry=time.time()+900
   if not err:
    if query:self.cities=data;self.info='' if data else 'Nie znaleziono miasta'
    else:self.weather=data;self.save();self.toggle('Weather','Weather' not in self.names)
   return False
  def work():
   try:
    if query:
     items=get('geocoding-api.open-meteo.com/v1/search',dict(name=query,count=3,language='pl')).get('results',[])
     data=[dict(name=e['name'],country=e.get('country_code'),label=', '.join(x for x in [e['name'],e.get('admin1'),e.get('country_code')] if x),lat=round(e['latitude'],3),lon=round(e['longitude'],3)) for e in items]
    else:data=forecast(city)
    GLib.idle_add(done,data,'')
   except Exception:GLib.idle_add(done,None,'Brak danych • spróbuj ponownie')
  threading.Thread(target=work,daemon=True).start()
 def prepare(self,width):
  if width<800:return
  self.width=width
  # Never change pre-existing Plasma panels.
  compact=width<2400
  top,bottom=(36,60) if compact else (38,70)
  top_hide='dodgewindows' if compact else 'none'
  hide='autohide' if self.cookie else top_hide
  js='function owned(id){return panels().find(function(p){return p.widgets().some(function(w){return w.type===id})})} var a=owned("org.gran.desktop.mintnoir.menu"),b=owned("org.gran.desktop.mintnoir.dock");if(a&&b&&a.id!==b.id&&a.widgets().length===2&&b.widgets().length===1&&b.screen>=0){a.height=%d;b.height=%d;a.hiding="%s";b.hiding="%s";}'%(top,bottom,top_hide,hide)
  obj=self.bus.get_object('org.kde.plasmashell','/PlasmaShell',introspect=False)
  obj.evaluateScript(js,dbus_interface='org.kde.PlasmaShell',reply_handler=lambda *_:None,error_handler=lambda *_:None)
 def focus(self,on):
  if bool(self.cookie)==on:return
  obj=dbus.Interface(self.bus.get_object('org.freedesktop.Notifications','/org/freedesktop/Notifications',introspect=False),'org.freedesktop.Notifications')
  if on:self.cookie=int(obj.Inhibit('org.gran.desktop.gran','Focus' if self.bus.name_has_owner('org.gran.desktop.GranControl.English') else 'Skupienie',dbus.Dictionary({},signature='sv'),signature='ssa{sv}',timeout=2))
  else:
   try:obj.UnInhibit(dbus.UInt32(self.cookie),signature='u',timeout=2)
   except dbus.DBusException:pass
   self.cookie=0
  self.toggle('Focus',on); self.prepare(self.width)
 def pause(self):
  self.breakStarted=0
  if self.end:self.time=max(1,math.ceil(self.end-time.time()))
  self.end=0
  if self.alarm:GLib.source_remove(self.alarm);self.alarm=0
  if self.auto:self.focus(False);self.auto=False
 def start_phase(self):
  if self.session==1500:
   if self.completed>=4:self.completed=0
   if not self.cookie:
    try:self.focus(True);self.auto=True
    except dbus.DBusException:self.notice('Nie udało się wyciszyć powiadomień')
  self.countdown()
 def countdown(self):
  self.end=time.time()+self.time
  self.alarm=GLib.timeout_add(max(1,round(self.time*1000)),self.finish)
 def finish(self):
  self.alarm=0
  if not self.end:return False
  work=self.session==1500
  self.pause()
  if work:
   self.completed+=1
   self.session=self.time=900 if self.completed==4 else 300
   self.countdown()
   self.breakStarted=self.end-self.session
   try:
    subprocess.Popen(['paplay','--volume=50000','--stream-name=Grań',str(Path(__file__).with_name('Gran.wav'))])
   except OSError:pass
   title,body=('Dłuższa przerwa' if self.session==900 else 'Czas na przerwę'),f'Masz {self.session//60} minut na odpoczynek.'
  else:
   self.session=self.time=1500
   self.start_phase()
   self.notice(f'Skupienie {self.completed+1}/4')
   return False
  if self.bus.name_has_owner('org.gran.desktop.GranControl.English'):
   title='Long break' if self.session==900 else 'Time for a break'
   body=f'Take a {self.session//60}-minute break.'
  try:
   subprocess.Popen(['notify-send' ,'-a','Grań','-i','appointment-soon','-h','boolean:suppress-sound:true','-t','4000',title,body])
  except OSError:pass
  return False
 def state(self):
  ac=mains()
  if ac!=self.ac:self.notice('Zasilacz podłączony' if ac=='1' else 'Praca na baterii');self.ac=ac
  return dict(completed=self.completed,breakStarted=self.breakStarted,focus=bool(self.cookie),end=self.end,left=self.time,duration=self.session,notice=self.device if time.time()<self.until else '',plug=ac=='1',displayWidth=self.width,mode=self.mode)
 def panel(self):
  if time.time()>self.expire:
   self.files=paths();self.expire=time.time()+120
  items=[]
  for p in dict.fromkeys(self.pins+list(self.files)):
   if p not in self.files and not Path(p).exists():continue
   items.append(dict(name=Path(p).name,tag=self.files.get(p,'Folder' if Path(p).is_dir() else 'Plik'),pinned=p in self.pins,key=p))
  return dict(**self.state(),battery=battery(),items=items[:48],**self.atmosphere(),info=self.info,cities=self.cities,pending=self.pending)
 def atmosphere(self):
  w=self.weather if self.city and time.time()-self.weather.get('stamp',0)<10800 else {}
  return dict(city=self.city or {},weather=w,sky=w.get('mode','clear') if self.city else self.sky)
 @dbus.service.method(BUS,in_signature='ss',out_signature='s')
 def Run(self,act,arg):
  act=str(act);arg=str(arg)
  if act=='state':return json.dumps(self.state())
  if act=='sky':return json.dumps(dict(**self.atmosphere(),plug=mains()=='1'))
  if act=='screen':
   if arg.isdigit() and 800<=int(arg)<=16000:self.prepare(int(arg))
   return '{}'
  if act=='headlines':
   if not self.cookie:self.news()
   return json.dumps(dict(news=self.headlines,loadingNews=self.loadingNews,newsError=self.newsError,plug=mains()=='1'))
  if act=='focus':self.auto=False;self.focus(not self.cookie)
  if act in ('start','quick'):
   if self.end:self.pause()
   else:self.start_phase()
  if act=='reset':
   self.pause();self.completed=0;self.session=self.time=1500
  if act=='timer' and arg in ('300','1500'):
   self.pause();self.session=int(arg);self.time=self.session
   if self.completed>=4:self.completed=0
  if act=='refresh':self.expire=0
  if act=='pin' and (arg in self.files or arg in self.pins):
   if arg in self.pins:self.pins.remove(arg)
   else:self.pins.insert(0,arg)
   self.save()
  if act=='open' and (arg in self.files or arg in self.pins):
   p=Path(arg)
   if p.is_dir() and self.files.get(arg)=='Kod':subprocess.Popen(['flatpak','run','com.visualstudio.code',arg])
   elif p.is_dir() or (p.is_file() and not os.access(p,os.X_OK) and p.suffix.lower() not in ['.desktop','.sh','.exe','.py']):subprocess.Popen(['xdg-open',p.as_uri()])
  previous=country(self.city)
  if act=='offline' and arg in ('clear','cloud','rain','fog','snow'):
   self.epoch+=1;self.pending=False;self.sky=arg;self.city=None;self.weather={};self.cities=[];self.info='';self.save();self.toggle('Weather','Weather' not in self.names)
  if act=='find' and 2<=len(arg.strip())<=64:self.cities=[];self.fetch(arg.strip())
  if act=='city' and arg in ('0','1','2') and int(arg)<len(self.cities):
   self.city=self.cities[int(arg)];self.cities=[];self.weather={};self.save();self.fetch()
  if previous!=country(self.city):
   self.lastNews=0;self.headlines=[]
   self.toggle('Region','Region' not in self.names)
  if act=='reload' and self.city:self.fetch()
  return json.dumps(self.panel())
if __name__=='__main__':
 os.umask(0o077)
 dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
 g=Gran(dbus.SessionBus())
 resume=H/'.cache/gran-live/resume-once.json'
 if resume.exists():
  state=load(resume,{})
  resume.unlink(missing_ok=True)
  if state.get('duration') in (300,900,1500) and abs(time.time()-state.get('snapshot',0))<30:
   g.completed=state.get('completed',0)
   g.session=state['duration'];g.time=state['left']
   if state['focus']:g.focus(True)
   if state['end']:
    g.end=state['end'];g.auto=g.session==1500 and state['focus']
    g.alarm=GLib.timeout_add_seconds(max(1,math.ceil(g.end-time.time())),g.finish)
 loop=GLib.MainLoop()
 GLib.unix_signal_add(GLib.PRIORITY_DEFAULT,signal.SIGTERM,lambda:loop.quit())
 try:loop.run()
 finally:g.pause();g.focus(False)
