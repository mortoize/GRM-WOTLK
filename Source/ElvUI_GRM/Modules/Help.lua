-- <summary>Embedded, offline documentation for the exact installed release.</summary>
if not GRM335 or not GRM335.Enabled then return end
local H={}
GRM335.Help=H
GRM335.Modules.Help=true
H.Pages={
 {id="start",title="Getting started",text=[=[GUILD ROSTER MANAGER - WOTLK
ElvUI release / protocol 2 - Mortoize@Icecrown

Open /grm, the minimap button, or the GRM button in the Blizzard guild window. Use English or Magyar in the embedded ElvUI help page to switch language. Reload to refresh existing interface labels. The roster is person-based: a main and all linked alts form one group. A viewer can browse, search, filter and export the information their character is permitted to read.

/grm guilds or the Guilds / Purge button opens saved public guild snapshots. Archives are read-only and never switch live permissions or sync. Purge removes selected local data while preserving Guild Setup and note backups; it pauses sync and native automation. Resume sync explicitly and re-enable automation in ElvUI settings. Current native roster data can be rebuilt locally after purge.

Character views: the six sections are Overview, Character, Storage, Professions, Quests and Collections. Overview always shows all own characters. The general character sheet contains currency, compact reputations and lockouts. Equipment shows anatomical slots and saved stats; select one equipped item and 5 / 10 / 25 players before finding upgrades. Merfin supplies exact loot sources and GearLens evaluates the selected slot. Search stays on its current panel. Recipes load details on selection; mount/companion galleries contain learned entries only. See Own characters for the complete current workflow.

Own characters: /grm personal shows your known characters and their locally observed GS/GLS independently of guild membership. Scores are saved per character and talent group; their original profile, partial/model markers, snapshot and observation time remain available after guild changes or logout. Unknown scores require logging into that character once and allowing GearLens to finish. Personal browsing sends no inspect request or guild update.

The setup pages are Guild Setup (ElvUI settings), Requests and Help. /grm help and /grmhelp open this searchable ElvUI documentation page. /grm requests opens the approval inbox, and /grm setup opens Guild Setup (/grm permissions remains an alias). /grm backups opens native-note rollback history. /grm commands prints the command summary.

The addon runs only on the original WoW 3.3.5a client, build 12340, interface 30300. It is not a Retail or Wrath Classic addon. ElvUI, InspectData and GearLens must be enabled. PlayerAlias is an optional consumer.

FIRST GUILD SETUP
Any native Guild Note / Officer Note editor can open Guild Setup after the roster has loaded. Set the protected-reader threshold, the inactivity threshold and review the Main-rank -> Alt-rank mapping. These values are synchronized as guild policy.

Native guild changes are disabled by default. An authorized editor can enable them under /ec -> Mortoize’s GuildRosterManager -> Note management. Automatic native rank enforcement is enabled per local character/client. Turn it on on one officer character that has promote/demote rights; this avoids two online officers racing the same multi-step rank change.]=]},
 {id="roster",title="Roster and main / alt",text=[=[ROSTER AND PERSON GROUPS

Expand a main to see linked alts. Selecting any character on the left shows the whole visible group on the right and keeps that character selected. Guild, External and Former are distinct statuses. External means a verified real player outside this guild; adding one never changes native guild membership.

Membership, presence and person-activity filters are independent. The Activity filter can show Active, Inactive or Unknown person groups. A person is Inactive only when every current guild character linked to that person has been offline for at least the Guild Setup threshold (default 3 months, calculated as 30-day months). If any linked guild character was seen more recently, the person is Active; incomplete last-online data is Unknown rather than guessed inactive. Party-only and Raid-only reveal the entire matching person group, including its alts, even when that group was locally collapsed. This preserves the swap roster.

ManageMainAlt permission is required to link/unlink characters, change a main, or add/remove verified External records. Retiring/merging a person record also requires protected read access and edit permission for any metadata that must move, so an editor cannot silently discard unseen notes. Raid Notes are preserved during person merges. A main with linked alts cannot casually be detached through a self-service whisper; use the roster editor to reorganize that group.

A main/alt relationship is NOT permission inheritance. Native guild rank still controls permissions. The addon can optionally reconcile an alt's native rank from the shared Main-rank -> Alt-rank matrix.

Automatic safe note-based link detection is retained. Manual main assignments honor rank eligibility. The opt-in Officer Note publisher may record an unambiguous existing relationship even without an Alt-rank mapping. Publishing that relationship does not change native ranks. Existing groups are not silently dismantled if a later rank-policy change makes their current Main ineligible; fix those groups explicitly.

An explicit editor link/unlink overrides the exact currently detected note relationship: the same unchanged Officer/Guild Note evidence cannot silently restore it. If the note evidence changes, the new relationship may be evaluated again; Apply detected explicitly accepts the current suggestion. The rejection marker is synchronized so other editor clients honor the same correction.]=]},
 {id="profile",title="Builds and profiles",text=[=[BUILD 1 / BUILD 2

Talent group 1 and talent group 2 are neutral build slots. They do not mean main-spec and off-spec. GearScore belongs to the equipped gear for the active build; inactive gear stored in bags cannot be scored as if it were equipped.

Spec, GearScore and professions are independent optional components. A partially known profile remains useful. Manual values are editable fallbacks. The next successful observation of the same component becomes authoritative automatically; a failed inspect must not erase a known component.

Canonical full example:
Ret/Holy, 6.2k/4.3k (Eng, JC)

The native note limit is 31 bytes. Punctuation is compacted as needed; a QDKP2 payload is never truncated.

GRM requests inspection through InspectData. GearLensScore is a separate versioned metric read from InspectData. Informal notes such as 6.3 MM and Prot 5.4 / Holy 5.3 are interpreted for display. The tank shorthand is class-scoped and explicit specs take priority. Automatic note writes use stricter validation.

GS and GLS are saved independently for Build 1 and Build 2 when those builds are equipped and observed. Each GLS carries its GearLens profile, formula version, input identity, observation time and partial-estimate flag. The current InspectData snapshot must match the actual equipment and active talents before GRM records it. A changed set without a valid new GLS clears the former GLS for that build. The other build retains its own observed value.

Stored GLS remains available after logout and is part of the public synchronized profile. A reader can view the shared result without inspecting that character locally. GearLens 0.10.0-RC1 supplies original GS even when its compatibility API is disabled. The native Guild Note uses the compact GS-based format, while GLS travels in addon profile data. Older GRM peers receive the compatible GS-only profile. Upgraded peers exchange both scores.

Automatic capture waits for complete talent ranks and equipment data, then for 10 seconds without a real change. A talent switch does not equip gear: old unchanged gear stays pending unless an exact known build/set matches. Unknown shared or unusual player gear can be acknowledged with /grm confirmgear; stability still applies. Chicken trinket 10725 and combat postpone capture. Stat matching and quiet time cannot prove an arbitrary newly changed set is the intended final set.

More than 50% intrinsic-resilience pieces among equipped noncosmetic items means PvP. Capture and automatic Guild Note updates are skipped while keeping the last reliable PvE profile. One or two pieces are acceptable; gem/enchant resilience is excluded. Returning to PvE requires a fresh stability wait. /grm confirmgear cannot bypass PvP exclusion.

Automatic Guild Note writes require a fresh stable observation and changed data, with at least 60 seconds between actual writes per character. Same spec/GS pairs in a different order, aliases and published GS precision do not cause rewrites. Spec/GS association and duplicate builds are preserved.

Shared profiles contain an explicit allowlist of build, score and profession values. Raw profile tables, internal caches and managed Officer Note payloads are not sent as public profile data.

A viewer can automatically report observations about its own character to an authorized profile publisher. This is not permission to edit other characters. Manual profile requests still require officer approval.]=]},
 {id="notes",title="Public and protected notes",text=[=[PUBLIC DATA
Every current guild member using the addon can receive the public roster, main/alt relationships, tags, shared profiles and Guild Notes. Readers can browse these values but cannot edit them.

PROTECTED DATA
Raid Notes, Private Notes and Warnings use one shared inclusive guild-rank threshold. Example: selecting Raider means Raider and every higher rank can read protected data. Warning text, counts, history and protected markers are not sent below the threshold.

The native Officer Note is never republished as public addon data. QDKP2 and GuildDKP details remain subject to native Officer Note visibility. A main/alt link can be shared as a separate record without the source note.

Filtering happens before serialization, not only in the UI. The Gear & notes tab previews the selected character's notes. Automatic Guild Notes, Alt Officer Notes and sharing links detected from Officer Notes have individual switches.]=]},
 {id="permissions",title="Permissions",text=[=[SIMPLE ACCESS MODEL

READER
Every current native guild member is a reader. Readers receive public addon data and cannot modify shared data.

EDITOR
The logged-in character is an Editor when the client says it can edit Guild Note or Officer Note (CanEditPublicNote / CanEditOfficerNote). There is no separate per-feature editor matrix to configure. Rank-flag discovery is only retained for validating remote peers. Editors can manage roster/main-alt, tags, profiles, Guild Note related actions and approve whisper requests.

PROTECTED ACCESS
There is one configurable inclusive reader rank threshold for Raid Notes, Private Notes and Warnings. Being at or above that threshold grants protected read access to Readers. Editors always have protected read/write access regardless of the threshold.

Any native Guild/Officer Note editor can change the protected threshold, the inactivity threshold and the Main-rank -> Alt-rank mapping. The inactivity threshold is shared guild setup, defaults to 3 months and accepts 1-24 30-day months. Main/alt relationships never grant permissions.

MAIN -> ALT RANK MATRIX
Each native guild rank is either Not eligible as Main, or maps to a target Alt rank. Example: Officer -> Officer Alt, Raider -> Alt. The mapping is the Main-eligibility rule and the desired native rank for linked alts.

Automatic rank enforcement is a local executor setting. It moves one native rank step at a time and waits for that exact native rank before advancing. Missing acknowledgment, unexpected ranks, guild/rank-list changes or permission loss stop execution without repeating the native command. Main ranks themselves are never auto-changed.

Choose target rank... in a character menu opens a dropdown for explicit multi-step changes, independently of the automatic Alt toggle. Stop cancels remaining steps. Self, Guild Master transfer and targets beyond native authority are excluded. A successful explicit Alt target differing from its mapping creates a local exception. Resume automatic Alt mapping clears it; changes to the Main/mapping/rank structure expire it. Use one automatic executor: exceptions are not synchronized.

Native writes require the local guild-write switch and the actual Blizzard permission at execution time.]=]},
 {id="whisper",title="The two whisper commands",text=[=[TWO REQUEST FAMILIES
Shared help: ?help grm. The legacy ?main only clarifies; DKP-bank requests use ?dkp link MainName.

?grm main MainCharacter
Request a link from the sending character to the named main/person group.

?grm main none
Request an independent person record for the sending character. A current main that owns other alts requires manual roster reorganization first.

?profile Ret/Holy, 6.2k/4.3k (Eng, JC)
Request a canonical profile update for the sending character. Single-build and partial profiles are accepted. Specializations are checked against the character's class at approval.

?profile clear
Clear manual profile fallbacks. Successful detected values are preserved, and the generated Guild Note can therefore remain non-empty.

Send these as ordinary whispers to an online authorized officer using this addon. The sender does not need the addon. The receiving officer must have ApproveRequests. A whisper creates a pending request; it does not directly link characters, create an External record or write a note.

Only the sender's own character is the subject. There is no arbitrary target-character argument, no hidden direct-edit command, and no private warning/Private Note query command.

Requests from outside the guild are accepted only when the guild policy permits them. They still require target, mouseover or exact /who verification before explicit approval.]=]},
 {id="inbox",title="Approving requests",text=[=[REQUEST INBOX

Select Requests or use /grm requests. Select a row and review the request, current values and intended action before choosing Approve. A confirmation dialog protects against an accidental click.

The receiving officer is initially the owner. Mirrored pending requests use a deterministic owner tie-break. Other officers see the request, but only its current owner decides it. If that owner is offline, an authorized officer can take ownership and review the current values again.

A five-second propagation grace period reduces conflicting decisions. Equivalent requests within a five-minute window are coalesced. Requests are bounded to 300 records; old terminal records can be evicted to keep space for new work.

Changed source data causes an optimistic-concurrency failure. Review the new current values and use Review current baseline before approving again. A pending replica cannot overwrite a terminal decision.

Verification is separate from approval. Verify target, Verify mouseover or Verify /who proves the external sender exists; it does not itself add that player to the roster.

A native note is queued with the exact previous note as its precondition. If that note changes before the write, the write is cancelled. A request is only reported as native-note confirmed after readback. A timeout or interrupted reload is visibly marked for review, not silently replayed.

Internal rejection text is not automatically whispered back. Only a neutral outcome is sent to the requester. A network partition can still create competing human decisions; this is not a server-side transaction or a consensus service.]=]},
 {id="qdkp",title="DKP and native notes",text=[=[QDKP2 / GUILDDKP SAFETY

For a linked alt, the canonical native Officer Note relationship is the bare main name. Automatic reconciliation and whisper-request relationship handling remain conservative: recognized QDKP2 payloads are preserved, and unsafe/ambiguous notes are refused rather than truncated.

GuildDKP 1.7.78 owns the entire N:<net> B:<gross> Officer Note, optionally G for a bank. Net/gross values and linked owner balances are interpreted locally when native Officer Note visibility allows them. GRM never appends text, changes balances or bank markers, converts a balance into an Alt link, or restores an older balance. Protection works without GuildDKP loaded. Bank ownership is not automatically person ownership; manage DKP ownership/balance changes in GuildDKP.

Explicit saves, Force bulk writes and rollback cannot bypass DKP protection. A safe QDKP2 main-name prefix can be changed only while keeping every payload byte. Prefixless/ambiguous payloads are refused and nothing is truncated to fit 31 bytes. Non-DKP free-form notes can still be replaced by an explicit Editor action after a snapshot. DKP numbers are never parsed as GearScore.

The bulk writer, normal profile writer and request writer all re-check permissions before native writes. The bulk writer also compares the current native note with the prepared value and skips stale entries instead of overwriting a concurrent DKP change.

For main/alt requests that need a native Officer Note change, the writer confirms the note first, then applies the addon relationship. A profile approval can update its manual fallback before the native Guild Note is confirmed. These stores are not a single server transaction; a failed or interrupted write is reported for review. Verify both the addon state and actual note before retrying.

The addon also keeps local native-note rollback snapshots. Before a GRM-initiated native Guild/Officer Note write, a safety snapshot is created (bulk apply creates one full pre-apply snapshot). Open ElvUI settings -> Note management -> Backups to compare a snapshot with current notes and restore Guild Notes, Officer Notes, or both. Restore creates another pre-restore snapshot and skips changed or DKP-protected notes. Raw Officer Note/DKP backup text is never synchronized. Backups cannot undo rank changes or guild removals.]=]},
 {id="rules",title="Rules and verified dates",text=[=[REVIEWED GUILD RULES

Open Rules or /grm rules. Create a named Promote, Demote or Remove rule, edit its conditions, enable it deliberately and Save. New rules and the three optional examples start disabled. Examples use the guild's two lowest ranks: recruit promotion after 14 days at rank, inactivity demotion after 30 days and removal after 90 days. Review actual rank names first.

Conditions combine with AND: source/target rank, level range, Main/Alt scope, minimum days at rank/in guild/offline, visible literal case-insensitive or empty-note filters, and explicit character exceptions. Person-wide inactivity is selected by default; every current linked character must be inactive. Unknown dates/last-online values cannot satisfy time filters.

Preview performs no native action. It shows matched actions and rule names, missing-data/permission skips and conflicting rules. Contradictory matches exclude that character; identical actions merge reasons. Review the saved definitions and current preview, then Execute. Removal requires a separate confirmation displaying the names. Each native action revalidates context, permissions and conditions. A changed preview must be rebuilt. Stop cancels pending actions. Rules never run unattended on login, roster events or a timer.

Existing members have unknown historical join/current-rank dates at the first scan. firstSeenAt is not a real join date. Current-session observed joins/rank changes receive observation dates; downtime rank changes invalidate the old rank date. Rank renaming alone does not mean promotion. Enter independently verified dates as YYYY-MM-DD in the date fields; blank means unknown. Dates cannot be in the future or place current rank before join.

Definitions, filters, exceptions and membership dates are saved locally for this guild/client, not synchronized or published in guild snapshots. Use one officer executor. This is a native WotLK adaptation of original GRM macro-rule workflows; it does not import arbitrary Lua macros or the modern macro engine.]=]},
 {id="sync",title="Synchronization",text=[=[PROTOCOL 2 SYNCHRONIZATION

The prefix is GRM335V2. Protocol-1 packets and mixed whole-record snapshots are not accepted. Every client that previously held protected data must be upgraded; the new client cannot stop an old client from running its own old code.

The GUILD channel is used for discovery and public change notices only. Actual state transfers are targeted addon WHISPER documents. Protected notices, manifests and data are only targeted to recipients allowed to read that scope.

There are two disclosure levels, implemented as separate field-specific views so read and write grants remain independent: roster, tags, Guild Notes, Raid Notes, profiles, Private Notes, Warnings and request inbox. Separate digests prevent a warning edit from changing the public digest.

A manifest identifies changed records. Only missing/different records are requested. Explicit tombstones preserve deletions against older peers. This is record-level delta catch-up, not a repeated full database broadcast. Each warning has its own record, so a long warning history is transferred in bounded pages.

A viewer chooses a reachable authorized publisher for each scope, preferring an authorized GM and then a stable name order. Publisher peers reconcile with each other. This reduces duplicate snapshot responses; it is not a distributed leadership lease or partition-proof consensus.

Packets are throttled, bounded and checksummed. Missing ACKs trigger at most two retries, counted from the final transmitted fragment. Completed-session deduplication makes a retry safe. Checksums detect accidental corruption; they are not encryption or a cryptographic signature.

Synchronization runs while the window is closed. Periodic discovery checks run every 45 seconds; online peers receive coalesced changes. Offline characters catch up when they return. /grm sync and /grm fullsync remain available for manual reconciliation. To share a link from a hidden Officer Note, an authorized client can enable automatic Officer Note link publishing or record the link manually.

After a demotion, pending transfers are checked again and inaccessible cached data is purged by compliant clients. Data previously copied outside the addon cannot be recalled.]=]},
 {id="external",title="External characters",text=[=[VERIFIED EXTERNAL CHARACTERS

An External record is a real, verified character outside this guild. Verification uses the currently targeted player, mouseover player or an exact online /who result. Arbitrary names are not silently invented or added.

An External character may be a main or alt of a person group. It has no native Guild/Officer Note in this guild, so the note writers exclude it. Addon-owned public profile and Raid Note data can still be maintained by authorized editors. Use the Membership filter to view External records separately.

Accepting an External whisper does not make the sender a guild member or a synchronization recipient. Guild membership is checked against the actual native roster every time; an External roster entry cannot qualify its owner for protected data.

A character cannot receive GM or Officer rights by claiming another character as its main. Main/alt ownership and character existence are distinct from guild-rank authorization.]=]},
 {id="upgrade",title="Upgrade and troubleshooting",text=[=[UPGRADING ELVUI_GRM

Exit the game and back up SavedVariables before replacing the complete addon folder. Preserve GRM335DB and GRM335CharDB; schema 1, protocol 2, Guild Setup V6 and editable version-2 JSON stay unchanged. Local rule/date/exception tables are added without resetting existing data. Upgrade every Officer Note writer for DKP protection; older clients do not implement the new guards.

Do not run two copies of the addon under different folders. Replace the complete ElvUI_GRM folder. Every protected-data peer should run a compatible protocol-2 release; protocol 2 intentionally does not fall back to protocol 1.

Any native Guild/Officer Note editor can manage Guild Setup. Authorization remains simple: Editors always have protected access and one inclusive threshold extends protected read access to Readers. The shared Main-rank -> Alt-rank matrix remains in the same editor-owned policy. Older policies are migrated to V6 by an Editor. V6 adds the shared inactivity threshold while retaining the Main-rank -> Alt-rank mapping. Existing V5 mappings and protected-reader threshold are preserved where rank names can be identified safely; removed or ambiguous entries become Not eligible instead of being guessed.

PROBLEMS
No peers: verify same guild, the same compatible release on both clients, complete roster and enabled synchronization. Public guild-chat delivery is also subject to server/native guild-chat behavior.

No private data: check the actual logged-in character rank, policy/rank-list status and the relevant read rule. Main/alt links do not count as permission.

Missing main or score: check readable note evidence or incoming GRM sync. For a score, verify the InspectData snapshot and GearLensScore, then inspect a reachable character to refresh it.

Request not approved: check owner, verification, baseline, class-valid profile, addon edit capability and native note rights. Read the request result; failed native writes are not blindly repeated.

Reload during application: the request becomes review-needed. Inspect the addon relation and actual Blizzard note before resubmitting.

Version-1 raw snapshot JSON import is intentionally disabled because it bypassed scoped validation. Version-2 editable JSON and the original SavedVariables upgrade path remain supported. Viewers export only readable fields; protected fields are omitted, not exported as destructive empty patches.

This package has automated mock tests, not an in-game Warmane certification. Test with a GM/officer, Raider viewer and ordinary member before guild-wide rollout.]=]},
}

H.Hungarian = {
 {id="start",title="Első lépések",text=[=[GUILD ROSTER MANAGER – WOTLK
ElvUI-kiadás / 2-es protokoll – Mortoize@Icecrown

A roster a /grm paranccsal, a minimapgombbal vagy a Blizzard guildablak GRM gombjával nyitható meg. A roster személyek szerint csoportosít. Egy csoportban látszik a main és az összes hozzá kapcsolt alt. Olvasóként azokat az adatokat böngészheted, keresheted, szűrheted és exportálhatod, amelyekhez a bejelentkezett karakterednek hozzáférése van.

A /grm guilds vagy a Guilds / Purge gomb a mentett, nyilvános guildpillanatképeket nyitja meg. Az archívum csak olvasható. Megnyitása nem változtatja meg az élő jogosultságokat vagy a szinkron hatókörét. A törlés a kiválasztott helyi adatokat távolítja el, a guildbeállításokat és a note-mentéseket megőrzi, a szinkront és a natív automatizálást pedig szünetelteti. A szinkront külön indíthatod újra, az automatizálást az ElvUI beállításaiban engedélyezheted ismét. Az aktuális guildlista a játékból újra felépíthető.

Karakteres nézetek: a Felszerelés karakterlapot nyit, mellette mentett statokkal és alatta Merfin AtlasLoot upgrade-ekkel. Keress upgrade-et, majd válassz 5 / 10 / 25 főt. A Receptek szakmaválasztót és helyi keresőt kapott. A reputációk színes, összecsukható csoportokat mutatnak. A Quest log elrejti a completed history-t; Carbonite-navigáció csak a belépett karakterhez használható. A mentett Spellbook csak olvasható. A Bank a Tárolók alatt külön gombot kapott.

Saját karakterek: a /grm personal minden ismert saját karaktert és helyileg megfigyelt GS/GLS-ét guildtagságtól függetlenül mutatja. A pontszám karakterenként és talent buildenként mentett; eredeti profilja, részleges/régi modell jelzése, snapshotja és megfigyelési ideje guildváltás és kilépés után is megmarad. Ismeretlen pontszámhoz egyszer be kell lépni az adott karakterrel, és megvárni a GearLens számítását. A személyes böngészés nem indít inspectet vagy guildfrissítést.

A /grm help és a /grmhelp az ElvUI beállításaiba épített, kereshető súgót nyitja meg. A /grm requests a kérelmek listáját, a /grm setup vagy /grm permissions az ElvUI guildbeállításait, a /grm backups a natív note-mentéseket nyitja meg. A /grm commands felsorolja a parancsokat. A súgó English / Magyar választója a modul nyelvét állítja. A már létrehozott panelek feliratait a /reload frissíti.

A GRM az eredeti WoW 3.3.5a kliensen fut, 12340-es builddel és 30300-as interface-verzióval. A Retail és a Wrath Classic nem támogatott. Telepítsd külön mappába az ElvUI-t, az ElvUI_InspectData modult és az ElvUI_GRM-et. A GearLens szintén szükséges; a PlayerAlias opcionálisan kapcsolódik.

ELSŐ GUILDBEÁLLÍTÁS
A roster betöltése után a natív Guild Note vagy Officer Note szerkesztésére jogosult karakter megnyithatja a Guildbeállításokat. Állítsd be a védett adatok olvasási rangküszöbét, az inaktivitási időt és a Main -> Alt rangpárokat. Ezek közös, szinkronizált guildszabályok.

A natív guildmódosítás alapból tiltott. Jogosult szerkesztő az /ec -> Mortoize’s GuildRosterManager -> Note-kezelés oldalon engedélyezheti. Az automatikus rangigazítást csak egy olyan officer karakteren érdemes bekapcsolni, akinek van előléptetési és lefokozási joga. Így két kliens nem indít párhuzamos rangmódosítást ugyanarra a karakterre.]=]},
 {id="roster",title="Roster és main–alt csoportok",text=[=[ROSTER ÉS SZEMÉLYCSOPORTOK

Nyisd le a main sorát az altokhoz. A bal oldalon bármelyik karakterre kattintva a jobb panel a teljes látható csoportot mutatja, és megtartja a kiválasztott karaktert. A Guild, External és Former státusz az aktuális tagot, az ellenőrzött külső karaktert és a korábbi tagot különbözteti meg. Egy külső rekord felvétele nem változtatja meg a játékbeli guildtagságot.

A tagság-, jelenlét- és aktivitásszűrő egymástól független. Az aktivitás lehet aktív, inaktív vagy ismeretlen. Egy személy csak akkor inaktív, ha minden hozzá kapcsolt aktuális guildkarakter legalább a beállított küszöb óta offline. Alapértéke 3 hónap, 30 napos hónapokkal számolva. Ha bármelyik karaktert ennél később látták, a személy aktív. A hiányos utolsó-jelenléti adat ismeretlen állapotot ad. A party- és raidszűrő a teljes egyező csoportot mutatja, a helyileg összecsukott altokkal együtt. Ez segít átlátni, ki tud másik karakterre váltani.

Összekapcsoláshoz, leválasztáshoz, mainváltáshoz és az ellenőrzött külső rekordok kezeléséhez ManageMainAlt jogosultság kell. Személyek összevonásakor vagy kivezetésekor a mozgatott adatokhoz megfelelő olvasási és szerkesztési jog is szükséges. Az összevonás megőrzi a Raid Note-okat. Ha egy mainhez más altok is tartoznak, a csoport átszervezéséhez használd a roster szerkesztőjét.

A main–alt kapcsolat nem ad át guildjogosultságot. A natív rang továbbra is meghatározza, mi olvasható és írható. Az automatikus rangigazítás a közös Main -> Alt táblázat alapján külön engedélyezhető.

A roster a mentett és szinkronizált kapcsolatok mellett megjelenítheti az olvasható note-ok egyértelmű jelzéseit. A kézi hozzárendelés mainjére érvényes a mainre jogosult rangok szabálya. Az egyértelmű, már meglévő Officer Note-kapcsolat felismerése és megosztása külön bekapcsolható akkor is, ha nincs alt-rangpár. Ez önmagában nem módosít natív rangot. Későbbi rangszabály-változás nem bontja fel automatikusan a meglévő csoportokat.

Szerkesztői összekapcsolás vagy leválasztás felülírja a pillanatnyilag felismert note-jelzést. Az azonos, változatlan Officer Note vagy Guild Note később sem állítja vissza magától az elutasított kapcsolatot. Ha a note megváltozik, az új jelzés ismét értékelhető. Az Apply detected gomb kézzel elfogadja az aktuális javaslatot. Az elutasítás jelölése szinkronizálódik a szerkesztők között.]=]},
 {id="profile",title="Build 1, Build 2 és profilok",text=[=[BUILD 1 / BUILD 2

A két talenthely semleges buildazonosító. A Build 1 nem feltétlenül a fő spec, és a Build 2 nem feltétlenül az offspec. A GearScore az aktív builddel ténylegesen viselt gearhez tartozik. A táskában lévő inaktív szettből nem készül viselt felszerelésként rögzített pontszám.

A spec, a GS és a szakma külön opcionális profiladat. A részben ismert profil is hasznos. A kézzel megadott érték tartalék, amelyet az adott mező következő sikeres megfigyelése felülírhat. Sikertelen inspect nem töröl ismert értéket. A GRM az InspectData közös során kér inspectet. A GearLensScore külön, verziózott GearLens-metrika az InspectDatából.

A GS és a GLS külön tárolódik a Build 1 és Build 2 profiljában, amikor az adott build viselt felszereléssel megfigyelhető. A GLS mellett megmarad a GearLens-profil, a képletverzió, a bemenet azonosítója, a megfigyelés időpontja és a részleges becslés jelölése. Rögzítés előtt az InspectData pillanatképének egyeznie kell az aktuális gearrel és aktív talentekkel. Ha új szetthez nincs érvényes GLS, a build korábbi GLS-e érvénytelenné válik. A másik build megőrzi a saját megfigyelt értékét.

A mentett GLS kilépés után is elérhető, és része a nyilvános, szinkronizált profilnak. Olvasóként a megosztott pontot helyi inspect nélkül is láthatod. A GearLens 0.10.0-RC1 a saját eredeti GS motorját kikapcsolt kompatibilitási API mellett is átadja. A natív Guild Note tömör, GS-alapú formátumot használ. A GLS addonprofil-adatként szinkronizálódik. Régebbi GRM-partner a kompatibilis GS-alapú profilt kapja, a frissített partnerek mindkét pontot megosztják.

Teljes formátumpélda: Ret/Holy, 6.2k/4.3k (Eng, JC)
A natív note 31 bájtos korlátja miatt a GRM szükség esetén tömöríti az írásjeleket. A QDKP2-adatrészt soha nem csonkítja. Olvasáskor többek között a 6.3 MM vagy a Prot 5.4 / Holy 5.3 is felismerhető. A tank rövidítés kasztfüggő, a név szerint megadott spec elsőbbséget élvez. A megjelenítéshez használt rugalmas felismerés mellett az automatikus írás szigorú ellenőrzést végez.

A rögzítéshez teljes talent- és felszerelésadat, majd 10 másodperc változatlan állapot szükséges. Talentváltáskor a régi szett várakozó marad, kivéve ha pontosan ismert build–szett párosítás. Saját, közösen használt vagy szokatlan szettnél a /grm confirmgear rögzíti a jóváhagyást, a stabilitás ellenőrzése továbbra is fut. Harc és az 10725-ös chicken trinket késlelteti a rögzítést. A statok és a várakozás nem bizonyítják, hogy egy frissen váltott szett valóban a végleges összeállítás.

Ha a viselt, nem kozmetikai tárgyak több mint felén saját resilience van, a szett PvP-nek számít. Ilyenkor a GRM megőrzi az utolsó megbízható PvE profilt, és kihagyja a rögzítést és az automatikus Guild Note-írást. Egy-két resilience-es darab belefér. A gemekből és enchantokból jövő resilience nem számít a küszöbbe. PvE-re váltáskor új stabilitási várakozás indul. A /grm confirmgear a PvP-kizárást nem kerüli meg.

Az automatikus Guild Note-íráshoz friss, stabil megfigyelés, tényleges eltérés, engedélyezett guildírás és natív jogosultság kell. Karakterenként legalább 60 másodperc telik el két tényleges automatikus írás között. A spec–GS párok sorrendjének változása, egyenértékű specnév vagy azonos megjelenítési pontosságú GS nem vált ki fölösleges írást. A párosítás és az ismétlődő buildek megmaradnak.

A megosztott profil csak kijelölt build-, pontszám- és szakmamezőket tartalmaz. A belső cache és a nyers Officer Note nem része. Olvasó kliens jelenthet saját megfigyelést jogosult profilközzétevőnek. Más karakter profilját csak megfelelő jogosultsággal szerkesztheti, a kézi profilkérelemhez officer-jóváhagyás kell.]=]},
 {id="notes",title="Nyilvános és védett adatok",text=[=[NYILVÁNOS ADATOK
A GRM-et használó aktuális guildtag megkaphatja a nyilvános rostert, main–alt kapcsolatokat, címkéket, megosztott profilokat és Guild Note-okat. Olvasóként ezeket böngészheted.

VÉDETT ADATOK
A Raid Note, Private Note és Warning közös, befoglaló rangküszöböt használ. Raider kiválasztásakor a Raider és a fölötte álló rangok olvashatják a védett adatokat. Küszöb alatt a warning szövege, darabszáma, előzménye és egyéb védett jelölése sem kerül kiküldésre.

A natív Officer Note nem kerül nyilvános adatként szinkronba. A QDKP2 és GuildDKP részletei az Officer Note játékbeli láthatóságához kötődnek. A main–alt kapcsolat külön rekordként megosztható az eredeti note nélkül.

A szűrés már a küldéshez összeállított adatokra érvényes. A Gear és note-ok panelen a kiválasztott karakterhez látszik a note előnézete. A Guild Note, az Alt Officer Note és az Officer Note-ból felismert kapcsolatok automatikus kezelése külön kapcsolható.]=]},
 {id="permissions",title="Jogosultságok és rangpárok",text=[=[OLVASÓ
Minden aktuális, natív guildtag olvasó. Nyilvános addonadatot kaphat, a megosztott adatokat nem szerkesztheti.

SZERKESZTŐ
A bejelentkezett karakter akkor szerkesztő, ha a kliens engedi a Guild Note vagy az Officer Note írását a CanEditPublicNote vagy CanEditOfficerNote szerint. Külön funkciónkénti szerkesztőmátrixot nem kell beállítani. A rangok szerkesztői jelölése a távoli partnerek ellenőrzésére is szolgál. A szerkesztők kezelhetik a main–alt kapcsolatokat, címkéket, profilokat és kérelmeket.

VÉDETT HOZZÁFÉRÉS
A Raid Note, Private Note és Warning közös rangküszöbe befoglaló. Az adott rang és a magasabb rangú olvasók láthatják ezeket. A szerkesztők a küszöbtől függetlenül olvashatják és szerkeszthetik a védett adatokat. Jogosult szerkesztő beállíthatja a küszöböt, az 1–24 hónapos inaktivitási időt és a Main -> Alt rangpárokat. Az alapérték három 30 napos hónap. A main–alt kapcsolat nem biztosít másik karaktertől örökölt jogot.

MAIN -> ALT RANGPÁROK
Egy natív rang lehet mainre alkalmatlan, vagy hozzárendelhetsz egy cél alt-rangot. Például Officer -> Officer Alt, Raider -> Alt. A hozzárendelés a kézi mainválasztás egyik feltétele, és megadja az automatikus alt-rangigazítás célját.

Az automatikus rangigazítás helyi beállítás. Egy natív ranglépést küld, majd megvárja az elvárt rang visszaigazolását. Eltérő rang, elmaradt nyugtázás, guild- vagy ranglistaváltás és jogosultságvesztés esetén megáll. A mainek rangját magától nem módosítja.

A karaktermenü Choose target rank művelete megnyitja a célranglistát, ahol az automatikus alt-rangigazítás kapcsolójától függetlenül indíthatsz kézi, többlépéses rangváltást. A Stop leállítja a hátralévő lépéseket. Saját karakterre, guildmaster-átadásra és a natív hatáskörön kívüli célokra nem fut. Ha egy altot sikeresen a beállított rangpártól eltérő rangra teszel, helyi kivétel jön létre. A Resume automatic Alt mapping törli a kivételt. Main-, rangpár- vagy ranglistaváltozás esetén lejár. A kivételek nem szinkronizálódnak, ezért egy automatikus végrehajtót használjatok.

A natív műveletekhez a guildírás főkapcsolója és a művelet pillanatában érvényes WoW-jogosultság szükséges.]=]},
 {id="whisper",title="A két whisper parancs",text=[=[KÉT TÁMOGATOTT KÉRELEMCSALÁD
Közös súgó: ?help grm. A régi ?main csak pontosít; DKP-bankkérelem: ?dkp link Mainnév.

?grm main MainCharacter
A küldő karakter hozzákapcsolását kéri a megnevezett mainhez vagy személycsoporthoz.

?grm main none
Önálló személyrekordot kér a küldőnek. Ha a küldő main és altok tartoznak hozzá, előbb kézzel át kell rendezni a rostert.

?profile Ret/Holy, 6.2k/4.3k (Eng, JC)
A küldő profiljának frissítését kéri. Egy build vagy részleges profil is megadható. Jóváhagyáskor a specet a küldő kasztja alapján ellenőrzi a GRM.

?profile clear
Törli a kézzel megadott tartalék mezőket. A sikeresen felismert értékek megmaradnak, így a generált Guild Note továbbra is tartalmazhat adatot.

Küldd közönséges whisperként egy online, jóváhagyásra jogosult GRM-officernek. A küldőnek nem kell telepítenie az addont. A fogadónak ApproveRequests joga szükséges. A whisper függő kérelmet hoz létre. A kapcsolat, a külső rekord és a natív note csak a jóváhagyási folyamatban változhat.

A kérelem mindig a küldő saját karakteréről szól. Nincs más karaktert megcélzó szerkesztési vagy privát note- és warning-lekérdezési parancs. Külső karakter csak akkor küldhet elfogadható kérelmet, ha a guildszabály engedi. Jóváhagyás előtt targettel, mouseoverrel vagy pontos /who találattal ellenőrizni kell.]=]},
 {id="inbox",title="Kérelmek jóváhagyása",text=[=[BEÉRKEZETT KÉRELMEK

Nyisd meg a Requests fület vagy használd a /grm requests parancsot. Válassz ki egy sort, és ellenőrizd a kérelmet, az aktuális értékeket és a tervezett változást. Az Approve után megerősítő ablak védi a műveletet a véletlen kattintástól.

Kezdetben a fogadó officer a kérelem kezelője. Több példány esetén meghatározott szabály dönti el, melyik kezelő marad. Más officerek láthatják a kérelmet, de az aktuális kezelő dönthet róla. Ha offline, egy jogosult officer átveheti, majd újra ellenőrizheti a jelenlegi állapotot.

Az ötmásodperces terjedési idő csökkenti a párhuzamos döntések esélyét. Az azonos kérelmek ötperces időszakban összevonhatók. A lista legfeljebb 300 rekordot tart. A régi lezárt rekordok kiszorulhatnak, hogy legyen hely az új kérelmeknek.

Ha a forrásadatok közben megváltoztak, a jóváhagyás leáll. Ellenőrizd az új adatokat, majd a Review current baseline gombbal állítsd be az új összehasonlítási alapot. Egy később érkező függő példány nem ír felül lezárt döntést.

A Verify target, Verify mouseover vagy Verify /who ellenőrzi a külső karakter létezését. Ettől még nem kerül be a rosterbe, a jóváhagyás külön lépés.

A sorba állított natív note-írás az előző note pontos szövegét várja. Ha írás előtt módosul, a művelet megáll. A jóváhagyott natív írást visszaolvasás erősíti meg. Időtúllépésnél vagy félbeszakított /reload után a kérelem felülvizsgálandó állapotba kerül. Ellenőrizd az addonban lévő kapcsolatot és a Blizzard note-ot, mielőtt ismét próbálkoznál.

A kérelmező semleges eredményt kap, a belső elutasítás szövege nem kerül automatikusan vissza whisperben. Kapcsolati szakadásnál párhuzamos emberi döntések továbbra is előfordulhatnak. A kérelemkezelés nem szerveroldali tranzakció.]=]},
 {id="qdkp",title="DKP-védelem és natív note-ok",text=[=[QDKP2 ÉS GUILDDKP VÉDELEM

Egy kapcsolt alt szokásos Officer Note-ja a main neve. Automatikus egyeztetésnél és whisperből jóváhagyott kapcsolatnál a GRM megőrzi a felismert QDKP2-adatrészt. A nem biztonságosan értelmezhető note-ot kihagyja.

A GuildDKP 1.7.78 az N:<net> B:<gross> Officer Note egészét használja, banknál opcionális G jelöléssel. A nettó és bruttó értékeket, illetve a kapcsolt tulajdonos egyenlegét a kliens helyben értelmezi, ha a karakter láthatja az Officer Note-ot. A GRM nem fűz szöveget a DKP-note-hoz, nem módosít egyenleget vagy bankjelölést, nem alakít egyenleget altkapcsolattá, és régi egyenleget sem állít vissza. A védelem akkor is működik, ha a GuildDKP nincs betöltve. A bank tulajdonosa nem automatikusan a karakter mainje. A DKP-tulajdonost és az egyenleget a GuildDKP-ben kezeld.

Kézi mentés, kényszerített tömeges írás és visszaállítás esetén is érvényes a DKP-védelem. Egy biztonságosan azonosított QDKP2 main-előtag csak az adatrész minden bájtjának megtartásával cserélhető. Többértelmű vagy előtag nélküli adatrésznél megáll az írás. A 31 bájtos korlát miatt nem csonkít adatot. Nem DKP-s, szabad szövegű note-ot megfelelő joggal és mentés után kifejezetten felül lehet írni. A DKP-számok nem GearScore-értékek.

A tömeges, a profil- és a kérelemíró újraellenőrzi az engedélyeket a natív írás előtt. A tömeges író az előnézet készítésekor látott note-ot összeveti a jelenlegivel, így egy időközben módosított DKP-note-ot kihagy.

Officer Note-ot igénylő main–alt kérelemnél előbb a note írását igazolja vissza, majd alkalmazza az addonkapcsolatot. Profilkérelemnél a kézi tartalék mező frissülhet a Guild Note visszaigazolása előtt. Sikertelen vagy félbeszakadt írás után a két állapotot külön ellenőrizd.

A GRM natív note-írás előtt helyi biztonsági pillanatképet készít. Tömeges műveletnél egy teljes előzetes mentést használ. Az /ec -> Note-kezelés -> Note-mentések alatt összevetheted a mentést az aktuális adatokkal és külön visszaállíthatod a Guild Note-ot, az Officer Note-ot vagy mindkettőt. A visszaállítás előtt új mentés készül, a megváltozott vagy DKP-védett note-ok kimaradnak. A nyers Officer Note- és DKP-mentések helyben maradnak. Rangváltozást és tageltávolítást a note-mentés nem von vissza.]=]},
 {id="rules",title="Szabályok és ellenőrzött dátumok",text=[=[ELLENŐRZÖTT GUILDSZABÁLYOK

A Rules fülön vagy a /grm rules paranccsal hozz létre elnevezett Promote, Demote vagy Remove szabályt. Szerkeszd a feltételeket, majd kifejezetten engedélyezd és mentsd. Az új szabályok és a három választható példa kikapcsolva indulnak. A példák a két legalacsonyabb guildrangot használják: 14 napos újonc előléptetése, 30 nap inaktivitás utáni lefokozás, illetve 90 nap utáni eltávolítás. Előbb ellenőrizd a tényleges rangneveket.

A feltételek egyszerre érvényesek: forrás- és célrang, szinttartomány, main/alt hatókör, minimális rangban vagy guildben töltött napok, offline napok, olvasható note-ban szereplő szöveg vagy üres note, valamint karakterenkénti kivételek. A note-keresés szó szerinti, kis- és nagybetűtől független. Alapból az egész személynek inaktívnak kell lennie, az összes hozzá tartozó aktuális karakterrel együtt. Ismeretlen dátum vagy utolsó jelenlét nem teljesíti az időfeltételt.

A Preview nem végez natív műveletet. Megmutatja a találatot, a szabályokat, a hiányos adat vagy jogosultság miatti kihagyást és az ütközéseket. Ellentmondó szabályoknál a karakter kimarad. Azonos műveletnél az indokok összevonódnak. A mentett definíciókat és az aktuális előnézetet átnézve válaszd az Execute gombot. Tageltávolításhoz külön, névlistás megerősítés kell. A végrehajtás minden lépésnél újra ellenőrzi a feltételeket és a jogosultságot. Változás esetén készíts új előnézetet. A Stop megszakítja a hátralévő lépéseket. Belépéskor, rostereseményre vagy időzítőre a szabályok nem futnak le felügyelet nélkül.

Az első szkenneléskor a meglévő tagok korábbi csatlakozási és rangdátuma ismeretlen. A firstSeenAt a helyi első észlelés, nem a guildbe lépés. A munkamenetben észlelt belépés és rangváltás megfigyelési dátumot kap. Ha a rang távollét alatt változott, a régi dátum érvénytelenné válik. A rang átnevezése önmagában nem előléptetés. Ellenőrzött dátumot YYYY-MM-DD formában adj meg. Az üres érték ismeretlent jelent. A dátum nem lehet jövőbeli, és az aktuális rang nem kezdődhet a csatlakozás előtt.

A definíciók, kivételek és tagsági dátumok helyi guild- és kliensadatok. Nem kerülnek szinkronba vagy guildpillanatképbe. Használjatok egy officer végrehajtót. A funkció a WotLK-hoz igazított szabályrendszer, egyedi Lua-makrók vagy a modern GRM-makrómotor importálása nélkül.]=]},
 {id="sync",title="Szinkron és adatvédelem",text=[=[2-ES SZINKRONPROTOKOLL

A kommunikáció előtagja GRM335V2. Az 1-es protokoll üzeneteit és a vegyes, nyers pillanatképeket a kliens nem fogadja el. A korábban védett adatot kezelő klienseket is frissíteni kell, mert a régebbi kliens működését egy új példány nem tudja szabályozni.

A GUILD csatorna a partnerek felfedezésére és nyilvános változásjelzésre szolgál. A tényleges adat célzott addon WHISPER üzenetben megy át. Védett jelzést, rekordlistát és adatot csak az adott mezőcsoport olvasására jogosult címzett kap.

A nyilvános és védett hozzáférési szint külön mezőcsoportokat használ: roster, címkék, Guild Note, Raid Note, profil, Private Note, Warning és kérelmek. Az olvasási és írási jogokat külön ellenőrzi. A mezőcsoportoknak külön állapotlenyomatuk van, így egy warning módosítása nem változtatja meg a nyilvános adatok lenyomatát.

A rekordlista alapján a kliens csak a hiányzó vagy eltérő rekordokat kéri le. A törlések külön jelölést kapnak, hogy régebbi partner ne állítsa vissza őket. A warningok önálló rekordok, ezért hosszabb előzmény több kisebb csomagban érkezik.

Az olvasó mezőcsoportonként egy elérhető, jogosult közzétevőt választ. Előnyben részesíti a jogosult GM-et, majd stabil névsorrendet használ. A közzétevők egymással is egyeztetnek. Ettől kevesebb a párhuzamos válasz, hálózati szakadásnál azonban nincs garantált közös vezető vagy konszenzus.

A csomagok ütemezettek, korlátosak és ellenőrzőösszeggel védettek. Elmaradt nyugtázásnál az utolsó rész kiküldésétől számítva legfeljebb két újrapróbálkozás történik. A már feldolgozott átvitel felismerése megakadályozza ugyanannak az adatnak az ismételt alkalmazását. Az ellenőrzőösszeg véletlen sérülést jelez, nem titkosítás vagy digitális aláírás.

A szinkron zárt ablaknál is fut. Az időszakos partnerkeresés 45 másodpercenként történik. Az online partnerek összevont változásjelzést kapnak, az offline karakterek belépéskor zárkóznak fel. Kézi egyeztetéshez a /grm sync és /grm fullsync használható. Ha rejtett Officer Note alapján szeretnétek main–alt kapcsolatot megosztani, egy jogosult kliensnek engedélyeznie kell a kapcsolatok automatikus közzétételét vagy kézzel rögzítenie a kapcsolatot.

Lefokozás után a függő átvitelek jogosultságát újraellenőrzi a kliens, és a többé nem olvasható helyi cache-adatot eltávolítja. Az addonon kívül korábban kimásolt adat nem hívható vissza.]=]},
 {id="external",title="Ellenőrzött külső karakterek",text=[=[KÜLSŐ KARAKTEREK

Az External rekord egy valódi, ellenőrzött karakter, aki nem tagja ennek a guildnek. Ellenőrzéshez kijelölt játékos, egér alatti játékos vagy pontos online /who találat használható. A GRM puszta névből nem hoz létre külső karaktert.

A külső karakter lehet main vagy alt. Ehhez a guildhez nincs natív Guild Note-ja vagy Officer Note-ja, ezért a natív note-író kihagyja. Az addon saját nyilvános profilját és Raid Note-ját jogosult szerkesztő kezelheti. A Membership szűrővel a külső karakterek külön megjeleníthetők.

Külső whisper elfogadása nem teszi a küldőt guildtaggá vagy szinkron címzettjévé. A GRM mindig a natív guildlistán ellenőrzi a tagságot. A külső rekord nem jogosít védett adatok olvasására. GM- vagy officer-jog sem örökölhető másik mainhez kapcsolódva.]=]},
 {id="upgrade",title="Frissítés és hibaelhárítás",text=[=[FRISSÍTÉS

Lépj ki a játékból, és cseréld a teljes ElvUI_GRM addonmappát. Ha szeretnéd megőrizni a meglévő beállításokat, mentsd el a SavedVariables fájlokat. A GRM335DB és GRM335CharDB az 1-es sémát használja. A szinkron 2-es protokoll, a guildbeállítás V6, a szerkeszthető JSON-formátum 2-es verziójú. Az új helyi szabály- és dátumtáblák használatához nem kell törölni a mentést. A régi GuildRosterManager335 példányt távolítsd el az AddOns alól. A DKP-note-ot módosító officerek használjanak kompatibilis friss kiadást.

A V6 szabályzat az inaktivitási küszöböt és a Main -> Alt rangpárokat is kezeli. Régi szabályzatot szerkesztő migrálhat. Ha a V5 rangnevek egyértelműen azonosíthatók, a régi rangpárok és olvasási küszöb megmaradnak. Eltávolított vagy többértelmű rang esetén a modul nem talál ki új main-hozzárendelést.

HIBAELHÁRÍTÁS
Nincs szinkronpartner: ellenőrizzétek az azonos guildet, a kompatibilis kiadást, a teljes natív roster betöltését és a szinkronkapcsolókat. A játékbeli guildcsatorna kézbesítését a szerver is befolyásolja.

Nem látszik privát adat: nézd meg a bejelentkezett karakter rangját, a ranglista és a guildszabály állapotát, valamint a vonatkozó olvasási küszöböt. A main–alt kapcsolat nem jogosultság.

Hiányzik a main vagy a score: nézd meg, olvasható-e a note, megérkezett-e a GRM-kapcsolat, illetve van-e használható InspectData-pillanatkép és GearLensScore. Régi mentett score esetén egy elérhető karakter kézi inspectje segíthet.

A kérelem nem alkalmazható: ellenőrizd a kezelőt, az ellenőrzést, a jelenlegi összehasonlítási alapot, a kaszthoz illő profilt, a guildírás kapcsolóját és a natív note-jogot. Félbeszakított /reload után a művelet felülvizsgálandó. Újrapróbálkozás előtt ellenőrizd a játékbeli note-ot és az addon kapcsolatát.

Az 1-es nyers JSON-pillanatkép importja nem érhető el. A 2-es szerkeszthető JSON és a SavedVariables frissítési út támogatott. Az olvasó exportja csak olvasható mezőket tartalmaz. A védett mező kihagyása nem jelent törlési műveletet.

A szimulált tesztek mellett a guildtesztben külön próbáljátok ki a GM/officer, a védett adatot olvasó rang és a normál tag nézetét.]=]},
}

-- <summary>Return installed documentation topics matching a literal case-insensitive query.</summary>
function H.Search(query)
    query=tostring(query or ""):lower()
    local result={}
    for _,page in ipairs(GRM335.HelpPages()) do
        if query=="" or (page.title.." "..page.text):lower():find(query,1,true) then result[#result+1]=page end
    end
    return result
end


function GRM335.HelpPages()
    return GRM335.GetLanguage() == "hu" and H.Hungarian or H.Pages
end
