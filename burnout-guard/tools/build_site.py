#!/usr/bin/env python3
"""Builds the Burnout Guard website from site/ and the content files.

    python3 tools/build_site.py OUT_DIR

Pages: index, privacy, terms, support, nurse-burnout-map (generated from
evidence/nurse-map/model.json) and research (generated from
evidence/evidence.json). Values such as the founder's name, emails and store
links come from content/*.json, so the site and the apps always agree.
Placeholders that still need filling in are listed as warnings.
"""
import datetime
import html
import json
import math
import os
import re
import shutil
import struct
import sys
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = os.path.join(ROOT, 'site')
CONTENT = os.path.join(ROOT, 'content')
PAGES = ['index', 'nurse', 'sleep-after-night-shift', 'privacy', 'terms', 'support']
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


def svg_bars(rows, title, color='var(--accent)', highlight=None):
    """A horizontal bar chart of shares (0..1) as inline SVG that follows the page's colours."""
    w, left, bar, gap = 640, 150, 22, 10
    h = 30 + len(rows) * (bar + gap)
    out = ['<svg class="chart" viewBox="0 0 %d %d" role="img" aria-label="%s">' % (w, h, esc(title))]
    for frac in (0.25, 0.5, 0.75):
        x = left + frac * (w - left - 60)
        out.append('<line x1="%.1f" y1="8" x2="%.1f" y2="%d" class="grid"/>' % (x, x, h - 6))
    for i, r in enumerate(rows):
        y = 14 + i * (bar + gap)
        bw = r['high'] * (w - left - 60)
        fill = 'var(--warm)' if highlight and r['label'] in highlight else color
        out.append('<text x="%d" y="%.1f" class="lbl">%s</text>' % (left - 10, y + bar * 0.72, esc(r['label'])))
        out.append('<rect x="%d" y="%d" width="%.1f" height="%d" rx="5" style="fill:%s"/>' % (left, y, bw, bar, fill))
        out.append('<text x="%.1f" y="%.1f" class="val">%d%%</text>' % (left + bw + 6, y + bar * 0.72, round(100 * r['high'])))
    out.append('</svg>')
    return ''.join(out)


def svg_forest(factors):
    """Forest plot on a log scale from 0.5 to 4."""
    rows = []
    for f in factors:
        rows.append(('head', f['label'], 1, 1, 1, None))
        for st in f['studies']:
            rows.append(('study', st['label'], st['or'], st['lo'], st['hi'], st['weight']))
        rows.append(('pooled', 'Pooled (%d studies)' % f['k'] if f['k'] > 1 else 'Single study', f['or'], f['lo'], f['hi'], None))
        rows.append(('gap', '', 1, 1, 1, None))
    w, left, right, rh = 680, 300, 40, 24
    h = 40 + len(rows) * rh
    lo_v, hi_v = math.log(0.5), math.log(4.0)

    def x(v):
        return left + (math.log(v) - lo_v) / (hi_v - lo_v) * (w - left - right)

    out = ['<svg class="chart" viewBox="0 0 %d %d" role="img" aria-label="Forest plot of pooled odds ratios">' % (w, h)]
    for t in (0.5, 1, 2, 4):
        out.append('<line x1="%.1f" y1="6" x2="%.1f" y2="%d" class="%s"/>' % (x(t), x(t), h - 24, 'one' if t == 1 else 'grid'))
        out.append('<text x="%.1f" y="%d" class="tick">%s</text>' % (x(t), h - 6, ('%g' % t)))
    for i, (kind, label, o, lo, hi, wt) in enumerate(rows):
        y = 18 + i * rh
        if kind == 'gap':
            continue
        if kind == 'head':
            out.append('<text x="8" y="%.1f" class="lbl head">%s</text>' % (y + 4, esc(label)))
            continue
        cls = 'lbl strong' if kind == 'pooled' else 'lbl'
        out.append('<text x="%d" y="%.1f" class="%s">%s</text>' % (left - 12, y + 4, cls, esc(label)))
        out.append('<line x1="%.1f" y1="%d" x2="%.1f" y2="%d" class="ci"/>' % (x(max(lo, 0.5)), y, x(min(hi, 4)), y))
        if kind == 'pooled':
            out.append('<polygon points="%.1f,%d %.1f,%d %.1f,%d %.1f,%d" class="diamond"/>' % (
                x(lo), y, x(o), y - 7, x(hi), y, x(o), y + 7))
        else:
            s = 5 + 9 * math.sqrt(wt)
            out.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" class="sq"/>' % (x(o) - s / 2, y - s / 2, s, s))
    out.append('</svg>')
    return ''.join(out)


