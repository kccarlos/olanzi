"""发布说明：从 CHANGELOG.md 取出对应版本一节；缺失时必须失败，避免发出空白说明。"""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "tools" / "release_notes.py"
SAMPLE = """# Changelog

Intro.

## [0.2.0] - 2026-12-05

### Added
- New thing.

## [0.1.0] - 2026-12-03

### Fixed
- Old thing.
"""


def run(version, text=SAMPLE):
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "CHANGELOG.md"
        path.write_text(text, encoding="utf-8")
        return subprocess.run([sys.executable, str(SCRIPT), version, "--changelog", str(path)],
                              capture_output=True, text=True)


class ReleaseNotesTests(unittest.TestCase):
    def test_extracts_only_requested_section_with_install_footer(self):
        result = run("0.2.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("### Added\n- New thing.", result.stdout)
        self.assertNotIn("Old thing", result.stdout)
        self.assertNotIn("## [0.2.0]", result.stdout)
        self.assertIn("brew install --cask kccarlos/tap/olanzi-open", result.stdout)
        self.assertIn("Olanzi-Open-0.2.0-arm64.dmg", result.stdout)

    def test_last_section_runs_to_end_of_file(self):
        result = run("0.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("- Old thing.", result.stdout)

    def test_missing_or_empty_section_fails(self):
        self.assertNotEqual(run("0.3.0").returncode, 0)
        self.assertNotEqual(run("0.2.0", "# Changelog\n\n## [0.2.0] - x\n\n## [0.1.0]\n- a\n").returncode, 0)

    def test_repository_changelog_covers_current_version(self):
        version = subprocess.run(["plutil", "-extract", "CFBundleShortVersionString", "raw", "-o", "-",
                                  str(ROOT / "native" / "Resources" / "Info.plist")],
                                 capture_output=True, text=True).stdout.strip()
        if not version:
            self.skipTest("plutil unavailable")
        result = subprocess.run([sys.executable, str(SCRIPT), version], capture_output=True, text=True, cwd=ROOT)
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
