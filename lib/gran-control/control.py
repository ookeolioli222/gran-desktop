#!/usr/bin/python3
import dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib
from pathlib import Path
import subprocess as sp, json, os, re, time, sys, shutil, traceback
def mains():
 supplies=Path('/sys/class/power_supply')
 sources=[p for p in supplies.glob('*/online') if read(p.parent/'type') in ('Mains','USB','USB_C','USB_PD')]
 if sources:return '1' if any(read(p)=='1' for p in sources) else '0'
 return '0' if any(read(p)=='Discharging' for p in supplies.glob('BAT*/status')) else '1'
H=Path.home()
CFG=H/'.config/gran-control.json'
BUS='org.gran.desktop.GranControl'
P='net.hadess.PowerProfiles'
N='org.freedesktop.NetworkManager'
B='org.bluez.Adapter1'
L='org.kde.Solid.PowerManagement'
LIVE='org.gran.desktop.GranLive'
def read(p):
    try:return Path(p).read_text().strip()
    except OSError:return ''
def out(*cmd):return sp.check_output(cmd,text=True,timeout=2).strip()
def safe(fn,default=None):
    try:return fn()
    except Exception:return default

def scan():
    folders={Path(out('xdg-user-dir',name)) for name in ('DOWNLOAD','DOCUMENTS','DESKTOP','VIDEOS','PICTURES','MUSIC')}
    cache=H/'.cache'
    dirs=[p for p in folders if p!=H and p.is_relative_to(H) and p.resolve()==p and p.is_dir()]
    size=-1
    if cache.is_dir() and not cache.is_symlink():
        result=sp.run(['du','-sx','-B1',cache],stdout=sp.PIPE,check=False)
        if result.stdout:size=int(result.stdout.split()[0])
    largest=set()
    if dirs:
        args=['find',*dirs,'-xdev','(','-name','.*','-o','-name','node_modules','-o','-name','venv',')','-prune','-o','-type','f','-size','+536870911c','-printf',r'%s %p\0']
        for item in sp.run(args,stdout=sp.PIPE,check=False).stdout.split(bytes(1)):
            if item:
                n,path=item.split(b' ',1)
                largest.add((int(n),os.fsdecode(path)))
    print(json.dumps([size,sorted(largest,reverse=True)[:6]]))
def policy(ac,temp,hot,heavy):
    hot=temp>=90 or (hot and temp>80)
    return ('power-saver' if hot or not ac else 'performance' if heavy and 0<temp<83 else 'balanced'),hot
def heavy():
    wid=out('xprop','-root','_NET_ACTIVE_WINDOW').split()[-1]
    if not re.fullmatch('0x[0-9a-f]+',wid):return False
    return bool(re.search(r'geforcenow|blender|kdenlive|davinciresolve|steam_app_|godot|unrealeditor|minecraft|cyberpunk2077|witcher3|eldenring|dota2|cs2\.exe',out('xprop','-id',wid,'WM_CLASS'),re.I))
