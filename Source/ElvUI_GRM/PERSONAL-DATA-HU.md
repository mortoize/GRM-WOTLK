## 2.7.0-RC6 — Szakmák, Questek és Achievementek, 2026-12-04

A szakmák közvetlen, névvel jelölt ElvUI-gombokkal válthatók; az üres mentésű szakma is választható. A választás karakterenként megmarad. Az alapnézet elsődleges szakmát választ az üres Cooking helyett. A recept megnyitása és keresése nem tölti be a DataStore recept/reagens-providerét; a részlet csak receptkattintásra olvasódik. A feldolgozott receptlisták cache-e legfeljebb 8 lista / 4000 sor, a keresés újrafelhasználja ezeket. A lista és részlet külön görgethető.

A Questek kompakt, fontmérethez igazodó sorokat kaptak; a navigáció a sor mellett marad, az altkorlátozások megőrzésével. Az Achievementek teljes natív kategórialistája és lépcsői kereshetők név, kategória, leírás vagy ID alapján: teljesített, folyamatban lévő, még el nem kezdett és meg nem figyelt állapotokkal. A teljesítés mindig a kiválasztott karakter mentéséből származik. A frakciópárok az adott karakterhez igazodnak. Széles nézetben két oszlopos kártyák látszanak, a kritériumok kattintásra nyílnak ki.

A natív modellmunka továbbra 2 ms időkerettel fut, a gyors munkaszeletek a szabad keretet jobban kihasználják. Az Achievement-katalógus egyszer épül fel, a keresés nem enumerálja újra. Offline tesztben 8 receptkeresés Craft-sorfeldolgozása 8008 -> 0; a receptnézet megnyitásának részletolvasása 1 -> 0 az RC5-höz képest. Az FPS és a valódi kliensrender külön ellenőrzendő.

Csomag: ElvUI_GRM_v2.7.0_RC6.zip. RC5-ről frissítve /reload elegendő. Nincs automatikus telepítés vagy külső SavedVariables-írás. Bizonyíték: Development/PersonalFollowup_20261204/REPORT_HU.md.

## 2.7.0-RC5 — látható paneltartalom, 2026-12-04

A Saját karakterek közös szakaszkereteinek belseje átlátszó; az arany ElvUI-keret megmarad. A görgetett tartalom rétegszintje megjelenítéskor és újrarajzoláskor az aktuális scroll child fölé kerül. Az ElvUI profilfrissítése nem állítja vissza a takaró kitöltést. Az ElvUI belső/ külső díszkeretei nem kapnak újabb GRM-skinréteget, így kikapcsolt pixel mode esetén sincs rekurzív keretlétrehozás.

A javítás a karakterlap, felszerelés/statok, Spellbook, receptek, tárolók, Questek és gyűjtemény közös renderelőjét érinti. Nem indít új adatolvasást vagy OnUpdate-ciklust; a cache-ek és a vezérlők újrafelhasználása megmarad. A korábbi geometriai teszt nem modellezte a valódi ElvUI-háttér kitöltését; az új ellenőrzés az eredeti SetTemplate és profilfrissítő függvényekkel fut, utólagos frame-level változtatással is.

Csomag: ElvUI_GRM_v2.7.0_RC5.zip. Csak helyi kiadás; nincs telepítés vagy SavedVariables-fájlírás. Offline rétegsorrend-vizsgálat, nem natív kliensrender-bizonyíték. Részletek: Development/Visibility_20261204/REPORT_HU.md.

## 2.7.0-RC4 — Saját karakterek, 2026-12-04

A jóváhagyott letisztult felület natív ElvUI megvalósítása. Hat fő rész: Áttekintés, Karakter, Tárolók, Szakmák, Questek, Gyűjtemény. Az Áttekintés minden saját karaktert mutat; a többi nézet megőrzi a választott karaktert. A keresés és az Enter helyben marad, panelenként megőrzött keresőszöveggel. A külön Készlet/keresés lap, szűrőablak és Időzítők kategória kikerült a normál használatból.

