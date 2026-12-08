#!/usr/bin/env python3
"""Scrie textele din App Store (fastlane/metadata) în cele 7 limbi și verifică limitele Apple.
Rulare: python3 tools/listing.py"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
META = os.path.join(HERE, "..", "fastlane", "metadata")
SITE = "https://puiutpavel-dot.github.io/wall-breaker-ios/"

T = {
    "ro": {
        "name": "Sparge Zidul – Fotbal",
        "subtitle": "1.068 meciuri, 2026 → 1930",
        "keywords": "fotbal,caramizi,mingi,arcade,istorie,scoruri,steaguri,goluri,finala,nationale,puzzle,zilnic,meciuri",
        "promo": "Fiecare nivel e un meci adevărat: spargi zidul și vezi cum apar scorul și marcatorii. Pornești din 2026 și mergi înapoi până în 1930.",
        "description": """Sparge Zidul transformă istoria fotbalului într-un joc arcade. Fiecare nivel e un meci adevărat din turneele finale din 1930 până în 2026. Țintești, lansezi o salvă de mingi și spargi zidul de cărămizi numerotate, iar pe măsură ce zidul cade, timpul de joc trece și golurile adevărate apar pe tabelă.

CUM SE JOACĂ
• Tragi cu degetul ca să țintești și îl ridici ca să lansezi. Toate mingile merg pe același drum.
• Fiecare lovitură scade numărul de pe cărămidă. După fiecare salvă, zidul coboară un rând.
• Cercurile aurii +1 îți dau mingi în plus. Pierzi dacă o cărămidă atinge linia roșie.

1.068 DE MECIURI ADEVĂRATE
• Cele două echipe cu steagurile lor, scorul minut cu minut și numele fiecărui marcator.
• Scorul final îl afli abia când ai spart tot zidul.
• Meciurile de grupă sunt scurte; fazele eliminatorii și finalele sunt mai grele.

ÎNAPOI ÎN TIMP
• Pornești din 2026. Câștigi finala unei ediții și se deschide cea dinaintea ei, până în 1930.
• Până la trei stele pentru fiecare meci.

MECIUL ZILEI
• Un meci în fiecare zi, ales din orice ediție, pe care îl poți juca indiferent unde ai ajuns.
• Câștigă zi de zi ca să-ți crească seria.

FĂRĂ RECLAME, FĂRĂ CUMPĂRĂTURI
• Gratuit, fără internet, fără cont. Aplicația nu colectează date.

Sursele datelor despre meciuri sunt menționate în aplicație. Aplicația nu este afiliată cu nicio organizație sau competiție de fotbal și nu este susținută de vreuna.""",
    },
    "en-US": {
        "name": "Football Wall Breaker",
        "subtitle": "1,068 matches, 2026 to 1930",
        "keywords": "soccer,brick,breaker,balls,arcade,history,scores,flags,goals,finals,national,teams,puzzle,daily",
        "promo": "Every level is a real match: break the wall and watch the score and scorers unfold. Start in 2026 and travel back to 1930.",
        "description": """Football Wall Breaker turns football history into an arcade game. Every level is a real match from the finals tournaments of 1930 to 2026. Aim, launch a volley of balls and break the wall of numbered bricks. As the wall comes down, the match clock runs and the real goals appear on the scoreboard.

HOW IT PLAYS
• Drag to aim, lift your finger to launch. All the balls follow the same path.
• Each hit lowers a brick's number. After every volley the wall moves down one row.
• Gold +1 rings give you extra balls. You lose if a brick reaches the red line.

1,068 REAL MATCHES
• Both teams with their flags, the score minute by minute and the name of every scorer.
• The final score is revealed only when the whole wall is down.
• Group matches are short; knockout rounds and finals are tougher.

BACK IN TIME
• You start in 2026. Win an edition's final to unlock the one before it, all the way back to 1930.
• Up to three stars for every match.

MATCH OF THE DAY
• One match every day, picked from any edition, playable wherever you are in the journey.
• Win day after day to grow your streak.

NO ADS, NO PURCHASES
• Free, offline, no account. The app collects no data.

Match data sources are credited in the app. The app is not affiliated with or endorsed by any football organisation or competition.""",
    },
    "de-DE": {
        "name": "Football Wall Breaker",
        "subtitle": "1.068 Spiele, 2026 bis 1930",
        "keywords": "fussball,steine,brecher,bälle,arcade,geschichte,ergebnisse,flaggen,tore,finale,nationalteams,puzzle",
        "promo": "Jedes Level ist ein echtes Spiel: Brich die Mauer und sieh Spielstand und Torschützen entstehen. Start 2026, Ziel 1930.",
        "description": """Football Wall Breaker macht Fußballgeschichte zum Arcade-Spiel. Jedes Level ist ein echtes Spiel aus den Endrunden von 1930 bis 2026. Zielen, eine Salve Bälle abschießen und die Mauer aus nummerierten Steinen brechen. Während die Mauer fällt, läuft die Spieluhr, und die echten Tore erscheinen auf der Anzeigetafel.

