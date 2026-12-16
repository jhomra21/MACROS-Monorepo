"""Ways the install split can go wrong, written before install_sources.py."""
import subprocess
import sys
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("install_sources.py")


def run(*args: str) -> subprocess.CompletedProcess:
    return subprocess.run([sys.executable, str(SCRIPT), *args], capture_output=True, text=True)


class InstallSourcesTests(unittest.TestCase):
    def test_missing_argument_fails(self):
        self.assertNotEqual(run("--search", "11").returncode, 0)

    def test_negative_or_fractional_counts_fail(self):
        self.assertNotEqual(run("--search", "-1", "--app-referrer", "0", "--web-referrer", "0",
                                "--browse", "0", "--ads", "0").returncode, 0)
        self.assertNotEqual(run("--search", "1.5", "--app-referrer", "0", "--web-referrer", "0",
                                "--browse", "0", "--ads", "0").returncode, 0)

    def test_dash_means_zero(self):
        result = run("--search", "11", "--app-referrer", "-", "--web-referrer", "-", "--browse", "-", "--ads", "9")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_ads_come_out_of_search_only(self):
        out = run("--search", "14", "--app-referrer", "4", "--web-referrer", "0", "--browse", "0", "--ads", "11").stdout
        self.assertIn("Apple Ads: 11", out)
        self.assertIn("Organic App Store search: 3", out)
        self.assertIn("Links from other apps (TikTok, Instagram, Reddit app and others): 4", out)
        self.assertIn("Total first-time downloads: 18", out)

    def test_ads_above_search_never_goes_negative_and_is_flagged(self):
        out = run("--search", "2", "--app-referrer", "0", "--web-referrer", "0", "--browse", "0", "--ads", "3").stdout
        self.assertIn("Organic App Store search: 0", out)
        self.assertIn("NOTE: Apple Ads reports more installs (3) than App Store Search downloads (2)", out)

    def test_web_and_browse_are_reported_separately(self):
        out = run("--search", "0", "--app-referrer", "0", "--web-referrer", "2", "--browse", "1", "--ads", "0").stdout
        self.assertIn("Websites (macrosios.com and others): 2", out)
        self.assertIn("App Store browsing: 1", out)

    def test_zero_total_reports_no_downloads(self):
        out = run("--search", "0", "--app-referrer", "0", "--web-referrer", "0", "--browse", "0", "--ads", "0").stdout
        self.assertIn("Total first-time downloads: 0", out)


if __name__ == "__main__":
    unittest.main()
