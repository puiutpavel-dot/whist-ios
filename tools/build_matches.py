#!/usr/bin/env python3
"""Generează Sources/WallMatchData.swift: toate meciurile turneelor finale 1930–2026, în ordine cronologică,
cu scorul, minutele golurilor și marcatorii, pentru „Football Wall Breaker”.

Surse:
  • 1930–2022: Fjelstul World Cup Database, © 2023 Joshua C. Fjelstul, Ph.D., licență CC-BY-SA 4.0
    https://www.github.com/jfjelstul/worldcup  (data-csv/matches.csv și data-csv/goals.csv)
  • 2026: openfootball/worldcup.json (domeniu public)

Modificări față de surse: doar turneele masculine; pentru fiecare meci se păstrează anul, faza, grupa, echipele
(coduri de țară ISO sau coduri proprii pentru echipele istorice), scorul, prelungirile, loviturile de departajare
și, pentru fiecare gol, minutul și numele marcatorului. Fișierul generat se distribuie tot sub CC-BY-SA 4.0.

Rulare:
  git clone --depth 1 https://github.com/jfjelstul/worldcup /tmp/worldcup
  python3 tools/build_matches.py /tmp/worldcup/data-csv /cale/openfootball_wc2026.json
"""
import csv
import json
import os
import re
import sys

ISO2 = {
    "AGO": "AO", "ARE": "AE", "ARG": "AR", "AUS": "AU", "AUT": "AT", "BEL": "BE", "BGR": "BG", "BIH": "BA", "BOL": "BO",
    "BRA": "BR", "CAN": "CA", "CHE": "CH", "CHL": "CL", "CHN": "CN", "CIV": "CI", "CMR": "CM", "COL": "CO", "CRI": "CR",
    "CUB": "CU", "CZE": "CZ", "DEU": "DE", "DNK": "DK", "DZA": "DZ", "ECU": "EC", "EGY": "EG", "ESP": "ES", "FRA": "FR",
    "GHA": "GH", "GRC": "GR", "HND": "HN", "HRV": "HR", "HTI": "HT", "HUN": "HU", "IRL": "IE", "IRN": "IR", "IRQ": "IQ",
    "ISL": "IS", "ISR": "IL", "ITA": "IT", "JAM": "JM", "JPN": "JP", "KOR": "KR", "KWT": "KW", "MAR": "MA", "MEX": "MX",
    "NGA": "NG", "NLD": "NL", "NOR": "NO", "NZL": "NZ", "PAN": "PA", "PER": "PE", "POL": "PL", "PRK": "KP", "PRT": "PT",
    "PRY": "PY", "QAT": "QA", "ROU": "RO", "RUS": "RU", "SAU": "SA", "SEN": "SN", "SLV": "SV", "SRB": "RS", "SVK": "SK",
    "SVN": "SI", "SWE": "SE", "TGO": "TG", "TTO": "TT", "TUN": "TN", "TUR": "TR", "UKR": "UA", "URY": "UY", "USA": "US",
    "ZAF": "ZA",
}
# Echipe fără cod de țară actual: cod propriu din trei litere, cu nume și emblemă tratate separat în aplicație.
SPECIAL = {
    "England": "ENG", "Scotland": "SCO", "Wales": "WAL", "Northern Ireland": "NIR", "West Germany": "FRG",
    "East Germany": "GDR", "Czechoslovakia": "TCH", "Soviet Union": "URS", "Yugoslavia": "YUG", "Zaire": "ZAI",
    "Dutch East Indies": "DEI", "Serbia and Montenegro": "SCG",
}
NAMES_2026 = {
    "Algeria": "DZ", "Argentina": "AR", "Australia": "AU", "Austria": "AT", "Belgium": "BE", "Bosnia & Herzegovina": "BA",
    "Brazil": "BR", "Canada": "CA", "Cape Verde": "CV", "Colombia": "CO", "Croatia": "HR", "Curaçao": "CW",
    "Czech Republic": "CZ", "DR Congo": "CD", "Ecuador": "EC", "Egypt": "EG", "England": "ENG", "France": "FR",
    "Germany": "DE", "Ghana": "GH", "Haiti": "HT", "Iran": "IR", "Iraq": "IQ", "Ivory Coast": "CI", "Japan": "JP",
    "Jordan": "JO", "Mexico": "MX", "Morocco": "MA", "Netherlands": "NL", "New Zealand": "NZ", "Norway": "NO",
    "Panama": "PA", "Paraguay": "PY", "Portugal": "PT", "Qatar": "QA", "Saudi Arabia": "SA", "Scotland": "SCO",
    "Senegal": "SN", "South Africa": "ZA", "South Korea": "KR", "Spain": "ES", "Sweden": "SE", "Switzerland": "CH",
    "Tunisia": "TN", "Turkey": "TR", "USA": "US", "Uruguay": "UY", "Uzbekistan": "UZ",
}
STAGE = {
    "group stage": "G", "second group stage": "G2", "final round": "FR", "round of 16": "R16",
    "quarter-finals": "QF", "semi-finals": "SF", "third-place match": "P3", "final": "F",
}
STAGE_2026 = {
    "Round of 32": "R32", "Round of 16": "R16", "Quarter-final": "QF", "Semi-final": "SF",
    "Match for third place": "P3", "Final": "F",
}


def team(code, name):
    if name in SPECIAL:
        return SPECIAL[name]
    if code not in ISO2:
        sys.exit(f"echipă fără cod: {code} {name}")
    return ISO2[code]


