#!/usr/bin/env python3
"""Render REPORT.md to a styled HTML document and then to PDF.

The HTML is generated from the Markdown rather than written separately, so the
two deliverables cannot drift. Charts are emitted as inline SVG built from
results.csv, so they are regenerated from the measured data on every run and
cannot go stale either.

No pandoc, LaTeX or matplotlib on this machine; PDF conversion uses headless
Chrome, which is present.
"""

import csv
import html
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
MD = HERE / "REPORT.md"
HTML_OUT = HERE / "REPORT.html"
PDF_OUT = HERE / "REPORT.pdf"
CSV = HERE / "results.csv"

DISTINCT = ["c1_base", "c2_o0", "c3_nochain", "c5_fastclk", "c6_o0slow", "c7_o0tight"]
PALETTE = ["#2d6cb5", "#3f8f5e", "#b5862d", "#8f5e3f", "#7a4fa3", "#c0392b"]


def load():
    rows = list(csv.DictReader(open(CSV)))
    lat, per = {}, {}
    for r in rows:
        if r["status"] != "complete":
            continue
        if r["config"] in DISTINCT:
            lat.setdefault(r["config"], {})[r["n"]] = float(r["integrated_latency_ns"])
            per[r["config"]] = float(r["min_period_ns"])
    return lat, per


def bar_chart(lat, n, title):
    """Grouped bar chart of integrated latency at one element count."""
    vals = [(c, lat[c][n]) for c in DISTINCT if n in lat.get(c, {})]
    vmax = max(v for _, v in vals)
    W, H, L, B, T = 760, 300, 95, 54, 34
    pw, ph = W - L - 24, H - B - T
    bw = pw / len(vals) * 0.62
    gap = pw / len(vals)

    p = [f'<svg viewBox="0 0 {W} {H}" xmlns="http://www.w3.org/2000/svg" class="chart">']
    p.append(f'<text x="{W/2}" y="20" class="ct">{html.escape(title)}</text>')

    # y gridlines
    for i in range(5):
        y = T + ph - ph * i / 4
        val = vmax * i / 4
        p.append(f'<line x1="{L}" y1="{y:.1f}" x2="{L+pw}" y2="{y:.1f}" class="grid"/>')
        p.append(f'<text x="{L-8}" y="{y+4:.1f}" class="yl">{val:,.0f}</text>')
    p.append(f'<text x="22" y="{T+ph/2}" class="ax" transform="rotate(-90 22 {T+ph/2})">latency (ns)</text>')

    for i, (c, v) in enumerate(vals):
        h = ph * v / vmax
        x = L + i * gap + (gap - bw) / 2
        y = T + ph - h
        p.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{bw:.1f}" height="{h:.1f}" '
                 f'fill="{PALETTE[i]}" rx="2"/>')
        p.append(f'<text x="{x+bw/2:.1f}" y="{y-6:.1f}" class="vl">{v:,.1f}</text>')
        p.append(f'<text x="{x+bw/2:.1f}" y="{T+ph+16:.1f}" class="xl">{c}</text>')
    p.append(f'<line x1="{L}" y1="{T+ph}" x2="{L+pw}" y2="{T+ph}" class="axis"/>')
    p.append("</svg>")
    return "".join(p)


def scaling_chart(lat):
    """Latency against element count, one line per configuration."""
    ns = ["1", "8", "16"]
    xs = [1, 8, 16]
    vmax = max(lat[c][n] for c in DISTINCT for n in ns)
    W, H, L, B, T = 760, 330, 95, 56, 34
    pw, ph = W - L - 130, H - B - T

    def px(x):
        return L + pw * (x - 1) / 15

    def py(v):
        return T + ph - ph * v / vmax

    p = [f'<svg viewBox="0 0 {W} {H}" xmlns="http://www.w3.org/2000/svg" class="chart">']
    p.append(f'<text x="{(L+pw)/2}" y="20" class="ct">Integrated latency scaling with element count</text>')
    for i in range(5):
        y = T + ph - ph * i / 4
        p.append(f'<line x1="{L}" y1="{y:.1f}" x2="{L+pw}" y2="{y:.1f}" class="grid"/>')
        p.append(f'<text x="{L-8}" y="{y+4:.1f}" class="yl">{vmax*i/4:,.0f}</text>')
    for x in xs:
        p.append(f'<text x="{px(x):.1f}" y="{T+ph+18:.1f}" class="xl">n={x}</text>')
    p.append(f'<text x="22" y="{T+ph/2}" class="ax" transform="rotate(-90 22 {T+ph/2})">latency (ns)</text>')
    p.append(f'<line x1="{L}" y1="{T+ph}" x2="{L+pw}" y2="{T+ph}" class="axis"/>')

    for i, c in enumerate(DISTINCT):
        pts = " ".join(f"{px(x):.1f},{py(lat[c][n]):.1f}" for x, n in zip(xs, ns))
        p.append(f'<polyline points="{pts}" fill="none" stroke="{PALETTE[i]}" stroke-width="2.2"/>')
        for x, n in zip(xs, ns):
            p.append(f'<circle cx="{px(x):.1f}" cy="{py(lat[c][n]):.1f}" r="3.4" fill="{PALETTE[i]}"/>')
        ly = T + 14 + i * 17
        p.append(f'<line x1="{L+pw+14}" y1="{ly}" x2="{L+pw+34}" y2="{ly}" stroke="{PALETTE[i]}" stroke-width="2.2"/>')
        p.append(f'<text x="{L+pw+39}" y="{ly+4}" class="lg">{c}</text>')
    p.append("</svg>")
    return "".join(p)


