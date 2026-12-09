## 2.8.0-RC1 – WhisperHelper, 2026-12-04

Közös ?help, ?help dkp / grm / invite súgó és egyetlen emberi whisper-kezelő.
?dkp és ?dkp Karakternév megmarad. ?dkp link Mainnév: DKP-bankkérelem.
?grm main Mainnév / none: main/alt-kérelem; ?profile és ?grm profile: profilkérelem.
?main csak pontosít, nem indít kérelmet. A meglévő jogosultság/note-ack/invite queue megmarad.
Az új súgó nem indít meghívást és nem módosít note-ot. /mwh: opcionális közös ElvUI-katalógus.
A GuildDKP 0.15.0-RC1, GRM 2.8.0-RC1 és MRC 0.1.6-RC1 együtt frissítendő, teljes kliensrestarttal.
Offline ellenőrzés és élő klienspróba külön. Nincs automatikus telepítés vagy WTF-írás.
Részletek: Development/Mortoizes_WhisperHelper/Development/Release_20261204.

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

## 2.6.0-RC2 – Performance fixes, 2026-12-03

A névsor megjelenítési modellje adat-, profil-, csoport- és jogosultságváltozásra frissül. Az alapnézet csak a látható karakterek teljes profilját dolgozza fel; a score-rendezés és a keresés teljes szükséges adatai megmaradnak. Quest-navigációs cél csak a látható sorokhoz készül, közös Quest log-indexszel. Az itemmetadata nem indítja újra a collection-katalógust, a reputáció egy eseményre egyszer invalidál. Az upgrade-keresés közös GearLens-batchcontextet és megszakítható feldolgozást használ; a karakterhez kötött keresés változatlan eredményét újrahasználja. A GearLens új kiadása szükséges az upgrade-kereséshez.

Offline Lua 5.1 ellenőrzés és élő klienspróba külön kezelendő. Ez a csomag nem telepít automatikusan és nem ír WTF-et. A régi kiadások alább történetiek.

## 2.6.0-RC1 — 2026-12-03

A Felszerelés egy karakter kiválasztásakor karakterlapot nyit: anatómiai slotelrendezés, mellette értelmezett és időbélyeggel jelölt mentett karakterstatok, alatta összevont upgrade-/lootforrás-lista. Kisebb ablakban a statok a felszerelés alá kerülnek; az egész tartalom görgethető. Az eredeti GS / GLS és profil-/részlegességi adatok megmaradnak.

A Keress upgrade-et a helyi Merfin AtlasLoot adatmodulokat olvassa. Kizárólag 5 / 10 / 25 fős dungeon-/raid-források szerepelnek; ennyi a forrásszűrő. Az értékelést kizárólag a GearLens végzi egyező gear-/talentkörnyezetből. Hiányzó kontextus vagy itemcache esetén magyarázat jelenik meg. Minden találatnál az instance, boss, difficulty, létszám és a pontos Merfin-oldalt nyitó gomb látszik. Részleges eredmény külön jelölt.

A Tárolók alatt külön látható Táskák / Bank / Keyring / Guildbank vezérlők vannak. A Bank a mentett banktáskákat és slotokat használja; nem megfigyelt banknál banknyitást kérő üzenet jelenik meg. A receptlista natív szakmanézetet, szakmaválasztót, név szerinti keresést és valódi output-/reagensadatokat kap. A gyártási terv és skill útmutató kikerült a navigációból.

A reputációk színes standing-/progress-sávval és összecsukható csoportokkal jelennek meg. A megfigyelt natív kategóriát használjuk; régi, kategória nélküli mentésnél standing szerinti csoportosítás látszik. A kategóriagyűjtés nem bontja ki a játékos natív reputációs fejléceit.

A Haladás helyett Questek / Currency látszik. A Quest log csak az aktív Questeket mutatja, névvel; a leadhatók megmaradnak, a completed history nincs a listában. Az Elérhető Questek és a Navigáció az új Carbonite Revisited CharacterBridge-et használja. Altoknál a navigáció és az aktuális játékos feltételeiből számított elérhetőség tiltott. A Felszerelés alatt Spellbook / skillek váltja az Ismereteket: ikonos, kategorizált, kereshető, kizárólag olvasható mentett Spellbook.

