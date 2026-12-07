# Szabályok és ellenőrzött dátumok

ELLENŐRZÖTT GUILDSZABÁLYOK

A Rules fülön vagy a /grm rules paranccsal hozz létre elnevezett Promote, Demote vagy Remove szabályt. Szerkeszd a feltételeket, majd kifejezetten engedélyezd és mentsd. Az új szabályok és a három választható példa kikapcsolva indulnak. A példák a két legalacsonyabb guildrangot használják: 14 napos újonc előléptetése, 30 nap inaktivitás utáni lefokozás, illetve 90 nap utáni eltávolítás. Előbb ellenőrizd a tényleges rangneveket.

A feltételek egyszerre érvényesek: forrás- és célrang, szinttartomány, main/alt hatókör, minimális rangban vagy guildben töltött napok, offline napok, olvasható note-ban szereplő szöveg vagy üres note, valamint karakterenkénti kivételek. A note-keresés szó szerinti, kis- és nagybetűtől független. Alapból az egész személynek inaktívnak kell lennie, az összes hozzá tartozó aktuális karakterrel együtt. Ismeretlen dátum vagy utolsó jelenlét nem teljesíti az időfeltételt.

A Preview nem végez natív műveletet. Megmutatja a találatot, a szabályokat, a hiányos adat vagy jogosultság miatti kihagyást és az ütközéseket. Ellentmondó szabályoknál a karakter kimarad. Azonos műveletnél az indokok összevonódnak. A mentett definíciókat és az aktuális előnézetet átnézve válaszd az Execute gombot. Tageltávolításhoz külön, névlistás megerősítés kell. A végrehajtás minden lépésnél újra ellenőrzi a feltételeket és a jogosultságot. Változás esetén készíts új előnézetet. A Stop megszakítja a hátralévő lépéseket. Belépéskor, rostereseményre vagy időzítőre a szabályok nem futnak le felügyelet nélkül.

Az első szkenneléskor a meglévő tagok korábbi csatlakozási és rangdátuma ismeretlen. A firstSeenAt a helyi első észlelés, nem a guildbe lépés. A munkamenetben észlelt belépés és rangváltás megfigyelési dátumot kap. Ha a rang távollét alatt változott, a régi dátum érvénytelenné válik. A rang átnevezése önmagában nem előléptetés. Ellenőrzött dátumot YYYY-MM-DD formában adj meg. Az üres érték ismeretlent jelent. A dátum nem lehet jövőbeli, és az aktuális rang nem kezdődhet a csatlakozás előtt.

A definíciók, kivételek és tagsági dátumok helyi guild- és kliensadatok. Nem kerülnek szinkronba vagy guildpillanatképbe. Használjatok egy officer végrehajtót. A funkció a WotLK-hoz igazított szabályrendszer, egyedi Lua-makrók vagy a modern GRM-makrómotor importálása nélkül.