def period_chart(per):
    """Minimum clock period per configuration, to show how little it moves."""
    vals = [(c, per[c]) for c in DISTINCT]
    W, H, L, T = 760, 230, 95, 34
    ph = H - 56 - T
    pw = W - L - 24
    lo, hi = 8.0, 9.6
    gap = pw / len(vals)
    bw = gap * 0.5

    p = [f'<svg viewBox="0 0 {W} {H}" xmlns="http://www.w3.org/2000/svg" class="chart">']
    p.append(f'<text x="{W/2}" y="20" class="ct">Post-route minimum clock period (range 8.67 to 9.19 ns)</text>')
    for i in range(5):
        v = lo + (hi - lo) * i / 4
        y = T + ph - ph * (v - lo) / (hi - lo)
        p.append(f'<line x1="{L}" y1="{y:.1f}" x2="{L+pw}" y2="{y:.1f}" class="grid"/>')
        p.append(f'<text x="{L-8}" y="{y+4:.1f}" class="yl">{v:.1f}</text>')
    p.append(f'<text x="22" y="{T+ph/2}" class="ax" transform="rotate(-90 22 {T+ph/2})">period (ns)</text>')
    for i, (c, v) in enumerate(vals):
        h = ph * (v - lo) / (hi - lo)
        x = L + i * gap + (gap - bw) / 2
        y = T + ph - h
        p.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{bw:.1f}" height="{h:.1f}" fill="{PALETTE[i]}" rx="2"/>')
        p.append(f'<text x="{x+bw/2:.1f}" y="{y-6:.1f}" class="vl">{v:.2f}</text>')
        p.append(f'<text x="{x+bw/2:.1f}" y="{T+ph+16:.1f}" class="xl">{c}</text>')
    p.append(f'<line x1="{L}" y1="{T+ph}" x2="{L+pw}" y2="{T+ph}" class="axis"/>')
    p.append("</svg>")
    return "".join(p)