A karakterlapon kompakt Currency, kereshető reputációk és raidmentések. Anatómiai felszerelés mentett statokkal, talent/glyph és csak olvasható Spellbook, legmagasabb ismert rankkal. A Tárolók tulajdonos és tárolótípus szerinti ikonos rács; bagazonosítók nélkül, táskák/bank/guildbank/levelek/aukciók közös keresésével. A mount- és companiongaléria csak tanult bejegyzéseket mutat; az Achievementek ikonos kártyák, mentett teljesítéssel és kibontható kritériumokkal.

Upgrade: kattints egy felszerelt itemre, válassz 5 / 10 / 25 főt, majd Keress upgrade-et. Egyetlen slotot értékel a GearLens, a pontos lootforrást a Merfin AtlasLoot adja. Az eredmény, folyamat és hiányzó kontextus/cache magyarázata látható. A kooperatív kereséshez GearLens 0.18.2-RC3 vagy az ennek megfelelő CreateComparisonBatch/CompareInBatch API szükséges.

A receptrészlet csak kijelöléskor töltődik, a lista és a részlet külön görgethető. Adatkör szerint frissülő, legfeljebb 16 nézetes / 8000 összesített soros megjelenítési cache; a látható vezérlők újrafelhasználtak. A natív/profiljogok és pénzügyi döntések nem használják ezt a megjelenítési cache-t.

Régi guildbankok: a normál nézethez GRM alatt megerősített aktuális tagság kell. Frissítés után lépj be az érintett karakterekkel; a régi DataStore guildName önmagában nem aktuális tagságigazolás. Az Adatok / beállítások -> Korábbi guildbankok továbbra eléri a történeti mentéseket. Nincs automatikus adattörlés vagy külső SavedVariables-írás.

Telepítés: az ElvUI_GRM addonmappát az Interface/AddOns alá másold, a meglévő mentéseket tartsd meg. Az új TOC-modul miatt teljes kliensrestart szükséges. A csomag készítése nem telepít automatikusan. Offline Lua 5.1 ellenőrzés és élő kliensrender/FPS külön kezelendő. Részletes bizonyíték: Development/PersonalUI270_20261204/REPORT_HU.md a fejlesztői forrásban.

A korábbi kiadási leírások alább történetiek.

# GRM 2.5.1-RC3 – saját karakterek guildfüggetlen pontszámai

A saját karakterek és a GS/GLS megjelenítése guildfüggetlen. A helyi belépéskor megfigyelt InspectData/GearLens pontszámok karakterenként és talent buildenként a személyes mentésben megmaradnak, másik guildből vagy guild nélkül is olvashatók. A már meglévő helyi guildarchívumokból a pontos realm/névhez tartozó ismert értékek is elérhetők. Részleges és régi modellű GLS jelölése, eredeti profilja, snapshotja és ideje megmarad; a részlet az utoljára megfigyelt eredményt mutatja. Új GS mellé ideiglenesen hiányzó GLS nem törli a korábbi ismert GLS-t és nem frissíti annak dátumát. Még nem ismert értékhez egyszer be kell lépni az adott karakterrel, és meg kell várni a GearLens számítását. Nem indul távoli inspect vagy guild-szinkron a személyes nézet megnyitásától. A guildnévsor stabil rögzítési kapuja külön működik; a személyes pontszámmentést nem blokkolja.

A korábbi felületleírás alább továbbra érvényes.

A jóváhagyott képernyőtervek új felülete a `/grm personal` paranccsal vagy a Saját karakterek fülről érhető el. A kilenc fejezet alatt az adatokhoz illő nézet van; a korábbi 41 adatolvasó és a kapcsolódó műveletek megmaradnak. A listába helyi GRM-belépéssel, személyes DataStore_Characters mentéssel vagy kifejezett helyi archívumimporttal ismert saját karakter kerül. Egy DataStore-kulcs, inspect/gear vagy guildadat önmagában nem elegendő. A korábbi bizonytalan rekordok megőrzötten kikerülnek a saját listából; későbbi tényleges belépés visszaveheti őket. A lista nem jelöl mentett összesítősort karakternek. Az ismeretlen pénz nem nulla, a régi megfigyelés nem élő adat.

