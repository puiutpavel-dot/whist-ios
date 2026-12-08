#!/usr/bin/env python3
"""Generează Sources/Localizable.xcstrings (7 limbi) din tools/strings_base.json plus textele de mai jos.
Ordinea limbilor: ro, en, de, fr, it, es, hu. Rulare: python3 tools/strings.py"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
LANGS = ["ro", "en", "de", "fr", "it", "es", "hu"]

S = {k: tuple(v) for k, v in json.load(open(os.path.join(HERE, "strings_base.json"), encoding="utf-8")).items()}


def swap(key, pairs):
    """Înlocuiește o bucată din textul fiecărei limbi (și verifică că bucata chiar era acolo)."""
    assert all(old in text for (old, _), text in zip(pairs, S[key])), key
    S[key] = tuple(text.replace(old, new) for (old, new), text in zip(pairs, S[key]))


# deblocarea merge înapoi în timp, nu sunt toate edițiile deschise
swap("wb.r.end.x", (
    ("toate edițiile sunt deschise de la început.", "edițiile se deschid înapoi în timp, de la 2026 spre 1930, când câștigi finala."),
    ("all editions are open from the start.", "editions unlock backwards in time, from 2026 to 1930, when you win the final."),
    ("alle Turniere sind von Anfang an offen.", "die Turniere öffnen sich rückwärts in der Zeit, von 2026 bis 1930, sobald du das Finale gewinnst."),
    ("toutes les éditions sont ouvertes dès le départ.", "les éditions se débloquent en remontant le temps, de 2026 à 1930, quand vous gagnez la finale."),
    ("tutte le edizioni sono aperte fin dall'inizio.", "le edizioni si sbloccano andando indietro nel tempo, dal 2026 al 1930, quando vinci la finale."),
    ("todas las ediciones están abiertas desde el principio.", "las ediciones se desbloquean hacia atrás en el tiempo, de 2026 a 1930, cuando ganas la final."),
    ("minden torna kezdettől elérhető.", "a tornák időben visszafelé nyílnak meg, 2026-tól 1930-ig, ha megnyered a döntőt."),
))
# sursa datelor: acum și marcatorii
swap("wb.r.data.x", (
    ("Rezultatele și minutele golurilor din 1930–2022", "Rezultatele, minutele golurilor și marcatorii din 1930–2022"),
    ("Results and goal minutes for 1930–2022", "Results, goal minutes and scorers for 1930–2022"),
    ("Ergebnisse und Torminuten 1930–2022", "Ergebnisse, Torminuten und Torschützen 1930–2022"),
    ("Résultats et minutes des buts 1930–2022", "Résultats, minutes des buts et buteurs 1930–2022"),
    ("Risultati e minuti dei gol 1930–2022", "Risultati, minuti dei gol e marcatori 1930–2022"),
    ("Resultados y minutos de los goles 1930–2022", "Resultados, minutos de los goles y goleadores 1930–2022"),
    ("Eredmények és gólpercek 1930–2022", "Eredmények, gólpercek és gólszerzők 1930–2022"),
))

S.update({
    "wb.menu.tagline": (
        "Peste 1.000 de meciuri adevărate, de la 2026 înapoi până în 1930.",
        "Over 1,000 real matches, from 2026 all the way back to 1930.",
        "Über 1.000 echte Spiele, von 2026 zurück bis 1930.",
        "Plus de 1 000 vrais matchs, de 2026 jusqu'à 1930.",
        "Oltre 1.000 partite vere, dal 2026 indietro fino al 1930.",
        "Más de 1.000 partidos reales, de 2026 hacia atrás hasta 1930.",
        "Több mint 1000 valódi meccs, 2026-tól vissza 1930-ig."),
    "wb.menu.back": (
        "Călătorești înapoi în timp: câștigă finala unei ediții ca să o deschizi pe cea dinaintea ei.",
        "You travel back in time: win an edition's final to unlock the one before it.",
        "Du reist in der Zeit zurück: Gewinne das Finale eines Turniers, um das davor freizuschalten.",
        "Vous remontez le temps : gagnez la finale d'une édition pour débloquer la précédente.",
        "Viaggi indietro nel tempo: vinci la finale di un'edizione per sbloccare quella precedente.",
        "Viajas atrás en el tiempo: gana la final de una edición para desbloquear la anterior.",
        "Visszafelé utazol az időben: nyerd meg egy torna döntőjét, hogy megnyíljon az előző."),
    "wb.stat.editions": ("Ediții încheiate", "Editions completed", "Turniere geschafft", "Éditions terminées", "Edizioni completate", "Ediciones completadas", "Befejezett tornák"),
    "wb.goal.og": ("%@ (autogol)", "%@ (own goal)", "%@ (Eigentor)", "%@ (csc)", "%@ (aut.)", "%@ (p.p.)", "%@ (öngól)"),
    "wb.goal.pen": ("%@ (pen.)", "%@ (pen.)", "%@ (Elfm.)", "%@ (s.p.)", "%@ (rig.)", "%@ (pen.)", "%@ (11-es)"),
    "wd.title": ("Meciul zilei", "Match of the day", "Spiel des Tages", "Match du jour", "Partita del giorno", "Partido del día", "A nap meccse"),
    "wd.play": ("Joacă meciul zilei", "Play today's match", "Heutiges Spiel starten", "Jouer le match du jour", "Gioca la partita di oggi", "Jugar el partido de hoy", "Mai meccs indítása"),
    "wd.done": (
        "Câștigat azi. Revino mâine pentru alt meci.",
        "Won today. Come back tomorrow for another match.",
        "Heute gewonnen. Morgen wartet ein neues Spiel.",
        "Gagné aujourd'hui. Revenez demain pour un autre match.",
        "Vinta oggi. Torna domani per un'altra partita.",
        "Ganado hoy. Vuelve mañana para otro partido.",
        "Ma megnyerted. Holnap új meccs vár."),
    "wd.streak": ("Zile la rând: %ld", "Day streak: %ld", "Tage in Folge: %ld", "Jours d'affilée : %ld", "Giorni di fila: %ld", "Días seguidos: %ld", "Sorozat: %ld nap"),
    "wd.back": ("Înapoi", "Back", "Zurück", "Retour", "Indietro", "Volver", "Vissza"),
    "wb.r.daily.t": ("Meciul zilei", "Match of the day", "Spiel des Tages", "Match du jour", "Partita del giorno", "Partido del día", "A nap meccse"),
    "wb.r.daily.x": (
        "În fiecare zi primești un meci ales din toate edițiile, pe care îl poți juca indiferent unde ai ajuns. Dacă îl câștigi zi de zi, îți crește seria.",
        "Every day you get one match picked from all editions, playable wherever you are in the journey. Win it day after day to grow your streak.",
        "Jeden Tag gibt es ein Spiel aus allen Turnieren, das du unabhängig von deinem Fortschritt spielen kannst. Gewinnst du Tag für Tag, wächst deine Serie.",
        "Chaque jour, un match choisi parmi toutes les éditions, jouable où que vous en soyez. Gagnez-le jour après jour pour allonger votre série.",
        "Ogni giorno ricevi una partita scelta fra tutte le edizioni, giocabile ovunque tu sia arrivato. Vincila giorno dopo giorno per allungare la serie.",
        "Cada día recibes un partido elegido entre todas las ediciones, jugable estés donde estés. Gánalo día tras día para alargar tu racha.",
        "Minden nap kapsz egy meccset az összes tornából, amelyet bárhol tartasz is, lejátszhatsz. Ha napról napra megnyered, nő a sorozatod."),
})

out = {"sourceLanguage": "en", "strings": {}, "version": "1.0"}
for key in sorted(S):
    assert len(S[key]) == len(LANGS), key
    out["strings"][key] = {"extractionState": "manual", "localizations": {
        lang: {"stringUnit": {"state": "translated", "value": text}} for lang, text in zip(LANGS, S[key])}}
dest = os.path.join(HERE, "..", "Sources", "Localizable.xcstrings")
with open(dest, "w", encoding="utf-8") as f:
    json.dump(out, f, ensure_ascii=False, indent=2, sort_keys=True)
    f.write("\n")
print(f"{len(S)} texte × {len(LANGS)} limbi → {os.path.normpath(dest)}")
