#!/usr/bin/env python3
"""Bundled daily-radar asset ko halka karo (Phase 8).

catalog/daily-radar.json poora snapshot hai jo remote (jsDelivr/raw)
se aata hai — woh waisa hi rehta hai. App ke andar wala
app/assets/daily-radar.json sirf offline fallback hai, isliye usmein
bhaari hisse kaate jaate hain:
  * description: HTML hata kar 700 akshar
  * changelog / latest release notes: 1000 akshar
  * releases: sirf latest (assets ke saath, ABI chunne ke liye)
  * screenshots 6, topics 8 tak
  * JSON minified
Koi number/daava nahi badalta — sirf lamba text chhota hota hai.
Remote snapshot aate hi poori jaankari wapas mil jaati hai.

Chalao: python3 scripts/trim_bundled_daily_radar.py
"""
import json
import os
import re

ROOT = os.path.join(os.path.dirname(__file__), '..')
SRC = os.path.join(ROOT, 'catalog', 'daily-radar.json')
OUT = os.path.join(ROOT, 'app', 'assets', 'daily-radar.json')


def clean(text, limit):
    if not text:
        return text
    text = re.sub(r'<!--.*?-->', ' ', text, flags=re.S)
    text = re.sub(r'<[^>]+>', ' ', text)
    text = re.sub(r'[ \t]+', ' ', text).strip()
    return text[:limit].rstrip()


def main():
    with open(SRC) as f:
        data = json.load(f)
    for app in data.get('apps', []):
        app['description'] = clean(app.get('description'), 680)
        if app.get('changelog'):
            app['changelog'] = app['changelog'][:1000].rstrip()
        releases = app.get('releases') or []
        if releases:
            latest = dict(releases[0])
            if latest.get('releaseNotes'):
                latest['releaseNotes'] = latest['releaseNotes'][:1000].rstrip()
            app['releases'] = [latest]
        if app.get('screenshots'):
            app['screenshots'] = app['screenshots'][:6]
        if app.get('topics'):
            app['topics'] = app['topics'][:8]
    before = os.path.getsize(SRC)
    with open(OUT, 'w') as f:
        json.dump(data, f, separators=(',', ':'), ensure_ascii=False)
    print(f'daily-radar bundled: {before} -> {os.path.getsize(OUT)} bytes '
          f'({len(data.get("apps", []))} apps)')


if __name__ == '__main__':
    main()
