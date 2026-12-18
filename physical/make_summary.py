#!/usr/bin/env python3
"""Render SUMMARY.md to HTML and PDF.

Reuses the Markdown converter, stylesheet and commit stamping from make_pdf.py
so the two documents cannot drift in formatting or provenance. The summary
carries no figures: it is a four-section response to the feasibility gate and
is meant to be read in a few minutes, with the 16-page report as backup.
"""

import re
import subprocess
import sys
from pathlib import Path

import make_pdf

HERE = Path(__file__).resolve().parent
MD = HERE / "SUMMARY.md"
HTML_OUT = HERE / "SUMMARY.html"
PDF_OUT = HERE / "SUMMARY.pdf"

# Tighter than the report: this one has to fit two or three pages.
CSS = make_pdf.CSS + """
@page { margin: 15mm 14mm; }
body { font-size: 9.4pt; line-height: 1.36; }
h1 { font-size: 17pt; margin-bottom: 2px; }
h2 { font-size: 12.2pt; margin: 12px 0 6px; }
h3 { font-size: 10.6pt; margin: 11px 0 5px; }
p { margin: 5px 0; }
table { font-size: 7.8pt; margin: 7px 0; }
th, td { padding: 2.5px 5px; }
pre { padding: 6px 9px; margin: 7px 0; }
pre code { font-size: 7.6pt; line-height: 1.26; }
ol, ul { margin: 5px 0 5px 18px; }
li { margin: 2px 0; }
hr { margin: 10px 0; }
"""


def main():
    body = make_pdf.md_to_html(MD.read_text().replace("@@COMMIT@@", make_pdf.git_commit()))
    HTML_OUT.write_text(
        "<!doctype html><html><head><meta charset='utf-8'>"
        "<title>RV32I-Bambu Coupling: Feasibility Gate Results</title>"
        f"<style>{CSS}</style></head><body>{body}</body></html>"
    )
    print(f"wrote {HTML_OUT}")

    for exe in ("google-chrome", "google-chrome-stable"):
        try:
            subprocess.run(
                [exe, "--headless", "--disable-gpu", "--no-sandbox",
                 "--no-pdf-header-footer", f"--print-to-pdf={PDF_OUT}",
                 HTML_OUT.as_uri()],
                check=True, capture_output=True, timeout=180)
            pages = len(re.findall(rb"/Type\s*/Page[^s]", PDF_OUT.read_bytes()))
            print(f"wrote {PDF_OUT} ({pages} pages)")
            return 0
        except (FileNotFoundError, subprocess.CalledProcessError,
                subprocess.TimeoutExpired) as e:
            last = e
    print(f"PDF conversion failed: {last}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
