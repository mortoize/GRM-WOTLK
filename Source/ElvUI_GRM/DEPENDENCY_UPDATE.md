# ElvUI_GRM 2.1.2-RC1 – közös pontszám-függőségek

A GRM kötelező függősége az ElvUI_InspectData és ElvUI_GearLens. A GS és GLS számításának szolgáltatója a GearLens; tárolásuk és közös olvasásuk InspectData.
A GRM GS-t kizárólag az InspectData validált GearScore metrikájából olvas; szükség esetén a GearLens publikálását kéri. Nem számolja újra önállóan és nem hív GearScore_GetScore függvényt. Hiányzó/eltérő bemenetnél pending állapot van.
GearScoreLite addon nem szükséges; egyik TOC sem hivatkozik rá. A képlet eredetének GearScoreLite-3x04 szignatúrája történeti azonosító, nem addonhívás vagy függőség.
Közös ellenőrzés: 1070 explicit állítás, 23 sikeres csoport, 118 Lua-fájl fordítása. Élő kliensvalidáció továbbra is szükséges.
Mentésformátum, változónevek és numerikus scoremodell változatlan. Korábbi kiadások megőrizve.
