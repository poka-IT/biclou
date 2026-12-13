#!/usr/bin/env python3
"""Extract the request table of an official Cyclocity city website.

The website is an Angular bundle. Its services build every API request from
two pieces this script reads without executing any of the bundle:

- the resource tables (`Ys`, `rA`, `iA` in the Toulouse bundle): url key ->
  url template, plus the versioned media type of the group;
- the service methods: `this._http.<verb>(url[, body][, options])`, where the
  options come from `getOptionsHeadersByUrlKey("<key>")` (Accept and
  Content-Type both set to the group type) or are left out (the wrapper's
  default: `Content-Type: application/json`, Angular's default Accept).

Usage (run with `python3 -I`, the bundle is untrusted data):

    python3 -I tool/api_reference/extract_web.py --fetch https://velotoulouse.tisseo.fr/ \
        > tool/api_reference/web_routes.json
    python3 -I tool/api_reference/extract_web.py --bundle /path/to/chunk.js > out.json

`--fetch` downloads the page, its main script and every chunk it names into a
new temporary directory, then reads the chunk that holds the tables.
"""

import argparse
import datetime
import json
import re
import sys
import tempfile
import urllib.request
from pathlib import Path

ANGULAR_DEFAULT_ACCEPT = "application/json, text/plain, */*"
WRAPPER_DEFAULT_CONTENT_TYPE = "application/json"
VERBS = ("get", "getWithoutCache", "post", "put", "patch", "delete", "request",
         "requestForBlob", "head", "options")


# ---------------------------------------------------------------- fetching


def _get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "biclou-api-reference"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        return resp.read()


def fetch_bundle(site: str) -> tuple[str, str]:
    """Returns (chunk file name, chunk source) of the chunk with the tables."""
    site = site.rstrip("/") + "/"
    workdir = Path(tempfile.mkdtemp(prefix="biclou-web-"))
    index = _get(site).decode("utf-8", "replace")
    (workdir / "index.html").write_text(index)
    mains = re.findall(r'src="(main-[A-Z0-9]+\.js)"', index)
    if not mains:
        sys.exit("no main-*.js in the page")
    main = _get(site + mains[0]).decode("utf-8", "replace")
    (workdir / mains[0]).write_text(main)
    names = sorted(set(re.findall(r"chunk-[A-Z0-9]+\.js", main)))
    for name in names:
        src = _get(site + name).decode("utf-8", "replace")
        (workdir / name).write_text(src)
        if "defaultContentType" in src and "getOptionsHeadersByUrlKey" in src:
            print(f"bundle: {site}{name} (copies in {workdir})", file=sys.stderr)
            return name, src
    sys.exit("no chunk holds the resource tables")


# ------------------------------------------------------------ JS literals


class Literal:
    """Parser for the JS object literals of the resource tables.

    Accepts objects, arrays, double-quoted strings, numbers, null, true,
    false and bare identifier keys. Anything else raises: the table changed
    shape and the script must be updated by hand.
    """

    def __init__(self, src: str, pos: int):
        self.s = src
        self.i = pos

    def ws(self):
        while self.s[self.i] in " \n\t\r":
            self.i += 1

    def value(self):
        self.ws()
        c = self.s[self.i]
        if c == "{":
            return self.obj()
        if c == "[":
            return self.arr()
        if c in "\"'":
            return self.string()
        m = re.compile(r"-?\d+(\.\d+)?|null|true|false|void 0").match(self.s, self.i)
        if not m:
            raise ValueError(f"unexpected literal at {self.i}: {self.s[self.i:self.i + 40]!r}")
        self.i = m.end()
        tok = m.group(0)
        return {"null": None, "void 0": None, "true": True, "false": False}.get(
            tok, float(tok) if "." in tok else (int(tok) if tok[0].isdigit() or tok[0] == "-" else tok))

    def string(self):
        q = self.s[self.i]
        j = self.i + 1
        out = []
        while self.s[j] != q:
            if self.s[j] == "\\":
                out.append(self.s[j + 1])
                j += 2
            else:
                out.append(self.s[j])
                j += 1
        self.i = j + 1
        return "".join(out)

    def key(self):
        self.ws()
        if self.s[self.i] in "\"'":
            return self.string()
        m = re.compile(r"[A-Za-z_$][\w$]*").match(self.s, self.i)
        if not m:
            raise ValueError(f"unexpected key at {self.i}: {self.s[self.i:self.i + 40]!r}")
        self.i = m.end()
        return m.group(0)

    def obj(self):
        self.i += 1
        out = {}
        while True:
            self.ws()
            if self.s[self.i] == "}":
                self.i += 1
                return out
            k = self.key()
            self.ws()
            if self.s[self.i] != ":":
                raise ValueError(f"expected ':' at {self.i}")
            self.i += 1
            out[k] = self.value()
            self.ws()
            if self.s[self.i] == ",":
                self.i += 1

    def arr(self):
        self.i += 1
        out = []
        while True:
            self.ws()
            if self.s[self.i] == "]":
                self.i += 1
                return out
            out.append(self.value())
            self.ws()
            if self.s[self.i] == ",":
                self.i += 1


