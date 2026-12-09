# Mentett megfigyelések és Public Note

A GRM az InspectData saját, natív megfigyeléseiből eltárolt guildadatokat induláskor és rosterfrissítéskor is átveszi. Ehhez a karakternek nem kell célpontnak vagy elérhető unitnak lennie. Az átvétel nyolc karakteres részletekben fut, és nem indít új inspectet. A peer által közölt, csak olvasásra szánt profil ettől külön adatforrás marad.

A GS és a GLS külön érték. Az aktívként megfigyelt Build 1/2 megőrzi a saját spec-, score- és GLS-adatait; az inaktív build nem nullázódik. Az ismert iLvl és natív szakmanév is átkerül. A mentett megfigyelés eredeti idejét megtartjuk, és régebbi adat nem ír felül újabb megfigyelést vagy újabb kézi korrekciót. A részleges GLS részleges marad; nem lesz belőle GS.

Az automatikus Public Note-frissítéshez továbbra is szükséges a saját guild és karakter egyezése, az azonos snapshothoz tartozó metric, megbízható Talent és teljes PvE gear, a tíz másodperces stabilitás, valamint az automatikus írás és a guildírás bekapcsolása. A mentett megfigyelés a legutóbbi ismert állapot; a feldolgozása nem bizonyít friss inspectet. Combat, hiányzó natív írási jog vagy megváltozott snapshot esetén nincs automatikus írás. A note-ot csak a natív roster visszaigazolása után tekintjük mentettnek.

A **Write Guild Note** gomb és a karaktermenü ugyanilyen művelete kifejezett, egy karakterre szóló mentés. Nem szükséges Shiftet nyomni ahhoz, hogy lecserélje a jelenlegi Public Note-ot. A kattintáskor látott note időközbeni megváltozása továbbra is megállítja a mentést; ilyenkor a friss tartalmat kell áttekinteni. Ez nem kapcsolja be az összes nem kezelt note automatikus felülírását.

A támogatott részleges profilformák, például `BDK/UDK, 6.2k` és `Prot/Holy, 5.0k`, kezelt profilként felismerhetők. Az egyetlen score-t nem rendeljük találomra valamelyik spechez. A szabad szöveges megjegyzés automatikus védelme és az Officer Note pénzügyi/kapcsolati védelme megmarad.

A hordozható regresszió: `python -X utf8 Development/test_shared_cache_notes.py`. A `regression.py` és a kiadási CI a tesztet kötelezően futtatja. A megismételhető tesztinputok API-/adatséma-kompatibilitást bizonyítanak, nem egyező addonverziót követelnek.