A kiadás teljes kliensrestartot igényel az új TOC-modulokhoz. A csomag elkészítése nem telepíti az addont és nem módosítja a WTF-adatokat. Offline és élő kliensellenőrzés külön kezelendő.

ElvUI_GRM 2.5.2-RC2 — 2026-12-03

RC2 release coordination; runtime behavior remains the validated predecessor behavior.
RC2 package; native client verification is separate. Previous dated notes follow.

ElvUI_GRM 2.5.0-beta3 — 2026-11-29

Az új 32×32-es minimapikon beépítve, egyetlen közös launcherrel. Bal kattintás GRM-toggle, jobb kattintás gyorsmenü. A régi szög és tiltás megmarad; EC és /grmmini közös állapotot kezel. Dock tulajdonában nincs GRM-pozíciófelülírás; húzás utáni véletlen click kivédve. Részletek: MINIMAP-HU.md. Friss offline regresszió és forrás/ZIP-egyezés; élő telepítés/renderpróba nincs. Korábbi leírások alább történetiek.

ElvUI_GRM 2.5.0-beta2 — 2026-11-29

Közös textboxfókusz a teljes játékbeli és EC felületen: tartós kék aktív keret és natív villogó kurzor. Blur/tiltás/hide/pool helyreállítja az eredeti keretet; a görgethető szerkesztő viewportot keretez. Részletek: INPUT-FOCUS-HU.md, UI-DESIGN-AUDIT-HU.md. A minimapgombhoz külön designterv készült; a runtime gombot ez a kiadás nem cseréli. Élő kliensrender és telepítés nincs. A korábbi kiadási leírások alább történetiek.

ElvUI_GRM 2.5.0-beta1 — 2026-11-28

Panelösszevonás és tömörebb személyes nézetek: 45 navigációs bejegyzés helyett 29 célpont, kilenc fejezet és 41 megmaradt adatolvasó. Lista/mátrix/katalógus a Nézet választóban; Automatikus módban a karakterkijelölés választ megjelenítést ugyanazon a panelen. Slotrendű felszerelés ilvl/enchant/gem adatokkal; célzott szűrők és panelbeállítások. Teljes panelaudit: PERSONAL-PANELS-HU.md és PERSONAL-PANEL-AUDIT.json. Az új verzió játékbeli renderelése és telepítése nem történt meg. Az alábbi kiadási leírások történetiek.

ElvUI_GRM 2.4.0-beta4 — 2026-11-28

Sajátkarakter-lista és görgetés javítása. A DataStore alapban egy karakterkulcs puszta létezése lehet korábbi guild/inspect lekérdezés maradványa; ez, illetve class/level/gear nem bizonyít saját karaktert. Felvételhez helyi GRM-belépés, személyes Characters-mentés vagy kifejezett helyi archívumimport kell. A korábban megismert saját karakterek igazolása megmarad kikapcsolt adatgyűjtő mellett is. A régi, bizonytalan GRM-rekordok megőrzött elkülönítésbe kerülnek; tényleges későbbi belépéskor visszakerülhetnek. A DataStore és InspectData adatai megmaradnak, nem kell kézi mentéstörlés.

A háttérfrissítés megtartja a lista/rács és az azonos rekord részletpaneljének görgetését. A friss eredményhez újraköti a kiválasztott sort. A tényleges nézet-, karakter-, keresés-, szűrő- vagy rendezésváltás indít új pozíciót; rövidebb lista esetén a pozíció a megmaradt tartományhoz igazodik. A hibák a kiadott beta3 ZIP-jéből reprodukáltak. Aktuális offline bizonyíték: PERSONAL-DATA-RESULTS.json; részletek: PERSONAL-REGISTRY-SCROLL.md. Élő telepítés és játékbeli renderpróba nem történt. Az alábbi leírások történetiek.