def resource_tables(src: str) -> dict:
    """url key -> {url, group, contentType}."""
    keys = {}
    for m in re.finditer(r"([\w$]+)=\{([\w$]+):\{(?:endpoints|defaultContentType)", src):
        table = Literal(src, m.end(1) + 1).value()
        for group, res in table.items():
            version = res.get("version")
            default = res.get("defaultContentType")
            for key, ep in res.get("endpoints", {}).items():
                ctype = ep.get("contentType", default)
                if ctype is not None and version is not None:
                    ctype = ctype.replace(":version", str(version))
                keys[key] = {"url": ep.get("url"), "group": group, "table": m.group(1),
                             "contentType": ctype}
    return keys


# ----------------------------------------------------------- service calls


def balanced_end(src: str, open_pos: int) -> int:
    """Index just past the bracket matching the one at open_pos."""
    depth = 0
    i = open_pos
    quote = None
    while i < len(src):
        c = src[i]
        if quote:
            if c == "\\":
                i += 2
                continue
            if c == quote:
                quote = None
            elif quote == "`" and c == "$" and src[i + 1] == "{":
                i = balanced_end(src, i + 1)
                continue
        elif c in "\"'`":
            quote = c
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    raise ValueError("unbalanced")


def split_args(text: str) -> list[str]:
    out, depth, cur, quote, i = [], 0, [], None, 0
    while i < len(text):
        c = text[i]
        if quote:
            cur.append(c)
            if c == "\\":
                cur.append(text[i + 1])
                i += 2
                continue
            if c == quote:
                quote = None
        elif c in "\"'`":
            quote = c
            cur.append(c)
        elif c in "([{":
            depth += 1
            cur.append(c)
        elif c in ")]}":
            depth -= 1
            cur.append(c)
        elif c == "," and depth == 0:
            out.append("".join(cur).strip())
            cur = []
        else:
            cur.append(c)
        i += 1
    if "".join(cur).strip():
        out.append("".join(cur).strip())
    return out


METHOD_HEAD = re.compile(r"([\w$]+)\(([\w$,]*)\)\{")
NOT_METHODS = {"if", "for", "while", "switch", "catch", "function", "return"}


def enclosing_method(src: str, pos: int):
    """(name, params, body_start, body_end) of the method around pos."""
    start = max(0, pos - 4000)
    best = None
    for m in METHOD_HEAD.finditer(src, start, pos):
        if m.group(1) in NOT_METHODS:
            continue
        end = balanced_end(src, m.end() - 1)
        if end > pos:
            best = (m.group(1), m.group(2).split(",") if m.group(2) else [], m.end(), end)
    return best


def assignment(body: str, name: str):
    """Right-hand side of `name=...` inside a `let a=..,b=..` list."""
    m = re.search(r"(?:let |var |const |,|;|\()" + re.escape(name) + r"=(?!=)", body)
    if not m:
        return None
    i = m.end()
    j = i
    depth = 0
    quote = None
    while j < len(body):
        c = body[j]
        if quote:
            if c == "\\":
                j += 2
                continue
            if c == quote:
                quote = None
        elif c in "\"'`":
            quote = c
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                break
            depth -= 1
        elif c in ",;" and depth == 0:
            break
        j += 1
    return body[i:j]


def classify_body(expr, body: str, params: list[str]) -> str:
    if expr is None:
        return "none"
    e = expr.strip()
    if e == "{}":
        return "empty-object"
    if e in ("null", "void 0"):
        return "null"
    if e.startswith("JSON.stringify("):
        return "json-string"
    if e.startswith("{"):
        return "object"
    if re.fullmatch(r"[\w$]+", e):
        if e in params:
            return "parameter"
        rhs = assignment(body, e)
        if rhs is not None:
            return classify_body(rhs, body, params) if rhs.strip() != e else "unknown"
        return "unknown"
    if "FormData" in e:
        return "form-data"
    if e.startswith("Object.assign("):
        return "object"
    return "expression"


def options_kind(expr, body: str):
    """('endpoint', key) | ('default', None) | ('custom', text)."""
    if expr is None:
        return ("default", None)
    e = expr.strip()
    m = re.search(r'getOptionsHeadersByUrlKey\("([\w$]+)"\)', e)
    if m:
        return ("endpoint", m.group(1))
    if re.fullmatch(r"[\w$]+", e):
        rhs = assignment(body, e)
        if rhs is not None:
            return options_kind(rhs, body)
    return ("custom", e)


