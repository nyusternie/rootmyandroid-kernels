#!/usr/bin/env python3
# tools/coverage-badge.py — self-hosted coverage badge. Codecov's
# tokenless uploads are rejected from self-hosted runners and the
# GitHub account is billing-locked for hosted compute (owner order
# 2026-12-24: run the pipeline self-hosted like all the others), so
# the badge is OURS: CI parses coverage.xml, renders the SVG, and
# pushes it to the `badges` branch; the README references the raw
# URL. Zero third parties, zero tokens, billing-proof.
import sys
import xml.etree.ElementTree as ET

COLORS = [(90, 'brightgreen'), (75, 'green'), (60, 'yellowgreen'),
          (50, 'yellow'), (0, 'red')]


def badge_svg(pct, color):
    left, right = 'coverage', f'{pct}%'
    lw = len(left) * 6 + 14
    rw = len(right) * 7 + 14
    w = lw + rw
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="20" role="img" aria-label="coverage: {pct}%">
  <title>coverage: {pct}%</title>
  <linearGradient id="s" x2="0" y2="100%">
    <stop offset="0" stop-color="#bbb" stop-opacity=".1"/>
    <stop offset="1" stop-opacity=".1"/>
  </linearGradient>
  <clipPath id="r"><rect width="{w}" height="20" rx="3" fill="#fff"/></clipPath>
  <g clip-path="url(#r)">
    <rect width="{lw}" height="20" fill="#555"/>
    <rect x="{lw}" width="{rw}" height="20" fill="{color}"/>
    <rect width="{w}" height="20" fill="url(#s)"/>
  </g>
  <g fill="#fff" text-anchor="middle" font-family="Verdana,sans-serif" font-size="11">
    <text x="{lw // 2}" y="14">{left}</text>
    <text x="{lw + rw // 2}" y="14">{right}</text>
  </g>
</svg>
'''


def main():
    root = ET.parse(sys.argv[1]).getroot()
    # pytest-cov XML: <coverage line-rate="0.54" ...>
    line_rate = float(root.attrib['line-rate'])
    pct = round(line_rate * 100)
    color = next(c for floor, c in COLORS if pct >= floor)
    open(sys.argv[2], 'w').write(badge_svg(pct, color))
    print(f'>> badge: coverage {pct}% ({color}) -> {sys.argv[2]}')


if __name__ == '__main__':
    main()
