# 两个低语命令

请求家庭共同帮助: ?help grm. 遗产 ?main 仅澄清; DKP- 银行申请的使用 ?dkp link 主语名.

?grm main MainCharacter 请求从发送字符到命名主的链接/person 组合。

?grm main 无 请求发送字符的独立个人记录 。 当前拥有其他备选名的主机需要先手动重组名册 。

?profile 后备/Holy, 6.2k/4.3k (Eng, JC) 请求对发送字符进行犬类剖面更新. 单建和部分剖面被接受. 专业在批准时会与字符的类别相匹配.

?profile 清晰的手动配置文件倒置。成功检测到的值被保存,因此生成的Guild Note可以保持非空地。

把这些作为普通的低语发送给使用这个加通的在线授权官员. 发件人不需要加词. 接收人员必须持有批准申请。 低语会生成一个待决请求;它不会直接链接字符,创建外部记录或写出注释.

只有发件人自己的性格才是主题。没有任意的目标特征参数,没有隐藏的直接编辑命令,也没有私人警告/Private Note 查询命令。

只有在荷兰盾政策允许的情况下,方能接受来自荷兰盾以外的请求。这些请求仍需要目标、鼠标或精确度。 /who 明确批准前的核查。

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
