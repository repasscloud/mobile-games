#!/usr/bin/env python3
"""Checks store text against Google Play and App Store length limits.

Text is read from <!-- key --> ... <!-- /key --> blocks in store/*.md.
Run from orbit_guard/:  python3 tool/check_store_text.py
"""
import pathlib
import re
import sys

LIMITS = {
    'play-title': 30,
    'play-short': 80,
    'play-full': 4000,
    'play-whats-new': 500,
    'ios-name': 30,
    'ios-subtitle': 30,
    'ios-promo': 170,
    'ios-keywords': 100,
    'ios-description': 4000,
    'appstore-whats-new': 4000,
}

root = pathlib.Path(__file__).resolve().parent.parent / 'store'
text = '\n'.join(p.read_text() for p in sorted(root.glob('*.md')))
failed = False
for key, limit in LIMITS.items():
    m = re.search(rf'<!-- {key} -->\n(.*?)\n<!-- /{key} -->', text, re.S)
    if not m:
        print(f'MISSING  {key}')
        failed = True
        continue
    n = len(m.group(1))
    ok = n <= limit
    failed |= not ok
    print(f"{'ok  ' if ok else 'OVER'}     {key:20} {n:5} / {limit}")
sys.exit(1 if failed else 0)
