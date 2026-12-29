"""Textele pentru „Dracula — Noaptea la Bran” (aventură de mister, capitolul 1).

Povestea e scrisă în română și engleză; celelalte cinci limbi primesc textul englezesc
(titlul din meniu și descrierea sunt traduse în toate cele 7). Ordinea: ro, en, de, fr, it, es, hu.
"""


def t(ro, en):
    return (ro, en, en, en, en, en, en)


DR = {
    # ---------- Meniul principal (7 limbi) ----------
    "hub.sec.adventure": ("Aventură", "Adventure", "Abenteuer", "Aventure", "Avventura", "Aventura", "Kaland"),
    "hub.dracula.desc": (
        "O noapte închis în Castelul Bran. Explorezi, aduni indicii și afli ce s-a întâmplat în 1931.",
        "A night locked inside Bran Castle. Explore, gather clues and learn what happened in 1931.",
        "Eine Nacht eingeschlossen in Schloss Bran. Erkunde, sammle Hinweise und finde heraus, was 1931 geschah.",
        "Une nuit enfermé au château de Bran. Explorez, trouvez des indices et découvrez ce qui s'est passé en 1931.",
        "Una notte chiuso nel castello di Bran. Esplora, raccogli indizi e scopri cosa accadde nel 1931.",
        "Una noche encerrado en el castillo de Bran. Explora, reúne pistas y descubre qué pasó en 1931.",
        "Egy éjszaka bezárva a törcsvári kastélyban. Fedezd fel, gyűjts nyomokat, és tudd meg, mi történt 1931-ben."),
    "dr.title": ("DRACULA",) * 7,

    # ---------- Meniul jocului ----------
    "dr.menu.tagline": t("Noaptea la Bran. Aventură de mister, capitolul 1.",
                         "The Night at Bran. A mystery adventure, chapter 1."),
    "dr.menu.chapter": t("Capitolul 1 · Pecețile", "Chapter 1 · The Seals"),
    "dr.menu.text": t(
        "Ai rămas în urma ultimului grup, iar poarta s-a încuiat. Treci din cameră în cameră, atingi ce ți se pare ciudat "
        "și pui indiciile cap la cap. Cam 20–30 de minute. Jocul se salvează singur.",
        "You fell behind the last tour and the gate has been locked. Move from room to room, tap whatever looks odd "
        "and piece the clues together. About 20–30 minutes. The game saves itself."),
    "dr.menu.markers": t("Arată punctele de interes", "Show points of interest"),
    "dr.menu.savedTitle": t("Ai un joc salvat", "You have a saved game"),
    "dr.menu.continue": t("Continuă", "Continue"),
    "dr.menu.restart": t("De la început", "Start over"),
    "dr.stat.done": t("Finalizări", "Completions"),
    "dr.stat.hints": t("Indicii", "Hints"),

    # ---------- Cum se joacă ----------
    "dr.r.title": t("Cum se joacă", "How to play"),
    "dr.r.goal.t": t("Scopul", "The goal"),
    "dr.r.goal.x": t("Ești închis peste noapte în castel. Găsește drumul spre scara secretă și află ce s-a întâmplat cu arhivista dispărută în 1931.",
                     "You are locked in the castle overnight. Find the way to the secret staircase and learn what happened to the archivist who vanished in 1931."),
    "dr.r.tap.t": t("Atinge și cercetează", "Tap and examine"),
    "dr.r.tap.x": t("Atinge obiectele din cameră ca să le cercetezi. Cercurile aurii arată ce poate fi atins; le poți ascunde din meniu. Butoanele de jos te duc în altă cameră.",
                    "Tap objects in the room to examine them. Golden rings show what can be tapped; you can hide them from the menu. The buttons at the bottom take you to another room."),
    "dr.r.items.t": t("Obiecte", "Items"),
    "dr.r.items.x": t("Ce iei rămâne în bara de jos. Obiectele se folosesc singure când atingi locul potrivit: cheia la ușa ei, manivela la fântână.",
                      "What you pick up stays in the bar below. Items are used automatically when you tap the right place: the key on its door, the crank on the well."),
    "dr.r.notes.t": t("Carnetul", "The notebook"),
    "dr.r.notes.x": t("Tot ce citești se păstrează în carnet (butonul din dreapta sus). Acolo sunt răspunsurile la încuietori.",
                      "Everything you read is kept in the notebook (top right button). That's where the answers to the locks are."),
    "dr.r.hint.t": t("Indicii", "Hints"),
    "dr.r.hint.x": t("Dacă te blochezi, butonul cu bec îți spune pasul următor. Indiciile folosite se numără la final.",
                     "If you get stuck, the light bulb button tells you the next step. Hints used are counted at the end."),

    # ---------- Camere ----------
    "dr.room.courtyard": t("Curtea interioară", "The courtyard"),
    "dr.room.guardRoom": t("Camera paznicului", "The watchman's room"),
    "dr.room.hall": t("Sala mare", "The great hall"),
    "dr.room.library": t("Biblioteca", "The library"),
    "dr.room.bedroom": t("Odaia de sus", "The upper chamber"),
    "dr.room.stair": t("Scara secretă", "The secret staircase"),
    "dr.subtitle": t("Capitolul 1 · %@", "Chapter 1 · %@"),

    "dr.enter.courtyard": t("Curtea interioară. Plouă mărunt și rece, iar zidurile se strâng în jurul tău ca un puț.",
                            "The courtyard. A thin, cold rain is falling, and the walls close around you like a well shaft."),
    "dr.enter.guardRoom": t("Camera paznicului. Miroase a ceai rece și a hârtie veche. Scaunul e tras, ca și cum cineva s-a ridicat în grabă.",
                            "The watchman's room. It smells of cold tea and old paper. The chair is pushed back, as if someone left in a hurry."),
    "dr.enter.hall": t("Sala mare. Lumina felinarului abia ajunge la grinzi. Pendula tace. Șemineul e mai rece decât piatra din jur.",
                       "The great hall. The lantern light barely reaches the beams. The clock is silent. The fireplace is colder than the stone around it."),
    "dr.enter.library": t("Biblioteca. Rafturi până în tavan, un birou și un caiet rămas deschis. Praful de pe el e mai subțire decât în rest.",
                          "The library. Shelves up to the ceiling, a desk and a notebook left open. The dust on it is thinner than elsewhere."),
    "dr.enter.bedroom": t("Odaia de sus. Un pat îngust, un cufăr, o oglindă. Fereastra e singura din castel în care arde lumină. Dar aici nu arde nimic.",
                          "The upper chamber. A narrow bed, a trunk, a mirror. Its window is the only lit one in the castle. Yet nothing is burning in here."),
    "dr.enter.stair": t("În spatele șemineului, trepte înguste de piatră urcă în zid. Aerul e uscat și cald, ca într-o cameră locuită.",
                        "Behind the fireplace, narrow stone steps climb inside the wall. The air is dry and warm, like in a lived-in room."),

    # ---------- Curtea ----------
    "dr.start": t("Poarta s-a trântit acum câteva minute. Grupul a plecat fără tine. Ești singur în curtea Castelului Bran.",
                  "The gate slammed shut a few minutes ago. The tour left without you. You are alone in the courtyard of Bran Castle."),
    "dr.gate": t("Poarta e încuiată și prinsă cu lanț pe dinafară. Strigi. Îți răspunde doar ploaia.",
                 "The gate is locked and chained from the outside. You shout. Only the rain answers."),
    "dr.plaque": t("O placă de bronz: „Cetatea Branului. Atestată documentar în anul 1377.” Cineva a lustruit cifrele cu degetul, de multe ori.",
                   "A bronze plaque: “Bran Fortress. First documented in the year 1377.” Someone has polished the digits with a finger, many times."),
    "dr.lantern.take": t("Iei felinarul din cui. Are gaz, dar nu ai cu ce să-l aprinzi.",
                         "You take the lantern off its hook. It has oil, but you have nothing to light it with."),
    "dr.lantern.takeLit": t("Iei felinarul din cui și îl aprinzi cu un chibrit. Flacăra se ridică galbenă și liniștită.",
                            "You take the lantern off its hook and light it with a match. The flame rises yellow and calm."),
    "dr.well.noCrank": t("Fântâna din curte. Lanțul coboară în întuneric, dar manivela lipsește: cineva a scos-o din ax.",
                         "The courtyard well. The chain drops into darkness, but the crank is missing: someone pulled it off the axle."),
    "dr.well.use": t("Pui manivela pe ax și învârți. Găleata urcă greu. Pe fundul ei, învelită în pânză cerată, e o cheie mică de alamă.",
                     "You fit the crank onto the axle and turn. The bucket comes up slowly. At the bottom, wrapped in oilcloth, lies a small brass key."),
    "dr.well.done": t("Găleata e goală acum. Apa de jos nu se vede, dar se aude.",
                      "The bucket is empty now. You can't see the water below, but you can hear it."),
    "dr.hall.dark": t("Ușa sălii mari e deschisă, dar înăuntru e beznă. Fără lumină nu faci un pas.",
                      "The door to the great hall is open, but it's pitch black inside. You won't take a step without light."),
    "dr.hall.darkLantern": t("Înăuntru e beznă, iar felinarul tău e stins. Îți trebuie ceva cu care să-l aprinzi.",
                             "It's pitch black inside and your lantern is unlit. You need something to light it with."),

    # ---------- Camera paznicului ----------
    "dr.matches.take": t("O cutie de chibrituri, pe jumătate plină. O iei.",
                         "A box of matches, half full. You take it."),
    "dr.matches.takeLit": t("O cutie de chibrituri. Aprinzi felinarul din prima. Umbrele din cameră fac un pas înapoi.",
                            "A box of matches. The lantern lights at the first strike. The shadows in the room take a step back."),
    "dr.drawer.locked": t("Sertarul biroului are o încuietoare cu patru cifre. Pe lemn, zgâriat cu unghia: „anul”.",
                          "The desk drawer has a four-digit lock. Scratched into the wood with a fingernail: “the year”."),
    "dr.drawer.open": t("Încuietoarea cedează. În sertar: o cheie grea de fier și un bilet scris apăsat.",
                        "The lock gives way. In the drawer: a heavy iron key and a note written with a heavy hand."),
    "dr.drawer.empty": t("Sertarul e gol. Miroase a fier și a tutun.", "The drawer is empty. It smells of iron and tobacco."),
    "dr.register": t("Registrul de vizitatori. Ultimul rând nu e al tău.", "The visitors' register. The last line isn't yours."),
    "dr.phone": t("Ridici receptorul. Niciun ton. Doar un fâșâit, ca o respirație foarte îndepărtată.",
                  "You lift the receiver. No dial tone. Only a hiss, like breathing from very far away."),
    "dr.keyboard": t("Panoul cu chei: „Poartă”, „Bibliotecă”, „Turn”. Toate cârligele sunt goale. Pe cel al bibliotecii, praful e șters de curând.",
                     "The key board: “Gate”, “Library”, “Tower”. Every hook is empty. On the library one, the dust was wiped off recently."),

    # ---------- Sala mare ----------
    "dr.fire.missing": t("Deasupra vetrei sunt trei locașuri rotunde. În două se rotesc peceți de piatră. Al treilea e gol.",
                         "Above the hearth there are three round sockets. Stone seals turn in two of them. The third is empty."),
    "dr.fire.place": t("Pecetea din cufăr se potrivește în al treilea locaș cu un clic. Acum se rotesc toate trei.",
                       "The seal from the trunk fits the third socket with a click. Now all three turn."),
    "dr.fire.discs": t("Trei peceți de piatră, fiecare cu patru semne. Undeva în zid, ceva așteaptă ordinea potrivită.",
                       "Three stone seals, each with four signs. Somewhere in the wall, something is waiting for the right order."),
    "dr.fire.open": t("Peretele din spatele vetrei alunecă într-o parte, fără zgomot. În aceeași clipă, pendula din sală începe să bată.",
                      "The wall behind the hearth slides aside without a sound. At the same moment, the clock in the hall starts ticking."),
    "dr.clock": t("O pendulă înaltă, oprită la 9 și 10. Greutățile atârnă nemișcate. Geamul e curat, fără un fir de praf.",
                  "A tall clock, stopped at ten past nine. The weights hang still. Its glass is clean, without a speck of dust."),
    "dr.clock.ticking": t("Pendula merge. Nimeni n-a tras-o. Arată tot 9 și 10, dar limba se mișcă.",
                          "The clock is running. Nobody wound it. It still shows ten past nine, yet the pendulum swings."),
    "dr.portrait": t("Un bărbat în haine închise, cu privirea într-o parte. Ghidul spunea că Vlad Țepeș poate n-a locuit niciodată aici. Portretul pare să nu fie de acord.",
                     "A man in dark clothes, looking away. The guide said Vlad the Impaler may never have lived here. The portrait seems to disagree."),
    "dr.library.locked": t("O ușă de stejar, încuiată. Gaura cheii e mare, pentru o cheie de fier.",
                           "An oak door, locked. The keyhole is large, made for an iron key."),
    "dr.library.unlock": t("Cheia de fier se învârte greu. Ușa bibliotecii se deschide și scoate un oftat de hârtie veche.",
                           "The iron key turns stiffly. The library door opens with a sigh of old paper."),

    # ---------- Biblioteca ----------
    "dr.journal": t("Un caiet cu scris mărunt, de femeie. Pe copertă: „I. Vereș, arhivistă, 1931”.",
                    "A notebook in small, neat handwriting. On the cover: “I. Vereș, archivist, 1931”."),
    "dr.painting.move": t("Tabloul atârnă strâmb. Îl îndrepți și ceva cade din spatele lui: o manivelă de fier, unsă de curând.",
                          "The painting hangs crooked. You straighten it and something drops from behind: an iron crank, recently oiled."),
    "dr.painting.done": t("Un peisaj cu castelul văzut din vale. La o fereastră de sus, pictorul a pus un punct de galben.",
                          "A landscape of the castle seen from the valley. In one upper window, the painter placed a dot of yellow."),
    "dr.shelf": t("Cronici, hrisoave, registre de vamă. Un singur cotor e nou: „Dispăruți fără urmă, 1900–1950”. Semnul de carte e la pagina 31.",
                  "Chronicles, charters, customs ledgers. Only one spine is new: “Vanished Without Trace, 1900–1950”. The bookmark is at page 31."),

    # ---------- Odaia de sus ----------
    "dr.trunk.locked": t("Un cufăr de călătorie cu inițialele „I.V.”. Încuietoarea e mică, de alamă.",
                         "A travelling trunk with the initials “I.V.”. The lock is small, made of brass."),
    "dr.trunk.open": t("Cheia de alamă se potrivește. Înăuntru, între rochii împăturite: o pecete rotundă de piatră și o scrisoare netrimisă.",
                       "The brass key fits. Inside, between folded dresses: a round stone seal and an unsent letter."),
    "dr.trunk.done": t("Rochii împăturite cu grijă, o perie, o fotografie cu două surori. Nimic altceva.",
                       "Carefully folded dresses, a brush, a photograph of two sisters. Nothing else."),
    "dr.mirror": t("Te vezi în oglindă cu felinarul în mână. Pentru o clipă, în spatele tău, ușa pare deschisă. Te întorci. E închisă.",
                   "You see yourself in the mirror, lantern in hand. For a moment the door behind you looks open. You turn around. It's shut."),
    "dr.mirror.again": t("Doar tu și felinarul. Oglinda e rece și puțin aburită, pe dinăuntru.",
                         "Just you and the lantern. The mirror is cold and slightly fogged, from the inside."),
    "dr.window": t("De aici se vede toată curtea: fântâna, poarta, ușa paznicului. Cine stătea la fereastra asta vedea pe oricine intra.",
                   "From here you can see the whole courtyard: the well, the gate, the watchman's door. Whoever stood at this window saw everyone who came in."),

    # ---------- Scara ----------
    "dr.candle": t("O lumânare arde pe o treaptă. Ceara e moale, abia picurată. A fost aprinsă acum cel mult un sfert de oră.",
                   "A candle burns on a step. The wax is soft, barely dripped. It was lit a quarter of an hour ago at most."),
    "dr.footprints": t("În praful de pe trepte sunt urme de pași, mici, de pantof cu toc. Urcă. Niciuna nu coboară.",
                       "In the dust on the steps there are footprints, small, from a heeled shoe. They go up. None come down."),

    # ---------- Obiecte ----------
    "dr.item.lantern": t("Felinar", "Lantern"),
    "dr.item.lantern.x": t("Felinar cu gaz, stins. Îți trebuie chibrituri.", "An oil lantern, unlit. You need matches."),
    "dr.item.lanternLit": t("Felinar aprins", "Lit lantern"),
    "dr.item.lanternLit.x": t("Felinarul arde liniștit. Cu el poți intra în camerele întunecate.",
                              "The lantern burns steadily. With it you can enter the dark rooms."),
    "dr.item.matches": t("Chibrituri", "Matches"),
    "dr.item.matches.x": t("O cutie de chibrituri. Bune pentru un felinar.", "A box of matches. Good for a lantern."),
    "dr.item.ironKey": t("Cheie de fier", "Iron key"),
    "dr.item.ironKey.x": t("Grea și rece. Pe etichetă scrie „Bibliotecă”.", "Heavy and cold. The tag says “Library”."),
    "dr.item.crank": t("Manivelă", "Crank"),
    "dr.item.crank.x": t("O manivelă de fier, unsă de curând. Capătul e pătrat, ca axul fântânii.",
                         "An iron crank, recently oiled. Its end is square, like the well's axle."),
    "dr.item.brassKey": t("Cheie de alamă", "Brass key"),
    "dr.item.brassKey.x": t("Mică, de cufăr. A stat mult în apă, dar pânza cerată a păzit-o.",
                            "Small, for a trunk. It spent a long time in the water, but the oilcloth kept it safe."),
    "dr.item.disc": t("Pecete de piatră", "Stone seal"),
    "dr.item.disc.x": t("Un disc de piatră cu patru semne: corb, lună, urmă de lup, coroană.",
                        "A stone disc with four signs: raven, moon, wolf's paw, crown."),
    "dr.inv.empty": t("Nu ai nimic la tine.", "You carry nothing."),

    # ---------- Încuietori ----------
    "dr.code.title": t("Sertarul paznicului", "The watchman's drawer"),
    "dr.code.text": t("Patru cifre. Pe lemn scrie „anul”.", "Four digits. The wood says “the year”."),
    "dr.code.try": t("Deschide", "Open"),
    "dr.code.wrong": t("Încuietoarea nu se mișcă.", "The lock doesn't budge."),
    "dr.emb.title": t("Pecețile vetrei", "The hearth seals"),
    "dr.emb.text": t("Atinge o pecete ca s-o rotești la semnul următor.", "Tap a seal to turn it to the next sign."),
    "dr.sym.0": t("Corb", "Raven"),
    "dr.sym.1": t("Lună", "Moon"),
    "dr.sym.2": t("Lup", "Wolf"),
    "dr.sym.3": t("Coroană", "Crown"),

    # ---------- Carnet ----------
    "dr.notes.title": t("Carnet", "Notebook"),
    "dr.notes.empty": t("Încă n-ai găsit nimic de notat.", "You haven't found anything worth noting yet."),
    "dr.clue.intro.t": t("29 octombrie, seara", "29 October, evening"),
    "dr.clue.intro.x": t(
        "Ai venit la Bran cu ultimul grup al zilei. Ghidul vorbea repede: cetatea e din 1377, a fost vamă, apoi reședință regală. "
        "„Iar Dracula, spunea el zâmbind, e mai mult al turiștilor decât al castelului.”\n\n"
        "Te-ai oprit o clipă în curte, la fântână, să faci o fotografie. Când ai ridicat ochii, vocile nu se mai auzeau. "
        "Apoi poarta s-a trântit și cineva a tras lanțul pe dinafară.\n\n"
        "Telefonul nu are semnal. A început să plouă. Într-o singură fereastră de sus arde o lumină.",
        "You came to Bran with the last tour of the day. The guide spoke fast: the fortress dates from 1377, it was a customs post, then a royal residence. "
        "“As for Dracula,” he said with a smile, “he belongs to the tourists more than to the castle.”\n\n"
        "You stopped for a moment in the courtyard, by the well, to take a photo. When you looked up, the voices were gone. "
        "Then the gate slammed and someone pulled the chain across from the outside.\n\n"
        "Your phone has no signal. It has started to rain. In a single upper window, a light is burning."),
    "dr.clue.plaque.t": t("Placa din curte", "The courtyard plaque"),
    "dr.clue.plaque.x": t("„Cetatea Branului. Atestată documentar în anul 1377.” Cifrele sunt lustruite de atâta atins.",
                          "“Bran Fortress. First documented in the year 1377.” The digits are polished from being touched so often."),
    "dr.clue.register.t": t("Registrul de vizitatori", "The visitors' register"),
    "dr.clue.register.x": t(
        "Rândurile de azi: nume, orașe, ore. Grupul tău e trecut la 17:30, „ieșit 18:45”.\n\n"
        "Dedesubt, cu altă cerneală și alt scris, mărunt și drept:\n\n„I. Vereș. Intrat 21:10. Ieșit: —”\n\n"
        "Atingi rândul. Cerneala ți se ia pe deget.",
        "Today's lines: names, towns, times. Your group is entered at 17:30, “left 18:45”.\n\n"
        "Below, in different ink and a different hand, small and upright:\n\n“I. Vereș. In 21:10. Out: —”\n\n"
        "You touch the line. The ink comes off on your finger."),
    "dr.clue.note.t": t("Biletul paznicului", "The watchman's note"),
    "dr.clue.note.x": t(
        "„Pentru cine îmi ține locul:\n\nÎn noaptea de 29 octombrie nu rămâi după închidere. Încui și pleci, orice ai auzi.\n\n"
        "Cheia bibliotecii o țin în sertar, fiindcă altfel o găsesc dimineața în ușă.\n\n"
        "Dacă pendula din sala mare pornește singură, lași totul așa și cobori în sat.\n\nNea Tase, paznic”",
        "“To whoever is covering for me:\n\nOn the night of 29 October you do not stay after closing. Lock up and go, whatever you hear.\n\n"
        "I keep the library key in the drawer, because otherwise I find it in the door in the morning.\n\n"
        "If the clock in the great hall starts on its own, leave everything as it is and go down to the village.\n\nOld Tase, watchman”"),
    "dr.clue.journal.t": t("Caietul Ilincăi Vereș", "Ilinca Vereș's notebook"),
    "dr.clue.journal.x": t(
        "12 octombrie 1931. Am primit odaia de sus și biblioteca. Hrisoavele sunt mai vechi decât mi s-a spus.\n\n"
        "19 octombrie. Sătenii îi zic castelului „al lui Dracula”. Le-am explicat că Vlad Vodă abia dacă a trecut pe aici. Au zâmbit ca la un copil.\n\n"
        "25 octombrie. În spatele șemineului din sala mare trage curent. Deasupra vetrei sunt trei peceți de piatră care se rotesc. "
        "Una am scos-o și am încuiat-o în cufărul meu, să nu umble nimeni. Ordinea am găsit-o pe marginea unui hrisov: "
        "corbul vede primul, luna vine după el, lupul așteaptă la urmă. Coroana nu deschide nimic.\n\n"
        "28 octombrie. Cheia cufărului am coborât-o în fântână, în găleată. Manivela am pus-o după tabloul strâmb. "
        "Dacă nu mă întorc, cine citește asta știe destul.\n\n"
        "29 octombrie. Urc în seara asta. Nu cred în strigoi. Cred că cineva a lăsat acolo ceva ce nu trebuia găsit.",
        "12 October 1931. I have been given the upper chamber and the library. The charters are older than I was told.\n\n"
        "19 October. The villagers call it “Dracula's castle”. I explained that Prince Vlad barely passed through here. They smiled at me as at a child.\n\n"
        "25 October. There is a draught behind the fireplace in the great hall. Above the hearth are three stone seals that turn. "
        "I took one out and locked it in my trunk, so nobody meddles. I found the order in the margin of a charter: "
        "the raven sees first, the moon comes after, the wolf waits last. The crown opens nothing.\n\n"
        "28 October. I lowered the trunk key into the well, in the bucket. The crank I put behind the crooked painting. "
        "If I do not come back, whoever reads this knows enough.\n\n"
        "29 October. I am going up tonight. I do not believe in the undead. I believe someone left something up there that was not meant to be found."),
    "dr.clue.letter.t": t("Scrisoare netrimisă", "An unsent letter"),
    "dr.clue.letter.x": t(
        "„Dragă Ana,\n\nDacă citești asta, înseamnă că n-am mai apucat s-o trimit eu.\n\n"
        "Să nu crezi ce o să-ți spună cei din sat. Aici nu e nicio fantomă. E o scară, ascunsă în zid. "
        "Și pe scara aceea, în fiecare an, în aceeași noapte, cineva aprinde o lumânare.\n\n"
        "Vreau să știu cine.\n\nA ta, Ilinca\n29 octombrie 1931”",
        "“Dear Ana,\n\nIf you are reading this, I never got to send it myself.\n\n"
        "Do not believe what the villagers will tell you. There is no ghost here. There is a staircase, hidden in the wall. "
        "And on that staircase, every year, on the same night, someone lights a candle.\n\n"
        "I want to know who.\n\nYours, Ilinca\n29 October 1931”"),

    # ---------- Indicii ----------
    "dr.hint.btn": t("Indiciu", "Hint"),
    "dr.hint.lantern": t("În curte, lângă ușa paznicului, atârnă un felinar. Ia-l.",
                         "In the courtyard, next to the watchman's door, hangs a lantern. Take it."),
    "dr.hint.matches": t("Felinarul e stins. Pe biroul din camera paznicului e o cutie de chibrituri.",
                         "The lantern is unlit. There's a box of matches on the desk in the watchman's room."),
    "dr.hint.plaque": t("Sertarul paznicului cere un an. Uită-te la placa de bronz din curte.",
                        "The watchman's drawer wants a year. Look at the bronze plaque in the courtyard."),
    "dr.hint.code": t("Anul de pe placă e 1377. Pune-l la sertarul din camera paznicului.",
                      "The year on the plaque is 1377. Enter it on the drawer in the watchman's room."),
    "dr.hint.library": t("Cheia de fier deschide ușa din stânga, în sala mare. Se intră în sală din curte, pe ușa din mijloc.",
                         "The iron key opens the door on the left in the great hall. You enter the hall from the courtyard, through the middle door."),
    "dr.hint.journal": t("Citește caietul de pe biroul din bibliotecă. Spune unde sunt ascunse toate.",
                         "Read the notebook on the library desk. It says where everything is hidden."),
    "dr.hint.painting": t("În bibliotecă, tabloul atârnă strâmb. Îndreaptă-l.",
                          "In the library, the painting hangs crooked. Straighten it."),
    "dr.hint.well": t("Manivela e de la fântâna din curte. Ridică găleata.",
                      "The crank belongs to the courtyard well. Raise the bucket."),
    "dr.hint.trunk": t("Cheia de alamă e de la cufărul din odaia de sus. Urci pe scara din dreapta, din sala mare.",
                       "The brass key is for the trunk in the upper chamber. Take the stairs on the right in the great hall."),
    "dr.hint.disc": t("Pune pecetea de piatră în locașul gol de deasupra șemineului, în sala mare.",
                      "Put the stone seal into the empty socket above the fireplace in the great hall."),
    "dr.hint.order": t("Ordinea din caiet, de la stânga la dreapta: corb, lună, lup.",
                       "The order from the notebook, left to right: raven, moon, wolf."),
    "dr.hint.stair": t("Șemineul e deschis. Intră și uită-te la ce strălucește pe trepte.",
                       "The fireplace is open. Go in and look at what glints on the steps."),

    # ---------- Final ----------
    "dr.end.title": t("SFÂRȘITUL CAPITOLULUI 1", "END OF CHAPTER 1"),
    "dr.end.text": t(
        "Pe o treaptă stă un ceas de buzunar. Pe capac: „I.V. 1931”. Îl ridici. Ticăie. Arată ora de acum, la minut.\n\n"
        "Jos, în sala mare, pendula bate o singură dată.\n\n"
        "Sus, cineva mai urcă o treaptă și se oprește. O voce de femeie, liniștită, fără grabă:\n\n"
        "„Ai ajuns mai repede decât ceilalți.”",
        "On a step lies a pocket watch. On the lid: “I.V. 1931”. You pick it up. It's ticking. It shows the time right now, to the minute.\n\n"
        "Down in the great hall, the clock strikes once.\n\n"
        "Above you, someone climbs one more step and stops. A woman's voice, calm, unhurried:\n\n"
        "“You got here faster than the others.”"),
    "dr.end.time": t("Timp: %@", "Time: %@"),
    "dr.end.hints": t("Indicii folosite: %ld", "Hints used: %ld"),
    "dr.end.next": t("Capitolul 2 vine într-o actualizare viitoare.", "Chapter 2 is coming in a future update."),
    "dr.end.menu": t("Înapoi la meniu", "Back to menu"),
}