A személyes navigáció 45 bejegyzés helyett 29 feladat szerinti célpontból áll. A lista, altmátrix és katalógus ugyanazon panel Nézet választójába került. Automatikus módban a karakterkijelölés választ megjelenítést. Teljes panelenkénti indoklás és megfeleltetés: [PERSONAL-PANELS-HU.md](PERSONAL-PANELS-HU.md).

A beviteli mezők fókuszban kék keretet és natív villogó kurzort kapnak; részletek: [INPUT-FOCUS-HU.md](INPUT-FOCUS-HU.md). Teljes UI designaudit: UI-DESIGN-AUDIT-HU.md (`UI-DESIGN-AUDIT-HU.md`, local historical reference).

## Navigáció

Bal oldalon account, realm, csoport és saját karakterek; a karakterlista egérgörgővel lapozható. A bal oldali karakterválasztás az aktuális lap tartalmát szűkíti; megtartja a fejezetet, keresést, tartalmi szűrőket és rendezést. Az Összes karakter ugyanazon a lapon oldja fel a szűkítést. A választott karakter másik nézetben és keresésnél is megmarad. A külön Karakterlap gomb vagy az Áttekintés Karakterlap alnézete nyitja a részletes karakterlapot; az összesítő karaktersora továbbra is közvetlen karakterlap-link. A mátrixok követik az egyes kijelölést; a Karakterek gomb külön többes összevetést választ. A háttérfrissítések megtartják a lista/rács és az azonos bejegyzés részleteinek görgetését; tényleges nézet-/karakter-/szűrő-/rendezésváltás kezdi elölről. A kereső gépelés közben szűr, Enter a helyi tárgykészletben keres. A Frissítés újraolvassa a helyi mentéseket; bankot, postát vagy offline karaktert nem tud távolról frissíteni. Az Adatfrissesség megmutatja a szükséges lépést.

- **Áttekintés:** karakter, class/szint/realm, spec, pénz, XP/rested, played, ilvl, GS/GLS, szabad táska, megfigyelt teendők és utolsó megfigyelés. A karakterlap felül identitás-, pénz- és felszerelés-összesítőt, alatta öt kapcsolódó panelt mutat: talentcsoportok, szakmák, tárolók/lejáratok, haladás és adatfrissesség. A sorok a saját adatkörükhöz vezetnek.
- **Tárolók:** alapból ikonos rács; külön táska, bank és keyring; mentett tároló választása. Ikonra kattintva tulajdonos, pozíció, stack, személyes ismert összeg és időpont. A Készlet a személyes részösszeget mutatja; guildbank, érkező és lejárt tételek elkülönülnek.
- **Felszerelés:** slotonkénti altmátrix, saját gear, mentett talentfák/glyphök, statok, lootforrás és GearLens által értékelt upgrade. A mátrix cellája az adott karaktert választja.
- **Szakmák:** elsődleges és másodlagos skillek/rankok, megfigyelt specializáció, receptek, receptismeret, katalógus és gyártási terv. Kategóriák: összehajtható receptcsoportok. Reagensmennyiség csak igazolt adatból; a hiányzó output/cast ismeretlen.
- **Reputációk:** standing, számszerű és sávos haladás, hiányzó mennyiség, altösszevetés és referencia.
- **Haladás / Gyűjtemény:** currency, quest/előzmény/jutalmak, Ismeretek (spellbook/weapon skill/nyelv), achievement/kritériumok, mountok és companionök; saját karakteres mátrixokkal. Offline tanulhatóságot igazolt feltételek hiányában nem állít.
- **Időzítők:** teendők/cooldownok/raidmentések, levelek és mellékleteik, aukciók/bidek és havi naptár. A régi, lapított DataStore-levéladatból az eredeti levélcsoportosítás nem rekonstruálható; pontos levélmentés a következő saját mailbox-látogatástól van. A levéltörzsgyűjtés opt-in és olvasottnak jelöl.
- **Adatkezelés:** adatkörönkénti frissesség, helyi csoport, karaktereltávolítás, realm/account előnézet, archívum. A beállítások és beépített ElvUI súgó a főfülekről nyílnak. Régi import nem éleszti újra az eltávolított karaktert; a következő valódi belépés igen. Az aktív karakter védett. DataStore-törlés külön opció, az Altoholicra is hat.

