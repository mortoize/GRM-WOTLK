# Frissítés és hibaelhárítás

FRISSÍTÉS

Lépj ki a játékból, és cseréld a teljes ElvUI_GRM addonmappát. Ha szeretnéd megőrizni a meglévő beállításokat, mentsd el a SavedVariables fájlokat. A GRM335DB és GRM335CharDB az 1-es sémát használja. A szinkron 2-es protokoll, a guildbeállítás V6, a szerkeszthető JSON-formátum 2-es verziójú. Az új helyi szabály- és dátumtáblák használatához nem kell törölni a mentést. A régi GuildRosterManager335 példányt távolítsd el az AddOns alól. A DKP-note-ot módosító officerek használjanak kompatibilis friss kiadást.

A V6 szabályzat az inaktivitási küszöböt és a Main -> Alt rangpárokat is kezeli. Régi szabályzatot szerkesztő migrálhat. Ha a V5 rangnevek egyértelműen azonosíthatók, a régi rangpárok és olvasási küszöb megmaradnak. Eltávolított vagy többértelmű rang esetén a modul nem talál ki új main-hozzárendelést.

HIBAELHÁRÍTÁS
Nincs szinkronpartner: ellenőrizzétek az azonos guildet, a kompatibilis kiadást, a teljes natív roster betöltését és a szinkronkapcsolókat. A játékbeli guildcsatorna kézbesítését a szerver is befolyásolja.

Nem látszik privát adat: nézd meg a bejelentkezett karakter rangját, a ranglista és a guildszabály állapotát, valamint a vonatkozó olvasási küszöböt. A main–alt kapcsolat nem jogosultság.

Hiányzik a main vagy a score: nézd meg, olvasható-e a note, megérkezett-e a GRM-kapcsolat, illetve van-e használható InspectData-pillanatkép és GearLensScore. Régi mentett score esetén egy elérhető karakter kézi inspectje segíthet.

A kérelem nem alkalmazható: ellenőrizd a kezelőt, az ellenőrzést, a jelenlegi összehasonlítási alapot, a classhoz illő profilt, a guildírás kapcsolóját és a natív note-jogot. Félbeszakított /reload után a művelet felülvizsgálandó. Újrapróbálkozás előtt ellenőrizd a játékbeli note-ot és az addon kapcsolatát.

Az 1-es nyers JSON-pillanatkép importja nem érhető el. A 2-es szerkeszthető JSON és a SavedVariables frissítési út támogatott. Az olvasó exportja csak olvasható mezőket tartalmaz. A védett mező kihagyása nem jelent törlési műveletet.

A szimulált tesztek mellett a guildtesztben külön próbáljátok ki a GM/officer, a védett adatot olvasó rang és a normál tag nézetét.
