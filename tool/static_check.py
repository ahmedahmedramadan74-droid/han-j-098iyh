#!/usr/bin/env python3
"""فحوص ستاتيكية خفيفة (لا تغني عن flutter analyze). تعمل بدون Flutter:
 - توازن الأقواس في Dart/Kotlin  - صحة import النسبية  - صلاحية Manifest/pubspec
 - تطابق تواقيع DemoRepository مع واجهة Repository.
شغّلها من جذر المشروع:  python3 tool/static_check.py"""
import re, os, glob, sys, xml.dom.minidom

def strip(s):
    s = re.sub(r"//[^\n]*", "", s)
    s = re.sub(r"/\*.*?\*/", "", s, flags=re.S)
    s = re.sub(r"r?'(?:\\.|[^'\\\n])*'", "''", s)
    s = re.sub(r'r?"(?:\\.|[^"\\\n])*"', '""', s)
    return s

fails = 0
def bad(msg):
    global fails; fails += 1; print('FAIL:', msg)

files = glob.glob('lib/**/*.dart', recursive=True) + glob.glob('test/*.dart') + glob.glob('android_overlay/**/*.kt', recursive=True)
for f in files:
    s = strip(open(f, encoding='utf8').read())
    for a, b in ('()', '{}', '[]'):
        if s.count(a) != s.count(b): bad(f'unbalanced {a}{b} in {f}')
for f in glob.glob('lib/**/*.dart', recursive=True) + glob.glob('test/*.dart'):
    for m in re.finditer(r"import '([^']+)'", open(f, encoding='utf8').read()):
        p = m.group(1)
        if p.startswith('package:maqlama/'): t = 'lib/' + p[16:]
        elif p.startswith(('package:', 'dart:')): continue
        else: t = os.path.normpath(os.path.join(os.path.dirname(f), p))
        if not os.path.exists(t): bad(f'missing import {p} in {f}')
xml.dom.minidom.parse('android_overlay/app/src/main/AndroidManifest.xml')
try:
    import yaml; yaml.safe_load(open('pubspec.yaml', encoding='utf8'))
except ImportError: print('(pyyaml not installed: pubspec not parsed)')

def sigs(path):
    t = open(path, encoding='utf8').read(); out = {}
    for m in re.finditer(r"(Future<[^;{(]*?>)\s+(\w+)\(([^)]*?)\)\s*(?:async\s*)?(?:;|\{|=>)", t, flags=re.S):
        out[m.group(2)] = (re.sub(r"\s+", "", m.group(1)), re.sub(r"\s+", "", m.group(3)))
    return out
a, b = sigs('lib/data/repository.dart'), sigs('lib/data/demo_repository.dart')
for n, v in a.items():
    if b.get(n) != v: bad(f'DemoRepository.{n} differs from interface')
print(f'checked {len(files)} source files, {len(a)} repository methods; failures: {fails}')
sys.exit(1 if fails else 0)