def md_to_html(md):
    """Small Markdown subset: headings, tables, fenced code, lists, inline marks."""
    out, i = [], 0
    lines = md.split("\n")
    in_code = False

    def inline(t):
        t = html.escape(t)
        t = re.sub(r"`([^`]+)`", r"<code>\1</code>", t)
        t = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", t)
        t = re.sub(r"(?<![\w*])\*([^*\n]+)\*(?![\w*])", r"<em>\1</em>", t)
        return t

    while i < len(lines):
        ln = lines[i]
        if ln.startswith("```"):
            if not in_code:
                out.append("<pre><code>")
                in_code = True
            else:
                out.append("</code></pre>")
                in_code = False
            i += 1
            continue
        if in_code:
            out.append(html.escape(ln))
            i += 1
            continue
        if ln.strip() == "---":
            out.append("<hr/>")
            i += 1
            continue
        # ![alt](path.svg) -> the SVG inlined, so the PDF carries no external refs
        m = re.match(r"^!\[([^\]]*)\]\(([^)]+)\)\s*$", ln)
        if m:
            src = HERE / m.group(2)
            if src.exists():
                svg = src.read_text()
                svg = re.sub(r"<\?xml[^>]*\?>", "", svg)
                out.append(f'<div class="figure">{svg}</div>')
            else:
                out.append(f'<p><em>missing figure: {html.escape(m.group(2))}</em></p>')
            i += 1
            continue
        m = re.match(r"^(#{1,4})\s+(.*)", ln)
        if m:
            lv = len(m.group(1))
            out.append(f"<h{lv}>{inline(m.group(2))}</h{lv}>")
            i += 1
            continue
        # table
        if ln.startswith("|") and i + 1 < len(lines) and re.match(r"^\|[\s:|-]+\|$", lines[i + 1]):
            hdr = [c.strip() for c in ln.strip("|").split("|")]
            i += 2
            body = []
            while i < len(lines) and lines[i].startswith("|"):
                body.append([c.strip() for c in lines[i].strip("|").split("|")])
                i += 1
            out.append("<table><thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in hdr) + "</tr></thead><tbody>")
            for r in body:
                out.append("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>")
            out.append("</tbody></table>")
            continue
        # Lists. A wrapped continuation line belongs to the current item, so it
        # must not terminate the list; otherwise every item becomes its own
        # single-item list and an ordered list renders as "1." repeated.
        for pat, tag in ((r"^(\s*)[-*]\s+(.*)", "ul"), (r"^\s*\d+\.\s+(.*)", "ol")):
            m = re.match(pat, ln)
            if not m:
                continue
            items = []
            while i < len(lines):
                mm = re.match(pat, lines[i])
                if mm:
                    items.append(mm.group(mm.lastindex))
                    i += 1
                elif (lines[i].strip()
                      and not re.match(r"^(\||#|```|---$)", lines[i])
                      and not re.match(r"^\s*[-*]\s|^\s*\d+\.\s", lines[i])
                      and items):
                    items[-1] += " " + lines[i].strip()
                    i += 1
                else:
                    break
            out.append(f"<{tag}>" + "".join(f"<li>{inline(x)}</li>" for x in items) + f"</{tag}>")
            break
        else:
            pass
        if re.match(r"^(\s*)[-*]\s+", ln) or re.match(r"^\s*\d+\.\s+", ln):
            continue
        if ln.strip() == "":
            i += 1
            continue
        para = [ln]
        i += 1
        while i < len(lines) and lines[i].strip() and not re.match(r"^(\||#|```|\s*[-*]\s|\s*\d+\.\s|---$)", lines[i]):
            para.append(lines[i])
            i += 1
        out.append("<p>" + inline(" ".join(para)) + "</p>")
    return "\n".join(out)


CSS = """
@page { size: A4; margin: 17mm 15mm; }
body { font-family: "DejaVu Serif", Georgia, serif; font-size: 10.2pt; line-height: 1.48;
       color: #1a1a1a; max-width: 185mm; margin: 0 auto; }
h1 { font-size: 20pt; line-height: 1.25; border-bottom: 2.5px solid #2d6cb5;
     padding-bottom: 7px; margin: 0 0 4px; }
h2 { font-size: 14pt; color: #1b4a7a; border-bottom: 1px solid #c8d4e0;
     padding-bottom: 3px; margin: 22px 0 9px; page-break-after: avoid; }
h3 { font-size: 11.4pt; color: #2d3b48; margin: 15px 0 6px; page-break-after: avoid; }
h4 { font-size: 10.4pt; color: #2d3b48; margin: 12px 0 5px; }
p { margin: 7px 0; text-align: justify; }
table { border-collapse: collapse; width: 100%; margin: 11px 0; font-size: 8.7pt;
        page-break-inside: avoid; font-family: "DejaVu Sans", Arial, sans-serif; }
th { background: #eef3f8; border: 1px solid #b9c7d4; padding: 5px 6px; text-align: left;
     font-weight: 600; }
td { border: 1px solid #ccd6e0; padding: 4px 6px; }
tbody tr:nth-child(even) { background: #fafbfd; }
code { font-family: "DejaVu Sans Mono", monospace; font-size: 8.6pt;
       background: #f2f4f7; padding: 1px 4px; border-radius: 3px; }
pre { background: #f7f9fb; border: 1px solid #d8e0e8; border-left: 3px solid #2d6cb5;
      padding: 9px 11px; overflow-x: auto; page-break-inside: avoid; margin: 10px 0; }
pre code { background: none; padding: 0; font-size: 8.1pt; line-height: 1.32; }
ul, ol { margin: 7px 0 7px 20px; padding: 0; }
li { margin: 3px 0; }
hr { border: none; border-top: 1px solid #d8e0e8; margin: 18px 0; }
strong { color: #10263a; }
.chart { width: 100%; height: auto; margin: 13px 0; page-break-inside: avoid; }
.ct { font: 600 12px "DejaVu Sans", Arial; fill: #1b4a7a; text-anchor: middle; }
.yl { font: 9px "DejaVu Sans", Arial; fill: #5a6672; text-anchor: end; }
.xl { font: 9.5px "DejaVu Sans", Arial; fill: #2d3b48; text-anchor: middle; }
.vl { font: 600 9px "DejaVu Sans", Arial; fill: #1a1a1a; text-anchor: middle; }
.lg { font: 9.5px "DejaVu Sans", Arial; fill: #2d3b48; }
.ax { font: 9.5px "DejaVu Sans", Arial; fill: #5a6672; text-anchor: middle; }
.grid { stroke: #e2e8ee; stroke-width: 1; }
.axis { stroke: #8c99a6; stroke-width: 1.2; }
.banner { background: #fff8e8; border: 1px solid #e0c78a; border-left: 4px solid #d79a21;
          padding: 9px 13px; margin: 13px 0; font-size: 9.4pt; }
.figure { margin: 14px 0; page-break-inside: avoid; text-align: center; }
.figure svg { width: 100%; max-width: 175mm; height: auto; }
h2 + p + p { }
.figcap { font-size: 8.6pt; color: #5a6672; text-align: center; margin: -4px 0 14px;
          font-family: "DejaVu Sans", Arial, sans-serif; }
"""


def git_commit():
    """Short hash of HEAD, or a marker if the tree has uncommitted changes.

    The report cites the commit it was generated from, so a dirty tree must be
    visible rather than silently stamped with a hash that does not describe
    what was rendered.
    """
    try:
        h = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=HERE,
                           capture_output=True, text=True, check=True).stdout.strip()
        # Scoped to this directory, which holds everything the document is
        # built from: REPORT.md, results.csv, figures/ and this script.
        # Unrelated churn elsewhere in the repository, such as regenerated test
        # logs, does not change what was rendered and must not flag the stamp.
        dirty = subprocess.run(["git", "status", "--porcelain",
                                "--untracked-files=no", "--", "."],
                               cwd=HERE, capture_output=True, text=True,
                               check=True).stdout.strip()
        return f"{h} (report sources have uncommitted changes)" if dirty else h
    except Exception:
        return "unknown"


