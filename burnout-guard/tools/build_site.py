#!/usr/bin/env python3
"""Builds the Burnout Guard website from site/ and the content files.

    python3 tools/build_site.py OUT_DIR

Pages: index, privacy, terms, support, and research (generated from
evidence/evidence.json). Values such as the founder's name, emails and store
links come from content/*.json, so the site and the apps always agree.
Placeholders that still need filling in are listed as warnings.
"""
import datetime
import html
import json
import os
import re
import shutil
import struct
import sys
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = os.path.join(ROOT, 'site')
CONTENT = os.path.join(ROOT, 'content')
PAGES = ['index', 'nurse', 'privacy', 'terms', 'support']
TOPIC_HEADINGS = [
    ('definition', 'What burnout is'), ('prevalence', 'How common it is'), ('shifts', 'Shifts and staffing'),
    ('sleep', 'Sleep'),
    ('breaks', 'Breaks'), ('recovery', 'Time off and recovery'), ('helps', 'What helps'),
    ('careers', 'Careers and burnout'),
]


def load(name):
    with open(os.path.join(CONTENT, name)) as f:
        return json.load(f)


def esc(s):
    return html.escape(s, quote=True)


def download_buttons(site, versions, prefix=''):
    out = []
    for key, label in (('ios', 'App Store'), ('android', 'Google Play')):
        url = versions[key]['storeUrl']
        flag = prefix + key[0].upper() + key[1:] if prefix else key
        if site['launched'].get(flag) and 'EDIT' not in url:
            out.append('<a class="btn primary" href="%s">Get it on %s</a>' % (esc(url), label))
        else:
            out.append('<span class="btn soon">Coming soon to %s</span>' % label)
    return ''.join(out)


def research_body(evidence):
    checked = datetime.date.fromisoformat(evidence['checkedOn'])
    parts = ['<h1>The research behind Burnout Guard</h1>',
             '<p>Every number in the app comes from a published source that was read and checked. Last checked %s. '
             'These are findings about groups of people in studies. They are not a forecast for any one person.</p>'
             % checked.strftime('%B %-d, %Y')]
    for topic, heading in TOPIC_HEADINGS:
        entries = [e for e in evidence['entries'] if e['topic'] == topic]
        if not entries:
            continue
        parts.append('<h3>%s</h3>' % esc(heading))
        for e in entries:
            parts.append(
                '<div class="entry"><p>%s</p><p><strong>%s</strong></p>'
                '<p class="meta">Who was studied: %s. Type of study: %s.</p>'
                '<p class="meta">%s <a href="%s">Source</a></p></div>'
                % (esc(e['wording']), esc(e['figure']), esc(e['studied']), esc(e['design']), esc(e['citation']), esc(e['url'])))
    return '\n'.join(parts)


def front_matter(text):
    m = re.match(r'---\n(.*?)\n---\n', text, re.S)
    meta = {}
    if m:
        for line in m.group(1).splitlines():
            k, _, v = line.partition(':')
            meta[k.strip()] = v.strip()
        text = text[m.end():]
    return meta, text


def fill(template, values):
    def sub(m):
        key = m.group(1)
        if key not in values:
            sys.exit('site: unknown placeholder {{%s}}' % key)
        return values[key]
    return re.sub(r'\{\{(\w+)\}\}', sub, template)


def write_png(path, size, rgb):
    """A small solid square icon fallback (used only if Pillow is unavailable)."""
    raw = b''.join(b'\x00' + bytes(rgb) * size for _ in range(size))
    def chunk(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 2, 0, 0, 0)) + \
        chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b'')
    open(path, 'wb').write(png)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    site, links, founder = load('site.json'), load('links.json'), load('founder.json')
    versions, evidence = load('app-version.json'), json.load(open(os.path.join(ROOT, 'evidence', 'evidence.json')))
    story = founder['story']
    values = {
        'legalName': esc(site['legalName']),
        'governingLaw': esc(site['governingLaw']),
        'policyDate': esc(site['policyDate']),
        'supportEmail': esc(links['supportEmail']),
        'teamsEmail': esc(links['teamsEmail']),
        'founderByline': esc('%s, %s' % (founder['name'], founder['credentials'])),
        'founderQuote': esc(' '.join(story[0]['paragraphs'] + story[1]['paragraphs'][:1])),
        'downloadButtons': download_buttons(site, versions),
        'nurseDownloadButtons': download_buttons(site, load('nurse/app-version.json'), 'nurse'),
        'year': str(datetime.date.today().year),
    }
    layout = open(os.path.join(SITE, '_layout.html')).read()
    pages = {name: front_matter(open(os.path.join(SITE, name + '.html')).read()) for name in PAGES}
    pages['research'] = ({'title': 'Research | Burnout Guard',
                          'description': 'The published research behind every number in Burnout Guard.',
                          'mainClass': 'research'}, research_body(evidence))
    for name, (meta, body) in pages.items():
        page = dict(values)
        page.update({'title': esc(meta.get('title', 'Burnout Guard')),
                     'description': esc(meta.get('description', '')),
                     'mainClass': (' ' + meta['mainClass']) if meta.get('mainClass') else '',
                     'body': fill(body, values)})
        with open(os.path.join(out, name + '.html'), 'w') as f:
            f.write(fill(layout, page))
    shutil.copy(os.path.join(SITE, 'styles.css'), os.path.join(out, 'styles.css'))
    icon = os.path.join(ROOT, 'App', 'Assets.xcassets', 'AppIcon.appiconset', 'icon-1024.png')
    try:
        from PIL import Image
        Image.open(icon).resize((192, 192), Image.LANCZOS).save(os.path.join(out, 'icon.png'))
    except Exception:
        write_png(os.path.join(out, 'icon.png'), 192, (41, 115, 107))
    open(os.path.join(out, '.nojekyll'), 'w').close()

    text = ' '.join(open(os.path.join(out, p + '.html')).read() for p in pages)
    warnings = sorted(set(re.findall(r'\[[^\]<]*(?:your|Your)[^\]<]*\]|[\w.]+@example\.com|example\.com|Dr\. Founder Name', text)))
    for w in warnings:
        print('PLACEHOLDER still on the site:', w)
    print('built', len(pages), 'pages in', out)


if __name__ == '__main__':
    main()
