# Build 1, Build 2 és profilok

BUILD 1 / BUILD 2

A két talenthely semleges buildazonosító. A Build 1 nem feltétlenül a fő spec, és a Build 2 nem feltétlenül az offspec. A GearScore az aktív builddel ténylegesen viselt gearhez tartozik. A táskában lévő inaktív szettből nem készül viselt felszerelésként rögzített pontszám.

A spec, a GS és a szakma külön opcionális profiladat. A részben ismert profil is hasznos. A kézzel megadott érték tartalék, amelyet az adott mező következő sikeres megfigyelése felülírhat. Sikertelen inspect nem töröl ismert értéket. A GRM az InspectData közös során kér inspectet. A GearLensScore külön, verziózott GearLens-metrika az InspectDatából.

A GS és a GLS külön tárolódik a Build 1 és Build 2 profiljában, amikor az adott build viselt felszereléssel megfigyelhető. A GLS mellett megmarad a GearLens-profil, a képletverzió, a bemenet azonosítója, a megfigyelés időpontja és a részleges becslés jelölése. Rögzítés előtt az InspectData pillanatképének egyeznie kell az aktuális gearrel és aktív talentekkel. Ha új szetthez nincs érvényes GLS, a build korábbi GLS-e érvénytelenné válik. A másik build megőrzi a saját megfigyelt értékét.

A mentett GLS kilépés után is elérhető, és része a nyilvános, szinkronizált profilnak. Olvasóként a megosztott pontot helyi inspect nélkül is láthatod. A GearLens 0.10.0-RC1 a saját eredeti GS motorját kikapcsolt kompatibilitási API mellett is átadja. A natív Guild Note tömör, GS-alapú formátumot használ. A GLS addonprofil-adatként szinkronizálódik. Régebbi GRM-partner a kompatibilis GS-alapú profilt kapja, a frissített partnerek mindkét pontot megosztják.

Teljes formátumpélda: Ret/Holy, 6.2k/4.3k (Eng, JC)
A natív note 31 bájtos korlátja miatt a GRM szükség esetén tömöríti az írásjeleket. A QDKP2-adatrészt soha nem csonkítja. Olvasáskor többek között a 6.3 MM vagy a Prot 5.4 / Holy 5.3 is felismerhető. A tank rövidítés kasztfüggő, a név szerint megadott spec elsőbbséget élvez. A megjelenítéshez használt rugalmas felismerés mellett az automatikus írás szigorú ellenőrzést végez.

A rögzítéshez teljes talent- és felszerelésadat, majd 10 másodperc változatlan állapot szükséges. Talentváltáskor a régi szett várakozó marad, kivéve ha pontosan ismert build–szett párosítás. Saját, közösen használt vagy szokatlan szettnél a /grm confirmgear rögzíti a jóváhagyást, a stabilitás ellenőrzése továbbra is fut. Harc és az 10725-ös chicken trinket késlelteti a rögzítést. A statok és a várakozás nem bizonyítják, hogy egy frissen váltott szett valóban a végleges összeállítás.

Ha a viselt, nem kozmetikai tárgyak több mint felén saját resilience van, a szett PvP-nek számít. Ilyenkor a GRM megőrzi az utolsó megbízható PvE profilt, és kihagyja a rögzítést és az automatikus Guild Note-írást. Egy-két resilience-es darab belefér. A gemekből és enchantokból jövő resilience nem számít a küszöbbe. PvE-re váltáskor új stabilitási várakozás indul. A /grm confirmgear a PvP-kizárást nem kerüli meg.

Az automatikus Guild Note-íráshoz friss, stabil megfigyelés, tényleges eltérés, engedélyezett guildírás és natív jogosultság kell. Karakterenként legalább 60 másodperc telik el két tényleges automatikus írás között. A spec–GS párok sorrendjének változása, egyenértékű specnév vagy azonos megjelenítési pontosságú GS nem vált ki fölösleges írást. A párosítás és az ismétlődő buildek megmaradnak.

A megosztott profil csak kijelölt build-, pontszám- és szakmamezőket tartalmaz. A belső cache és a nyers Officer Note nem része. Olvasó kliens jelenthet saját megfigyelést jogosult profilközzétevőnek. Más karakter profilját csak megfelelő jogosultsággal szerkesztheti, a kézi profilkérelemhez officer-jóváhagyás kell.
