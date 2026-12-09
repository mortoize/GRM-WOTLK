# 두 개의 수퍼 명령

TWO 책임
공유 도움: ?help grm. 레거시 ?main는 명확하게 합니다; DKP-은행 요구 사용 ?dkp link MainName.

?grm main 메인캐리터
지정된 main/person 그룹에 전송 문자에서 링크를 요청하십시오.

?grm main 없음
전송 문자에 대한 독립적 인 사람 기록을 요청합니다. 다른 alts를 소유하는 현재 주요는 수동 roster 재구성을 첫째로 요구합니다.

?profile Ret/Holy, 6.2k/4.3k (공학, JC)
전송 문자에 대 한 canonical 프로필 업데이트 요청. 단 하나 구조 및 부분적인 단면도는 받아들여집니다. 특수화는 승인의 문자 클래스에 대해 확인됩니다.

?profile는 지웁니다
명확한 수동 단면도 fallbacks. 성공적으로 감지 된 값은 보존되고 생성 된 Guild Note는 그러므로 비싸지 않을 수 있습니다.

이 addon을 사용하여 온라인 공인 임원에게 정규적인 속임수로 보내주세요. sender는 addon를 필요로 하지 않습니다. 수신 임원은 ApproveRequests를해야합니다. whisper는 보류 요청을 만듭니다. 직접 링크 문자를 작성하지 않으며 외부 레코드를 만들거나 메모를 작성합니다.

보낸 사람의 자신의 문자 만 주제입니다. arbitrary target-character 인수가없고 숨겨진 직접 편집 명령이 없으며 private warning/Private Note 쿼리 명령이 없습니다.

길드 외부에서 요청은 단종 정책이 허용 할 때만 허용됩니다. 그들은 여전히 대상이 필요, 마우스 오버 또는 정확한 /who 검증 전에 명시된 승인.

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
