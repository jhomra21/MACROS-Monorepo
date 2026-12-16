#!/usr/bin/env python3
"""Split first-time downloads into Apple Ads and organic sources for the same UTC date range.

Inputs come from App Store Connect > Analytics > Acquisition > Sources (metric: First-Time
Downloads, one count per source type) and Apple Ads (campaign installs for the same range).
Apple Ads only runs on App Store search, so its installs come out of the App Store Search
count; every other source is organic. "-" in App Store Connect means zero.
"""
import argparse
import sys


def count(text: str) -> int:
    text = text.strip()
    if text in {"-", ""}:
        return 0
    if not text.isdigit():
        raise argparse.ArgumentTypeError(f"{text!r} must be a whole number or '-'")
    return int(text)


def main() -> None:
    parser = argparse.ArgumentParser()
    for name in ("search", "app-referrer", "web-referrer", "browse", "ads"):
        parser.add_argument(f"--{name}", type=count, required=True)
    args = parser.parse_args()

    organic_search = max(args.search - args.ads, 0)
    total = args.search + args.app_referrer + args.web_referrer + args.browse
    print(f"Apple Ads: {args.ads}")
    print(f"Organic App Store search: {organic_search}")
    print(f"Links from other apps (TikTok, Instagram, Reddit app and others): {args.app_referrer}")
    print(f"Websites (macrosios.com and others): {args.web_referrer}")
    print(f"App Store browsing: {args.browse}")
    print(f"Total first-time downloads: {total}")
    if args.ads > args.search:
        print(f"NOTE: Apple Ads reports more installs ({args.ads}) than App Store Search downloads "
              f"({args.search}); Apple Ads also counts redownloads, so organic search is shown as 0.")


if __name__ == "__main__":
    try:
        main()
    except SystemExit:
        raise
    except Exception as error:  # noqa: BLE001
        print(f"install-sources: FAIL: {error}", file=sys.stderr)
        sys.exit(1)