def scheme(hour):return 'Gran' if 7<=hour<19 else 'GranDusk'
class Control(dbus.service.Object):
    def __init__(self):
        self.session=dbus.SessionBus()
        self.sys=dbus.SystemBus()
        super().__init__(dbus.service.BusName(BUS,self.session),'/Gran')
        def prop(service,path):
            return dbus.Interface(self.sys.get_object(service,path,introspect=False,follow_name_owner_changes=True),dbus.PROPERTIES_IFACE)
        self.power=prop(P,'/net/hadess/PowerProfiles')
        self.wifi=prop(N,'/org/freedesktop/NetworkManager')
        self.bt=prop('org.bluez','/org/bluez/hci0')
        self.light=dbus.Interface(self.session.get_object(L,'/org/kde/Solid/PowerManagement/Actions/BrightnessControl',introspect=False,follow_name_owner_changes=True),L+'.Actions.BrightnessControl')
        self.live=dbus.Interface(self.session.get_object(LIVE,'/Gran',introspect=False,follow_name_owner_changes=True),LIVE)
        self.cfg={'auto':False,'colors':True}
        self.cfg.update(safe(lambda:json.loads(read(CFG)),{}))
        self.tempfile=next((d.parent/'temp1_input' for d in Path('/sys/class/hwmon').glob('*/name') if read(d)=='k10temp'),None)
        self.lastscan=-60; self.hot=False; self.last=None; self.warn=''; self.err=''; self.files=[]; self.cache=-1; self.job=None
        self.langName=None
        self.set_language(self.cfg.get('language','pl' if os.getenv('LANG','').startswith('pl') else 'en'))
        self.published=None
        self.pulse=None
        self.game_event=0
        self.RefreshGame()
        self.tick();self.theme()
        GLib.timeout_add_seconds(10,self.tick)
        GLib.timeout_add_seconds(60,self.theme)
    def save(self):
        CFG.write_text(json.dumps(self.cfg))
    def theme(self):
        current=re.search(r'^ColorScheme=(.+)$',read(H/'.config/kdeglobals'),re.M)
        want=scheme(time.localtime().tm_hour) if self.cfg['colors'] else 'Gran'
        if current and current[1] in ('Gran','GranDusk') and current[1]!=want:
            sp.Popen(['plasma-apply-colorscheme',want])
        return True
    @dbus.service.method(BUS,in_signature='',out_signature='')
    def RefreshGame(self):
        if self.game_event:GLib.source_remove(self.game_event)
        self.game_event=GLib.timeout_add(180,self.sync_game)
    def sync_game(self):
        self.game_event=0
        if os.getenv('XDG_SESSION_TYPE')!='x11':return False
        listing=safe(lambda:out('xprop','-root','_NET_ACTIVE_WINDOW','_NET_CLIENT_LIST'),'')
        ids=re.findall('0x[0-9a-fA-F]+',listing)
        if not ids:return False
        for wid in ids[1:]:
            data=safe(lambda:out('xprop','-id',wid,'WM_CLASS','_NET_WM_STATE','_NET_WM_BYPASS_COMPOSITOR'),'')
            if not re.search(r'^WM_CLASS.*"(?:com\.nvidia\.)?GeForceNOW"$',data,re.M|re.I):continue
            direct=wid==ids[0] and '_NET_WM_STATE_FULLSCREEN' in data and '_NET_WM_STATE_HIDDEN' not in data
            target=str(int(direct))
            if '_NET_WM_BYPASS_COMPOSITOR(CARDINAL) = '+target not in data:
                safe(lambda:out('xprop','-id',wid,'-f','_NET_WM_BYPASS_COMPOSITOR','32c','-set','_NET_WM_BYPASS_COMPOSITOR',target))
        return False
    def set_language(self,value):
        if value=='en' and self.langName is None:
            self.langName=dbus.service.BusName(BUS+'.English',self.session,do_not_queue=True)
        if value=='pl':self.langName=None
        self.cfg['language']=value
    def set_profile(self,value):
        self.power.Set(P,'ActiveProfile',dbus.String(value),signature='ssv',timeout=3)
        if str(self.power.Get(P,'ActiveProfile'))!=value:
            raise RuntimeError('Zmiana profilu nie została potwierdzona')
    def energy(self):
        return dict(auto=self.cfg['auto'],profile=safe(lambda:str(self.power.Get(P,'ActiveProfile')),''),error=self.err or self.warn)
    def tick(self):
        self.temp=round(float(read(self.tempfile) or 0)/1000,1) if self.tempfile else 0
        self.ac=mains()=='1'
        self.battery=read(next(Path('/sys/class/power_supply').glob('BAT*/capacity'),'/nonexistent'))
        self.warn=''
        if self.cfg['auto']:
            want,self.hot=policy(self.ac,self.temp,self.hot,self.ac and 0<self.temp<83 and safe(heavy,False))
            try:
                now=str(self.power.Get(P,'ActiveProfile'))
                if now!=want and (self.hot or want!=self.last or self.ac!=getattr(self,'previous',None)):
                    self.set_profile(want)
                elif self.last==want and now!=want and not self.hot and self.previous==self.ac:
                    self.cfg['auto']=False;self.save()
                self.previous=self.ac;self.last=want
            except Exception:self.warn='Profil zasilania niedostępny'
        else:self.hot=False
        state=(self.cfg['auto'], self.energy()['profile'])
        if state!=self.published:
            self.published=state
            self.pulse=None if self.pulse else dbus.service.BusName(BUS+'.PowerUpdate',self.session)
        return True
    def audio(self,key):
        return out('wpctl','get-volume','@DEFAULT_AUDIO_'+key+'@')
    def state(self):
        if self.job and self.job.poll()!=None:
            try:self.cache,self.files=json.loads(self.job.stdout.read())
            except Exception:self.lastscan=-60;self.err='Nie udało się odczytać dysku'
            self.job=None
        sink=safe(lambda:self.audio('SINK'),'')
        disk=shutil.disk_usage(H)
        return dict(**self.cfg,ac=self.ac,temp=self.temp,hot=self.hot,battery=self.battery,
            profile=safe(lambda:str(self.power.Get(P,'ActiveProfile')),''),
            wifi=safe(lambda:bool(self.wifi.Get(N,'WirelessEnabled'))),
            bt=safe(lambda:bool(self.bt.Get(B,'Powered'))),
            light=safe(lambda:round(100*self.light.brightness()/self.light.brightnessMax())),
            volume=safe(lambda:round(100*float(sink.split()[1]))),muted='MUTED' in sink,
            mic=safe(lambda:'MUTED' in self.audio('SOURCE')),
            timer=safe(lambda:json.loads(self.live.Run('state','',timeout=1)),{}),
            free=round(disk.free/1024**3,1),used=round(100*disk.used/disk.total),
            scanning=bool(self.job),cache=round(self.cache/1024**3,2) if self.cache>=0 else -1,
            files=[dict(name=Path(p).name,size=round(n/1024**3,2)) for n,p in self.files],error=self.err or self.warn)
    @dbus.service.method(BUS,in_signature='ss',out_signature='s')
    def Run(self,act,arg):
        a,v=str(act),str(arg)
        self.err=''
        try:
            if a=='lock':out('qdbus6','org.freedesktop.ScreenSaver','/ScreenSaver','org.freedesktop.ScreenSaver.Lock')
            if a=='energy':return json.dumps(self.energy())
            if a=='language' and v in ('pl','en'):
                self.set_language(v);self.save()
            if a=='wifi':self.wifi.Set(N,'WirelessEnabled',dbus.Boolean(v=='true'),signature='ssv')
            elif a=='bt':self.bt.Set(B,'Powered',dbus.Boolean(v=='true'),signature='ssv')
            elif a=='light':self.light.setBrightnessSilent(dbus.Int32(round(max(2,min(100,int(v)))*self.light.brightnessMax()/100)))
            elif a=='volume':out('wpctl','set-volume','@DEFAULT_AUDIO_SINK@',str(max(0,min(100,int(v))))+'%')
            elif a in ('mute','mic'):out('wpctl','set-mute','@DEFAULT_AUDIO_'+('SOURCE' if a=='mic' else 'SINK')+'@','toggle')
            elif a in ('profile','desktopProfile') and v in ('auto','balanced','performance','power-saver'):
                if v!='auto':self.set_profile(v)
                self.cfg['auto']=v=='auto'; self.save(); self.last=None; self.tick()
            elif a=='colors':self.cfg['colors']=not self.cfg['colors']; self.save();self.theme()
            elif a in ('start','reset','focus'):self.live.Run(a,'')
            elif a=='phone':sp.Popen(['systemd-run','--user','--collect','kdeconnect-app'])
            elif a=='terminal':sp.Popen(['qdbus6','org.kde.yakuake','/yakuake/window','org.kde.yakuake.toggleWindowState'])
            elif a=='settings' and v in ('bluetooth','networkmanagement','pulseaudio','powerdevilprofilesconfig'):sp.Popen(['systemd-run','--user','--collect','kcmshell6','kcm_'+v])
            elif a=='scan' and not self.job and time.monotonic()-self.lastscan<60:
                self.err='Wynik jest aktualny · skan raz na minutę'
            elif a=='scan' and not self.job:
                self.lastscan=time.monotonic()
                self.job=sp.Popen(['nice','-n','15','ionice','-c3','timeout','90',sys.executable,__file__,'scan'],stdout=sp.PIPE)
            elif a=='show' and v.isdigit() and int(v)<len(self.files):sp.Popen(['systemd-run','--user','--collect','dolphin','--select',self.files[int(v)][1]])
        except Exception:
            traceback.print_exc();self.err='Nie udało się zmienić ustawienia'
        return json.dumps(self.energy() if a=='desktopProfile' else self.state())
if __name__=='__main__':
    if 'scan' in sys.argv:scan()
    else:
        dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
        control=Control();GLib.MainLoop().run()
