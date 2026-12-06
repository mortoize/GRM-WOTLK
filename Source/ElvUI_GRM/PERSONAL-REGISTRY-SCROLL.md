# 2.4.0-beta4 – saját lista és görgetés

## Saját karakterek

A DataStore GetCharacter lekérdezésnél az AceDB alapértelmezett táblája üres kulcsot is létrehozhat. A core GetCharacters listája nem garantált tulajdonosi lista. A korábbi GRM minden felsorolt kulcsot felvett, majd a saját SavedVariables karaktertáblájából később is visszatöltötte. Így metadata-only guild/inspect nevek is tartós saját karakterré válhattak.

Új felvételi feltételek: tényleges GRM-belépés; korábban rögzített natív login; személyes Characters-snapshot (megfigyelési idő, pénz és XP, a nulla is érvényes); vagy kifejezett helyi archívumimport. Class, level, inventory, GS/GLS vagy kulcslétezés nem elég. Az elfogadott eredet jelölése megmarad, így egy később kikapcsolt collector nem tünteti el a már ismert saját karaktert.

A GRM személyes registry 2-es sémája a korábbi bizonytalan rekordokat az aktív saját lista helyett megőrzött elkülönítésbe teszi. A szolgáltatói DataStore/InspectData rekordot nem törli. A következő tényleges belépés visszaveszi a karaktert, megőrzött GRM-adatával. A felhasználói törlési tombstone továbbra is kizár régi adatból; csak tényleges belépés vagy a már létező kifejezett művelet oldhatja fel. Export, tooltip, készletindex és saját mátrix ugyanebből a szűrt registryből olvas.

## Görgetés

A korábbi BuildView minden háttérfrissítésnél nullázta a sorpozíciót; a Detail minden Paintnél nullázta a jobb panelt. Most a frissítés elválasztja a változatlan nézetkörnyezetet a felhasználó új választásától. Háttérolvasás, indexkész callback és azonos adatok újrarajzolása megtartja a pozíciót. A részlet logikai rekordazonosságot használ, nem az átmeneti Lua-tábla címét vagy változó timestampet. A kijelölt sort az új modellhez köti újra. Más rekordra kattintás és tényleges nézet-/karakter-/szűrő-/rendezés-/keresésváltás új pozíciót ad. Rövidülő tartalom természetesen korlátozza a maradó pozíciót.

## Bizonyíték és korlát

Az eredeti beta3 teljes TOC-jával reprodukált a foreign/default/inspect kulcsok és a régi GRM-rekord felvétele, valamint a pager utáni háttérfrissítés és a jobb panel visszaugrása. A javítás szintetikus natív widgetfixture-en ellenőrzi az elkülönítést, adatmegőrzést, későbbi logint, collector kikapcsolását, törlést/visszatérést, nulla pénz/XP érvényességét, indexkizárást és a lista/rács/karakterlap/részlet pozícióit. Az opcionális probe a helyi mentéseket kizárólag memóriába olvassa, és csak összesített darabszámokat közöl. Nem ír játékmentést. Aktuális eredmények és inputhashek: PERSONAL-DATA-RESULTS.json. Ez nem játékbeli renderpróba.
