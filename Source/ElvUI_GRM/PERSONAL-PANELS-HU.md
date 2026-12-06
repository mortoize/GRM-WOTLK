## 2.6.0-RC1 — 2026-12-03

A Felszerelés egy karakter kiválasztásakor karakterlapot nyit: anatómiai slotelrendezés, mellette értelmezett és időbélyeggel jelölt mentett karakterstatok, alatta összevont upgrade-/lootforrás-lista. Kisebb ablakban a statok a felszerelés alá kerülnek; az egész tartalom görgethető. Az eredeti GS / GLS és profil-/részlegességi adatok megmaradnak.

A Keress upgrade-et a helyi Merfin AtlasLoot adatmodulokat olvassa. Kizárólag 5 / 10 / 25 fős dungeon-/raid-források szerepelnek; ennyi a forrásszűrő. Az értékelést kizárólag a GearLens végzi egyező gear-/talentkörnyezetből. Hiányzó kontextus vagy itemcache esetén magyarázat jelenik meg. Minden találatnál az instance, boss, difficulty, létszám és a pontos Merfin-oldalt nyitó gomb látszik. Részleges eredmény külön jelölt.

A Tárolók alatt külön látható Táskák / Bank / Keyring / Guildbank vezérlők vannak. A Bank a mentett banktáskákat és slotokat használja; nem megfigyelt banknál banknyitást kérő üzenet jelenik meg. A receptlista natív szakmanézetet, szakmaválasztót, név szerinti keresést és valódi output-/reagensadatokat kap. A gyártási terv és skill útmutató kikerült a navigációból.

A reputációk színes standing-/progress-sávval és összecsukható csoportokkal jelennek meg. A megfigyelt natív kategóriát használjuk; régi, kategória nélküli mentésnél standing szerinti csoportosítás látszik. A kategóriagyűjtés nem bontja ki a játékos natív reputációs fejléceit.

A Haladás helyett Questek / Currency látszik. A Quest log csak az aktív Questeket mutatja, névvel; a leadhatók megmaradnak, a completed history nincs a listában. Az Elérhető Questek és a Navigáció az új Carbonite Revisited CharacterBridge-et használja. Altoknál a navigáció és az aktuális játékos feltételeiből számított elérhetőség tiltott. A Felszerelés alatt Spellbook / skillek váltja az Ismereteket: ikonos, kategorizált, kereshető, kizárólag olvasható mentett Spellbook.

A kiadás teljes kliensrestartot igényel az új TOC-modulokhoz. A csomag elkészítése nem telepíti az addont és nem módosítja a WTF-adatokat. Offline és élő kliensellenőrzés külön kezelendő.

Az alábbi audit a korábbi megjelenítés történeti leírása. A jelenlegi navigációban 23 célpont szerepel; a 41 régi adatolvasó integrációs kompatibilitásból megmaradt.

# GRM 2.5.0-beta1 – panelaudit és összevonás

2026-11-28. A felhasználó a funkcióban azonos, csupán más megjelenítésű panelek összevonását és az áttekinthetőség vizsgálatát kérte. A főablak kilenc útját, a Saját karakterek kilenc fejezetét, a korábbi 45 navigációs bejegyzést, a 41 adatolvasót és a közös párbeszédablakokat vizsgáltam.

## Eredmény és megjelenítési döntés

**45 bejegyzés helyett 29 célpont.** A kilenc fejezet és mind a 41 adatolvasó megmarad. A lista–mátrix eltérés nem külön panel: a Nézet választó kezeli. Automatikus módban az Összes karakter összevetést, egy karakter kiválasztása listát nyit ugyanazon a panelen. Kifejezett lista/mátrix választás megtartható. Nézetmódváltáskor a karakter, keresés és szűrők megmaradnak; az új megjelenítés elejéről indul. Változatlan környezet háttérfrissítése továbbra sem nullázza a görgetést.

Összevont párok/csoportok: készlet és kereső; felszereléslista és gearmátrix; receptlista/ismeret/katalógus; reputációs haladás/összevetés/cél; currencylista/mátrix; questlista/előzmény-összevetés; achievementlista/mátrix; mount-companion lista/mátrix. A spellbook/weapon skill/nyelv rokon adatai közös Ismeretek panelt kapnak. A Foglaltság és Teendők ismételt elhelyezése megszűnik. A Beállítások és Súgó azonos célra mutató második személyes menüpontja megszűnik; a főablakból továbbra is az ElvUI konfiguráció és beépített súgó nyílik.