SO WIRD GESPIELT
• Ziehen zum Zielen, loslassen zum Schießen. Alle Bälle fliegen denselben Weg.
• Jeder Treffer senkt die Zahl auf dem Stein. Nach jeder Salve rückt die Mauer eine Reihe tiefer.
• Goldene +1-Ringe bringen zusätzliche Bälle. Erreicht ein Stein die rote Linie, ist das Spiel verloren.

1.068 ECHTE SPIELE
• Beide Teams mit ihren Flaggen, der Spielstand Minute für Minute und der Name jedes Torschützen.
• Das Endergebnis siehst du erst, wenn die ganze Mauer weg ist.
• Gruppenspiele sind kurz; K.-o.-Runden und Finals sind härter.

ZURÜCK IN DER ZEIT
• Du startest 2026. Gewinne das Finale eines Turniers, um das davor freizuschalten, bis zurück nach 1930.
• Bis zu drei Sterne pro Spiel.

SPIEL DES TAGES
• Jeden Tag ein Spiel aus irgendeinem Turnier, spielbar unabhängig von deinem Fortschritt.
• Gewinne Tag für Tag, damit deine Serie wächst.

KEINE WERBUNG, KEINE KÄUFE
• Kostenlos, offline, ohne Konto. Die App sammelt keine Daten.

Die Quellen der Spieldaten sind in der App genannt. Die App steht in keiner Verbindung zu einer Fußballorganisation oder einem Wettbewerb und wird von keiner unterstützt.""",
    },
    "fr-FR": {
        "name": "Football Wall Breaker",
        "subtitle": "1 068 matchs, de 2026 à 1930",
        "keywords": "foot,briques,casse,ballons,arcade,histoire,scores,drapeaux,buts,finale,sélections,puzzle,quotidien",
        "promo": "Chaque niveau est un vrai match : cassez le mur et voyez le score et les buteurs apparaître. Départ en 2026, retour jusqu'en 1930.",
        "description": """Football Wall Breaker transforme l'histoire du football en jeu d'arcade. Chaque niveau est un vrai match des phases finales de 1930 à 2026. Visez, lancez une salve de ballons et cassez le mur de briques numérotées. À mesure que le mur tombe, le chrono avance et les vrais buts s'affichent au tableau.

COMMENT JOUER
• Faites glisser pour viser, relâchez pour lancer. Tous les ballons suivent la même trajectoire.
• Chaque coup fait baisser le nombre de la brique. Après chaque salve, le mur descend d'un rang.
• Les anneaux dorés +1 donnent des ballons en plus. Vous perdez si une brique atteint la ligne rouge.

1 068 VRAIS MATCHS
• Les deux équipes avec leurs drapeaux, le score minute par minute et le nom de chaque buteur.
• Le score final n'apparaît qu'une fois tout le mur brisé.
• Les matchs de groupe sont courts ; les tours à élimination et les finales sont plus durs.

RETOUR DANS LE TEMPS
• Vous commencez en 2026. Gagnez la finale d'une édition pour débloquer la précédente, jusqu'en 1930.
• Jusqu'à trois étoiles par match.

MATCH DU JOUR
• Un match chaque jour, choisi dans n'importe quelle édition, jouable où que vous en soyez.
• Gagnez jour après jour pour allonger votre série.

SANS PUB, SANS ACHATS
• Gratuit, hors ligne, sans compte. L'application ne collecte aucune donnée.

Les sources des données de match sont citées dans l'application. L'application n'est affiliée à aucune organisation ou compétition de football et n'est soutenue par aucune.""",
    },
    "it": {
        "name": "Football Wall Breaker",
        "subtitle": "1.068 partite: 2026 → 1930",
        "keywords": "calcio,mattoni,palloni,arcade,storia,risultati,bandiere,gol,finale,nazionali,puzzle,giornaliero",
        "promo": "Ogni livello è una partita vera: abbatti il muro e guarda comparire punteggio e marcatori. Si parte dal 2026 e si torna al 1930.",
        "description": """Football Wall Breaker trasforma la storia del calcio in un gioco arcade. Ogni livello è una partita vera delle fasi finali dal 1930 al 2026. Mira, lancia una raffica di palloni e abbatti il muro di mattoni numerati. Mentre il muro cade, il cronometro avanza e i gol veri compaiono sul tabellone.

