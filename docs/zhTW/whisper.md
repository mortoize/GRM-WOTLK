# 兩個低語命令

請求家庭共同幫助: ?help grm. 遺產 ?main 僅澄清; DKP- 銀行申請的使用 ?dkp link 主語名.

?grm main MainCharacter 請求從傳送字元到命名主的連結/person 組合。

?grm main 無 請求傳送字元的獨立個人記錄 。 當前擁有其他備選名的主機需要先手動重組名冊 。

?profile 後備/Holy, 6.2k/4.3k (Eng, JC) 請求對傳送字元進行犬類剖面更新. 單建和部分剖面被接受. 專業在批准時會與字元的類別相匹配.

?profile 清晰的手動配置檔案倒置。成功檢測到的值被儲存,因此生成的Guild Note可以保持非空地。

把這些作為普通的低語傳送給使用這個加通的線上授權官員. 發件人不需要加詞. 接收人員必須持有批准申請。 低語會生成一個待決請求;它不會直接連結字元,建立外部記錄或寫出註釋.

只有發件人自己的性格才是主題。沒有任意的目標特徵引數,沒有隱藏的直接編輯命令,也沒有私人警告/Private Note 查詢命令。

只有在荷蘭盾政策允許的情況下,方能接受來自荷蘭盾以外的請求。這些請求仍需要目標、滑鼠或精確度。 /who 明確批准前的核查。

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
