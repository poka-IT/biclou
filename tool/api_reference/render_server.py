#!/usr/bin/env python3
"""Render the server map (`server_wadl.json`) for people and for code generators.

`crawl_server.dart` asks the API server to describe each resource it serves
(the WADL that Jersey returns to OPTIONS) and writes `server_wadl.json`. This
script turns that map into:

- `doc`: `docs/api_server.md`, one table per resource, with the server's own
  method names, query parameters and media types, and which client uses each
  method (Biclou, the official Android app, the Toulouse website);
- `openapi`: `tool/api_reference/server_openapi.json`, an OpenAPI 3.0
  description that any OpenAPI tool reads (code generators, Swagger UI,
  Postman). The WADL describes no body: request and response schemas are
  left open.

Usage (from the repository root):

    python3 -I tool/api_reference/render_server.py doc > docs/api_server.md
    python3 -I tool/api_reference/render_server.py openapi > tool/api_reference/server_openapi.json
    python3 -I tool/api_reference/render_server.py --check

`--check` exits 1 when either committed file differs from what the map gives.
"""

import json
import re
import sys
from pathlib import Path

REF = Path("tool/api_reference")
DOC = Path("docs/api_server.md")
OPENAPI = REF / "server_openapi.json"
BODY_METHODS = {"POST", "PUT", "PATCH", "DELETE"}


def load(name: str) -> dict:
    return json.loads((REF / name).read_text())


def key(method: str, path: str) -> tuple[str, str]:
    """Method and path with placeholders unnamed, no trailing slash."""
    p = re.sub(r"\{[^}]*\}", "{}", path)
    p = re.sub(r":\w+", "{}", p)
    if len(p) > 1 and p.endswith("/"):
        p = p[:-1]
    return method, p


def instance_of(path: str, template: str) -> bool:
    """Whether the unnamed `path` is `template` with placeholders written as values."""
    a, b = path.split("/"), template.split("/")
    return len(a) == len(b) and all(x == y or y == "{}" for x, y in zip(a, b))


def clients_of(used: dict, method: str, template: str) -> list[str]:
    """Clients that send `method` on `template`, a value filling a placeholder included."""
    m, t = key(method, template)
    who = list(used.get((m, t), []))
    for (um, up), names in used.items():
        if um == m and up != t and instance_of(up, t):
            who += [n for n in names if n not in who]
    return who


def users() -> dict[tuple[str, str], list[str]]:
    """Which client sends each (method, path)."""
    found: dict[tuple[str, str], list[str]] = {}

    def add(k, who):
        found.setdefault(k, [])
        if who not in found[k]:
            found[k].append(who)

    for r in load("live_scan.json")["routes"].values():
        add(key(r["method"], r["template"]), "biclou")
    for r in load("android_routes.json")["routes"]:
        add(key(r["method"], r["path"]), "android")
    for c in load("web_routes.json")["calls"]:
        if c["url"]:  # calls to local assets of the site have no API url
            add(key(c["method"], c["url"]), "web")
    return found


def short(media: str) -> str:
    return media[len("application/"):] if media.startswith("application/") else media


def codes(items) -> str:
    return ", ".join(f"`{i}`" for i in items)


def query_text(query) -> str:
    out = []
    for q in query:
        t = q.get("type", "").removeprefix("xs:")
        out.append(f"`{q['name']}`" + ("" if t in ("", "string") else f" ({t})"))
    return ", ".join(out)


# ------------------------------------------------------------------- doc


def render_doc(m: dict) -> str:
    used = users()
    resources = m["resources"]
    methods = [(r, x) for r in resources for x in r["methods"]]
    count = {who: 0 for who in ("biclou", "android", "web")}
    for method, template in {(x["method"], r["template"]) for r, x in methods}:
        for who in clients_of(used, method, template):
            count[who] += 1

    lines = [
        "# Ce que sert le serveur de l'API Cyclocity",
        "",
        "Fichier généré par `tool/api_reference/render_server.py` depuis "
        "`tool/api_reference/server_wadl.json` : ne pas le modifier à la main. "
        "Méthode, limites et lecture : `docs/api.md` §4.7.",
        "",
        f"Relevé du {m['extracted']} ({m.get('generatedBy') or 'générateur inconnu'}), "
        f"{m['requests']} requêtes `OPTIONS` sur un compte inventé. "
        f"{len(resources)} ressources, {len(methods)} méthodes. "
        f"Méthodes envoyées par Biclou : {count['biclou']} ; par l'app Android 3.6.1 : "
        f"{count['android']} ; par le site de Toulouse : {count['web']}.",
        "",
        "Lecture des colonnes :",
        "",
        "- **Nom côté serveur** : le nom de la méthode Java qui répond, tel que le "
        "serveur le déclare ;",
        "- **Paramètres** : paramètres de requête déclarés, de type texte sauf mention ;",
        "- **Content-Type accepté** et **Accept rendu** : types de média que la méthode "
        "accepte et rend ; un autre type reçoit `415` ou `406`. `application/` est omis : "
        "`vnd.trip.v6+json` vaut `application/vnd.trip.v6+json`, `json` vaut "
        "`application/json` ;",
        "- **Clients** : qui envoie cette méthode (Biclou, `android` pour l'app 3.6.1, "
        "`site` pour le site de Toulouse). Vide : aucun client connu ne l'envoie.",
        "",
        "Le serveur ne décrit pas les corps : leurs champs sont dans `docs/api.md`.",
        "",
        "## Ressources",
        "",
    ]
    label = {"biclou": "Biclou", "android": "android", "web": "site"}
    for r in resources:
        lines += [
            f"### `{r['template']}`",
            "",
            "| Méthode | Nom côté serveur | Paramètres | Content-Type accepté | Accept rendu | Clients |",
            "| --- | --- | --- | --- | --- | --- |",
        ]
        for x in r["methods"]:
            who = ", ".join(label[w] for w in clients_of(used, x["method"], r["template"]))
            lines.append(
                f"| `{x['method']}` | `{x.get('id') or ''}` | {query_text(x['query'])} | "
                f"{codes(short(c) for c in x['consumes'])} | "
                f"{codes(short(p) for p in x['produces'])} | {who} |"
            )
        lines.append("")

    lines += [
        "## Routes des clients que le serveur ne sert pas",
        "",
        "Routes de Biclou, de l'app Android ou du site auxquelles `OPTIONS` reçoit une page "
        "404 de routage (Tomcat ou nginx), avec un identifiant texte comme avec un nombre.",
        "",
        "| Chemin | Cité par |",
        "| --- | --- |",
    ]
    names = {"biclou": "Biclou", "android": "app Android", "web": "site", "docs": "docs/api.md",
             "dc": "cyclocity-api-doc", "wadl": "WADL"}
    for n in m["notServed"]:
        cited = ", ".join(names.get(s, s) for s in n["sources"] if not s.endswith("(parent)"))
        lines.append(f"| `{n['template']}` | {cited} |")
    lines += [
        "",
        "## Chemins qui répondent sans description",
        "",
        "Réponse à `OPTIONS` autre qu'une description WADL : un autre serveur derrière le même "
        "frontal, ou un service qui répond avec un code d'erreur.",
        "",
        "| Chemin | Statut | Code | Allow | Type |",
        "| --- | --- | --- | --- | --- |",
    ]
    for o in m["otherAnswers"]:
        status = o.get("status", o.get("failure", ""))
        code = f"`{o['code']}`" if o.get("code") else ""
        lines.append(
            f"| `{o['template']}` | {status} | {code} | {o.get('allow') or ''} | "
            f"{o.get('contentType') or ''} |"
        )
    lines.append("")
    return "\n".join(lines)


