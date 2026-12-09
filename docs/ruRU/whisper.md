# Две команды шепота

Две запрашиваемые семьи
Общий справочник: ?help grm. Унаследованный ?main только уточняет; запросы DKP-банка используют ?dkp link MainName.

?grm main Главный персонаж
Запросить ссылку от отправителя символа на названную основную группу /person.

?grm main
Запросить независимую запись для отправителя. Текущий основной, который владеет другими альтами, сначала требует ручной реорганизации реестра.

?profile Ret/Holy, 6.2k/4.3k (Eng, JC)
Запросить каноническое обновление профиля отправителя. Принимаются одномонтажные и частичные профили. Специализации проверяются по классу персонажа при одобрении.

?profile скачать
Чистые резервные копии профиля вручную. Успешно обнаруженные значения сохраняются, и генерируемая гильдия может поэтому оставаться непустой.

Отправьте их в качестве обычного шепота уполномоченному онлайн-офицеру, используя этот аддон. Отправитель не нуждается в аддоне. Получающий офицер должен иметь Утвержденные запросы. Шепот создает ожидающий запрос; он не связывает символы напрямую, не создает внешнюю запись или не пишет заметку.

Субъектом является только собственный характер отправителя. Нет никакого произвольного аргумента типа цели, нет скрытой команды прямого редактирования и нет частной команды запроса /Private Note.

Запросы извне гильдии принимаются только тогда, когда это позволяет политика гильдии. Они по-прежнему требуют целевой, мышиной или точной проверки /who перед явным одобрением.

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
