# Kérelmek jóváhagyása

BEÉRKEZETT KÉRELMEK

Nyisd meg a Requests fület vagy használd a /grm requests parancsot. Válassz ki egy sort, és ellenőrizd a kérelmet, az aktuális értékeket és a tervezett változást. Az Approve után megerősítő ablak védi a műveletet a véletlen kattintástól.

Kezdetben a fogadó officer a kérelem kezelője. Több példány esetén meghatározott szabály dönti el, melyik kezelő marad. Más officerek láthatják a kérelmet, de az aktuális kezelő dönthet róla. Ha offline, egy jogosult officer átveheti, majd újra ellenőrizheti a jelenlegi állapotot.

Az ötmásodperces terjedési idő csökkenti a párhuzamos döntések esélyét. Az azonos kérelmek ötperces időszakban összevonhatók. A lista legfeljebb 300 rekordot tart. A régi lezárt rekordok kiszorulhatnak, hogy legyen hely az új kérelmeknek.

Ha a forrásadatok közben megváltoztak, a jóváhagyás leáll. Ellenőrizd az új adatokat, majd a Review current baseline gombbal állítsd be az új összehasonlítási alapot. Egy később érkező függő példány nem ír felül lezárt döntést.

A Verify target, Verify mouseover vagy Verify /who ellenőrzi a külső karakter létezését. Ettől még nem kerül be a rosterbe, a jóváhagyás külön lépés.

A sorba állított natív note-írás az előző note pontos szövegét várja. Ha írás előtt módosul, a művelet megáll. A jóváhagyott natív írást visszaolvasás erősíti meg. Időtúllépésnél vagy félbeszakított /reload után a kérelem felülvizsgálandó állapotba kerül. Ellenőrizd az addonban lévő kapcsolatot és a Blizzard note-ot, mielőtt ismét próbálkoznál.

A kérelmező semleges eredményt kap, a belső elutasítás szövege nem kerül automatikusan vissza whisperben. Kapcsolati szakadásnál párhuzamos emberi döntések továbbra is előfordulhatnak. A kérelemkezelés nem szerveroldali tranzakció.