def main():
    lat, per = load()
    body = md_to_html(MD.read_text().replace("@@COMMIT@@", git_commit()))

    figs = (
        '<h3>Figures</h3>'
        + bar_chart(lat, "8", "Integrated DOTACC latency at n=8")
        + '<div class="figcap">Figure 2. Measured latency at n=8. '
          'c7_o0tight is 4.03x c1_base.</div>'
        + bar_chart(lat, "16", "Integrated DOTACC latency at n=16")
        + '<div class="figcap">Figure 3. Measured latency at n=16. '
          'c7_o0tight is 4.40x c1_base.</div>'
        + scaling_chart(lat)
        + '<div class="figcap">Figure 4. Latency against element count. The ordering changes '
          'between n=1 and n=8 because fixed overhead dominates at n=1.</div>'
        + period_chart(per)
        + '<div class="figcap">Figure 5. Minimum clock period varies by only 6 percent across '
          'configurations, because the critical path belongs to the CPU and memory rather than '
          'the accelerator.</div>'
    )

    # Place the figures immediately after the latency spread table.
    anchor = "<h3>7.4 An interim negative result, recorded</h3>"
    body = body.replace(anchor, figs + anchor) if anchor in body else body + figs

    banner = ('<div class="banner"><strong>Scope.</strong> This is a feasibility '
              'demonstration. The designs are timing-closed and routing-DRC-clean but '
              'retain antenna violations, so no tapeout readiness is claimed. The proposed '
              'autonomous architecture-exploration framework is not implemented.</div>')
    body = body.replace("<hr/>", banner + "<hr/>", 1)

    HTML_OUT.write_text(
        f"<!doctype html><html><head><meta charset='utf-8'>"
        f"<title>RV32I-Bambu Accelerator Coupling: Feasibility Study</title>"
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
            print(f"wrote {PDF_OUT}")
            return 0
        except (FileNotFoundError, subprocess.CalledProcessError, subprocess.TimeoutExpired) as e:
            last = e
    print(f"PDF conversion failed: {last}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