def svg_staffing(f):
    """Odds of high burnout against patients per nurse, relative to 4 patients, with the 95% band."""
    w, h, left, bottom = 640, 300, 60, 40
    ns = list(range(4, 11))
    mid = [math.exp(f['logOR'] * (n - 4)) for n in ns]
    lo = [math.exp((f['logOR'] - 1.959964 * f['se']) * (n - 4)) for n in ns]
    hi = [math.exp((f['logOR'] + 1.959964 * f['se']) * (n - 4)) for n in ns]
    top = math.ceil(max(hi))

    def px(n):
        return left + (n - 4) / 6 * (w - left - 20)

    def py(v):
        return h - bottom - (v - 1) / (top - 1) * (h - bottom - 16)

    out = ['<svg class="chart" viewBox="0 0 %d %d" role="img" aria-label="Odds of high burnout rise with each extra patient per nurse">' % (w, h)]
    for v in range(1, top + 1):
        out.append('<line x1="%d" y1="%.1f" x2="%d" y2="%.1f" class="grid"/>' % (left, py(v), w - 20, py(v)))
        out.append('<text x="%d" y="%.1f" class="tick end">%dx</text>' % (left - 8, py(v) + 4, v))
    for n in ns:
        out.append('<text x="%.1f" y="%d" class="tick">%d</text>' % (px(n), h - 16, n))
    band = ' '.join('%.1f,%.1f' % (px(n), py(v)) for n, v in zip(ns, hi)) + ' ' + \
        ' '.join('%.1f,%.1f' % (px(n), py(v)) for n, v in reversed(list(zip(ns, lo))))
    out.append('<polygon points="%s" class="band"/>' % band)
    out.append('<polyline points="%s" class="curve"/>' % ' '.join('%.1f,%.1f' % (px(n), py(v)) for n, v in zip(ns, mid)))
    for n, v in zip(ns, mid):
        out.append('<circle cx="%.1f" cy="%.1f" r="4" class="dot"/>' % (px(n), py(v)))
    out.append('<text x="%.1f" y="%d" class="tick">Patients per nurse</text>' % ((w + left) / 2, h - 1))
    out.append('</svg>')
    return ''.join(out)


