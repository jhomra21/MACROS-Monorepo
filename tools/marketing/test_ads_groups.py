"""Ways the ads suggestion can go wrong, written before ads_groups.py."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("ads_groups.py")
HEADER = "group,spend,installs\n"


def run(csv_text: str) -> subprocess.CompletedProcess:
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "groups.csv"
        path.write_text(csv_text, encoding="utf-8")
        return subprocess.run([sys.executable, str(SCRIPT), str(path)], capture_output=True, text=True)


class AdsGroupsTests(unittest.TestCase):
    def test_missing_file_fails(self):
        result = subprocess.run([sys.executable, str(SCRIPT), "nope.csv"], capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)

    def test_wrong_header_fails(self):
        self.assertNotEqual(run("name,cost,installs\nA,1,1\n").returncode, 0)

    def test_non_numeric_spend_fails(self):
        self.assertNotEqual(run(HEADER + "A,$abc,1\n").returncode, 0)

    def test_fractional_installs_fail(self):
        self.assertNotEqual(run(HEADER + "A,10,1.5\n").returncode, 0)

    def test_negative_values_fail(self):
        self.assertNotEqual(run(HEADER + "A,-1,1\n").returncode, 0)

    def test_empty_table_fails(self):
        self.assertNotEqual(run(HEADER).returncode, 0)

    def test_duplicate_group_fails(self):
        self.assertNotEqual(run(HEADER + "A,1,1\nA,2,1\n").returncode, 0)

    def test_dollar_signs_and_commas_are_accepted(self):
        result = run(HEADER + '"Broad - core terms","$1,017.11",7\nSearch,22.64,2\n')
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_zero_spend_group_is_never_suggested_or_credited(self):
        out = run(HEADER + "Search,22.64,2\nBroad,17.11,7\nCore - exact,0,0\nSpecific,0,0\n").stdout
        suggestion = out.split("SUGGESTION:")[1]
        self.assertNotIn("Core - exact", suggestion)
        self.assertNotIn("Specific", suggestion)
        self.assertIn("Core - exact: idle", out)

    def test_expensive_group_is_flagged_against_the_cheapest(self):
        out = run(HEADER + "Search,22.64,2\nBroad,17.11,7\nCore,0,0\n").stdout
        self.assertIn("SUGGESTION: pause Search", out)
        self.assertIn("Broad", out.split("SUGGESTION:")[1])

    def test_spending_group_with_no_installs_is_flagged(self):
        out = run(HEADER + "Broad,17.11,7\nPhrases,12.00,0\n").stdout
        self.assertIn("SUGGESTION: pause Phrases", out)

    def test_small_spender_is_not_flagged(self):
        out = run(HEADER + "Broad,30,10\nSearch,3,0\n").stdout
        self.assertIn("SUGGESTION: none", out)

    def test_similar_costs_are_not_flagged(self):
        out = run(HEADER + "A,20,8\nB,20,6\n").stdout
        self.assertIn("SUGGESTION: none", out)

    def test_too_few_installs_gives_no_suggestion(self):
        out = run(HEADER + "A,20,1\nB,20,0\n").stdout
        self.assertIn("SUGGESTION: none (too little data", out)

    def test_single_group_gives_no_suggestion(self):
        out = run(HEADER + "A,40,9\n").stdout
        self.assertIn("SUGGESTION: none", out)


if __name__ == "__main__":
    unittest.main()