COME SI GIOCA
• Trascina per mirare, solleva il dito per lanciare. Tutti i palloni seguono la stessa traiettoria.
• Ogni colpo abbassa il numero del mattone. Dopo ogni raffica il muro scende di una fila.
• Gli anelli dorati +1 danno palloni in più. Perdi se un mattone raggiunge la linea rossa.

1.068 PARTITE VERE
• Le due squadre con le loro bandiere, il punteggio minuto per minuto e il nome di ogni marcatore.
• Il risultato finale compare solo quando tutto il muro è abbattuto.
• Le partite dei gironi sono brevi; eliminazione diretta e finali sono più dure.

INDIETRO NEL TEMPO
• Parti dal 2026. Vinci la finale di un'edizione per sbloccare quella precedente, fino al 1930.
• Fino a tre stelle per ogni partita.

PARTITA DEL GIORNO
• Una partita al giorno, scelta da qualsiasi edizione, giocabile ovunque tu sia arrivato.
• Vinci giorno dopo giorno per allungare la serie.

NIENTE PUBBLICITÀ, NIENTE ACQUISTI
• Gratis, offline, senza account. L'app non raccoglie dati.

Le fonti dei dati sulle partite sono indicate nell'app. L'app non è affiliata né sostenuta da alcuna organizzazione o competizione calcistica.""",
    },
    "es-ES": {
        "name": "Football Wall Breaker",
        "subtitle": "1.068 partidos, de 2026 a 1930",
        "keywords": "fútbol,ladrillos,balones,arcade,historia,resultados,banderas,goles,final,selecciones,puzzle,diario",
        "promo": "Cada nivel es un partido real: rompe el muro y mira cómo aparecen el marcador y los goleadores. Empiezas en 2026 y vuelves hasta 1930.",
        "description": """Football Wall Breaker convierte la historia del fútbol en un juego arcade. Cada nivel es un partido real de las fases finales de 1930 a 2026. Apunta, lanza una ráfaga de balones y rompe el muro de ladrillos numerados. A medida que cae el muro, el reloj avanza y los goles reales aparecen en el marcador.

CÓMO SE JUEGA
• Arrastra para apuntar y suelta para lanzar. Todos los balones siguen el mismo camino.
• Cada golpe baja el número del ladrillo. Tras cada ráfaga el muro baja una fila.
• Los anillos dorados +1 dan balones extra. Pierdes si un ladrillo llega a la línea roja.

1.068 PARTIDOS REALES
• Los dos equipos con sus banderas, el marcador minuto a minuto y el nombre de cada goleador.
• El resultado final solo aparece cuando has roto todo el muro.
• Los partidos de grupo son cortos; las eliminatorias y las finales son más duras.

ATRÁS EN EL TIEMPO
• Empiezas en 2026. Gana la final de una edición para desbloquear la anterior, hasta 1930.
• Hasta tres estrellas por partido.

PARTIDO DEL DÍA
• Un partido cada día, elegido de cualquier edición, jugable estés donde estés.
• Gana día tras día para alargar tu racha.

SIN ANUNCIOS, SIN COMPRAS
• Gratis, sin conexión, sin cuenta. La app no recopila datos.

Las fuentes de los datos de los partidos se citan en la app. La app no está afiliada a ninguna organización o competición de fútbol ni cuenta con su respaldo.""",
    },
    "hu": {
        "name": "Football Wall Breaker",
        "subtitle": "1068 meccs, 2026-tól 1930-ig",
        "keywords": "foci,tégla,labda,arcade,történelem,eredmények,zászlók,gólok,döntő,válogatott,puzzle,napi",
        "promo": "Minden pálya egy valódi meccs: törd át a falat, és nézd, ahogy alakul az eredmény és a gólszerzők sora. 2026-ból indulsz, 1930-ig jutsz vissza.",
        "description": """A Football Wall Breaker arcade játékká változtatja a futball történetét. Minden pálya egy valódi mérkőzés az 1930 és 2026 közötti döntő tornákról. Célozz, lőj ki egy sorozat labdát, és törd át a számozott téglákból álló falat. Ahogy a fal omlik, telik a játékidő, és a valódi gólok megjelennek az eredményjelzőn.

HOGYAN KELL JÁTSZANI
• Húzással célzol, elengedéssel lősz. Minden labda ugyanazon az úton halad.
• Minden találat csökkenti a téglán lévő számot. Minden sorozat után a fal egy sorral lejjebb kerül.
• Az arany +1 karikák extra labdát adnak. Veszítesz, ha egy tégla eléri a piros vonalat.

