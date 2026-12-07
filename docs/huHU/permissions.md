# Jogosultságok és rangpárok

OLVASÓ
Minden aktuális, natív guildtag olvasó. Nyilvános addonadatot kaphat, a megosztott adatokat nem szerkesztheti.

SZERKESZTŐ
A bejelentkezett karakter akkor szerkesztő, ha a kliens engedi a Guild Note vagy az Officer Note írását a CanEditPublicNote vagy CanEditOfficerNote szerint. Külön funkciónkénti szerkesztőmátrixot nem kell beállítani. A rangok szerkesztői jelölése a távoli partnerek ellenőrzésére is szolgál. A szerkesztők kezelhetik a main–alt kapcsolatokat, címkéket, profilokat és kérelmeket.

VÉDETT HOZZÁFÉRÉS
A Raid Note, Private Note és Warning közös rangküszöbe befoglaló. Az adott rang és a magasabb rangú olvasók láthatják ezeket. A szerkesztők a küszöbtől függetlenül olvashatják és szerkeszthetik a védett adatokat. Jogosult szerkesztő beállíthatja a küszöböt, az 1–24 hónapos inaktivitási időt és a Main -> Alt rangpárokat. Az alapérték három 30 napos hónap. A main–alt kapcsolat nem biztosít másik karaktertől örökölt jogot.

MAIN -> ALT RANGPÁROK
Egy natív rang lehet mainre alkalmatlan, vagy hozzárendelhetsz egy cél alt-rangot. Például Officer -> Officer Alt, Raider -> Alt. A hozzárendelés a kézi mainválasztás egyik feltétele, és megadja az automatikus alt-rangigazítás célját.

Az automatikus rangigazítás helyi beállítás. Egy natív ranglépést küld, majd megvárja az elvárt rang visszaigazolását. Eltérő rang, elmaradt nyugtázás, guild- vagy ranglistaváltás és jogosultságvesztés esetén megáll. A mainek rangját magától nem módosítja.

A karaktermenü Choose target rank művelete megnyitja a célranglistát, ahol az automatikus alt-rangigazítás kapcsolójától függetlenül indíthatsz kézi, többlépéses rangváltást. A Stop leállítja a hátralévő lépéseket. Saját karakterre, guildmaster-átadásra és a natív hatáskörön kívüli célokra nem fut. Ha egy altot sikeresen a beállított rangpártól eltérő rangra teszel, helyi kivétel jön létre. A Resume automatic Alt mapping törli a kivételt. Main-, rangpár- vagy ranglistaváltozás esetén lejár. A kivételek nem szinkronizálódnak, ezért egy automatikus végrehajtót használjatok.

A natív műveletekhez a guildírás főkapcsolója és a művelet pillanatában érvényes WoW-jogosultság szükséges.
