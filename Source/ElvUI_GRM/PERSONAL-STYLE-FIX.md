# 2.4.0-beta2 – ElvUI és képernyőterv szerinti javítás

A felhasználó beta1-es élő képe bizonyította a vizuális eltérést. Az előző offline widgetteszt helyettesítette a skinfüggvényeket, ezért a hívás meglétét ellenőrizte, a valódi textúra-eltávolítást nem.

## Reprodukált ok

1. A subview-, művelet- és karaktergombok először üres felirattal készülnek. UIStyle.Control a nem üres szöveget követelte meg a HandleButton hívásához, majd kihagyáskor is készre jelölte a vezérlőt. A beta1 eredeti ZIP-jével, valódi ElvUI skinfüggvényekkel 42 gombnál reprodukálható; javítva mind a 42 előre skinezett.
2. Névtelen UIPanelButtonTemplate/InputBoxTemplate esetén a név alapján elrejtett Left/Middle/Right nem elegendő. A fork eredeti StripTextures eljárása távolítja el a maradék díszítő textúrákat, a szöveg megtartásával.
3. A támogatott forkban nincs E.media.textcolor. A GameFontNormal örökölt sárgája helyett a natív HIGHLIGHT_FONT_COLOR adja az általános szövegszínt. Arany szekciócím és kék kijelölés marad; eredményállapotok szemantikusak.
4. LockHighlight önmagában nem tartós kiválasztási stílus. Kék kitöltés, aláhúzás, keret és szövegszín jelenik meg; egérelhúzáskor megmarad.

## Összevetés a jóváhagyott tervvel

| Területek | Javított megvalósítás |
|---|---|
| Közös navigáció | Lapos ElvUI gombok; aktív fejezet/alnézet kék kitöltés és aláhúzás; olvasható rendes szöveg |
| Bal karakterlista | 180-as oldalsáv, egyszerű karakter-/szint-/class-/realm sorok; a kiválasztott karakter kék; láblécre nem lógó sorok |
| Kontextus és műveletek | Kereső, Keresés és Frissítés a fejlécben; szűrőtörlés az oldalsáv láblécében; csak kapcsolódó műveletek a tartalom felett |
| S02 karakterlap | Háromrészes identitás/pénz/felszerelés sáv; öt csoportosított, közvetlenül kattintható sorokat tartalmazó panel; szélesen 3+2 elrendezés |
| Táblák és mátrixok | Elkülönített fejléc, finom sorváltás és választójelölés, megfelelő oszlopszélességek, állapotszínek, karakterhez kötött részletcím |
| Panelek és fontok | ElvUI saját sablon/skin/font; panelárnyalat a profil háttérszínéből; a nagyobb profilfont növeli a sor- és kártyaméretet |

A skin teszt a telepített ElvUI unmodified HandleButton, HandleEditBox és StripTextures függvénytörzseit hajtja végre, és a kiadott beta1 negatív fixture-jét is ellenőrzi. A geometria eredeti dropdown/skinfuttatás és natív rajzprimitíveket helyettesítő fixture alapján ellenőrzött. Ez nem élő kliensrender; a 40 képernyő teljes játékbeli elfogadását nem állítja.

A helyi adatok, megőrzött indexeredmény, minimális guildprofil és átmeneti online szakmalink kommunikációs köre változatlan.
