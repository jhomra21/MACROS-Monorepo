#!/usr/bin/env python3
"""Refuse an App Review submission unless a non-Pro price check covers that build.

Guards the 2026-11-11 rejection (2.1(a), "In-App purchases are unavailable"): build 23 was
submitted while every real-device purchase check was still open. Run before any submission:

    make submission-check BUILD=39 COMMIT=dc6b2bf

The record lives in docs/app-store/submission-checks.json. The screenshot stays outside the
public repository; only its SHA-256 is recorded. Pass SCREENSHOT=<path> to also verify the file.

A build without its own entry may reuse the most recent earlier check when the operator passes
--prices-unchanged (PRICES_UNCHANGED=1 in make) and nothing purchase-adjacent changed since that
check's commit. Any change to purchase code or the StoreKit config needs a new price check.
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
from datetime import date, timedelta
from pathlib import Path

PLANS = ("yearly", "monthly", "lifetime")
ACCOUNT_TYPES = {"sandbox", "testflight"}
MAX_AGE_DAYS = 14
PURCHASE_PATH = re.compile(
    r"(^|/)Purchases/|\.storekit$|(^|/)(PurchaseStore|ProPaywall)[^/]*$|(^|/)[^/]*(Entitlement|Paywall)[^/]*$"
)
# canUse( has no trailing word boundary because "(" is not a word character.
PURCHASE_TERM = re.compile(
    r"\b(?:StoreKit|PurchaseStore|ProPaywall\w*|Product\.products|Transaction|introductoryOffer"
    r"|isEligibleForIntroOffer|hasPro|AppEntitlements)\b|\bcanUse\("
)
STOREKIT_LINE = re.compile(r"StoreKit", re.IGNORECASE)
REPO = Path(__file__).resolve().parents[2]
RECORD = REPO / "docs/app-store/submission-checks.json"
EXAMPLE = """{
  "build": 39,
  "commit": "<full 40-character SHA of the archived commit>",
  "date": "YYYY-MM-DD",
  "device": "iPhone model, iOS version",
  "account": "sandbox or testflight (never an account that already owns Pro)",
  "prices": {"yearly": "$19.99/year", "monthly": "$2.99/month", "lifetime": "$49.99"},
  "purchaseButtonEnabled": true,
  "screenshotSha256": "<sha256 of the Settings > MACROS Pro screenshot>"
}
Instead of screenshotSha256, the owner may add "ownerConfirmed": "<name, date and what they saw>"
for a check they ran themselves."""


def fail(message: str) -> None:
    print(f"submission-check: FAIL: {message}", file=sys.stderr)
    sys.exit(1)


def git(repo: Path, *args: str) -> subprocess.CompletedProcess:
    try:
        return subprocess.run(["git", "-c", "core.quotepath=off", *args], cwd=repo, capture_output=True,
                              text=True, encoding="utf-8", errors="replace")
    except (FileNotFoundError, NotADirectoryError) as error:
        fail(f"git is unavailable, so an earlier check cannot be reused: {error}")


def purchase_adjacent_changes(diff: str) -> list[str]:
    """Return one "path: reason" line per changed file that touches purchases."""
    findings: dict[str, str] = {}
    path = ""
    for line in diff.splitlines():
        header = re.fullmatch(r"diff --git a/(.+) b/\1", line)
        if header:
            path = header.group(1)
            if PURCHASE_PATH.search(path):
                findings.setdefault(path, "purchase file path")
            continue
        if not path or path in findings or not line[:1] in "+-" or line.startswith(("+++", "---")):
            continue
        text = line[1:]
        if path.endswith(".swift") and PURCHASE_TERM.search(text):
            findings[path] = f"{line[0]} {text.strip()}"
        elif path.endswith(".xcscheme") and STOREKIT_LINE.search(text):
            findings[path] = f"{line[0]} {text.strip()}"
    return [f"  {file}: {reason}" for file, reason in findings.items()]


def validate_entry(entry: dict, build: int, today: date, screenshot: str | None, enforce_age: bool) -> date:
    try:
        checked = date.fromisoformat(str(entry.get("date")))
    except ValueError:
        fail(f"build {build}: date must be YYYY-MM-DD")
    if checked > today:
        fail(f"build {build}: check date {checked} is in the future")
    if enforce_age and today - checked > timedelta(days=MAX_AGE_DAYS):
        fail(f"build {build}: price check from {checked} is older than {MAX_AGE_DAYS} days; repeat it")

    if entry.get("account") not in ACCOUNT_TYPES:
        fail(f"build {build}: account must be one of {sorted(ACCOUNT_TYPES)}")
    if not str(entry.get("device", "")).strip():
        fail(f"build {build}: device and iOS version are required")

    prices = entry.get("prices") or {}
    for plan in PLANS:
        price = str(prices.get(plan, "")).strip()
        if not price or not re.search(r"\d", price) or re.search(r"unavailable|loading", price, re.IGNORECASE):
            fail(f"build {build}: {plan} price was {price or 'missing'!r}; every plan must show a real price")
    if entry.get("purchaseButtonEnabled") is not True:
        fail(f"build {build}: the purchase button must have been enabled")

    digest = str(entry.get("screenshotSha256", "")).lower()
    # The owner may confirm a check they ran themselves in place of a screenshot.
    owner_confirmed = str(entry.get("ownerConfirmed", "")).strip()
    if not owner_confirmed and not re.fullmatch(r"[0-9a-f]{64}", digest):
        fail(f"build {build}: screenshotSha256 must be a SHA-256 hex digest, or ownerConfirmed must name the owner")
    if screenshot and not digest:
        fail(f"build {build}: no screenshot recorded; this check was owner-confirmed")
    if screenshot:
        path = Path(screenshot)
        if not path.is_file():
            fail(f"screenshot not found: {path}")
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            fail(f"screenshot {path.name} does not match the recorded SHA-256")
    return checked


def reusable_entry(checks: list, repo: Path, target: str) -> dict | None:
    """Most recent entry (by date, later record wins ties) whose commit is an ancestor of target."""
    candidates = []
    for position, candidate in enumerate(checks):
        commit = str(candidate.get("commit", ""))
        try:
            checked = date.fromisoformat(str(candidate.get("date")))
        except ValueError:
            continue
        if not re.fullmatch(r"[0-9a-f]{40}", commit):
            continue
        # Exit 0 means ancestor, 1 means not; anything else is a git failure (for example an unknown commit).
        status = git(repo, "merge-base", "--is-ancestor", commit, target).returncode
        if status == 0:
            candidates.append((checked, position, candidate))
    return max(candidates, key=lambda item: item[:2])[2] if candidates else None


def reuse_check(checks: list, args: argparse.Namespace, today: date) -> None:
    if not args.prices_unchanged:
        fail(f"no non-Pro price check recorded for build {args.build}. An earlier check can be reused only "
             "with --prices-unchanged (PRICES_UNCHANGED=1), which states that App Store Connect prices, "
             "products and intro offers have not changed since that check. Confirm that in App Store Connect "
             f"first, or add a check for this build like:\n{EXAMPLE}")
    repo = Path(args.repo)
    resolved = git(repo, "rev-parse", "--verify", f"{args.commit}^{{commit}}")
    if resolved.returncode != 0:
        fail(f"cannot resolve commit {args.commit} with git in {repo}: {resolved.stderr.strip() or 'not a commit'}")
    target = resolved.stdout.strip()

    entry = reusable_entry(checks, repo, target)
    if entry is None:
        fail(f"no non-Pro price check for build {args.build}, and no earlier check was recorded on an ancestor "
             f"of {target[:12]}; add a check like:\n{EXAMPLE}")
    commit, build = str(entry["commit"]), entry.get("build")
    diff = git(repo, "diff", "--no-renames", "--unified=0", commit, target)
    if diff.returncode != 0:
        fail(f"git diff {commit[:7]} {target[:7]} failed: {diff.stderr.strip()}")
    findings = purchase_adjacent_changes(diff.stdout)
    if findings:
        fail(f"build {args.build} cannot reuse the build {build} check ({commit[:7]}); purchase-adjacent "
             "changes since then:\n" + "\n".join(findings) + "\nrun a new non-Pro price check")
    checked = validate_entry(entry, build, today, args.screenshot, enforce_age=False)
    print(f"submission-check: ok, build {args.build} reuses the build {build} check ({checked}): no "
          f"purchase-adjacent changes since {commit[:7]} and prices unchanged")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--build", type=int, required=True)
    parser.add_argument("--commit", required=True, help="commit the submitted build was archived from (prefix allowed)")
    parser.add_argument("--screenshot", help="optional local path; its SHA-256 must match the record")
    parser.add_argument("--prices-unchanged", action="store_true",
                        help="reuse the latest earlier check; states App Store Connect prices, products and intro "
                             "offers are unchanged since it")
    parser.add_argument("--today", help=argparse.SUPPRESS)
    parser.add_argument("--record", default=str(RECORD), help=argparse.SUPPRESS)
    parser.add_argument("--repo", default=str(REPO), help=argparse.SUPPRESS)
    args = parser.parse_args()

    if not re.fullmatch(r"[0-9a-f]{7,40}", args.commit):
        fail("--commit must be a hex SHA of at least 7 characters")
    record = Path(args.record)
    if not record.exists():
        fail(f"no record file {record.name}; add a non-Pro price check entry like:\n{EXAMPLE}")
    try:
        checks = json.loads(record.read_text(encoding="utf-8"))["checks"]
    except (json.JSONDecodeError, KeyError, TypeError) as error:
        fail(f"{record.name} must be {{\"checks\": [...]}}: {error}")
    today = date.fromisoformat(args.today) if args.today else date.today()

    entries = [c for c in checks if c.get("build") == args.build]
    if not entries:
        reuse_check(checks, args, today)
        return
    entry = entries[-1]

    commit = str(entry.get("commit", ""))
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        fail(f"build {args.build}: record commit must be a full 40-character SHA")
    if not commit.startswith(args.commit):
        fail(f"build {args.build}: price check was done on {commit[:12]}, not on {args.commit}")

    checked = validate_entry(entry, args.build, today, args.screenshot, enforce_age=True)
    print(f"submission-check: ok, build {args.build} ({commit[:12]}) showed all three prices to a non-Pro "
          f"{entry['account']} account on {checked}")


if __name__ == "__main__":
    main()