def custom_headers(options: str):
    """(Accept, Content-Type) of an inline options object.

    The wrapper starts from `Content-Type: application/json`, copies every
    header the options name, and drops Content-Type when it is the marker
    `multipart/formGroup-data` (the browser then writes the multipart type
    with its boundary). Options built by a helper (`this.defaultOptions()`)
    are left as "custom": they only serve the auth routes.
    """
    if not options.startswith("{"):
        return "custom", "custom"
    headers = {"Accept": ANGULAR_DEFAULT_ACCEPT, "Content-Type": WRAPPER_DEFAULT_CONTENT_TYPE}
    hm = re.search(r"headers:new [\w$]+\((\{[^}]*\})?\)((?:\.set\([^)]*\))*)", options)
    if hm:
        pairs = re.findall(r'"([\w-]+)":"([^"]*)"', hm.group(1) or "")
        pairs += re.findall(r'\.set\("([\w-]+)","([^"]*)"\)', hm.group(2) or "")
        for k, v in pairs:
            headers[k] = v
        if headers["Content-Type"] == "multipart/formGroup-data":
            headers["Content-Type"] = "multipart/form-data"
    return headers["Accept"], headers["Content-Type"]


def service_calls(src: str, keys: dict) -> list[dict]:
    rows = []
    for m in re.finditer(r"this\._http\.(" + "|".join(VERBS) + r")\(", src):
        method = enclosing_method(src, m.start())
        if method is None:
            continue
        name, params, b0, b1 = method
        body = src[b0:b1]
        if "headerGenerator" in body or "this.http." in body:
            continue  # the HTTP wrapper itself
        call_end = balanced_end(src, m.end() - 1)
        args = split_args(src[m.end():call_end - 1])
        verb = m.group(1)
        if verb in ("request", "requestForBlob"):
            http = args[0].strip("\"'`").upper() if args else "?"
            url_expr = args[1] if len(args) > 1 else None
            opt = args[2] if len(args) > 2 else None
            body_expr = None
            if opt and "body:" in opt:
                bm = re.search(r"body:([\w$]+)", opt)
                body_expr = bm.group(1) if bm else "expression"
        else:
            http = {"getWithoutCache": "GET"}.get(verb, verb.upper())
            url_expr = args[0] if args else None
            if http in ("POST", "PUT", "PATCH"):
                body_expr = args[1] if len(args) > 1 else None
                opt = args[2] if len(args) > 2 else None
            elif http == "DELETE":
                body_expr = None
                opt = args[1] if len(args) > 1 else None
                if len(args) > 2:  # wrapper delete(url, body, options)
                    body_expr, opt = args[1], args[2]
            else:
                body_expr = None
                opt = args[1] if len(args) > 1 else None
        prefix = body[: m.start() - b0]
        url_keys = re.findall(r"(?:backendURL|oAuthURL|opendataURL)\.([\w$]+)", prefix)
        url_key = url_keys[0] if url_keys else None
        kind, header_key = options_kind(opt, prefix)
        if kind == "endpoint":
            ctype = keys.get(header_key, {}).get("contentType")
            accept, content_type = ctype, ctype
        elif kind == "default":
            accept, content_type = ANGULAR_DEFAULT_ACCEPT, WRAPPER_DEFAULT_CONTENT_TYPE
        else:
            accept, content_type = custom_headers(header_key)
        query = sorted(set(re.findall(r"[\w$]+\([\w$]+,\{([^}]*)\}\)", prefix)))
        query_keys = sorted({k.split(":")[0] for q in query for k in q.split(",") if ":" in k})
        rows.append({
            "function": name,
            "method": http,
            "urlKey": url_key,
            "url": keys.get(url_key, {}).get("url") if url_key else None,
            "headerKey": header_key if kind == "endpoint" else None,
            "options": kind if kind != "custom" else f"custom: {header_key}",
            "accept": accept,
            "contentType": content_type,
            "body": classify_body(body_expr, prefix, params),
            "query": query_keys,
        })
    rows.sort(key=lambda r: (r["url"] or "", r["method"], r["function"]))
    return rows


def main():
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--fetch", metavar="SITE_URL")
    g.add_argument("--bundle", metavar="CHUNK_JS")
    args = ap.parse_args()
    if args.fetch:
        name, src = fetch_bundle(args.fetch)
        origin = args.fetch.rstrip("/") + "/" + name
    else:
        src = Path(args.bundle).read_text()
        origin = Path(args.bundle).name
    keys = resource_tables(src)
    rows = service_calls(src, keys)
    out = {
        "source": f"official website bundle {origin}",
        "extracted": datetime.date.today().isoformat(),
        "headerRule": ("options from getOptionsHeadersByUrlKey(key) set Accept and Content-Type to the "
                       "key's group type; without options the wrapper sends Content-Type: "
                       "application/json and Angular sends its default Accept"),
        "urlKeys": dict(sorted(keys.items())),
        "calls": rows,
    }
    json.dump(out, sys.stdout, indent=1, ensure_ascii=False)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
