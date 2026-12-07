# Szinkron és adatvédelem

2-ES SZINKRONPROTOKOLL

A kommunikáció előtagja GRM335V2. Az 1-es protokoll üzeneteit és a vegyes, nyers pillanatképeket a kliens nem fogadja el. A korábban védett adatot kezelő klienseket is frissíteni kell, mert a régebbi kliens működését egy új példány nem tudja szabályozni.

A GUILD csatorna a partnerek felfedezésére és nyilvános változásjelzésre szolgál. A tényleges adat célzott addon WHISPER üzenetben megy át. Védett jelzést, rekordlistát és adatot csak az adott mezőcsoport olvasására jogosult címzett kap.

A nyilvános és védett hozzáférési szint külön mezőcsoportokat használ: roster, címkék, Guild Note, Raid Note, profil, Private Note, Warning és kérelmek. Az olvasási és írási jogokat külön ellenőrzi. A mezőcsoportoknak külön állapotlenyomatuk van, így egy warning módosítása nem változtatja meg a nyilvános adatok lenyomatát.

A rekordlista alapján a kliens csak a hiányzó vagy eltérő rekordokat kéri le. A törlések külön jelölést kapnak, hogy régebbi partner ne állítsa vissza őket. A warningok önálló rekordok, ezért hosszabb előzmény több kisebb csomagban érkezik.

Az olvasó mezőcsoportonként egy elérhető, jogosult közzétevőt választ. Előnyben részesíti a jogosult GM-et, majd stabil névsorrendet használ. A közzétevők egymással is egyeztetnek. Ettől kevesebb a párhuzamos válasz, hálózati szakadásnál azonban nincs garantált közös vezető vagy konszenzus.

A csomagok ütemezettek, korlátosak és ellenőrzőösszeggel védettek. Elmaradt nyugtázásnál az utolsó rész kiküldésétől számítva legfeljebb két újrapróbálkozás történik. A már feldolgozott átvitel felismerése megakadályozza ugyanannak az adatnak az ismételt alkalmazását. Az ellenőrzőösszeg véletlen sérülést jelez, nem titkosítás vagy digitális aláírás.

A szinkron zárt ablaknál is fut. Az időszakos partnerkeresés 45 másodpercenként történik. Az online partnerek összevont változásjelzést kapnak, az offline karakterek belépéskor zárkóznak fel. Kézi egyeztetéshez a /grm sync és /grm fullsync használható. Ha rejtett Officer Note alapján szeretnétek main–alt kapcsolatot megosztani, egy jogosult kliensnek engedélyeznie kell a kapcsolatok automatikus közzétételét vagy kézzel rögzítenie a kapcsolatot.

Lefokozás után a függő átvitelek jogosultságát újraellenőrzi a kliens, és a többé nem olvasható helyi cache-adatot eltávolítja. Az addonon kívül korábban kimásolt adat nem hívható vissza.
