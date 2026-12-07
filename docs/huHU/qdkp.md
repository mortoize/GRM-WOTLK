# DKP-védelem és natív note-ok

QDKP2 ÉS GUILDDKP VÉDELEM

Egy kapcsolt alt szokásos Officer Note-ja a main neve. Automatikus egyeztetésnél és whisperből jóváhagyott kapcsolatnál a GRM megőrzi a felismert QDKP2-adatrészt. A nem biztonságosan értelmezhető note-ot kihagyja.

A GuildDKP 1.7.78 az N:<net> B:<gross> Officer Note egészét használja, banknál opcionális G jelöléssel. A nettó és bruttó értékeket, illetve a kapcsolt tulajdonos egyenlegét a kliens helyben értelmezi, ha a karakter láthatja az Officer Note-ot. A GRM nem fűz szöveget a DKP-note-hoz, nem módosít egyenleget vagy bankjelölést, nem alakít egyenleget altkapcsolattá, és régi egyenleget sem állít vissza. A védelem akkor is működik, ha a GuildDKP nincs betöltve. A bank tulajdonosa nem automatikusan a karakter mainje. A DKP-tulajdonost és az egyenleget a GuildDKP-ben kezeld.

Kézi mentés, kényszerített tömeges írás és visszaállítás esetén is érvényes a DKP-védelem. Egy biztonságosan azonosított QDKP2 main-előtag csak az adatrész minden bájtjának megtartásával cserélhető. Többértelmű vagy előtag nélküli adatrésznél megáll az írás. A 31 bájtos korlát miatt nem csonkít adatot. Nem DKP-s, szabad szövegű note-ot megfelelő joggal és mentés után kifejezetten felül lehet írni. A DKP-számok nem GearScore-értékek.

A tömeges, a profil- és a kérelemíró újraellenőrzi az engedélyeket a natív írás előtt. A tömeges író az előnézet készítésekor látott note-ot összeveti a jelenlegivel, így egy időközben módosított DKP-note-ot kihagy.

Officer Note-ot igénylő main–alt kérelemnél előbb a note írását igazolja vissza, majd alkalmazza az addonkapcsolatot. Profilkérelemnél a kézi tartalék mező frissülhet a Guild Note visszaigazolása előtt. Sikertelen vagy félbeszakadt írás után a két állapotot külön ellenőrizd.

A GRM natív note-írás előtt helyi biztonsági pillanatképet készít. Tömeges műveletnél egy teljes előzetes mentést használ. Az /ec -> Note-kezelés -> Note-mentések alatt összevetheted a mentést az aktuális adatokkal és külön visszaállíthatod a Guild Note-ot, az Officer Note-ot vagy mindkettőt. A visszaállítás előtt új mentés készül, a megváltozott vagy DKP-védett note-ok kimaradnak. A nyers Officer Note- és DKP-mentések helyben maradnak. Rangváltozást és tageltávolítást a note-mentés nem von vissza.
