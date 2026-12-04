#!/bin/bash
# Fails when the license shown in Settings › About (App/Views/AboutView.swift) differs from LICENSE.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 - <<'PY'
import re, sys
def paras(t): return [" ".join(p.split()) for p in re.split(r"\n\s*\n", t.strip())]
lic = paras(open("LICENSE").read())
swift = open("App/Views/AboutView.swift").read()
m = re.search(r'licenseText = """\n(.*?)\n\s*"""', swift, re.S)
if not m: sys.exit("AboutView.swift: licenseText not found")
app = paras(m.group(1).replace("\\\n", "\n"))
if lic != app: sys.exit("The license in AboutView.swift differs from LICENSE")
print("License in the app matches LICENSE.")
PY
