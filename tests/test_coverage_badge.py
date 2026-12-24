# tests/test_coverage_badge.py — unit tests for the self-hosted
# coverage badge renderer (the Codecov replacement — owner order
# 2026-12-24: the pipeline runs self-hosted, billing-locked account,
# so the badge is rendered by us and pushed to the `badges` branch).
import importlib.util
import sys
import tempfile
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[1] / 'tools'
_spec = importlib.util.spec_from_file_location(
    'coverage_badge', TOOLS / 'coverage-badge.py')
cb = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cb)

FIXTURE = '''<coverage line-rate="{rate}">
  <packages/>
</coverage>
'''


def _badge(rate):
    with tempfile.NamedTemporaryFile('w', suffix='.xml',
                                     delete=False) as f:
        f.write(FIXTURE.format(rate=rate))
        path = f.name
    out = tempfile.NamedTemporaryFile(suffix='.svg', delete=False)
    out.close()
    sys.argv = ['coverage-badge.py', path, out.name]
    cb.main()
    svg = open(out.name).read()
    return svg


def test_badge_high_coverage_brightgreen():
    svg = _badge(0.97)
    assert 'coverage' in svg and '97%' in svg
    assert 'brightgreen' in svg


def test_badge_color_ladder():
    assert 'brightgreen' in _badge(0.90)
    assert 'green' in _badge(0.75)
    assert 'yellowgreen' in _badge(0.60)
    assert 'yellow' in _badge(0.50)
    assert 'red' in _badge(0.30)


def test_badge_rounds_to_whole_percent():
    svg = _badge(0.543)
    assert '54%' in svg


def test_badge_svg_dimensions_present():
    svg = _badge(0.54)
    assert 'width=' in svg and 'height="20"' in svg
    assert '<svg' in svg and '</svg>' in svg
