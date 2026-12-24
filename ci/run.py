# ينفذ خطوات codemagic.yaml نفسها على GitHub، ويعرض الأخطاء كملاحظات على البناء
import re
import subprocess
import sys

import yaml


def note(level, title, text):
    text = text.replace('%', '%25').replace('\r', '').replace('\n', '%0A')
    print(f'::{level} title={title}::{text}', flush=True)


def run(name, script):
    print(f'===== {name} =====', flush=True)
    p = subprocess.Popen(['bash', '-eo', 'pipefail', '-c', script],
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                         text=True)
    out = []
    for line in p.stdout:
        print(line, end='', flush=True)
        out.append(line)
    return p.wait(), ''.join(out)


steps = yaml.safe_load(open('codemagic.yaml'))['workflows']['android-apk']['scripts']
for step in steps:
    name = step['name']
    code, out = run(name, step['script'])
    if name == 'Run tests':
        report = open('test_report.txt').read()
        ok = 'All tests passed!' in report
        if ok:
            note('notice', 'Tests', report.strip().splitlines()[-1])
        else:
            bad = re.findall(r'^.*(?:Error:|\[E\]|Expected:|Actual:|Which:|'
                             r'Some tests failed|overflowed).*$', report, re.M)
            note('error', 'Tests', '\n'.join(bad[:60]) or report[-3500:])
            open('failed', 'w').write('tests')
        _, analysis = run('Analyze', 'flutter analyze --no-pub lib || true')
        issues = [l.strip() for l in analysis.splitlines()
                  if re.match(r'\s*(error|warning) ', l)]
        note('warning' if issues else 'notice', 'Analyze',
             '\n'.join(issues[:40]) or 'لا أخطاء ولا تحذيرات')
    if code != 0:
        errors = [l for l in out.splitlines() if 'Error' in l or 'error' in l]
        note('error', name, '\n'.join(errors[:40]) or out[-3500:])
        sys.exit(code)

sys.exit(1 if __import__('os').path.exists('failed') else 0)