# --------------------------------------------------------------- openapi


def render_openapi(m: dict) -> str:
    used = users()
    paths: dict = {}
    taken: set[str] = set()
    for r in m["resources"]:
        template = r["template"]
        statics = [s for s in template.split("/") if s and not s.startswith("{")]
        tail = re.sub(r"[^A-Za-z0-9]", "_", statics[-1] if statics else "root")
        params = [
            {"name": p, "in": "path", "required": True, "schema": {"type": "string"}}
            for p in re.findall(r"\{(\w+)\}", template)
        ]
        ops: dict = {}
        for x in r["methods"]:
            verb = x["method"].lower()
            if verb in ("head", "options"):
                continue
            op = ops.get(verb)
            if op is None:
                base = f"{tail}_{x.get('id') or verb}"
                name, n = base, 2
                while name in taken:
                    name, n = f"{base}_{n}", n + 1
                taken.add(name)
                op = ops[verb] = {
                    "operationId": name,
                    "x-server-method": x.get("id"),
                    "x-used-by": clients_of(used, x["method"], template),
                    "parameters": list(params),
                    "responses": {"default": {"description": "Réponse du serveur", "content": {}}},
                }
                if "/accounts/{" in template:
                    op["security"] = [{"clientToken": [], "identity": []}]
                elif template.startswith("/auth/"):
                    op["security"] = []
            for q in x["query"]:
                if not any(p["name"] == q["name"] and p["in"] == "query" for p in op["parameters"]):
                    t = q.get("type", "").removeprefix("xs:")
                    schema = {"int": {"type": "integer"}, "long": {"type": "integer"},
                              "boolean": {"type": "boolean"}}.get(t, {"type": "string"})
                    op["parameters"].append({"name": q["name"], "in": "query", "schema": schema})
            for p in x["produces"]:
                op["responses"]["default"]["content"][p] = {}
            if x["method"] in BODY_METHODS and x["consumes"]:
                body = op.setdefault("requestBody", {"content": {}})
                for c in x["consumes"]:
                    body["content"][c] = {}
        if ops:
            paths[template] = ops
    doc = {
        "openapi": "3.0.3",
        "info": {
            "title": "API Cyclocity (JCDecaux), relevé du serveur",
            "version": m["extracted"],
            "description": (
                "Généré par tool/api_reference/render_server.py depuis server_wadl.json, "
                "description WADL que le serveur rend à OPTIONS. Les corps ne sont pas "
                "décrits par le serveur : leurs schémas restent ouverts (docs/api.md §4.7)."
            ),
        },
        "servers": [{"url": "https://api.cyclocity.fr"}],
        "components": {
            "securitySchemes": {
                "clientToken": {"type": "apiKey", "in": "header", "name": "Authorization",
                                "description": "Taknv1 <jeton client> (docs/api.md §1.3)"},
                "identity": {"type": "apiKey", "in": "header", "name": "Identity",
                             "description": "access token Keycloak de l'usager (docs/api.md §2)"},
            }
        },
        "security": [{"clientToken": []}],
        "paths": paths,
    }
    return json.dumps(doc, indent=2, ensure_ascii=False) + "\n"


def main() -> None:
    args = sys.argv[1:]
    m = load("server_wadl.json")
    if args == ["doc"]:
        sys.stdout.write(render_doc(m))
    elif args == ["openapi"]:
        sys.stdout.write(render_openapi(m))
    elif args == ["--check"]:
        stale = [str(p) for p, text in ((DOC, render_doc(m)), (OPENAPI, render_openapi(m)))
                 if not p.exists() or p.read_text() != text]
        if stale:
            sys.exit("stale, render again: " + ", ".join(stale))
        print("up to date")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