def classic(src):
    matches = [r for r in csv.DictReader(open(os.path.join(src, "matches.csv"), encoding="utf-8"))
               if "Men's" in r["tournament_name"]]
    goals = {}
    for g in csv.DictReader(open(os.path.join(src, "goals.csv"), encoding="utf-8")):
        if "Men's" not in g["tournament_name"]:
            continue
        given = "" if g["given_name"] in ("not applicable", "NA") else g["given_name"]
        goals.setdefault(g["match_id"], []).append(
            (int(g["minute_regulation"]), int(g["minute_stoppage"]), "h" if g["home_team"] == "1" else "a",
             clean(f"{given} {g['family_name']}"), ("o" if g["own_goal"] == "1" else "") + ("p" if g["penalty"] == "1" else "")))
    out = []
    matches.sort(key=lambda r: (r["match_date"], r["match_time"], r["match_id"]))
    for r in matches:
        gs = sorted(goals.get(r["match_id"], []))
        hs, as_ = int(r["home_team_score"]), int(r["away_team_score"])
        if (sum(g[2] == "h" for g in gs), sum(g[2] == "a" for g in gs)) != (hs, as_):
            sys.exit(f"golurile nu se potrivesc cu scorul: {r['match_id']}")
        pens = r["penalty_shootout"] == "1"
        extra = 2 if pens else (1 if r["extra_time"] == "1" else 0)
        group = r["group_name"].replace("Group ", "") if r["group_stage"] == "1" else ""
        if group in ("not applicable", "NA"):
            group = ""
        stage = STAGE[r["stage_name"]] + ("*" if r["replay"] == "1" else "")
        out.append((
            int(r["match_date"][:4]), stage, group,
            team(r["home_team_code"], r["home_team_name"]), team(r["away_team_code"], r["away_team_name"]),
            hs, as_, extra,
            f"{r['home_team_score_penalties']}-{r['away_team_score_penalties']}" if pens else "",
            ";".join(goal(g) for g in gs),
        ))
    return out


def clean(name):
    """Numele marcatorului, fără caracterele folosite ca separatori în fișier."""
    return re.sub(r"[|;,\n\"\\]", " ", name).strip().replace("  ", " ")


def goal(g):
    """minut,h|a,nume,semne (o = autogol, p = penalty)"""
    return f"{g[0]},{g[2]},{g[3]},{g[4]}"


def minute(text):
    m = re.match(r"(\d+)(?:\+(\d+))?", str(text))
    return int(m.group(1)), int(m.group(2) or 0)


def modern(path):
    data = json.load(open(path, encoding="utf-8"))["matches"]

    def when(m):
        t = re.match(r"(\d+):(\d+) UTC([+-]\d+)", m["time"])
        return (m["date"], int(t.group(1)) - int(t.group(3)), int(t.group(2)))

    out = []
    for m in sorted(data, key=when):
        score = m["score"]
        hs, as_ = score.get("et") or score["ft"]
        def one(g, side):
            flags = ("o" if g.get("owngoal") else "") + ("p" if g.get("penalty") else "")
            return minute(g["minute"]) + (side, clean(g.get("name", "")), flags)

        gs = sorted([one(g, "h") for g in m.get("goals1", [])] + [one(g, "a") for g in m.get("goals2", [])])
        if (sum(g[2] == "h" for g in gs), sum(g[2] == "a" for g in gs)) != (hs, as_):
            sys.exit(f"2026: golurile nu se potrivesc cu scorul: {m['team1']} – {m['team2']}")
        pens = score.get("p")
        extra = 2 if pens else (1 if "et" in score else 0)
        # sursa notează uneori golurile din prelungirile reprizei cu minutul trecut de 90 („92”): le ținem în minutul 90
        limit = 120 if extra else 90
        gs = [(min(g[0], limit),) + g[1:] for g in gs]
        knockout = m["round"] in STAGE_2026
        out.append((
            2026, STAGE_2026[m["round"]] if knockout else "G", "" if knockout else m["group"].replace("Group ", ""),
            NAMES_2026[m["team1"]], NAMES_2026[m["team2"]], hs, as_, extra,
            f"{pens[0]}-{pens[1]}" if pens else "",
            ";".join(goal(g) for g in gs),
        ))
    return out


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    rows = classic(sys.argv[1]) + modern(sys.argv[2])
    years = sorted({r[0] for r in rows})
    lines = ["|".join(str(x) for x in r) for r in rows]
    dest = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Sources", "WallMatchData.swift")
    with open(dest, "w", encoding="utf-8") as f:
        f.write("// Generat de tools/build_matches.py — nu edita de mână.\n")
        f.write("// Surse: Fjelstul World Cup Database, © 2023 Joshua C. Fjelstul, Ph.D., CC-BY-SA 4.0\n")
        f.write("// (https://www.github.com/jfjelstul/worldcup); 2026: openfootball/worldcup.json (domeniu public).\n")
        f.write("// Modificări: selecție de câmpuri, coduri de echipă, ordine cronologică. Acest fișier de date: CC-BY-SA 4.0.\n\n")
        f.write("enum WallMatchData {\n")
        f.write(f"    static let count = {len(rows)}\n")
        f.write("    /// an|fază|grupă|gazde|oaspeți|goluri gazde|goluri oaspeți|0 normal, 1 prelungiri, 2 penalty-uri|penalty-uri|goluri: minut,h|a,marcator,semne (o autogol, p penalty) despărțite prin ;\n")
        f.write('    static let raw = """\n')
        f.write("\n".join(lines))
        f.write('\n"""\n}\n')
    print(f"{len(rows)} meciuri, {len(years)} ediții ({years[0]}–{years[-1]}) → {os.path.normpath(dest)}")
    per = {y: sum(1 for r in rows if r[0] == y) for y in years}
    print(per, flush=True)


if __name__ == "__main__":
    main()