1068 VALÓDI MECCS
• A két csapat a zászlójával, az eredmény percről percre és minden gólszerző neve.
• A végeredményt csak akkor látod, ha az egész falat áttörted.
• A csoportmeccsek rövidek; a kieséses körök és a döntők nehezebbek.

VISSZA AZ IDŐBEN
• 2026-ban kezdesz. Nyerd meg egy torna döntőjét, hogy megnyíljon az előző, egészen 1930-ig.
• Meccsenként legfeljebb három csillag.

A NAP MECCSE
• Minden nap egy meccs bármelyik tornáról, amelyet bárhol tartasz is, lejátszhatsz.
• Nyerj napról napra, hogy nőjön a sorozatod.

REKLÁM ÉS VÁSÁRLÁS NÉLKÜL
• Ingyenes, offline, fiók nélkül. Az alkalmazás nem gyűjt adatot.

A mérkőzésadatok forrásai az alkalmazásban szerepelnek. Az alkalmazás nem áll kapcsolatban egyetlen futballszervezettel vagy versennyel sem, és egyik sem támogatja.""",
    },
}

NOTES = """Football Wall Breaker is an offline, single-player arcade game: the player drags to aim and launches a volley of balls at a wall of numbered bricks; each hit lowers a brick's number, and after every volley the wall moves down one row.

Each level is one historical football match from the finals tournaments of 1930 to 2026 (1,068 in total). The screen shows the two national teams with their flags and the real score and goal scorers, which appear as the wall is broken. No official names, logos, emblems or imagery of any competition or organisation are used; team names are country names provided by the system. Match data comes from the Fjelstul World Cup Database (CC-BY-SA 4.0) and openfootball (public domain), both credited in the game's rules.

There are no purchases, ads, accounts, bets or money of any kind. Nothing is wagered. All data (stars per match, daily streak) is stored on the device only; the app collects no user data and makes no network requests.

How to test: on the main screen tap "Play the match". Drag on the pitch toward the bricks and lift your finger to launch. The "Match of the day" card starts a different match each day. Only the 2026 edition is open at first; winning an edition's final unlocks the edition before it. The book icon opens the rules and data credits.

For transparency: a simpler version of this game exists as one mode inside our card games app (Jocuri de Carti Romanesti). This standalone app is the full football edition and adds goal scorers, the match of the day with a streak, a reverse-chronological campaign from 2026 back to 1930 and its own design.

The app is localized in English, Romanian, German, French, Italian, Spanish and Hungarian and follows the device language."""

LIMITS = {"name": 30, "subtitle": 30, "keywords": 100, "promo": 170, "description": 4000}
FILES = {"name": "name.txt", "subtitle": "subtitle.txt", "keywords": "keywords.txt", "promo": "promotional_text.txt",
         "description": "description.txt"}


def write(path, text):
    full = os.path.join(META, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w", encoding="utf-8") as f:
        f.write(text.strip() + "\n")


problems = []
for loc, texts in T.items():
    for key, limit in LIMITS.items():
        n = len(texts[key])
        if n > limit:
            problems.append(f"{loc}/{key}: {n} > {limit}")
        write(f"{loc}/{FILES[key]}", texts[key])
    for banned in ("world cup", "fifa", "mondial", "weltmeister", "coupe du monde", "mundial", "világbajnok"):
        for key in LIMITS:
            if banned in texts[key].lower():
                problems.append(f"{loc}/{key}: conține „{banned}”")
    write(f"{loc}/privacy_url.txt", SITE)
    write(f"{loc}/support_url.txt", SITE)
write("copyright.txt", "2026 Daniel Draghicioiu")
write("primary_category.txt", "GAMES")
write("primary_first_sub_category.txt", "GAMES_SPORTS")
write("primary_second_sub_category.txt", "GAMES_PUZZLE")
write("review_information/first_name.txt", "Daniel")
write("review_information/last_name.txt", "Draghicioiu")
write("review_information/email_address.txt", "danieldraghicioiu@gmail.com")
if len(NOTES) > 4000:
    problems.append(f"note pentru review: {len(NOTES)} > 4000")
write("review_information/notes.txt", NOTES)
for loc, texts in T.items():
    print(loc, {k: len(texts[k]) for k in LIMITS})
print("note pentru review:", len(NOTES))
if problems:
    raise SystemExit("PROBLEME:\n" + "\n".join(problems))
print("Texte scrise în fastlane/metadata, în limite.")
