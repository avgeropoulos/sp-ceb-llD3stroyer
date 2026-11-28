#!/usr/bin/env python3
"""Writes evidence/golden/content/: signed sample content files for the iOS and
Android tests. The key here is a TEST key committed on purpose; the apps never
trust it. Re-run after changing the content format."""
import base64, json, os, sys
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_content

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'evidence', 'golden', 'content')
os.makedirs(OUT, exist_ok=True)
keyfile = os.path.join(OUT, 'TEST-ONLY-private-key.pem')
if os.path.exists(keyfile):
    key = serialization.load_pem_private_key(open(keyfile, 'rb').read(), password=None)
else:
    key = ec.generate_private_key(ec.SECP256R1())
    open(keyfile, 'wb').write(key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()))
pub = base64.b64encode(key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)).decode()
open(os.path.join(OUT, 'test-public-key.txt'), 'w').write(pub + '\n')

def sign(b):
    return base64.b64encode(key.sign(b, ec.ECDSA(hashes.SHA256()))).decode() + '\n'

base = json.loads(build_content.build())
def write(name, pack, sig_of=None):
    data = (json.dumps(pack, indent=1, ensure_ascii=False, sort_keys=True) + '\n').encode()
    open(os.path.join(OUT, name + '.json'), 'wb').write(data)
    open(os.path.join(OUT, name + '.json.sig'), 'w').write(sign(sig_of if sig_of is not None else data))

newer = json.loads(json.dumps(base)); newer['version'] = base['version'] + 1
newer['founder']['name'] = 'Dr. Updated Name'
newer['articles']['items'][0]['title'] = 'Updated title from a content update'
newer['links']['teamsEmail'] = 'updated@example.com'
newer['appVersions']['ios']['latest'] = '9.9'
write('valid-newer', newer)
old = json.loads(json.dumps(base)); old['version'] = base['version'] - 1
write('older', old)
tampered = json.loads(json.dumps(newer)); tampered['founder']['name'] = 'Someone Else'
signed_original = (json.dumps(newer, indent=1, ensure_ascii=False, sort_keys=True) + '\n').encode()
write('tampered', tampered, sig_of=signed_original)
broken = json.loads(json.dumps(newer)); broken['version'] = base['version'] + 2
broken['evidence']['entries'] = [e for e in broken['evidence']['entries'] if e['id'] != 'microbreaks-fatigue']
write('missing-engine-entry', broken)
future = json.loads(json.dumps(newer)); future['format'] = 99; future['version'] = base['version'] + 3
write('future-format', future)
print('fixtures in', OUT, 'base version', base['version'])
