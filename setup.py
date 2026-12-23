"""Install Grań for one user. Only remove matching, unchanged files."""
from pathlib import Path
import argparse, hashlib, os, shutil, subprocess, sys
from contextlib import suppress

parser=argparse.ArgumentParser()
parser.add_argument('--stage',action='store_true',help='copy only, no session access')
parser.add_argument('--remove',action='store_true')
parser.add_argument('--layout',action='store_true',help='add widgets on an empty desktop')
parser.add_argument('--translate',action='store_true',help='install optional Python packages from PyPI')
args=parser.parse_args()
os.umask(0o077)
if os.getuid()==0:sys.exit('Run as your desktop user.')
home=Path.home()
share=home/'.local/share'
units=['gran-live.service','gran-control.service']
def system(*cmd):
    subprocess.run(['systemctl','--user',*cmd],check=True)
if not args.stage:
    import dbus,gi
    from PIL import Image
    if not shutil.which('qdbus6'):sys.exit('Install qdbus-qt6 first.')
    system('is-active','graphical-session.target')
mapping={'look-and-feel':share/'plasma/look-and-feel','plasmoids':share/'plasma/plasmoids','wallpapers':share/'plasma/wallpapers',
         'units':home/'.config/systemd/user','colors':share/'color-schemes','lib':home/'.local/lib'}
translation=share/'gran-live/translate'
if args.translate and not args.remove:
    if args.stage or translation.exists() or not Path('model/model/model.bin').is_file():
        sys.exit('Translation requires the full archive and an unused translation directory.')
    mapping['model']=translation/'translate-en_pl-1_9'
def digest(path):
    with path.open('rb') as f:return hashlib.file_digest(f,'sha256').digest()
files=[]
for folder,target in mapping.items():
    for src in sorted(Path(folder).rglob('*')):
        if src.is_symlink():sys.exit('Unexpected link')
        if not src.is_file() or '__pycache__' in src.parts:continue
        if not Path('wallpapers/org.gran.desktop.gran.drive/contents/ui/Dawn.mp4').exists() and 'org.gran.desktop.gran.drive' in src.parts:continue
        dst=target/src.relative_to(folder)
        if dst.resolve()!=dst:sys.exit(f'Linked path: {dst}')
        files.append((src,dst))
stamp=share/'gran-desktop/installed-v1'
if stamp.resolve()!=stamp:sys.exit('Unexpected link')
if args.remove:
    if not stamp.is_file():sys.exit('No Grań installation found.')
    if not args.stage:system('disable','--now',*units)
    for src,dst in files:
        if dst.is_file() and digest(src)==digest(dst):
            dst.unlink()
            with suppress(OSError):dst.parent.rmdir()
    stamp.unlink()
    if not args.stage:system('daemon-reload')
    print('Removed. Local settings, optional translator and changed files retained.')
    sys.exit()
if stamp.exists():sys.exit('Already installed.')
for src,dst in files:
    if dst.exists():sys.exit(f'Existing file kept. Installation cancelled: {dst}')
if args.translate:
    subprocess.run(['/usr/bin/python3','-m','venv',translation],check=True)
    subprocess.run([translation/'bin/python','-m','pip','install','ctranslate2==4.9.4','sacremoses==0.2.0','subword-nmt==0.3.8'],check=True)
created=[]
try:
    for src,dst in files:
        dst.parent.mkdir(parents=True,exist_ok=True)
        with src.open('rb') as source,dst.open('xb') as output:
            created.append(dst)
            shutil.copyfileobj(source,output)
    stamp.parent.mkdir(parents=True,exist_ok=True)
    stamp.touch(exist_ok=False)
except BaseException:
    for dst in created:dst.unlink(missing_ok=True)
    raise
if not args.stage:
    system('daemon-reload')
    system('enable','--now',*units)
    if args.layout:
        subprocess.run(['qdbus6','org.kde.plasmashell','/PlasmaShell','org.kde.PlasmaShell.evaluateScript',Path('layout.js').read_text()],check=True)
print('Grań installed. Search for Grań in Add Widgets. / Dodaj widżety → Grań')
