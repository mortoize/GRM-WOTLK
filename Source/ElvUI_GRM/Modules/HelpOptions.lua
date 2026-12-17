local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end
local G,E=GRM335,ElvUI[1]
local queries={}
local function T(en,hu) return G.Translate(en,hu) end
local pages={
 {"personal","Own characters","Saját karakterek",[=[Open /grm personal. Six sections: Overview, Character, Storage, Professions, Quests and Collections. Overview always includes all verified own characters, independently of the left selection. Other views keep the selected character and require an explicit choice when none is selected. Search works on the current panel, including Enter; each panel retains its query. There is no separate stock/search page or filter dialog in the normal workflow.

Character contains the general sheet, equipment, saved talents/glyphs and Spellbook. Currency, compact searchable reputations, raid lockouts and character information are on the general sheet. Calendar opens under its own name. Equipment uses anatomical slots with saved stats and separate GS / GLS context. Click one equipped item, choose 5 / 10 / 25 players and Find upgrades. Only that slot is compared using matching saved gear/talents. Merfin AtlasLoot supplies the exact instance/boss/difficulty; GearLens is the only scorer. Missing context/cache, partial comparisons and no-result states are shown explicitly. No inspect request or native gear action is started by browsing.

Storage uses bag-style grids grouped by owner and semantic location: Bags, Bank, Guild bank, Mail or Auctions. Search all locations or choose one directly. Bag IDs are not presentation labels. Empty slots are shown only from observed capacity. Incoming and expired observations are marked and are separate from known totals. Normal guild-bank views require membership confirmed on a local login or native guild event. Old unconfirmed snapshots stay available under Data / settings -> Archived guild banks; nothing is deleted automatically.

Professions shows known recipes and skill ranks. Switch with the named profession buttons; the choice is remembered per character. Opening a list does not load reagent details. The recipe list scrolls independently of its detail. Output, reagents and own materials are loaded only for the selected recipe; profession cooldowns are shown there. Spellbook displays learned spells, highest known rank with other known ranks in the tooltip, plus saved weapon/language skills. Mount and companion galleries show learned entries only. Graphical Achievement cards include the complete native catalogue, including unstarted entries, searchable by name, category, description or ID. Cards use that character's saved completion, dates and criteria; native completion of the logged-in player is never substituted for an alt.

Data / settings opens freshness, maintenance, local archive/import/export, archived guild banks, settings and embedded Help. Existing ownership proofs, local tombstones, GUID collision checks and timestamp-aware imports are preserved. Scores remain guild-independent. Native ElvUI profile fonts, gold sections and blue input focus are used. Local collectors remain active; personal browsing sends no addon messages and never writes guild notes.]=],
 [=[A /grm personal nyitja. Hat fő rész: Áttekintés, Karakter, Tárolók, Szakmák, Questek és Gyűjtemény. Az Áttekintés mindig az összes igazolt saját karaktert mutatja, a bal oldali kijelöléstől függetlenül. A többi nézet megőrzi a választott karaktert; kijelölés nélkül választást kér. A keresés és az Enter az aktuális panelen marad, panelenként megőrzött keresőszöveggel. A normál használatban nincs külön Készlet/keresés lap vagy szűrőablak.

A Karakter alatt általános karakterlap, felszerelés, mentett talent/glyph és Spellbook található. A Currency, a kompakt kereshető reputációk, a raidmentések és az általános karakteradatok a karakterlapon vannak. A Naptár a saját nevén nyitható. A felszerelés anatómiai slotelrendezést, mentett statokat és külön GS / GLS kontextust kap. Kattints egy lecserélendő felszerelt itemre, válassz 5 / 10 / 25 főt, majd Keress upgrade-et. Kizárólag az adott slotot értékeljük egyező mentett gear-/talentkörnyezetből. A Merfin AtlasLoot adja az instance/boss/difficulty adatokat, az egyetlen scorer a GearLens. A hiányzó kontextus/cache, részleges összevetés és találat nélküli állapot látható magyarázatot kap. A böngészés nem indít inspectet vagy natív felszerelésműveletet.

A Tárolók táskaszerű rácsokat mutat tulajdonos és tárolótípus szerint: Táskák, Bank, Guildbank, Levelek, Aukciók. Egy helyen kereshetsz minden tárolóban, vagy közvetlenül választhatsz helyet. A bagazonosító nem felirat. Üres slot csak megfigyelt kapacitásból jelenik meg. Az érkező és lejárt megfigyeléseket jelöljük, az ismert összegtől külön. A normál guildbanknézethez helyi belépéssel vagy natív guildeseménnyel megerősített tagság szükséges. A régi, nem megerősített mentések az Adatok / beállítások -> Korábbi guildbankok alatt megmaradnak; nincs automatikus adattörlés.

A Szakmák az ismert recepteket és skill-rangokat mutatja. Válts a névvel jelölt szakmagombokkal; a választás karakterenként megmarad. A lista megnyitása nem tölti be a receptrészleteket. A receptlista a részlettől függetlenül görgethető. Késztermék, reagensek és saját anyagok csak a kijelölt recepthez töltődnek; a szakma-cooldownok is itt látszanak. A Spellbook a tanult spelleket mutatja, alapból a legmagasabb ismert rankkal, a további ismert rankokkal a tooltipben; a mentett weapon/language skillek is elérhetők. A mount- és companiongaléria kizárólag ismert bejegyzéseket mutat. A grafikus Achievement-kártyák a teljes natív listát mutatják, a még el nem kezdettekkel együtt; név, kategória, leírás és ID szerint kereshetők. Az adott karakter mentett teljesítését, dátumait és kritériumait használják; a belépett játékos natív teljesítése nem válik az alt adatává.

Az Adatok / beállítások alatt adatfrissesség, karbantartás, helyi archívum/import/export, korábbi guildbankok, beállítások és beépített Súgó található. A sajátkarakter-igazolás, helyi eltávolítási jelölések, GUID-ütközésvédelem és időbélyeg szerinti import megmarad. A pontszámok guildfüggetlenek. Natív ElvUI profilfontok, arany szakaszok és kék textboxfókusz. A helyi adatgyűjtők aktívak maradnak; a személyes böngészés nem küld addonüzenetet és nem ír guildnote-ot.]=]},
 {"compact","Roster reports and traffic","Taglista: adatközlés és forgalom",[=[Roster rows, character details and tooltips show source-labelled compact reports from the separate InspectData report store. There is no separate Guild profiles tab. Search supports spec:, profession: and gls:. Newer native/manual fields take precedence; incoming reports never become local inspect snapshots or automatic note-write inputs. A report contains only the online sender's identity, two specs/active build, GS, GLS with original model/profile/partial/time metadata, and primary profession ranks. Public main/alt relationships continue to use existing GRM permissions and protocol.

No inventory, raw equipped gear, bags, bank, mail, reputation, quest, achievement, currency, recipe list, glyphs or calendar enters the new guild profile payload. Talent trees are not transferred in this beta. Opening local data views sends nothing.

The compact report has a 512-byte payload budget; fragments are at most 245 bytes. Reports are coalesced and identical content is suppressed. All outgoing fragments share GRM's existing 0.16-second queue. Native guild membership is checked on reception and immediately before sending; unfinished requests expire. Peers need the matching new GRM and InspectData releases. Self-reported data never replaces an actual inspect snapshot or metric.]=],
 [=[A Taglista sorai, karakterrészletei és tooltipjei forrásjelölt, kompakt adatközlést mutatnak az InspectData külön jelentés-adattárából. Nincs külön Guildprofilok fül. Keresés: spec:, profession: és gls:. A frissebb natív/kézi mező elsőbbséget kap; a kapott jelentés nem válik helyi inspectté vagy automatikus note-írás bemenetévé. A jelentés csak az online küldő identitását, két specjét/aktív buildjét, GS-ét, az eredeti modell/profile/partial/idő metaadatú GLS-ét és elsődleges szakmaszintjeit tartalmazza. A nyilvános main-alt kapcsolat a meglévő GRM-jogokkal és protokollal működik tovább.

Az új guildprofilba nem kerül inventory, nyers viselt gear, táska, bank, levél, reputáció, quest, achievement, currency, receptlista, glyph vagy naptár. Ebben a betában talent tree sem megy át. A helyi nézetek megnyitása nem küld adatot.

A kompakt jelentés adatkerete legfeljebb 512 byte; egy csomag legfeljebb 245 byte. A változásokat összevonja, azonos tartalmat nem küld újra. Minden kimenő rész a GRM meglévő, 0,16 másodperces sorát használja. Fogadáskor és közvetlenül küldés előtt natív guildtagságot ellenőriz; a félbemaradt kérések lejárnak. A partnernek is az új GRM és InspectData kell. A saját jelentés nem ír felül valódi inspect-pillanatképet vagy metricet.]=]},
 {"professionlink","Online profession link","Online szakmalink",[=[Use Roster -> right-click an online character -> Request profession link, or /grm profession. Enter an actually online guild character and a profession name or numeric skill ID, then Request link. Only that character can answer for itself. If the client cannot produce its native link, ask it to open the profession.

The reply is targeted addon WHISPER, limited in size and rate, and accepted only for the matching active request. Open profession displays the native trade link. The link exists only in memory, expires after 60 seconds and is cleared on window close, target/profession change, guild change or disconnect. It is not written to DataStore, InspectData, GRM SavedVariables, export, audit or chat. A request expires after 12 seconds.]=],
 [=[A Taglista online karakterén jobb klikk -> Szakmalink kérése, vagy /grm profession nyitja. Adj meg egy ténylegesen online guildkaraktert és egy szakmanevet vagy numerikus skill ID-t, majd kérd a linket. A karakter csak saját maga helyett válaszolhat. Ha a kliens nem ad natív linket, a partner nyissa meg a szakmát.

A válasz célzott addon WHISPER, méret- és gyakoriságkorláttal; csak az érvényes kéréshez fogadható el. A Szakma megnyitása a natív trade linket jeleníti meg. A link csak memóriában él, 60 másodperc után, az ablak bezárásakor, célpont-/szakmaváltáskor, guildváltáskor vagy kapcsolatvesztéskor törlődik. Nem kerül DataStore-, InspectData-, GRM-mentésbe, exportba, auditba vagy chatbe. A kérés 12 másodperc után lejár.]=]},
}
for _,p in ipairs(pages) do
 G.Help.Pages[#G.Help.Pages+1]={id=p[1],title=p[2],text=p[4]}
 G.Help.Hungarian[#G.Help.Hungarian+1]={id=p[1],title=p[3],text=p[5]}
end
local function find(id)
 for _,p in ipairs(G.HelpPages()) do if p.id==id then return p end end
 return G.HelpPages()[1]
end
local function body(id)
 local p=find(id);local q=(queries[id] or ""):lower()
 if q=="" then return p.text end
 local matches={}
 for paragraph in (p.text.."\n\n"):gmatch("(.-)\n\n") do if paragraph:lower():find(q,1,true) then matches[#matches+1]=paragraph end end
 return #matches>0 and table.concat(matches,"\n\n") or T("No matches in this chapter.","Nincs találat ebben a fejezetben.")
end
local function reader(id)
 return {
  language={type="select",order=1,name=function() return T("Language","Nyelv") end,values={en="English",hu="Magyar"},get=G.GetLanguage,set=function(_,v) G.SetLanguage(v) end},
  search={type="input",order=2,width="double",name=function() return T("Search this chapter","Keresés a fejezetben") end,get=function() return queries[id] or "" end,set=function(_,v) queries[id]=v end},
  content={type="description",order=3,fontSize="medium",name=function() return body(id) end},
 }
end
function G.BuildHelpOptions()
 local args=reader("start")
 for index,p in ipairs(G.Help.Pages) do local id=p.id;args[id]={type="group",order=index+10,name=function() return find(id).title end,args=reader(id)} end
 return {type="group",order=90,childGroups="tree",name=function() return T("Help","Súgó") end,args=args}
end
function G.OpenHelp(topic) G.OpenOptions("help"..(topic and (","..topic) or "")) end
function G.BuildPersonalOptions()
 return {type="group",order=7,name=function() return T("Own characters / reports","Saját karakterek / jelentések") end,args={
  open={type="execute",order=1,name=function() return T("Own characters","Saját karakterek") end,func=function() G.UI.Show();G.UI.ShowTab("PERSONAL") end},
  peers={type="execute",order=2,name=function() return T("Roster: synchronized character data","Taglista: szinkronizált karakteradatok") end,func=function() G.UI.Show();G.UI.ShowTab("ROSTER") end},
  share={type="toggle",order=3,width="full",name=function() return T("Share my compact guild profile","Saját kompakt guildprofil megosztása") end,get=function() return G.Personal:DB().settings.shareProfile~=false end,set=function(_,v) G.Personal:DB().settings.shareProfile=v;G.GuildProfiles.lastDigest=nil;if v then G.GuildProfiles:SchedulePublish() end end},
  tooltips={type="toggle",order=5,width="full",name=function() return T("Local stock / recipe ownership in tooltips","Helyi készlet / receptismeret a tooltipben") end,get=function() return G.Personal:DB().settings.itemTooltips~=false end,set=function(_,v) G.Personal:DB().settings.itemTooltips=v end},
  tooltipDetail={type="select",order=5.5,width="full",name=function()return T("Item tooltip detail","Item-tooltip részletessége")end,
   values=function()return {compact=T("Compact saved summary","Tömör mentett összesítés"),verbose=T("Detailed character list","Részletes karakterlista")}end,
   get=function()return G.Personal:DB().settings.itemTooltipDetail end,
   set=function(_,v)if v=="compact"or v=="verbose"then G.Personal:DB().settings.itemTooltipDetail=v end end},
  allRealms={type="toggle",order=6,width="full",name=function() return T("Tooltip: all local realms","Tooltip: minden helyi realm") end,get=function() return G.Personal:DB().settings.tooltipAllRealms==true end,set=function(_,v) G.Personal:DB().settings.tooltipAllRealms=v end},
  itemInfo={type="toggle",order=7,width="full",name=function() return T("Tooltip itemID / ilvl","Tooltip itemID / ilvl") end,get=function() return G.Personal:DB().settings.tooltipItemInfo==true end,set=function(_,v) G.Personal:DB().settings.tooltipItemInfo=v end},
  xp={type="select",order=8,name=function() return __m("XP / rested") end,values={percent="Percent",levels="Level equivalents",raw="Raw values"},get=function() return G.Personal:DB().settings.xpDisplay or "percent" end,set=function(_,v) G.Personal:DB().settings.xpDisplay=v;if G.PersonalUI then G.PersonalUI:RequestRefresh() end end},
  mailBody={type="toggle",order=9,width="full",name=function() return T("DataStore: collect mail body (marks mail read)","DataStore: levéltörzs gyűjtése (olvasottnak jelöl)") end,
   desc=function() return T("Changes the existing collector option. Viewing GRM does not open mail. The current DataStore setting is retained until you change it.","A meglévő adatgyűjtő kapcsolóját állítja. A GRM nézet nem nyit levelet. A jelenlegi DataStore-beállítás megmarad, amíg át nem állítod.") end,
   disabled=function() return not G.Personal:Module("Mails") end,get=function() return G.Personal:Call("GetOption","DataStore_Mails","ScanMailBody")==1 end,
   set=function(_,v) G.Personal:Call("SetOption","DataStore_Mails","ScanMailBody",v and 1 or 0) end},
  mailWarning={type="range",order=10,min=1,max=15,step=1,name=function() return T("DataStore mail expiry warning (days)","DataStore levéllejárati jelzés (nap)") end,
   disabled=function() return not G.Personal:Module("Mails") end,get=function() return G.Personal:Call("GetOption","DataStore_Mails","MailWarningThreshold") or 5 end,
   set=function(_,v) G.Personal:Call("SetOption","DataStore_Mails","MailWarningThreshold",v) end},
  status={type="description",order=4,name=function() local n,b=G.Personal:LocalModeStatus();return T("Legacy provider communication blocked; local collection remains active. Providers: ","Régi szolgáltatói kommunikáció tiltva; a helyi gyűjtés aktív. Szolgáltatók: ")..n..T("; suppressed sends: ","; elfojtott küldés: ")..b end},
 }}
end
