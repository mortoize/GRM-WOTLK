# Taglista: adatközlés és forgalom

A Taglista sorai, karakterrészletei és tooltipjei forrásjelölt, kompakt adatközlést mutatnak az InspectData külön jelentés-adattárából. Nincs külön Guildprofilok fül. Keresés: spec:, profession: és gls:. A frissebb natív/kézi mező elsőbbséget kap; a kapott jelentés nem válik helyi inspectté vagy automatikus note-írás bemenetévé. A jelentés csak az online küldő identitását, két specjét/aktív buildjét, GS-ét, az eredeti modell/profile/partial/idő metaadatú GLS-ét és elsődleges szakmaszintjeit tartalmazza. A nyilvános main-alt kapcsolat a meglévő GRM-jogokkal és protokollal működik tovább.

Az új guildprofilba nem kerül inventory, nyers viselt gear, táska, bank, levél, reputáció, quest, achievement, currency, receptlista, glyph vagy naptár. Ebben a betában talent tree sem megy át. A helyi nézetek megnyitása nem küld adatot.

A kompakt jelentés adatkerete legfeljebb 512 byte; egy csomag legfeljebb 245 byte. A változásokat összevonja, azonos tartalmat nem küld újra. Minden kimenő rész a GRM meglévő, 0,16 másodperces sorát használja. Fogadáskor és közvetlenül küldés előtt natív guildtagságot ellenőriz; a félbemaradt kérések lejárnak. A partnernek is az új GRM és InspectData kell. A saját jelentés nem ír felül valódi inspect-pillanatképet vagy metricet.