def nurse_map_body(model):
    sv, meta = model['survey'], {f['id']: f for f in model['meta']}
    prev = {r['year']: r for r in sv['prevalence']}
    staff = meta['staffing']
    pct = lambda v: '%d%%' % round(100 * v)
    parts = [
        '<h1>The nurse burnout map: how it works</h1>',
        '<p class="lead-sm">Shiftbloom places you on a two-axis map. Across: how much your work pattern is '
        'linked with burnout among US nurses. Up: how you have actually been feeling. This page shows the data and '
        'the maths behind it, including a small meta-analysis we ran. It is a reflection tool, not a diagnosis.</p>',
        '<h2>1. What %s US nurses told the government</h2>' % '{:,}'.format(round(sv['respondents'], -3)),
        '<p>The %s (%s) asked registered nurses how often they felt burned out from their work in each year. '
        'We analysed the public-use file: %s nurses who worked in nursing in 2021, weighted to represent the whole '
        'US registered nurse workforce.</p>' % (esc(sv['name']), esc(sv['publisher']), '{:,}'.format(sv['respondents'])),
        '<h3>Burnout jumped in 2020 and stayed high</h3>',
        svg_bars([{'label': str(y), 'high': prev[y]['high']} for y in (2019, 2020, 2021)],
                 'Share of US nurses feeling burned out a few times a week or more', highlight={'2020', '2021'}),
        '<p class="meta">Share who felt burned out "a few times a week" or "every day". %s in 2019, %s in 2021.</p>' % (
            pct(prev[2019]['high']), pct(prev[2021]['high'])),
        '<h3>Younger and newer nurses report more burnout</h3>',
        '<p class="meta">By age group</p>',
        svg_bars(sv['byAgeGroup'], 'By age group'),
        '<p class="meta">By years in nursing</p>',
        svg_bars(sv['byYearsInNursing'], 'By years in nursing'),
        '<h3>Long weeks go with more burnout</h3>',
        svg_bars(sv['byWeeklyHours'], 'By weekly hours worked'),
        '<h3>Where nurses work matters</h3>',
        svg_bars(sv['bySetting'], 'By work setting'),
        '<h2>2. The work-pattern equation</h2>',
        '<p>We fitted a survey-weighted logistic regression for "burned out a few times a week or more in 2021" with '
        'sex, age (with a curve), years since first licence, weekly hours (a separate slope above 40), work setting and '
        'direct patient care. Standard errors use the survey\'s 80 replicate weights.</p>',
        '<table class="coef"><tr><th>Term</th><th>Odds ratio</th><th>95% CI</th></tr>',
    ]
    names = {'female': 'Woman (vs man)', 'age10': 'Age, per 10 years (at 45)', 'age10_sq': 'Age curve',
             'years10': 'Years in nursing, per 10', 'hours_to40_10': 'Weekly hours up to 40, per 10',
             'hours_over40_10': 'Weekly hours above 40, per 10', 'hospital': 'Hospital (vs not patient-facing)',
             'inpatient_other': 'Other inpatient', 'outpatient': 'Outpatient', 'patient_care': 'Direct patient care'}
    for k, label in names.items():
        c = sv['coefficients'][k]
        parts.append('<tr><td>%s</td><td>%.2f</td><td>%.2f to %.2f</td></tr>' % (
            esc(label), math.exp(c['beta']), math.exp(c['beta'] - 1.96 * c['se']), math.exp(c['beta'] + 1.96 * c['se'])))
    parts.append('</table>')
    parts.append('<p>Honest result: work facts alone separate nurses only modestly (AUC %.2f; five-fold cross-validated %.2f '
                 'to %.2f), and the model is well calibrated: in every tenth of predicted risk, the predicted and observed '
                 'shares agree within a few points. That is why the map\'s other axis is how you feel.</p>' % (
                     sv['auc'], min(sv['cvAuc']), max(sv['cvAuc'])))
    parts += [
        '<h2>3. Our meta-analysis of staffing, shift length and breaks</h2>',
        '<p>The national survey did not ask about patients per nurse, shift length or breaks, so we pooled published '
        'odds ratios with a DerSimonian-Laird random-effects meta-analysis. Each number was read from the paper itself; '
        'squares are sized by weight and diamonds show the pooled estimate.</p>',
        svg_forest([meta[k] for k in ('staffing', 'shift12', 'shift10', 'breaksRarely')]),
        '<p>Pooled: each additional patient per nurse, odds ratio %.2f (95%% CI %.2f to %.2f, %d studies, I&sup2; %d%%). '
        'Shifts of 12 hours or more vs 8 or less, %.2f (%.2f to %.2f, %d studies).</p>' % (
            staff['or'], staff['lo'], staff['hi'], staff['k'], round(100 * staff['i2']),
            meta['shift12']['or'], meta['shift12']['lo'], meta['shift12']['hi'], meta['shift12']['k']),
        '<h3>Every extra patient adds up</h3>',
        svg_staffing(staff),
        '<p class="meta">Odds of high burnout compared with 4 patients per nurse, from the pooled estimate, with its 95% band.</p>',
        '<h2>4. How you feel</h2>',
        '<p>The up axis is the work-related burnout scale of the Copenhagen Burnout Inventory (Kristensen and colleagues, '
        '2005): seven questions scored 0 to 100. Studies using it call 50 to 74 moderate and 75 or more high. The app adds an '
        'early-warning line at 35 of its own.</p>',
        '<h2>5. From map to plan</h2>',
        '<p>Your level comes from your score, moved up one step when your work pattern is in the top quarter nationally. '
        'Each level keeps the steps below it and adds stronger ones: light games and one-minute breathing; then paced '
        'breathing and protected breaks; then guided muscle relaxation, a body scan and a recovery plan; then talking '
        'with someone you trust, such as a counselor or your employee assistance program.</p>',
        '<h2>Limits</h2>',
        '<ul><li>Surveys show links, not cause.</li><li>The national question was about 2021, a pandemic year.</li>'
        '<li>Published effects are added on top of the US model, which assumes they carry over.</li>'
        '<li>The map is for reflection. It does not diagnose anything.</li></ul>',
        '<h2>Sources</h2>',
    ]
    seen = set()
    for f in model['meta']:
        for st in f['studies']:
            if st['citation'] not in seen:
                seen.add(st['citation'])
                parts.append('<p class="meta">%s <a href="%s">Source</a></p>' % (esc(st['citation']), esc(st['url'])))
    parts.append('<p class="meta">%s, %s. <a href="%s">Data</a>. Analysis code: tools/nurse_map_analysis.py.</p>' % (
        esc(sv['publisher']), esc(sv['name']), esc(sv['url'])))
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


