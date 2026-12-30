#!/usr/bin/env python3
"""Exporte la liste des jeux PSN joués (temps de jeu + trophées) dans une note Markdown.

Utilise les endpoints non officiels de l'app PlayStation, sans dépendance externe.

Jeton NPSSO (64 caractères), lu dans cet ordre :
  1. variable d'environnement PSN_NPSSO
  2. fichier ~/.config/psn/npsso
Pour l'obtenir : se connecter sur playstation.com, puis ouvrir
https://ca.account.sony.com/api/v1/ssocookie

Usage :
  python3 psn_games.py [-o jeux-psn.md] [--json brut.json]
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import re
import sys
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
from datetime import date, datetime
from pathlib import Path

AUTH_BASE = "https://ca.account.sony.com/api/authz/v3/oauth"
API_BASE = "https://m.np.playstation.com/api"
CLIENT_ID = "09515159-7237-4370-9b40-3806e67c0891"
CLIENT_SECRET = "ucPjka5tntB2KqsP"
REDIRECT_URI = "com.scee.psxandroid.scecompcall://redirect"
SCOPE = "psn:mobile.v2.core psn:clientapp"

PLATFORM_LABELS = {
    "ps5_native_game": "PS5",
    "ps4_game": "PS4",
    "pspc_game": "PC",
    "unknown": "?",
}


# --------------------------------------------------------------------------- auth

def read_npsso() -> str:
    token = os.environ.get("PSN_NPSSO", "").strip()
    if not token:
        path = Path.home() / ".config" / "psn" / "npsso"
        if path.exists():
            token = path.read_text().strip()
    if not token:
        sys.exit("Jeton NPSSO introuvable : définis PSN_NPSSO ou crée ~/.config/psn/npsso")
    # Accepte aussi le JSON brut renvoyé par /ssocookie
    if token.startswith("{"):
        token = json.loads(token)["npsso"]
    return token


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def get_access_token(npsso: str) -> str:
    params = urllib.parse.urlencode({
        "access_type": "offline",
        "client_id": CLIENT_ID,
        "redirect_uri": REDIRECT_URI,
        "response_type": "code",
        "scope": SCOPE,
    })
    req = urllib.request.Request(f"{AUTH_BASE}/authorize?{params}",
                                 headers={"Cookie": f"npsso={npsso}"})
    opener = urllib.request.build_opener(_NoRedirect)
    try:
        opener.open(req)
        sys.exit("Réponse inattendue de Sony (pas de redirection) : jeton NPSSO invalide ?")
    except urllib.error.HTTPError as e:
        location = e.headers.get("Location", "")
    code = urllib.parse.parse_qs(urllib.parse.urlparse(location).query).get("code", [None])[0]
    if not code:
        sys.exit("Échec d'authentification : le jeton NPSSO est probablement expiré, "
                 "récupère-en un nouveau.")

    basic = base64.b64encode(f"{CLIENT_ID}:{CLIENT_SECRET}".encode()).decode()
    body = urllib.parse.urlencode({
        "code": code,
        "redirect_uri": REDIRECT_URI,
        "grant_type": "authorization_code",
        "token_format": "jwt",
    }).encode()
    req = urllib.request.Request(f"{AUTH_BASE}/token", data=body, headers={
        "Authorization": f"Basic {basic}",
        "Content-Type": "application/x-www-form-urlencoded",
    })
    with urllib.request.urlopen(req) as resp:
        return json.load(resp)["access_token"]


# --------------------------------------------------------------------------- API

def api_get(token: str, path: str, params: dict) -> dict:
    url = f"{API_BASE}{path}?{urllib.parse.urlencode(params)}"
    req = urllib.request.Request(url, headers={
        "Authorization": f"Bearer {token}",
        "Accept-Language": "fr-FR",
    })
    with urllib.request.urlopen(req) as resp:
        return json.load(resp)


def fetch_played_titles(token: str) -> list[dict]:
    """Jeux PS4/PS5 avec temps de jeu."""
    titles, offset = [], 0
    while True:
        data = api_get(token, "/gamelist/v2/users/me/titles",
                       {"categories": "ps4_game,ps5_native_game,pspc_game",
                        "limit": 200, "offset": offset})
        titles += data.get("titles", [])
        offset = data.get("nextOffset")
        if not offset:
            return titles


def fetch_trophy_titles(token: str) -> list[dict]:
    """Tous les jeux avec trophées (PS3, Vita, PS4, PS5)."""
    titles, offset = [], 0
    while True:
        data = api_get(token, "/trophy/v1/users/me/trophyTitles",
                       {"limit": 800, "offset": offset})
        titles += data.get("trophyTitles", [])
        offset = data.get("nextOffset")
        if not offset:
            return titles


# --------------------------------------------------------------------------- fusion

def normalize(name: str) -> str:
    name = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode().lower()
    name = re.sub(r"\b(ps4|ps5|playstation ?[45])\b", "", name)
    name = re.sub(r"(trophies|trophees)$", "", name.strip())
    return re.sub(r"[^a-z0-9]", "", name)


def parse_duration(iso: str | None) -> int:
    """'PT12H34M56S' (ou P1DT2H…) -> secondes."""
    if not iso:
        return 0
    m = re.fullmatch(r"P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?)?", iso)
    if not m:
        return 0
    d, h, mi, s = (float(x) if x else 0 for x in m.groups())
    return int(d * 86400 + h * 3600 + mi * 60 + s)


def parse_date(value: str | None) -> date | None:
    if not value:
        return None
    return datetime.fromisoformat(value.replace("Z", "+00:00")).date()


def merge(played: list[dict], trophies: list[dict]) -> list[dict]:
    games: dict[str, dict] = {}

    for t in played:
        key = normalize(t["name"])
        g = games.setdefault(key, {
            "name": t["name"], "platforms": set(), "seconds": 0, "sessions": 0,
            "first": None, "last": None, "trophy": None,
        })
        g["platforms"].add(PLATFORM_LABELS.get(t.get("category", "unknown"), "?"))
        g["seconds"] += parse_duration(t.get("playDuration"))
        g["sessions"] += t.get("playCount") or 0
        for field, src, pick in (("first", "firstPlayedDateTime", min),
                                 ("last", "lastPlayedDateTime", max)):
            d = parse_date(t.get(src))
            if d:
                g[field] = pick(filter(None, [g[field], d]))

    for t in trophies:
        key = normalize(t["trophyTitleName"])
        g = games.get(key)
        if g is None:
            g = games[key] = {
                "name": t["trophyTitleName"], "platforms": set(), "seconds": 0,
                "sessions": 0, "first": None, "last": parse_date(t.get("lastUpdatedDateTime")),
                "trophy": None,
            }
        g["platforms"].update(p.replace("PSVITA", "Vita")
                              for p in t.get("trophyTitlePlatform", "").split(",") if p)
        # Garde la meilleure progression si plusieurs listes (versions PS4/PS5)
        if g["trophy"] is None or t.get("progress", 0) > g["trophy"]["progress"]:
            g["trophy"] = {
                "progress": t.get("progress", 0),
                "earned": t.get("earnedTrophies", {}),
                "defined": t.get("definedTrophies", {}),
            }

    return list(games.values())


# --------------------------------------------------------------------------- Markdown

def fmt_duration(seconds: int) -> str:
    if not seconds:
        return "–"
    h, m = divmod(seconds // 60, 60)
    return f"{h} h {m:02d}" if h else f"{m} min"


def fmt_date(d: date | None) -> str:
    return d.isoformat() if d else "–"


def fmt_trophies(t: dict | None) -> str:
    if not t:
        return "–"
    e = t["earned"]
    plat = " 🏆" if e.get("platinum") else ""
    total = sum(e.get(k, 0) for k in ("bronze", "silver", "gold", "platinum"))
    defined = sum(t["defined"].get(k, 0) for k in ("bronze", "silver", "gold", "platinum"))
    return f"{t['progress']} % ({total}/{defined}){plat}"


def to_markdown(games: list[dict]) -> str:
    platform_order = ["PS5", "PS4", "PC", "PS3", "Vita", "?"]
    games.sort(key=lambda g: g["seconds"], reverse=True)

    total_seconds = sum(g["seconds"] for g in games)
    platinums = sum(1 for g in games if g["trophy"] and g["trophy"]["earned"].get("platinum"))
    today = date.today().isoformat()

    lines = [
        "---",
        f"title: Jeux PlayStation",
        f"updated: {today}",
        "tags: [jeux-video, playstation]",
        "---",
        "",
        "# Jeux PlayStation",
        "",
        f"- **{len(games)}** jeux",
        f"- **{fmt_duration(total_seconds)}** de jeu enregistrées (PS4/PS5 uniquement)",
        f"- **{platinums}** platine(s)",
        "",
        f"_Généré le {today} depuis le PSN._",
        "",
    ]

    with_time = [g for g in games if g["seconds"]]
    without_time = sorted((g for g in games if not g["seconds"]),
                          key=lambda g: g["last"] or date.min, reverse=True)

    def row(g: dict, cols: list[str]) -> str:
        plats = ", ".join(sorted(g["platforms"], key=lambda p: platform_order.index(p)
                                 if p in platform_order else 99))
        name = g["name"].replace("|", "\\|")
        values = {
            "Jeu": name, "Plateforme": plats, "Temps": fmt_duration(g["seconds"]),
            "Sessions": str(g["sessions"] or "–"), "Première": fmt_date(g["first"]),
            "Dernière": fmt_date(g["last"]), "Trophées": fmt_trophies(g["trophy"]),
        }
        return "| " + " | ".join(values[c] for c in cols) + " |"

    def table(title: str, rows: list[dict], cols: list[str]) -> None:
        if not rows:
            return
        lines.extend([f"## {title} ({len(rows)})", "",
                      "| " + " | ".join(cols) + " |",
                      "|" + "|".join("---" for _ in cols) + "|"])
        lines.extend(row(g, cols) for g in rows)
        lines.append("")

    table("Jeux avec temps de jeu", with_time,
          ["Jeu", "Plateforme", "Temps", "Sessions", "Première", "Dernière", "Trophées"])
    table("Autres jeux (trophées uniquement)", without_time,
          ["Jeu", "Plateforme", "Dernière", "Trophées"])

    return "\n".join(lines)


# --------------------------------------------------------------------------- main

def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("-o", "--output", default="jeux-psn.md", help="note Markdown à écrire")
    ap.add_argument("--json", help="sauvegarde aussi les réponses brutes de l'API")
    ap.add_argument("--from-json", help="(test) génère la note depuis un JSON brut sans appeler l'API")
    args = ap.parse_args()

    if args.from_json:
        raw = json.loads(Path(args.from_json).read_text())
    else:
        token = get_access_token(read_npsso())
        raw = {"played": fetch_played_titles(token), "trophies": fetch_trophy_titles(token)}
        print(f"{len(raw['played'])} jeux avec temps de jeu, "
              f"{len(raw['trophies'])} listes de trophées récupérés.")
        if args.json:
            Path(args.json).write_text(json.dumps(raw, ensure_ascii=False, indent=2))

    games = merge(raw["played"], raw["trophies"])
    Path(args.output).write_text(to_markdown(games), encoding="utf-8")
    print(f"Note écrite : {Path(args.output).resolve()}")


if __name__ == "__main__":
    main()