ElvUI_GRM 2.4.0-beta3 — 2026-11-27

A karakterválasztás és a nézetváltás szétválasztva. A bal oldali karakterkattintás az aktuális lapot, fejezetet, keresést, tartalmi szűrőket és rendezést megtartja; az Összes karakter ugyanott oldja fel a szűkítést. A kiválasztott karakter a nézetek között és a keresésnél is megmarad. A mátrixok a választott karakterre szűkülnek; a Karakterek külön többes összevetést választ. A karakterlap a külön Karakterlap gombbal vagy az Áttekintés alnézetéből nyitható. A karakterlap/talentnézet egyértelműen kér választást, ha nincs kijelölve egy karakter.

Az előző karakterhez tartozó konkrét tárolóválasztás és sor-részlet törlődik. Olvasási hibánál nem kerülhetnek az előző karakter eredményei az új neve alá. Guildbanknál a kiválasztott karakter megfigyelt guildje és account/realm hatóköre számít; Összes karakterrel a mentett bankok újra böngészhetők. A korábbi beta2-ből reprodukált főképre ugrás és az összes 41 helyi olvasóút oldalsó karakterváltása offline ellenőrzött. Élő telepítés és játékbeli renderpróba nem történt; a korábbi leírások alább történetiek.

ElvUI_GRM 2.4.0-beta2 — 2026-11-27

A beta1 élő képernyőképe alapján javított ElvUI megjelenés. Az üresen létrehozott, később feliratozott gombokat a stíluskezelő korábban kihagyta, mégis készre jelölte. A kiadott beta1-ből eredeti ElvUI HandleButton/HandleEditBox/StripTextures függvényekkel reprodukált hiba: 42 skinezetlen gomb; javítva: 0. A névtelen Blizzard-sablonok maradék textúrái eltűnnek. Ebben a forkban nincs media.textcolor, ezért a rendes szöveg a natív Highlight színt kapja, nem az örökölt sárgát. A fejezetek és alnézetek tartós kék kijelölést kapnak; karakterlista, táblafejléc, sorok és részletpanel tagolt.

A karakterlap a jóváhagyott terv szerkezetét követi: háromrészes karakter/pénz/felszerelés fejléc és öt kapcsolódó panel (talentek, szakmák, tárolók/lejáratok, haladás, frissesség). A keresés és frissítés a fejlécben, a szűrők törlése a bal láblécben van. A közös stílusjavítás a főlapokra és a dialógusokra is érvényes. A betűk az ElvUI profilját követik, a panelek színe a profil háttérszínéből származik.

Az aktuális offline bizonyíték a PERSONAL-DATA-RESULTS.json és a PERSONAL-STYLE-FIX.md. Játékbeli renderellenőrzés és automatikus telepítés nem történt. A következő szakaszok történeti kiadási leírások.

ElvUI_GRM 2.4.0-beta1 — 2026-11-27

A jóváhagyott sajátkarakter-tervek natív ElvUI felülete: kilenc fejezet, állandó karakterlista, részletes összesítő és karakterlap, tárolóikonok, karakterenként választható összevetési cellák, látható részletpanel, reputációs haladássávok, görgethető talent/glyph és naptár. Az index megtartja az utolsó sikeres eredményt, az olvasási hibát külön jelzi és újrapróbálható. A nyelvváltás és a kisebb ablakméret kezelése ellenőrzött. A Taglista közvetlen online szakmalink-gombot kapott. Az archívum újabb adatot őriz meg, GUID-ütközéskor nem egyesít.

A saját adatgyűjtés továbbra is helyi; a minimális guildkommunikáció köre változatlan. A DataStore és moduljai adatgyűjtők, az Altoholic UI opcionális. InspectData 0.4.7-beta1 változatlanul szükséges; GearLens és ElvUI kötelező. Nincs automatikus élő telepítés vagy WTF-módosítás. Offline bizonyíték: PERSONAL-DATA-RESULTS.json; használat: PERSONAL-DATA-HU.md. A natív kliensben történő képernyőelfogadás még nincs lezárva. A következő kiadási leírások történetiek.