# Shiftbloom's landing page (site/nurse.html): its stylesheet, the Nunito font from the
# Android nurse flavor (SIL Open Font License), its icon and real app screenshots.
SHIFTBLOOM_SHOTS = {
    'sb-today': 'android/store/screenshots/nurse/1-today.png',
    'sb-plan': 'android/store/screenshots/nurse/2-my-plan.png',
    'sb-sleep': 'android/store/screenshots/nurse/3-sleep.png',
    'sb-snapshot': 'android/store/screenshots/nurse/19-snapshot.png',
    'sb-myshifts': 'android/store/screenshots/nurse/21-my-shifts.png',
    'sb-progress': 'android/store/screenshots/nurse/33-your-progress.png',
}


def shiftbloom_assets(out):
    shutil.copy(os.path.join(SITE, 'shiftbloom.css'), os.path.join(out, 'shiftbloom.css'))
    fonts = os.path.join(out, 'fonts')
    os.makedirs(fonts, exist_ok=True)
    src = os.path.join(ROOT, 'android', 'app', 'src', 'nurse', 'res', 'font')
    for f in sorted(os.listdir(src)):
        if f.endswith('.ttf'):
            shutil.copy(os.path.join(src, f), os.path.join(fonts, f))
    shutil.copy(os.path.join(ROOT, 'licenses', 'Nunito-OFL.txt'), os.path.join(fonts, 'Nunito-OFL.txt'))
    img = os.path.join(out, 'img')
    os.makedirs(img, exist_ok=True)
    from PIL import Image
    icon = os.path.join(ROOT, 'App', 'Assets.xcassets', 'AppIconNurse.appiconset', 'icon-1024.png')
    Image.open(icon).resize((192, 192), Image.LANCZOS).save(os.path.join(out, 'shiftbloom-icon.png'))
    for name, rel in SHIFTBLOOM_SHOTS.items():
        im = Image.open(os.path.join(ROOT, rel)).convert('RGB')
        im.resize((540, round(im.height * 540 / im.width)), Image.LANCZOS).save(os.path.join(img, name + '.png'), optimize=True)
    Image.open(os.path.join(ROOT, 'android', 'store', 'plant-stages.png')).convert('RGB').save(
        os.path.join(img, 'sb-plant-stages.png'), optimize=True)
    fg = Image.open(os.path.join(ROOT, 'store', 'nurse-play-feature-graphic-1024x500.png')).convert('RGB')
    fg.save(os.path.join(img, 'og-shiftbloom.png'), optimize=True)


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
    layouts = {'default': open(os.path.join(SITE, '_layout.html')).read(),
               'shiftbloom': open(os.path.join(SITE, '_layout-shiftbloom.html')).read()}
    pages = {name: front_matter(open(os.path.join(SITE, name + '.html')).read()) for name in PAGES}
    model = json.load(open(os.path.join(ROOT, 'evidence', 'nurse-map', 'model.json')))
    pages['nurse-burnout-map'] = ({'title': 'The nurse burnout map | Shiftbloom',
                                   'description': 'The national data, meta-analysis and equation behind the burnout map in Shiftbloom.',
                                   'mainClass': 'research', 'layout': 'shiftbloom'}, nurse_map_body(model))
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
            f.write(fill(layouts[meta.get('layout', 'default')], page))
    shutil.copy(os.path.join(SITE, 'styles.css'), os.path.join(out, 'styles.css'))
    shiftbloom_assets(out)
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
