# Első lépések

GUILD ROSTER MANAGER – WOTLK
ElvUI-kiadás / 2-es protokoll – Mortoize@Icecrown

A roster a /grm paranccsal, a minimapgombbal vagy a Blizzard guildablak GRM gombjával nyitható meg. A roster személyek szerint csoportosít. Egy csoportban látszik a main és az összes hozzá kapcsolt alt. Olvasóként azokat az adatokat böngészheted, keresheted, szűrheted és exportálhatod, amelyekhez a bejelentkezett karakterednek hozzáférése van.

A /grm guilds vagy a Guilds / Purge gomb a mentett, nyilvános guildpillanatképeket nyitja meg. Az archívum csak olvasható. Megnyitása nem változtatja meg az élő jogosultságokat vagy a szinkron hatókörét. A törlés a kiválasztott helyi adatokat távolítja el, a guildbeállításokat és a note-mentéseket megőrzi, a szinkront és a natív automatizálást pedig szünetelteti. A szinkront külön indíthatod újra, az automatizálást az ElvUI beállításaiban engedélyezheted ismét. Az aktuális guildlista a játékból újra felépíthető.

Karakteres nézetek: a Felszerelés karakterlapot nyit, mellette mentett statokkal és alatta Merfin AtlasLoot upgrade-ekkel. Keress upgrade-et, majd válassz 5 / 10 / 25 főt. A Receptek szakmaválasztót és helyi keresőt kapott. A reputációk színes, összecsukható csoportokat mutatnak. A Quest log elrejti a completed history-t; Carbonite-navigáció csak a belépett karakterhez használható. A mentett Spellbook csak olvasható. A Bank a Tárolók alatt külön gombot kapott.

Saját karakterek: a /grm personal minden ismert saját karaktert és helyileg megfigyelt GS/GLS-ét guildtagságtól függetlenül mutatja. A pontszám karakterenként és talent buildenként mentett; eredeti profilja, részleges/régi modell jelzése, snapshotja és megfigyelési ideje guildváltás és kilépés után is megmarad. Ismeretlen pontszámhoz egyszer be kell lépni az adott karakterrel, és megvárni a GearLens számítását. A személyes böngészés nem indít inspectet vagy guildfrissítést.

A /grm help és a /grmhelp az ElvUI beállításaiba épített, kereshető súgót nyitja meg. A /grm requests a kérelmek listáját, a /grm setup vagy /grm permissions az ElvUI guildbeállításait, a /grm backups a natív note-mentéseket nyitja meg. A /grm commands felsorolja a parancsokat. A súgó English / Magyar választója a modul nyelvét állítja. A már létrehozott panelek feliratait a /reload frissíti.

A GRM az eredeti WoW 3.3.5a kliensen fut, 12340-es builddel és 30300-as interface-verzióval. A Retail és a Wrath Classic nem támogatott. Telepítsd külön mappába az ElvUI-t, az ElvUI_InspectData modult és az ElvUI_GRM-et. A GearLens szintén szükséges; a PlayerAlias opcionálisan kapcsolódik.

ELSŐ GUILDBEÁLLÍTÁS
A roster betöltése után a natív Guild Note vagy Officer Note szerkesztésére jogosult karakter megnyithatja a Guildbeállításokat. Állítsd be a védett adatok olvasási rangküszöbét, az inaktivitási időt és a Main -> Alt rangpárokat. Ezek közös, szinkronizált guildszabályok.

A natív guildmódosítás alapból tiltott. Jogosult szerkesztő az /ec -> Mortoize’s GuildRosterManager -> Note-kezelés oldalon engedélyezheti. Az automatikus rangigazítást csak egy olyan officer karakteren érdemes bekapcsolni, akinek van előléptetési és lefokozási joga. Így két kliens nem indít párhuzamos rangmódosítást ugyanarra a karakterre.