A részletek látható jobb panelen jelennek meg. Dupla kattintás a kapcsolódó rekordhoz vezet, ha van célzott művelete; a puszta stat vagy currency sor a részletben marad; jobb kattintás sorműveleteket nyit. A mátrix karakterlapozója az összes saját altot eléri, a Karakterek gomb egyéni, legfeljebb négyes választást ad. Kis ablakban oszloplapozó van. A karakterlap, talent/glyph tábla és naptár saját tartalomterületén görgethető. Ablakméret/helyzet és ElvUI profilfont megmarad; a jobb alsó sarokkal átméretezhető.

## Frissesség és archívum

A tárolórács a megfigyelt slotokból olvas, ezért nem kell megvárnia a készletindexet. Az index keretenként korlátozott munkával épül; sűrű események alatt is befejezhet mentést. Hibánál az utolsó sikeres eredmény megmarad, látható hibaállapottal és újrapróbálással. Az eredeti, élő kliensben tapasztalt elakadás gyökérokát az offline adatpróba nem reprodukálta; a javítás nem erre vonatkozó bizonyítatlan állításra épül.

Az archívum kizárólag másolás/beillesztés. Az előnézet adatkörönként mutat időpontot és import/megtartás döntést. Meglévő rekordot csak igazoltan újabb mentés vált ki; régebbi, azonos korú vagy dátum nélküli import megmaradó adatot nem ír felül. Aktív/törölt karakter és GUID-ütközés védett. Guildbanknál a megfigyelt lapok ideje is számít. Nem importál guildtagságot, jogosultságot, note-ot vagy közös előzményt.

## Helyi adatok és guild

Az ElvUI, InspectData és GearLens kötelező függőség. A teljes saját adatgyűjtéshez DataStore és 15 eredeti modulja kell; az Altoholic felülete opcionális. A DataStore/Altoholic régi megosztó kommunikációja tiltott, a helyi gyűjtés működik. A személyes táblák megnyitása és keresése nem küld addonüzenetet.

A Taglista mutatja a guildből kapott minimális profilt: identitás/main-alt, két spec/aktív build, GS, GLS az eredeti modell/profile/partial/idő kontextussal, elsődleges szakmák/rankok/specializációk. A kapott jelentés InspectData reported tárolóba kerül; nem natív inspect és nem automatikus note-bemenet. Inventory, bank, mail, reputáció, currency, quest, achievement, receptlista, glyph, naptár és talent tree nem kerül a guild-payloadba. Az Online szakmalink csak online, megfelelő addonú guildtagtól kérhető, átmeneti ablakban jelenik meg; nincs mentése, exportja, logja vagy automatikus chatküldése.

## Ellenőrzési állapot

Az indulás, eredeti dropdownok és ElvUI skin, mind a 41 megmaradt olvasóút, az új karakterlap, tárolórács, többkarakteres cellák, hibakezelés, nyelvváltás, korlátozott widgetkészlet és kommunikáció offline ellenőrzött. Részletes, aktuális eredmény: PERSONAL-DATA-RESULTS.json. A korábbi 98 követelmény nyomon követése: PERSONAL-FEATURE-STATUS.json. Ez nem játékbeli renderelési vagy teljes paritás-elfogadás. Élő telepítés és WTF-módosítás nem történt.
