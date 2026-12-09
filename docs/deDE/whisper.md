# Die beiden Flüsterbefehle

ZWEI ANTRAGSFAMILIES
Gemeinsame Hilfe: ?help grm. Die alte ?main klärt nur; DKP-Bankanfragen verwenden ?dkp link MainName.

?grm main Hauptcharakter
Fordern Sie einen Link vom sendenden Zeichen zur benannten main/person-Gruppe an.

?grm main keine
Fordern Sie eine unabhängige Person Datensatz für das sendende Zeichen. Eine aktuelle Haupt, die andere Alts besitzt erfordert manuelle Roster Reorganisation zuerst.

?profile Ret/Holy, 6.2k/4.3k (Eng, JC)
Fordern Sie eine kanonische Profilaktualisierung für das sendende Zeichen an. Single-Build und Teilprofile werden akzeptiert. Spezialisierungen werden mit der Klasse des Charakters bei der Genehmigung überprüft.

?profile klar
Klare manuelle Profil-Fallbacks. Erfolgreiche erfasste Werte bleiben erhalten und das generierte Gilden-Note kann somit nicht leer bleiben.

Senden sie diese als gewöhnliches flüstern an einen online-bevollmächtigten mit diesem addon. Der Absender benötigt das Addon nicht. Der empfangende Offizier muss ApproveRequests haben. Ein Flüstern erzeugt eine ausstehende Anfrage; es verknüpft keine Zeichen direkt, erstellt keinen externen Datensatz oder schreibt eine Notiz.

Nur der eigene Charakter des Absenders ist das Thema. Es gibt kein willkürliches Zielzeichenargument, keinen versteckten Direct-Editing-Befehl und keinen privaten Warnbefehl/Private Note Query.

Anfragen von außerhalb der Gilde werden nur akzeptiert, wenn die Gildenrichtlinie sie zulässt. Sie erfordern immer noch eine Ziel-, Mausüber- oder genaue /who-Verifizierung vor der ausdrücklichen Genehmigung.

# GRM commands and selectable values

Help is read-only: `?help grm`, `?help grm main`, `?help grm profile`, `?help grm spec [Class]`, `?help grm prof`, `?help grm gs`, `?help grm examples`, `?help grm requests`. The sender needs no addon. Add a page number and language code, for example `?help grm spec druid 2 enUS`. Copy the complete More command to continue. `?help grm spec all` lists all ten Classes; `deathknight` and `dk` are accepted Class arguments.

| Class | Canonical spec values |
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

Aliases shown by the live help use the same GRM catalog as the request parser. Unknown External Class is verified before approval; no Class, role or talent build is invented. Feral is the general tree; Cat and Bear are explicit role choices.

Professions: Alch = Alchemy; BS = Blacksmithing; Ench = Enchanting; Eng = Engineering; Herb = Herbalism; Insc = Inscription; JC = Jewelcrafting; LW = Leatherworking; Mine = Mining; Skin = Skinning; Tail = Tailoring. Use one or two different professions: `(Eng, JC)`. Full English names and established aliases such as Engi are accepted.

Examples (use the specs for your own Class):

- `?grm main MainName` requests a main/alt link; `?grm main none` requests unlinking. DKP-bank is separate.
- `?grm profile Ret/Holy, 6.2k/4.3k (Eng, JC)` supplies two builds for a Paladin.
- `?grm profile MM, 5800` supplies a Hunter spec and GS.
- `?grm profile (Eng, JC)` supplies only the profession pair.
- `?profile clear` requests clearing manual fields; detected observations remain available.

Build 1 and Build 2 are neutral talent-group positions, not MS/OS. GS is reported manual GearScore; GLS is GearLensScore, and iLvl is average item level. A whisper accepts GS only: 1000-9999, for example 6200, 6.2k or 6200 GS. Use a decimal point; a comma separates components. Exact integer values remain exact in the request. Omitted components remain unchanged. A supplied single profession clears the second manual profession. Input is at most 100 bytes and the canonical Guild Note at most 31 bytes. Zero is not a clearing command.

Received means pending officer approval. Applying waits for operation completion/native note readback. Approved/rejected are final decisions; failed/review need officer attention. Officers use `/grm requests`; wait five seconds between requests. Help never performs approval or native note writes.


New field shortcuts: ?grm spec Fury, ?grm gs 6400, ?grm prof Eng JC. They submit a profile request for the named field only and cannot clear the whole profile. Combined fields: ?grm profile Fury 6400 (Eng, JC); specs and GS may be separated by a space or comma. Use values valid for your own Class. Bare ?grm spec and ?grm spec warrior/all show help; ?grm spec Fury submits a value. Structured GRM help has a title, choice rows, submission examples and result explanation. The full requested spec/profession list is sent automatically in multiple messages; explicit old page numbers still work.
