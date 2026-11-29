#!/usr/bin/env python3
"""Builds Burnout Guard's content file: research, articles, founder story, links
and newest app versions, from the sources in content/ and evidence/.

    python3 tools/build_content.py            # write the copies built into both apps
    python3 tools/build_content.py --check    # fail if those copies are out of date
    python3 tools/build_content.py --bump     # raise the content version, then write
    python3 tools/build_content.py --publish OUT_DIR
        # write OUT_DIR/content.json and OUT_DIR/content.json.sig, signed with the
        # private key in the CONTENT_SIGNING_KEY environment variable (PEM text)
        # or the file named by CONTENT_SIGNING_KEY_FILE.
    python3 tools/build_content.py --keygen KEY_FILE
        # create a new signing key; prints the public key to put in both apps

The apps only accept a downloaded file whose signature checks out against the
public key built into them, and whose version is newer than the one they have.
"""
import base64
import datetime
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, 'content')
EVIDENCE = os.path.join(ROOT, 'evidence', 'evidence.json')
BUNDLED = [
    os.path.join(ROOT, 'Sources', 'BurnoutGuardCore', 'Resources', 'content.json'),
    os.path.join(ROOT, 'android', 'core', 'src', 'main', 'resources', 'content', 'content.json'),
]
FORMAT = 1

TOPICS = ['definition', 'prevalence', 'sleep', 'breaks', 'recovery', 'helps', 'careers']
FIELDS = ['all', 'Medicine', 'Nursing', 'Law', 'First response', 'Technology', 'Other']
TAGS = ['context', 'career', 'whatif:lunch', 'whatif:breathing', 'whatif:downtime', 'whatif:sleep']
REQUIRED = ['id', 'topic', 'fields', 'tags', 'wording', 'figure', 'studied', 'design', 'citation', 'url', 'source', 'causal']
BANNED = ['—', 'diagnos', 'disorder', 'you will', 'guarantee', 'proven to', 'cures']
CAUSAL_WORDS = ['reduced', 'reduces', 'lowers', 'lowered', 'improved', 'improves', 'boost', 'cut ']
# The What if engine needs these two entries, each with an effect size.
ENGINE_ENTRIES = ['microbreaks-fatigue', 'breathwork-stress']


def fail(msg):
    sys.exit('content: ' + msg)


def load(name):
    with open(os.path.join(CONTENT, name)) as f:
        return json.load(f)


def validate_evidence(data):
    ids = set()
    for e in data['entries']:
        for k in REQUIRED:
            if k not in e:
                fail('%s is missing %s' % (e.get('id'), k))
        if e['id'] in ids:
            fail('duplicate id ' + e['id'])
        ids.add(e['id'])
        if e['topic'] not in TOPICS:
            fail('%s: unknown topic %s' % (e['id'], e['topic']))
        for f in e['fields']:
            if f not in FIELDS:
                fail('%s: unknown field %s' % (e['id'], f))
        for t in e['tags']:
            if t not in TAGS:
                fail('%s: unknown tag %s' % (e['id'], t))
        if not e['url'].startswith('https://'):
            fail('%s: url must be https' % e['id'])
        text = (e['wording'] + ' ' + e['figure']).lower()
        for b in BANNED:
            if b in text:
                fail('%s: wording contains "%s"' % (e['id'], b))
        if not e['causal'] and any(w in e['wording'].lower() for w in CAUSAL_WORDS):
            fail('%s: cause-and-effect wording on a study that cannot show cause' % e['id'])
        if 'd' in e and not (0 < e['dLow'] < e['d'] < e['dHigh']):
            fail('%s: need 0 < dLow < d < dHigh' % e['id'])
    by_id = {e['id']: e for e in data['entries']}
    for i in ENGINE_ENTRIES:
        if i not in by_id or 'd' not in by_id[i]:
            fail('the What if engine needs entry %s with an effect size' % i)
    sys.path.insert(0, os.path.join(ROOT, 'tools'))
    import reference_engines as ref
    if by_id['microbreaks-fatigue']['d'] != ref.LUNCH_D or by_id['breathwork-stress']['d'] != ref.BREATHING_D:
        fail('effect sizes differ from tools/reference_engines.py; update both and regenerate the shared cases')


