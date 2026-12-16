# GRM 2.5.0-beta2 – aktív beviteli mezők

A teljes GRM felület egysoros és többsoros szerkesztői, keresői, másolható import/export mezői és az ElvUI konfiguráció mezői közös stílust kapnak. Tényleges fókuszban tartós Mortoize-kék (76b8e7) keret látszik, a kurzor a natív EditBoxé; SetBlinkSpeed(0.5), ahol a kliens támogatja. A hover nem jelent aktív bevitelt. Blur, tiltás, elrejtés és újrafelhasználás feloldja az aktív állapotot. Profil-/skin-színfrissítés közben az aktív keret megmarad, majd a legújabb nyugalmi RGBA áll vissza.

Nincs egérfogó overlay vagy rajzolt álkurzor. A backdrop az input alatt marad. Görgethető többsoros szövegnél a látható viewport kap keretet. A meglévő kijelölés, gépelés, Enter/Escape és submit callbackek megmaradnak. Az EC saját single/multiline/range pooljai az eredeti AceGUI widgetet használják; a standard widgetpool és más addonok nincsenek globálisan patchelve.

37 futó UI-konstruktorból származó mező, 23 actual EC input és 3 range számbox szerepel a célzott regresszióban. A kiadott beta1 a negatív fixture; a hide/disable/re-enable/profile/pool állapotok és a korábbi kereső callbackek külön ellenőrzöttek. Native AceGUI/ElvUI Lua törzsek, szintetikus C input/visibility primitívek: ez nem élő kliensben igazolt kurzor/render. A korábbi navigáció/görgetés/adatvédelem továbbra is a saját regresszióján fut. Részletes UI audit: UI-DESIGN-AUDIT-HU.md.