ElvUI_GRM 2.2.0-beta2 — 2026-11-27

A beta1 két natív dropdownhibája és a másodlagosan üres Szabályok panel javítva. 34 helyi nézet, készletindex/tooltip, összevetések, craft alapanyagok, mentett talentfák és havi naptár. Aktuális használat/korlátok: PERSONAL-DATA-HU.md. Tételes állapot: PERSONAL-FEATURE-STATUS.json. Tényleges offline eredmény: PERSONAL-DATA-RESULTS.json. InspectData 0.4.7-beta1 változatlanul szükséges. Teljes Altoholic-megfelelés és élő próba még nincs lezárva. Az alábbi korábbi kiadási megjegyzések történeti adatok.

ElvUI_GRM 2.2.0-beta1 — 2026-11-27

Első működő helyi karakteradat-beta: 22 nézet, reputációk, minimális guildprofil, mentés nélküli online szakmalink, natív ElvUI súgó és stílus. InspectData 0.4.7-beta1 szükséges az új jelentésekhez. Teljes Altoholic- és képernyőmegfelelés folyamatban. Részletek: PERSONAL-DATA-HU.md; aktuális offline eredmény: PERSONAL-DATA-RESULTS.json. Korábbi leírások alább történeti adatok. Élő telepítés és játékbeli próba nem történt.

ElvUI_GRM 2.1.1-RC1 – ökoszisztéma-integrációs kiadás, 2026-11-09

A közös kiadás: InspectData 0.4.5-RC1, GearLens 0.10.1-RC1, GRM 2.1.1-RC1, GuildDKP 0.2.1.
A részletes aktuális ellenőrzés az INTEGRATION-RESULTS.json fájlban van. Korábbi leírások az alábbiakban történeti információt is tartalmaznak.
Frissítéskor a meglévő mappanevek és SavedVariables fájlok maradjanak meg; a kliens legyen bezárva.
Élő WoW renderelési/raidkommunikációs teszt nem történt; RC/beta csomagok, külön játékbeli ellenőrzés szükséges.

A buildenként mentett és szinkronizált GS/GLS felépítés megmarad. Más GLS-modellverzióból megőrzött adat jelölést kap, nem törlődik. A live-score nézet METRIC/PROFESSIONS eseményre is összevont frissítést kér. A stabil megfigyelési kapu és a jogosultságok változatlanok; nincs automatikus guildírás.

Mortoize's GuildRosterManager 2.1.0-RC1

Install ElvUI_GRM under Interface/AddOns. Enable ElvUI and ElvUI_InspectData.
Remove the old GuildRosterManager335 addon folder and replace any previous
ElvUI_GRM folder with the one from this ZIP. When updating ElvUI_GRM, keep
its SavedVariables to preserve existing settings and roster data.
Open the full roster with /grm, /egrm or /ec → Guild Roster Manager.
GearLens 0.10.0-RC1 provides original GS and GLS through InspectData.
GRM now saves both scores for each observed build, including the GLS model
version, profile and observation time. Saved GLS is synchronized to readers.
Guild Notes retain the compact GS format. Modern peers exchange both scores,
while older peers receive the original GS-only profile fields.

Open the separate help window with /grm help or /grmhelp. The English
and Magyar buttons switch the language of all 12 help topics.

Options, guild setup, rank mapping and note automation live in /ec under
Mortoize's GuildRosterManager. Capture settings live under InspectData.
Readers can browse synchronized links and see unambiguous readable notes
grouped locally. An officer with GRM must publish links whose source notes
the reader cannot see. The reader's roster view does not write or sync links.

Native guild writes are off by default, including when upgrading older saved
settings. Enable Guildmódosítások engedélyezése under /ec → GRM → Note-kezelés
to allow authorized note, rank and removal operations. Individual automatic
operations have their own switches. Automatic Officer Note link publishing
is opt-in. Reader grouping and receiving synchronization remain available.