def validate_rest(articles, founder, links, versions):
    seen = set()
    for a in articles['articles']:
        for k in ('id', 'title', 'summary', 'minutes', 'paragraphs'):
            if k not in a:
                fail('article %s is missing %s' % (a.get('id'), k))
        if a['id'] in seen:
            fail('duplicate article ' + a['id'])
        seen.add(a['id'])
        if not a['paragraphs']:
            fail('article %s has no text' % a['id'])
        if any('—' in p for p in a['paragraphs']):
            fail('article %s contains an em dash' % a['id'])
    if not articles['articles']:
        fail('no articles')
    if not founder.get('name') or len(founder.get('story', [])) != 2:
        fail('founder needs a name and exactly 2 story screens')
    for k in ('terms', 'privacy'):
        if not links.get(k, '').startswith('https://'):
            fail('links.%s must be an https address' % k)
    for k in ('teamsEmail', 'supportEmail'):
        if '@' not in links.get(k, ''):
            fail('links.%s must be an email address' % k)
    for p in ('ios', 'android'):
        v = versions.get(p, {})
        if not v.get('latest') or not v.get('minimum') or not v.get('storeUrl', '').startswith('https://'):
            fail('app-version.%s needs latest, minimum and an https storeUrl' % p)


def build():
    evidence = json.load(open(EVIDENCE))
    articles, founder, links = load('articles.json'), load('founder.json'), load('links.json')
    versions, manifest = load('app-version.json'), load('manifest.json')
    validate_evidence(evidence)
    validate_rest(articles, founder, links, versions)
    pack = {
        'format': FORMAT,
        'version': manifest['version'],
        'evidence': {'checkedOn': evidence['checkedOn'], 'entries': evidence['entries']},
        'articles': {'disclaimer': articles['disclaimer'], 'items': articles['articles']},
        'founder': {'name': founder['name'], 'credentials': founder['credentials'], 'story': founder['story']},
        'links': {k: links[k] for k in ('terms', 'privacy', 'teamsEmail', 'supportEmail')},
        'appVersions': {p: {k: versions[p][k] for k in ('latest', 'minimum', 'storeUrl')} for p in ('ios', 'android')},
        'updateMessage': versions['message'],
    }
    return (json.dumps(pack, indent=1, ensure_ascii=False, sort_keys=True) + '\n').encode('utf-8')


def bump():
    path = os.path.join(CONTENT, 'manifest.json')
    m = json.load(open(path))
    stamp = int(datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%d%H%M'))
    m['version'] = max(m['version'] + 1, stamp)
    with open(path, 'w') as f:
        json.dump(m, f, indent=1)
        f.write('\n')
    print('content version is now', m['version'])


def private_key():
    from cryptography.hazmat.primitives import serialization
    pem = os.environ.get('CONTENT_SIGNING_KEY')
    if not pem and os.environ.get('CONTENT_SIGNING_KEY_FILE'):
        pem = open(os.environ['CONTENT_SIGNING_KEY_FILE']).read()
    if not pem:
        fail('set CONTENT_SIGNING_KEY (PEM text) or CONTENT_SIGNING_KEY_FILE to sign')
    return serialization.load_pem_private_key(pem.encode(), password=None)


def sign(data, key):
    from cryptography.hazmat.primitives import hashes
    from cryptography.hazmat.primitives.asymmetric import ec
    return base64.b64encode(key.sign(data, ec.ECDSA(hashes.SHA256()))).decode() + '\n'


def public_key_b64(key):
    from cryptography.hazmat.primitives import serialization
    der = key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
    return base64.b64encode(der).decode()


def main():
    args = sys.argv[1:]
    if args[:1] == ['--keygen']:
        from cryptography.hazmat.primitives import serialization
        from cryptography.hazmat.primitives.asymmetric import ec
        key = ec.generate_private_key(ec.SECP256R1())
        pem = key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption())
        fd = os.open(args[1], os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, 'wb') as f:
            f.write(pem)
        print('private key written to', args[1], '(keep it secret, never commit it)')
        print('public key:', public_key_b64(key))
        return
    if '--bump' in args:
        bump()
    data = build()
    if '--check' in args:
        stale = [p for p in BUNDLED if not os.path.exists(p) or open(p, 'rb').read() != data]
        if stale:
            sys.exit('Out of date, run tools/build_content.py: ' + ', '.join(stale))
        print('built-in content is up to date')
        return
    if args[:1] == ['--publish']:
        out = args[1]
        os.makedirs(out, exist_ok=True)
        with open(os.path.join(out, 'content.json'), 'wb') as f:
            f.write(data)
        with open(os.path.join(out, 'content.json.sig'), 'w') as f:
            f.write(sign(data, private_key()))
        print('published version', json.loads(data)['version'], 'to', out)
        return
    for p in BUNDLED:
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, 'wb') as f:
            f.write(data)
        print('wrote', p)


if __name__ == '__main__':
    main()
