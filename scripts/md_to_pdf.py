#!/usr/bin/env python3
"""Builds a PDF from a Markdown document: scripts/md_to_pdf.py docs/X.md [docs/X.pdf]
(make user-guide, make tech-note). The PDF goes beside the Markdown unless an output is given.

Converts the Markdown the guide uses (headings, paragraphs, flat lists, pipe tables, images,
**bold**, *italic*, `code`, [links](url)) to styled HTML, then prints it with headless Chrome.
No dependencies beyond Python 3 and Google Chrome.
"""
import html
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHROME = os.environ.get("CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")

CSS = """
@page { size: Letter; margin: 18mm 16mm 20mm; }
body { font: 10.5pt/1.5 -apple-system, "Helvetica Neue", Helvetica, Arial, sans-serif; color: #1d2330; }
h1 { font-size: 26pt; letter-spacing: -.02em; margin: 0 0 4pt; color: #0f2557; }
h1 + p { color: #5b6270; margin-top: 0; padding-bottom: 10pt; border-bottom: 2pt solid #0f2557; }
h2 { font-size: 16pt; color: #0f2557; margin: 22pt 0 6pt; break-after: avoid; }
h3 { font-size: 12pt; margin: 14pt 0 4pt; break-after: avoid; }
p, li { orphans: 3; widows: 3; }
ul, ol { padding-left: 18pt; }
li + li { margin-top: 3pt; }
table { border-collapse: collapse; width: 100%; margin: 8pt 0; font-size: 9.5pt; break-inside: auto; }
tr { break-inside: avoid; }
th { text-align: left; background: #eef2f9; color: #0f2557; }
th, td { border: .5pt solid #c9d1df; padding: 4pt 6pt; vertical-align: top; }
img { display: block; width: 100%; margin: 10pt 0 4pt; break-inside: avoid; }
a { color: #0a6fd6; text-decoration: none; }
code { font: 9pt ui-monospace, Menlo, monospace; }
h2#virtual-cards-keep-any-information-as-a-card { background: #f5ecfa; border-left: 4pt solid #b52ccc; padding: 6pt 10pt; }
"""


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])", r"<em>\1</em>", text)
    text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", r'<a href="\2">\1</a>', text)
    return text


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def cells(row):
    return [c.strip() for c in row.strip().strip("|").split("|")]


def convert(md):
    out, lines, i = [], md.splitlines(), 0
    while i < len(lines):
        line = lines[i]
        if not line.strip():
            i += 1
        elif m := re.match(r"(#{1,3}) (.*)", line):
            n, text = len(m.group(1)), m.group(2)
            out.append(f'<h{n} id="{slug(text)}">{inline(text)}</h{n}>')
            i += 1
        elif m := re.match(r"!\[([^\]]*)\]\(([^)]+)\)", line):
            out.append(f'<img src="{html.escape(m.group(2))}" alt="{html.escape(m.group(1))}">')
            i += 1
        elif line.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                rows.append(lines[i])
                i += 1
            head, body = cells(rows[0]), [cells(r) for r in rows[2:]]
            out.append("<table><thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in head) + "</tr></thead><tbody>")
            out += ["<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>" for r in body]
            out.append("</tbody></table>")
        elif re.match(r"(- |\d+\. )", line):
            tag = "ul" if line.startswith("- ") else "ol"
            out.append(f"<{tag}>")
            while i < len(lines) and re.match(r"(- |\d+\. )", lines[i]):
                out.append("<li>" + inline(re.sub(r"^(- |\d+\. )", "", lines[i])) + "</li>")
                i += 1
            out.append(f"</{tag}>")
        else:
            para = []
            while i < len(lines) and lines[i].strip() and not re.match(r"(#|!\[|\||- |\d+\. )", lines[i]):
                para.append(lines[i])
                i += 1
            out.append("<p>" + inline(" ".join(para)) + "</p>")
    return "\n".join(out)


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit("usage: scripts/md_to_pdf.py <file.md> [<file.pdf>]")
    src = os.path.abspath(sys.argv[1])
    out = os.path.abspath(sys.argv[2]) if len(sys.argv) == 3 else os.path.splitext(src)[0] + ".pdf"
    with open(src, encoding="utf-8") as f:
        md = f.read()
    title = re.search(r"^# (.*)", md, re.M).group(1)
    page = (f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>{html.escape(title)}</title>'
            f"<style>{CSS}</style></head><body>{convert(md)}</body></html>")
    if not os.path.exists(CHROME):
        sys.exit(f"Google Chrome not found at {CHROME}; set CHROME=/path/to/chrome")
    # The HTML sits beside the Markdown so relative image paths resolve.
    fd, tmp = tempfile.mkstemp(suffix=".html", prefix=".user-guide-", dir=os.path.dirname(src))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(page)
        with tempfile.TemporaryDirectory() as profile:
            subprocess.run([CHROME, "--headless", "--disable-gpu", "--no-pdf-header-footer",
                            f"--user-data-dir={profile}", f"--print-to-pdf={out}", "file://" + tmp],
                           check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    finally:
        os.remove(tmp)
    print(f"Wrote {os.path.relpath(out, ROOT)}")


if __name__ == "__main__":
    main()
