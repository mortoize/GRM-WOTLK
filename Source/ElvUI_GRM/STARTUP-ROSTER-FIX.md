# GRM 2.3.0-beta2 — indulás, Taglista, elrendezés

A 2026-11-27 15:22:33 hibában a PersonalIntegrations fájlszintű bindingcímkéje a később betöltött HelpLocale.Translate függvényt hívta. Az előző funkcionális fixture előre létrehozta ezt a függvényt, ezért nem fedte le a valódi indulási sorrendet. A HelpLocale most közvetlenül Bootstrap után töltődik. A bindingcímkék a SavedVariables visszaállítása után és nyelvváltáskor frissülnek.

Az új cold-start teszt semmilyen előre létrehozott GRM objektumot nem használ a TOC futtatása közben. A kiadott beta1 ZIP-ben a pontos Translate nil hibát reprodukálja; a beta2 minden TOC-beli Lua-fájlja betöltődik. Az eredmény nem élő login-/taintigazolás.

Felhasználói kérésre a külön Guildprofilok panel és menüpont megszűnt. A kapott kompakt jelentés a Taglista meglévő adatmegjelenítését, részleteit és keresését frissíti. A belső forrásjelölt reported store megmarad: önközlés nem natív inspect. A reportból választott érték idő szerint versenyez a natív/kézi mezővel; másik spechez kötött pont nem kerül át. Natív profil, note-preview bemenet és továbbküldött natív adat nem íródik át.

A Saját karakterek fejléc/cím/választó/kereső külön méretezett sorokat kapott. A dropdown látható kerete, szövege és nyila az ElvUI skin után kap határokat. A megjelenített adatsorok a lapozó és lábléc fölött állnak meg. A nagy + méretezőgombot kis natív fogantyú váltja. Az elrendezési ellenőrzés eredeti FrameXML-t és a tényleges helyi ElvUI HandleDropDownBox függvényt futtat 1006×538, 1206×598 és 1500×800 tartalomméreten, fixture-owned geometriával. Játékbeli renderpróba még szükséges.

A guild payload, ütemezés, hitelesítés és a kizárólag RAM-ban élő szakmalink szabályai változatlanok. Adatbázismigráció és élő telepítés nincs.
