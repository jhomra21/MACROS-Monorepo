#!/usr/bin/env python3
"""Per-ad-group cost per install and the only ads change the morning brief may suggest.

Input: a CSV exported by hand from Apple Ads (campaign > Ad Groups), one row per ad group:

    group,spend,installs

The brief must quote this script's output and may not attribute installs or suggest pausing
any group on its own. Rules: groups with $0 spend are idle and never suggested; a suggestion
needs at least MIN_INSTALLS installs in total, and flags the biggest spender that takes at
least SPEND_SHARE of the budget while costing at least COST_RATIO times the cheapest group
per install (or spending that much with no installs).
"""
import csv
import sys
from pathlib import Path

MIN_INSTALLS = 5
SPEND_SHARE = 0.25
COST_RATIO = 2.0


def fail(message: str) -> None:
    print(f"ads-groups: FAIL: {message}", file=sys.stderr)
    sys.exit(1)


def number(text: str, field: str, group: str) -> float:
    try:
        value = float(text.replace("$", "").replace(",", "").strip())
    except ValueError:
        fail(f"{group}: {field} {text!r} is not a number")
    if value < 0:
        fail(f"{group}: {field} cannot be negative")
    return value


def read_groups(path: Path) -> list[tuple[str, float, int]]:
    if not path.is_file():
        fail(f"no file {path}")
    with path.open(encoding="utf-8", newline="") as handle:
        reader = csv.DictReader(handle)
        if reader.fieldnames != ["group", "spend", "installs"]:
            fail("header must be exactly: group,spend,installs")
        groups, seen = [], set()
        for row in reader:
            name = (row["group"] or "").strip()
            if not name or name in seen:
                fail(f"missing or duplicate group name {name!r}")
            seen.add(name)
            spend = number(row["spend"], "spend", name)
            installs = number(row["installs"], "installs", name)
            if installs != int(installs):
                fail(f"{name}: installs must be a whole number")
            groups.append((name, spend, int(installs)))
    if not groups:
        fail("no ad group rows")
    return groups


def suggestion(groups: list[tuple[str, float, int]]) -> str:
    total_spend = sum(spend for _, spend, _ in groups)
    total_installs = sum(installs for _, _, installs in groups)
    converting = [(spend / installs, name) for name, spend, installs in groups if installs > 0]
    if total_installs < MIN_INSTALLS or len(converting) < 1 or len(groups) < 2:
        return f"none (too little data: {total_installs} installs, need {MIN_INSTALLS})"
    best_cost, best = min(converting)
    flagged = []
    for name, spend, installs in groups:
        if name == best or spend == 0 or spend < SPEND_SHARE * total_spend:
            continue
        cost = spend / installs if installs else float("inf")
        if cost >= COST_RATIO * best_cost:
            flagged.append((spend, name, cost))
    if not flagged:
        return "none (no group costs at least 2x the cheapest while taking a quarter of the spend)"
    spend, name, cost = max(flagged)
    shown = f"${cost:.2f} per install" if cost != float("inf") else "no installs"
    return (f"pause {name} ({shown} on ${spend:.2f}); the same budget goes to {best} "
            f"(${best_cost:.2f} per install). Owner approval needed.")


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: ads_groups.py <groups.csv>")
    groups = read_groups(Path(sys.argv[1]))
    for name, spend, installs in groups:
        if spend == 0:
            print(f"{name}: idle ($0 spend, {installs} installs)")
        elif installs == 0:
            print(f"{name}: ${spend:.2f} spend, 0 installs")
        else:
            print(f"{name}: ${spend:.2f} spend, {installs} installs, ${spend / installs:.2f} per install")
    print(f"SUGGESTION: {suggestion(groups)}")


if __name__ == "__main__":
    main()