A felszerelés általános Név/Érték/Környezet oszlopai helyett Slot, Tárgy, ilvl, Enchant, Gemek jelennek meg. Az ismert üres slot különbözik a nem megfigyelttől. Rövid tárgylinkből nem állítunk hiányzó enchantot vagy gemet; a WotLK gem-effect azonosító nem tárgyazonosító. A közös tulajdonos/adatidő egyéni listában a kontextusba/láblécbe kerül, heterogén időpontok a sorokban maradnak. A gazdag részlet nem másolja meg újra a táblázatot; mátrixnál a kiválasztott cellát mutatja. A puszta stat/currency/spell sor megnyitása nem visz indokolatlanul karakterlapra.

## Fejezetek

| Fejezet | Megmaradó célpontok |
| --- | --- |
| Áttekintés | Karakterek, Karakterlap |
| Tárolók | Tárolók, Foglaltság, Készlet / keresés, Mentett guildbankok |
| Felszerelés | Felszerelés, Talent / glyph, Karakterstatok, Lootforrások, Upgrade-ek |
| Szakmák | Szakmák / skillek, Receptek, Gyártási terv, Skill útmutató |
| Reputációk | Reputációk |
| Haladás | Currency, Questek, Ismeretek, Szintfejlődés |
| Gyűjtemény | Achievementek, Mount / companion |
| Időzítők | Teendők / cooldown, Levelek, Aukciók / licitek, Naptár |
| Adatkezelés | Adatfrissesség, Friends, Helyi archívum |

## Minden személyes panel értékelése

| Panel | Megfelelő megjelenítés és döntés |
| --- | --- |
| Karakterek | Két soros identitás + összehasonlítható mutatók; jobbra igazított mennyiségek. Több karakter gyors áttekintésére való. |
| Karakterlap | Három összesítő blokk + öt témakártya; egy karakter összefüggéseire való. Az összesítővel együtt megmarad. |
| Tárolók | Fizikai slotrács. A táska/bank/keyring a Nézet választóban, konkrét tároló külön választható. |
| Foglaltság | Tárolónkénti szabad/összes kapacitás és típusbontás. Csak a Tárolók fejezetben, mert kapacitásra válaszol. |
| Készlet / keresés | Egy panel: tárgyankénti összesítés vagy tulajdonos/hely szerinti előfordulások. Azonos keresés és forrásszűrés. |
| Mentett guildbankok | Mentett guildbank/lap szerinti tartalom; elkülönül a személyes készlettől. Saját karakterhez megfigyelt guildkötés szükséges. |
| Felszerelés | Egy panel: slotrendű lista ilvl/enchant/gem oszlopokkal vagy altmátrix. A lista és mátrix is rögzített anatómiai sorrendű. |
| Talent / glyph | Mentett talentfák és glyphök vizuális táblán; a sorlista nem mutatná a fa szerkezetét. |
| Karakterstatok | Stat/csoport és mentett érték; az ismétlődő saját név és közös adatidő elhagyható. |
| Lootforrások | Tárgy–boss–difficulty–forrás találati lista; azt mondja meg, honnan szerezhető meg. |
| Upgrade-ek | Kiválasztott karakterre és slotra értékelt jelöltlista; azt mondja meg, mit érdemes összevetni. A lootforrással nem azonos feladat. |
| Szakmák / skillek | Primary/secondary skill áttekintés rankkal és megfigyelt specializációval; receptek és gyártás külön feladatok. |
| Receptek | Egy panel: ismert receptek, altok receptismerete vagy tanulási katalógus; késztermék és reagens a részletben. |
| Gyártási terv | Reagensigény/készlet/hiány és casts; a tervezés külön feladat az ismert receptek böngészésétől. |
| Skill útmutató | Current/yellow/grey referencia és jelöltek; a skillfejlesztéshez kapcsolódó cél különbözik a receptismerettől. |
| Reputációk | Egy panel: sávos egyéni haladás, altmátrix vagy cél/hiány; megszűnt a három külön navigációs pont. |
| Currency | Egy panel: egyéni mennyiséglista vagy altmátrix. Egy karakter listájában két érdemi oszlop. |
| Questek | Egy panel: mentett questnapló/előzmény és jutalmak vagy altok történeti összevetése. |
| Ismeretek | Spellbook, weapon skill és nyelv közös Ismeretek panelen, típusválasztással. Rokon adatok csoportosítása, nem adatvesztés. |
| Szintfejlődés | XP/rested és történeti szintfejlődési referencia; nem második karakteráttekintés. |
| Achievementek | Egy panel: lista/kritériumok vagy altmátrix; kategóriaszűrő, kijelölt karakter mentett kritériumai a részletben. |
| Mount / companion | Egy panel: mount/companion lista vagy altmátrix; a tanulhatósági szűrő csak ide tartozik. |
| Teendők / cooldown | Lejárat szerint vizsgálható teendő/cooldown/raidmentés lista; csak az Időzítők fejezetben. |
| Levelek | Levelek és kapcsolódó mellékletek, állapot/lejárat. Nem általános tárgylista; a levélazonosság megmarad. |
| Aukciók / licitek | Eladás/licitek, mennyiség, ár és piac; célzott aukciótípus/piac szűrővel. |
| Naptár | Havi időbeli elhelyezés. A teendőlista és a naptár eltérő kérdésre válaszol, ezért megmarad mindkettő. |
| Adatfrissesség | Adatkör–állapot–idő–frissítéshez szükséges lépés; innen adatkör megnyitása és helyi karbantartás. |
| Friends | Mentett kapcsolatok listája; a guild Taglista eltérő adatkör és jogosultság. |
| Helyi archívum | Egy helyi export/import munkafolyamat előnézettel. A főablak guild exportja eltérő adat, nem vonható össze automatikusan. |

