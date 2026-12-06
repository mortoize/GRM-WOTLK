# 2.4.0-beta3 – karakterválasztás az aktuális nézetben

Példa: Felszerelés / Felszerelés alatt Mortoize látszik. A bal oldali másik karakterre kattintás ugyanitt annak gearjét mutatja. Nem nyit karakterlapot. A kereső, slot-/tárgyszűrők és rendezés megmaradnak. Az Összes karakter ugyanitt a teljes illeszkedő saját hatókört mutatja. A konkrét régi tárolópozíció és sor-részlet elengedése megakadályozza a rossz karakterre érvényes üres szűrést.

A kijelölés fejezet-/alnézetváltáskor is megmarad. A mátrix egy kiválasztott karakterrel egy karakteroszlopot ad; a Karakterek gombbal egyéni, többes összevetés nyitható. Ennek nevei megjelennek a kontextusban. Összes karakter feloldja a többes választást is. A keresés megtartja a kiválasztott karakter hatókörét.

A karakterlap külön a bal oldali Karakterlap gombbal vagy az Áttekintés alnézetéből nyílik. Az összesítő karaktersora továbbra is kifejezett karakterlap-link. Ha karakterlaphoz vagy talentfához nincs egyéni kijelölés, választást kér, nem választja ki rejtetten a bejelentkezett karaktert. Az oldal közben nyitva marad.

Karakterhatókör-váltáskor a korábbi sorok és részletek eltűnnek az új olvasás végéig. Hibás új olvasás sem hozza vissza az előző karakter adatait az új kontextus alatt. Azonos hatókör egyszerű frissítése továbbra is megtarthatja az utolsó sikeres eredményt. A guildbank közös adat: kiválasztott karakternél annak megfigyelt guildjére és account/realm hatókörére szűkül, ismeretlen guildnél ezt jelzi. Összes karakterrel a mentett bankok böngészése megmarad. A loot-/egyéb referenciakatalógusok továbbra is forrásadatok, a személyes állapot a kiválasztás szerint értendő.

Offline ellenőrzés: a kiadott 2.4.0-beta2 ZIP-ből a valódi oldalsó kattintással reprodukált főképre ugrás; a javított teljes TOC és mind a 41 helyi olvasóút ugyanilyen kattintással. Ellenőrzött a sorok tulajdonosa, a mátrixok hatóköre, az összes karakter, az egyéni összevetés, keresés, külön karakterlap, guildbank és olvasási hiba utáni karakterhatár. Részletes eredmény: PERSONAL-DATA-RESULTS.json. Ez nem játékbeli renderpróba.
