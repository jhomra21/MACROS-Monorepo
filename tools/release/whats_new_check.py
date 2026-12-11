#!/usr/bin/env python3
"""Fail when the app's marketing version has no What's New card and is not marked silent.

The app picks its card by CFBundleShortVersionString (MARKETING_VERSION). A release without a card
or an explicit "no card" mark would ship without anyone deciding that. Run by `make release-check`
(before the "release: prepare" commit) and by `make submission-check`:

    python3 tools/release/whats_new_check.py

Reads MARKETING_VERSION from the Xcode project and the `version:` literals and `silentVersions` set
from cal-macro-tracker/Features/WhatsNew/WhatsNewRelease.swift. A unit test
(WhatsNewReleaseTests.testRunningAppVersionHasCardOrIsSilent) checks the same rule against the built app.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / "cal-macro-tracker.xcodeproj/project.pbxproj"
RELEASES = ROOT / "cal-macro-tracker/Features/WhatsNew/WhatsNewRelease.swift"


def marketing_versions(project_text: str) -> set:
    return set(re.findall(r"MARKETING_VERSION = ([0-9][0-9.]*);", project_text))


def card_versions(source: str) -> set:
    return set(re.findall(r'WhatsNewRelease\(\s*version:\s*"([0-9][0-9.]*)"', source))


def silent_versions(source: str) -> set:
    match = re.search(r"silentVersions:\s*Set<String>\s*=\s*\[(.*?)\]", source, re.DOTALL)
    return set(re.findall(r'"([0-9][0-9.]*)"', match.group(1))) if match else set()


def problems(versions: set, cards: set, silent: set) -> list:
    if len(versions) != 1:
        return [f"MARKETING_VERSION must be one value across targets, found {sorted(versions)}"]
    version = next(iter(versions))
    major_minor = ".".join(version.split(".")[:2])
    if version in cards or version in silent or major_minor in silent or major_minor in cards:
        return []
    return [
        f"version {version} has no What's New card: add WhatsNewRelease(version: \"{major_minor}\") "
        f"to WhatsNewRelease.all, or list \"{major_minor}\" in WhatsNewRelease.silentVersions"
    ]


def main() -> None:
    source = RELEASES.read_text(encoding="utf-8")
    found = problems(marketing_versions(PROJECT.read_text(encoding="utf-8")), card_versions(source), silent_versions(source))
    if found:
        for message in found:
            print(f"whats-new-check: FAIL: {message}", file=sys.stderr)
        sys.exit(1)
    print("whats-new-check: ok")


if __name__ == "__main__":
    main()
