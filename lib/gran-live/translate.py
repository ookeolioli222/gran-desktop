import os,sys,json,re
from pathlib import Path
os.environ.update(OPENBLAS_NUM_THREADS='1',OMP_NUM_THREADS='1',MKL_NUM_THREADS='1')
import ctranslate2 as ct
from sacremoses import MosesTokenizer,MosesDetokenizer,MosesPunctNormalizer
from subword_nmt.apply_bpe import BPE
base=Path.home()/'.local/share/gran-live/translate/translate-en_pl-1_9'
tok=MosesTokenizer(lang="en");det=MosesDetokenizer(lang="pl");norm=MosesPunctNormalizer(lang="en")
bpe=BPE((base/"bpe.model").open())
engine=ct.Translator(str(base/'model'),device='cpu',compute_type='int8',intra_threads=1,inter_threads=1)
titles=json.load(sys.stdin)
terms={
 'stolen credentials':'stolen login details','credentials':'login details','threat actors':'attackers',
 'threat actor':'attacker','rolling out':'introducing','rolls out':'introduces',
 'bug bounty hunters':'security researchers','bug bounty hunter':'security researcher',
 'bug bounty programme':'program Bug Bounty','bug bounty program':'program Bug Bounty',
 'bug bounties':'Bug Bounty','bug bounty':'Bug Bounty',
 'data breach':'data leak','cybersecurity':'IT security','cyberattack':'cyber attack',
 'zero day':'zero-day','security flaw':'security vulnerability','flaws':'vulnerabilities',
 'one-on-one chats':'private conversations','patches':'fixes','hackers target':'hackers attack',
 'malicious apps':'malicious applications','malware':'malicious software'}
def clean(t):
 t=re.sub(r"(?<![A-Za-z0-9])[A-Z][a-z]+(?![A-Za-z0-9])",lambda m:m[0].lower() if m[0].lower() in common else m[0],t)
 t=re.sub(r"(?i)\b("+"|".join(map(re.escape,terms))+r")\b",lambda m:terms[m[0].lower()],t)
 return t[0].upper()+t[1:]
common=set("attacker attack attacks hackers hacker got back in using stolen credentials had already deleted from on begins rolling out hybrid post quantum encryption for one chats new vulnerability flaw software users release launches researcher critical remote access security data breach targeted targeting system update releases phishing exposed exploits exploit found fixes bugs patch patches update warns ransomware targets malware threats attacks up to million billion discovered passwords password reveals exposed leaks reports program private government cyber network over and or without with now".split())
def polish(tokens):
 t=det.detokenize(" ".join(tokens).replace("@@ ","").split()).strip()
 t=re.sub(r"(?i)\bbug[ -]bounty\b","Bug Bounty",t)
 t=re.sub(r"(?i)\bpost- ?quantum\b","postkwantowe",t)
 t=t.replace("skradzionych kredytów","skradzionych danych logowania").replace("skradzione kredyty","skradzione dane logowania")
 return t
batch=[bpe.segment_tokens(tok.tokenize(norm.normalize(clean(t)))) for t in titles]
out=engine.translate_batch(batch,beam_size=2,max_decoding_length=100,no_repeat_ngram_size=4)
print(json.dumps([polish(r.hypotheses[0]) for r in out]))
