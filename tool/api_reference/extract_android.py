#!/usr/bin/env python3
"""Turn the Android route table of the community documentation into JSON.

Source: `yannlombard/cyclocity-api-doc`, README §7.8 "Toutes les routes de
l'app Android 3.6.1": the 89 routes the Retrofit interfaces of the official
app declare (APK `com.jcdecaux.vls.lyon` 3.6.1, read with jadx). README §4.5
gives the header rule this script applies to each row:

- a request carries only the headers its interface declares: no Accept when
  none is declared;
- a body without a declared Content-Type goes out as
  `application/json; charset=UTF-8` (Jackson converter); a declared
  Content-Type replaces it; a multipart body carries the multipart type;
- a POST without @Body goes out with an empty body and no Content-Type.

Usage (run with `python3 -I`):

    python3 -I tool/api_reference/extract_android.py --fetch <commit> > tool/api_reference/android_routes.json
    python3 -I tool/api_reference/extract_android.py --readme /path/to/README.md > out.json
"""

import argparse
import json
import re
import sys
import urllib.request
from pathlib import Path

REPO = "yannlombard/cyclocity-api-doc"
JACKSON = "application/json; charset=UTF-8"
# The table writes an empty cell as a long dash (U+2014).
EMPTY = (chr(0x2014), "", "-")


def media(short: str) -> str:
    short = short.strip()
    if short == "json":
        return "application/json"
    if "/" in short:
        return short
    return "application/" + short


def cell(text: str) -> str:
    return text.strip().strip("`").strip()


def parse(readme: str) -> list[dict]:
    start = readme.index("### 7.8 ")
    end = readme.index("\n## ", start)
    rows = []
    for line in readme[start:end].splitlines():
        if not line.startswith("| `"):
            continue
        cols = [c.strip() for c in line.strip().strip("|").split("|")]
        method, route, declared, query, body, iface = cols[:6]
        method = cell(method)
        route = cell(route)
        if not route.startswith("/auth"):
            route = re.sub(r"^/contracts/[^/]+", "", route)
            route = "/contracts/{contract}" + route
        accept = None
        ctype = None
        for part in re.findall(r"`([^`]+)`", declared):
            name, _, value = part.partition(":")
            if name.strip() == "Accept":
                accept = media(value)
            elif name.strip() == "Content-Type":
                ctype = media(value)
        body_text = cell(body)
        if body_text in EMPTY:
            body_kind = "none"
        elif body_text.startswith("multipart"):
            body_kind = "multipart"
            ctype = ctype or "multipart/form-data"
        else:
            body_kind = "object"
            ctype = ctype or JACKSON
        rows.append({
            "method": method,
            "path": route,
            "accept": accept,
            "contentType": ctype,
            "body": body_kind,
            "bodyModel": body_text if body_kind == "object" else None,
            "query": [q.strip() for q in query.replace("`", "").split(",")]
            if cell(query) not in EMPTY else [],
            "interface": cell(iface),
        })
    return rows


def main():
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--fetch", metavar="COMMIT")
    g.add_argument("--readme", metavar="README_MD")
    args = ap.parse_args()
    if args.fetch:
        url = f"https://raw.githubusercontent.com/{REPO}/{args.fetch}/README.md"
        with urllib.request.urlopen(url, timeout=30) as resp:
            readme = resp.read().decode("utf-8")
        origin = f"{REPO}@{args.fetch} README.md §7.8"
    else:
        readme = Path(args.readme).read_text()
        origin = f"{REPO} README.md §7.8 ({Path(args.readme).name})"
    rows = parse(readme)
    out = {
        "source": origin,
        "app": "com.jcdecaux.vls.lyon 3.6.1 (versionCode 3060199), Retrofit interfaces read with jadx",
        "headerRule": ("only the declared headers; no Accept when none is declared; a body without a "
                       "declared Content-Type is sent as application/json; charset=UTF-8; a POST without "
                       "body has no Content-Type (README §4.5)"),
        "routes": rows,
    }
    json.dump(out, sys.stdout, indent=1, ensure_ascii=False)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
