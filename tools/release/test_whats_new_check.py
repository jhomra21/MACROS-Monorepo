import unittest

import whats_new_check as check


class WhatsNewCheckTests(unittest.TestCase):
    def test_card_for_major_minor_passes(self):
        self.assertEqual(check.problems({"1.4"}, {"1.4", "1.3"}, set()), [])
        self.assertEqual(check.problems({"1.4.1"}, {"1.4"}, set()), [])

    def test_missing_card_fails(self):
        self.assertEqual(len(check.problems({"1.5"}, {"1.4", "1.3"}, set())), 1)

    def test_silent_version_passes(self):
        self.assertEqual(check.problems({"1.5"}, {"1.4"}, {"1.5"}), [])

    def test_mixed_marketing_versions_fail(self):
        self.assertEqual(len(check.problems({"1.4", "1.3.1"}, {"1.4", "1.3"}, set())), 1)

    def test_parses_swift_source(self):
        source = 'static let all = [WhatsNewRelease(\n version: "1.4", items: []),\n WhatsNewRelease(version: "1.3", items: [])]\n' \
            'static let silentVersions: Set<String> = ["1.5"]'
        self.assertEqual(check.card_versions(source), {"1.4", "1.3"})
        self.assertEqual(check.silent_versions(source), {"1.5"})

    def test_repository_state_parses(self):
        self.assertTrue(check.card_versions(check.RELEASES.read_text(encoding="utf-8")))
        self.assertTrue(check.marketing_versions(check.PROJECT.read_text(encoding="utf-8")))


if __name__ == "__main__":
    unittest.main()
