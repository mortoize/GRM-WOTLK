# A két whisper parancs

KÉT TÁMOGATOTT KÉRELEMCSALÁD
Közös súgó: ?help grm. A régi ?main csak pontosít; DKP-bankkérelem: ?dkp link Mainnév.

?grm main MainCharacter
A küldő karakter hozzákapcsolását kéri a megnevezett mainhez vagy személycsoporthoz.

?grm main none
Önálló személyrekordot kér a küldőnek. Ha a küldő main és altok tartoznak hozzá, előbb kézzel át kell rendezni a rostert.

?profile Ret/Holy, 6.2k/4.3k (Eng, JC)
A küldő profiljának frissítését kéri. Egy build vagy részleges profil is megadható. Jóváhagyáskor a specet a küldő classa alapján ellenőrzi a GRM.

?profile clear
Törli a kézzel megadott tartalék mezőket. A sikeresen felismert értékek megmaradnak, így a generált Guild Note továbbra is tartalmazhat adatot.

Küldd közönséges whisperként egy online, jóváhagyásra jogosult GRM-officernek. A küldőnek nem kell telepítenie az addont. A fogadónak ApproveRequests joga szükséges. A whisper függő kérelmet hoz létre. A kapcsolat, a külső rekord és a natív note csak a jóváhagyási folyamatban változhat.

A kérelem mindig a küldő saját karakteréről szól. Nincs más karaktert megcélzó szerkesztési vagy privát note- és warning-lekérdezési parancs. Külső karakter csak akkor küldhet elfogadható kérelmet, ha a guildszabály engedi. Jóváhagyás előtt targettel, mouseoverrel vagy pontos /who találattal ellenőrizni kell.

# GRM-parancsok és választható értékek

A súgó csak olvas: `?help grm`, `?help grm main`, `?help grm profile`, `?help grm spec [Class]`, `?help grm prof`, `?help grm gs`, `?help grm examples`, `?help grm requests`. A kérdezőnél nem kell addon. Oldalszám és nyelvkód is megadható: `?help grm spec druid 2 huHU`. A folytatáshoz a teljes Tovább parancsot másold. A `?help grm spec all` mind a tíz Classt felsorolja; Class-paraméterként a `deathknight` és `dk` is használható.

| Class | Kanonikus specértékek |
| --- | --- |
| Death Knight | BDK (Blood), FDK (Frost), UDK (Unholy) |
| Druid | Boomy (Balance), Feral (Feral Combat), Resto (Restoration), Cat (Feral Cat), Bear (Feral Bear) |
| Hunter | BM (Beast Mastery), MM (Marksmanship), SV (Survival) |
| Mage | Arc (Arcane), Fire, Frost |
| Paladin | Holy, Prot (Protection), Ret (Retribution) |
| Priest | Disc (Discipline), Holy, SH (Shadow) |
| Rogue | Assa (Assassination), Combat, Sub (Subtlety) |
| Shaman | Ele (Elemental), Enha (Enhancement), Resto (Restoration) |
| Warlock | Affli (Affliction), Demo (Demonology), Destro (Destruction) |
| Warrior | Arms, Fury, Prot (Protection) |

A help ugyanabból a GRM-katalógusból adja az aliasokat, amelyet a kérelmek parsere használ. Az ismeretlen External Classt jóváhagyás előtt ellenőrzik; nincs kitalált Class, szerep vagy Talent-build. A Feral az általános Talent-fa; a Cat és Bear kifejezett szerepválasztás.

Szakmák: Alch = Alchemy; BS = Blacksmithing; Ench = Enchanting; Eng = Engineering; Herb = Herbalism; Insc = Inscription; JC = Jewelcrafting; LW = Leatherworking; Mine = Mining; Skin = Skinning; Tail = Tailoring. Egy vagy két különböző szakma adható meg: `(Eng, JC)`. A teljes angol név és a meglévő aliasok, például az Engi is használható.

Példák (a saját Classodhoz érvényes specet használd):

- `?grm main Mainnév`: main/alt-kapcsolási kérelem; `?grm main none`: kapcsolatbontási kérelem. A DKP-bank külön adat.
- `?grm profile Ret/Holy, 6.2k/4.3k (Eng, JC)`: két Build Paladin karakterhez.
- `?grm profile MM, 5800`: Hunter spec és GS.
- `?grm profile (Eng, JC)`: csak a szakmapár megadása.
- `?profile clear`: kézi mezők törlésének kérelme; a megfigyelt adatok megmaradnak.

A Build 1 és Build 2 semleges Talent-csoporthely, nem MS/OS. A GS kézzel közölt GearScore, a GLS GearLensScore, az iLvl átlagos item level. Whisperben csak GS adható meg: 1000-9999, például 6200, 6.2k vagy 6200 GS. Tizedespontot használj; a vessző profilrészeket választ el. A pontos egész érték a kérelemben is pontos marad. A kihagyott mező megmarad. Egy szakma megadása törli a második kézi szakmát. A bemenet legfeljebb 100 bájt, a kanonikus Guild Note legfeljebb 31 bájt. A nulla nem törlőparancs.

A beérkezett kérelem officer-jóváhagyásra vár. Az applying a végrehajtásra vagy natív note-visszaolvasásra vár. Az approved/rejected végső döntés; a failed/review officer-ellenőrzést kér. Az officer a `/grm requests` alatt dolgozik; két kérés között várj öt másodpercet. A súgó nem hagy jóvá kérelmet és nem ír natív note-ot.


Új rövid parancsok: ?grm spec Fury, ?grm gs 6400, ?grm prof Eng JC. Ezek csak a megnevezett mezőről küldenek jóváhagyandó profilkérelmet; teljes profil törlésére nem használhatók. Mezők együtt: ?grm profile Fury 6400 (Eng, JC); a spec és GS között szóköz vagy vessző is lehet. A saját Classod értékeit használd. A ?grm spec és a ?grm spec warrior/all súgó, a ?grm spec Fury értékbeküldés. Az új GRM-súgó címmel, külön értéksorokkal, beküldési példákkal és eredménymagyarázattal érkezik. A teljes kért spec-/szakmalista több üzenetben automatikusan kijön; a régi explicit oldalszám továbbra működik.
