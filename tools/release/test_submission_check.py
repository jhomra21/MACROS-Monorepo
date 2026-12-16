import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("submission_check.py")
TODAY = "2026-12-16"
OLD_DATE = "2026-10-01"


def entry(build, commit, **overrides):
    value = {
        "build": build,
        "commit": commit,
        "date": "2026-12-10",
        "device": "iPhone, iOS 27",
        "account": "sandbox",
        "prices": {"yearly": "$19.99/year", "monthly": "$2.99/month", "lifetime": "$49.99"},
        "purchaseButtonEnabled": True,
        "ownerConfirmed": "Owner, 2026-12-10: saw all three prices",
    }
    value.update(overrides)
    return value


class SubmissionCheckTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.repo = Path(self._tmp.name) / "repo"
        self.repo.mkdir()
        self.record = Path(self._tmp.name) / "checks.json"
        self.git("init", "-q")
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "test@example.com")
        self.git("config", "commit.gpgsign", "false")
        self.base = self.commit({"App/Home.swift": "struct Home {}\n", "README.md": "one\n"})

    def git(self, *args):
        result = subprocess.run(["git", *args], cwd=self.repo, capture_output=True, text=True, check=True)
        return result.stdout.strip()

    def commit(self, files):
        for name, body in files.items():
            path = self.repo / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(body, encoding="utf-8")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "change")
        return self.git("rev-parse", "HEAD")

    def run_check(self, checks, build, commit, *flags, repo=None):
        self.record.write_text(json.dumps({"checks": checks}), encoding="utf-8")
        command = [sys.executable, str(SCRIPT), "--build", str(build), "--commit", commit, "--today", TODAY,
                   "--record", str(self.record), "--repo", str(repo or self.repo), *flags]
        return subprocess.run(command, capture_output=True, text=True)

    def assert_fails(self, result, *fragments):
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        for fragment in fragments:
            self.assertIn(fragment, result.stderr)

    def test_reuse_without_flag_fails(self):
        target = self.commit({"README.md": "two\n"})
        result = self.run_check([entry(1, self.base)], 2, target)
        self.assert_fails(result, "--prices-unchanged")

    def test_no_ancestor_entry_fails(self):
        self.git("checkout", "-q", "-b", "side")
        side = self.commit({"README.md": "side\n"})
        self.git("checkout", "-q", "-")
        target = self.commit({"README.md": "two\n"})
        result = self.run_check([entry(1, side)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "no earlier check")

    def test_empty_record_fails(self):
        result = self.run_check([], 2, self.base, "--prices-unchanged")
        self.assert_fails(result, "no non-Pro price check")

    def test_purchase_directory_changed_fails(self):
        target = self.commit({"App/Purchases/Plans.swift": "let x = 1\n"})
        result = self.run_check([entry(1, self.base)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "App/Purchases/Plans.swift", "run a new non-Pro price check")

    def test_purchase_file_name_changed_fails(self):
        for name in ("App/ProPaywallSheet.swift", "App/AppEntitlements.swift", "App/TrialPaywallView.swift",
                     "App/PurchaseStoreTests.swift"):
            with self.subTest(name=name):
                target = self.commit({name: "let x = 1\n"})
                result = self.run_check([entry(1, self.base)], 2, target, "--prices-unchanged")
                self.assert_fails(result, name)

    def test_purchase_term_in_swift_diff_fails(self):
        target = self.commit({"App/Home.swift": "struct Home { var ok = hasPro }\n"})
        result = self.run_check([entry(1, self.base)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "App/Home.swift", "hasPro", "run a new non-Pro price check")

    def test_removed_purchase_term_fails(self):
        gated = self.commit({"App/Home.swift": "let a = AppEntitlements.shared\n"})
        target = self.commit({"App/Home.swift": "let a = 1\n"})
        result = self.run_check([entry(1, gated)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "AppEntitlements")

    def test_can_use_call_fails(self):
        target = self.commit({"App/Home.swift": "if gate.canUse(.export) {}\n"})
        result = self.run_check([entry(1, self.base)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "canUse(")

    def test_storekit_config_changed_fails(self):
        target = self.commit({"Config/Products.storekit": "{}\n"})
        result = self.run_check([entry(1, self.base)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "Config/Products.storekit")

    def test_scheme_mentioning_storekit_fails(self):
        target = self.commit({"App.xcodeproj/xcschemes/App.xcscheme": '<StoreKitConfigurationFileReference/>\n'})
        result = self.run_check([entry(1, self.base)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "App.xcscheme")

    def test_scheme_without_storekit_passes(self):
        target = self.commit({"App.xcodeproj/xcschemes/App.xcscheme": '<Scheme version="1"/>\n'})
        result = self.run_check([entry(1, self.base)], 2, target, "--prices-unchanged")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_unrelated_diff_reuses_check(self):
        target = self.commit({"App/Home.swift": "struct Home { var title = \"Hi\" }\n", "README.md": "two\n"})
        result = self.run_check([entry(1, self.base)], 2, target, "--prices-unchanged")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("build 2 reuses the build 1 check (2026-12-10)", result.stdout)
        self.assertIn(f"no purchase-adjacent changes since {self.base[:7]} and prices unchanged", result.stdout)

    def test_reuse_picks_most_recent_ancestor_entry(self):
        middle = self.commit({"README.md": "two\n"})
        target = self.commit({"README.md": "three\n"})
        checks = [entry(1, self.base, date="2026-12-01"), entry(3, middle, date="2026-12-05")]
        result = self.run_check(checks, 4, target, "--prices-unchanged")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("reuses the build 3 check (2026-12-05)", result.stdout)

    def test_reuse_ignores_the_14_day_limit(self):
        target = self.commit({"README.md": "two\n"})
        result = self.run_check([entry(1, self.base, date=OLD_DATE)], 2, target, "--prices-unchanged")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_exact_build_still_enforces_14_days(self):
        result = self.run_check([entry(2, self.base, date=OLD_DATE)], 2, self.base)
        self.assert_fails(result, "older than 14 days")

    def test_exact_build_passes_without_flag(self):
        result = self.run_check([entry(2, self.base)], 2, self.base)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_exact_build_with_wrong_commit_does_not_carry_forward(self):
        target = self.commit({"README.md": "two\n"})
        result = self.run_check([entry(2, self.base)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "not on")

    def test_reused_entry_with_unavailable_price_fails(self):
        target = self.commit({"README.md": "two\n"})
        bad = entry(1, self.base, prices={"yearly": "Unavailable", "monthly": "$2.99", "lifetime": "$49.99"})
        result = self.run_check([bad], 2, target, "--prices-unchanged")
        self.assert_fails(result, "yearly price")

    def test_reused_entry_with_disabled_button_fails(self):
        target = self.commit({"README.md": "two\n"})
        result = self.run_check([entry(1, self.base, purchaseButtonEnabled=False)], 2, target, "--prices-unchanged")
        self.assert_fails(result, "purchase button")

    def test_reused_entry_without_proof_fails(self):
        target = self.commit({"README.md": "two\n"})
        bad = entry(1, self.base)
        del bad["ownerConfirmed"]
        result = self.run_check([bad], 2, target, "--prices-unchanged")
        self.assert_fails(result, "screenshotSha256")

    def test_unknown_target_commit_fails(self):
        result = self.run_check([entry(1, self.base)], 2, "deadbee", "--prices-unchanged")
        self.assert_fails(result, "deadbee")

    def test_missing_git_repository_fails_clearly(self):
        outside = Path(self._tmp.name) / "plain"
        outside.mkdir()
        env_free = self.run_check([entry(1, self.base)], 2, self.base, "--prices-unchanged", repo=outside)
        self.assert_fails(env_free, "git")


if __name__ == "__main__":
    unittest.main()