## Főablak és párbeszédablakok

| Főpanel | Döntés |
| --- | --- |
| Taglista | Guildtagok/main-alt és hitelesített minimális jelentések egy helyen; külön Guildprofilok nincs. |
| Saját karakterek | A jelen audit szerinti helyi adattár és 29 célpont. Nem guildnézet. |
| Napló | Múltbeli események és audit, nem aktuális taglista. Megmarad. |
| Szinkron | Engedélyezett guildadatok közlése/állapota, nem saját adattár. Megmarad. |
| Export / Import | Guild-adatkör; a saját helyi archívummal nem azonos tartalom. Megmarad. |
| Beállítások | Már az ElvUI központi opcióit nyitja. Nincs újabb párhuzamos beállítópanel. |
| Kérelmek | Jóváhagyandó műveletek; nem a szabályok másik nézete. Megmarad. |
| Szabályok | Policyk/validáció beállítása; nem kérelemfeldolgozás. Megmarad. |
| Súgó | Már a közös beépített súgót nyitja. Megmarad. |

A főpanel-rendszert forrásból vizsgáltam; ebben a kiadásban a guild-főpanelek elrendezését nem írtam át. Az audit nem állítja, hogy a forrásból minden kliensbeli elrendezési hibát ki lehet zárni.

A korábbi 800×650-es, mindenütt azonos Nézet/források ablak helyett kompakt, újrahasznált Panel beállításai ablak van. Készletnél források, leveleknél mellékletek, gyűjteménynél ismertség/tanulhatóság, guildbanknál bank/lap, aukciónál típus/piac, upgrade-nél megfelelő készletforrások és pozitív összevetés jelenik meg. Archívum- és realmtörlés nem készletforrás-beállítás. A tartalmi Szűrők csak kapcsolódó mezőket mutat: például felszerelési slot, achievement-kategória, szakma vagy reputációcél. A lejárat/eseménytípus/tanulhatóság sem jelenik meg három idegen beállításként minden panelen. A sorműveletek csak a kijelölt rekordhoz használható műveletet mutatják; a helyi karbantartás guildbanknál nem kínál aukciótörlést, aukciónál banktörlést. A karaktercsoport-választás, összevetési cohort, törlési előnézet és archívum megmaradó külön feladat; indokoltan külön párbeszédablak.

## Ellenőrzés és korlát

A kiadott beta4 navigációját az eredeti ZIP-ből olvasott regresszió veti össze az új útvonalakkal. Az eredeti FrameXML dropdown és ElvUI dropdown-skin törzse három méreten ellenőrzi a nézetválasztó és a fülek szétválasztását. A panelteszt végigmegy a célpontokon, módokon, automatikus karakterváltáson, megőrzött keresésen/szűrőkön, slotrenden, ismeretlen enhancementeken, gem-effect megfeleltetésen, kontextusfüggő kontrollokon és az indexhiba utáni helylista-megőrzésen. A korábbi sajátregistry/görgetés, natív skin, indulás és guild-szerződés regressziók megmaradnak.

A futó 2.4.0-beta3-ból csak az áttekintés/felszerelés volt megfigyelhető. A felhasználó fizikai Escape-pel leállította a gépvezérlést; ezt követően nem folytattam. Az új 2.5.0-beta1 nincs élőben renderelve vagy telepítve. Ez forrásaudit és offline ellenőrzött megvalósítás, nem minden játékbeli képernyő hibamentességének vagy teljes Altoholic-paritásának igazolása. Aktuális eredmények: PERSONAL-DATA-RESULTS.json; teljes 41-es megfeleltetés: PERSONAL-PANEL-AUDIT.json. A korábbi képernyőtervek és kiadások változatlan történeti referenciák.
