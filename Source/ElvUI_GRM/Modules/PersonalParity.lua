-- Complete local presentation models; no guild communication is used here.
if not GRM335 or not GRM335.Enabled then return end
local G,P,V,I,C,R=GRM335,GRM335.Personal,GRM335.PersonalViews,GRM335.PersonalIndex,GRM335.PersonalCalendar,GRM335.PersonalProviders
local F=G.PersonalReference or {skills={},achievementPairs={},nodes={}}
local function T(a,b) return G.Translate(a,b) end
local function yield(n) if coroutine.running() and n%32==0 then coroutine.yield() end end
local function spell(id) return GetSpellInfo(id) or ("spell:"..id) end
local function view(page,columns) return {title=V:PageName(page),columns=columns,rows={},note=T("Local saved data; observation time and unknown states are retained.","Helyi mentett adat; a megfigyelés ideje és az ismeretlen állapot megmarad.")} end
local function add(v,cells,r)
 r=r or {};r.cells=cells;for i=1,#v.columns do cells[i]=cells[i]==nil and "?" or tostring(cells[i]) end
 v.rows[#v.rows+1]=r;yield(#v.rows);return r
end
local function copy(f) local out={};for k,v in pairs(f or {}) do out[k]=v end;return out end
local function chars(key,group,f,max)
 local out={};for _,c in ipairs(P:Characters(key,group,f)) do if not f.compare or not next(f.compare) or f.compare[c.key] then out[#out+1]=c end end
 while max and #out>max do table.remove(out) end;return out
end
for _,p in ipairs({{"loot","Loot / item sources","Loot / tárgyforrások"},{"upgrades","Find an upgrade","Upgrade keresése"},{"recipecatalog","Recipe learning / catalogue","Recepttanulás / katalógus"},{"spells","Spellbook","Spellbook"},{"weapons","Weapon skills","Weapon skillek"},{"languages","Languages","Nyelvek"}}) do V.Pages[#V.Pages+1]=p end

-- Structured letters replace flattened provider entries after the first native visit.
local oldItems=V.ItemRows
function V:ItemRows(key,group,filters)
 local rows=oldItems(self,key,group,filters);local out={}
 for _,r in ipairs(rows) do local c=P:Get(r.character);if r.source~="Mail" or not (c and c.extra and c.extra.mailSnapshot) then out[#out+1]=r end end
 for _,c in ipairs(P:Characters(key,group,filters)) do local x=c.extra or {}
  for _,list in ipairs({x.mailSnapshot and x.mailSnapshot.mails or {},x.incoming or {}}) do
   for _,m in ipairs(list) do for _,a in ipairs(m.attachments or {}) do if a.link then
    local duplicate=false
    if not x.mailSnapshot and m.unconfirmed then for _,r in ipairs(rows) do if r.character==c.key and r.source=="Mail" and r.link==a.link and r.stamp==m.lastCheck and tonumber(r.cells[4])==(a.count or 1) then duplicate=true;r.cells[3]="Mail: incoming / unconfirmed" end end end
    if not duplicate then out[#out+1]={character=c.key,link=a.link,cells={a.name or I:Metadata(tonumber(a.link:match("item:(%d+)"))).name,c.name,m.unconfirmed and "Mail: incoming / unconfirmed" or "Mail",a.count or 1,V.Stamp(m.lastCheck)},stamp=m.lastCheck,expires=m.expires,source="Mail"} end
   end end end
  end
 end;return out
end
local oldEvents=C.Events
function C:Events(key,group,f)
 local events=oldEvents(self,key,group,f);local out={}
 for _,r in ipairs(events) do local c=P:Get(r.character);if r.kind~="Mail expiry" or not (c and c.extra and c.extra.mailSnapshot) then out[#out+1]=r end end
 local offset,known=self:ServerOffset()
 for _,c in ipairs(P:Characters(key,group,f)) do local x=c.extra or {}
  for i,m in ipairs(x.mailSnapshot and x.mailSnapshot.mails or {}) do if m.expires then out[#out+1]={character=c.key,characterName=c.name,realm=c.realm,kind="Mail expiry",title=m.subject or "Mail",epoch=m.expires,detail=m.sender,token=c.key..":letter:"..i..":"..math.floor(m.expires/60)} end end
  for id,value in pairs(x.ConnectMMO or {}) do
   local day,hour,title,kind,detail=tostring(value):match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)")
   local y,m,d=tostring(day):match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$");local h,min=tostring(hour):match("^(%d+):(%d+)$")
   if y and h then out[#out+1]={character=c.key,characterName=c.name,realm=c.realm,kind="Imported",title=title or "ConnectMMO",day=day,hour=hour,epoch=known and time({year=tonumber(y),month=tonumber(m),day=tonumber(d),hour=tonumber(h),min=tonumber(min),sec=0})-offset or nil,detail="ConnectMMO historical import · "..tostring(kind).." · "..tostring(detail),token=c.key..":import:"..id} end
  end
 end
 if f and f.eventKind and f.eventKind~="" then local filtered={};for _,r in ipairs(out) do if r.kind==f.eventKind then filtered[#filtered+1]=r end end;out=filtered end
 return out
end
local handlers={}
function handlers.mail(page,key,q,group,f)
 local v=view(page,{T("Character / letter","Karakter / levél"),T("Sender / subject","Feladó / tárgy"),T("Attachments / money","Melléklet / pénz"),T("State","Állapot"),T("Expiry","Lejárat")})
 for _,c in ipairs(P:Characters(key,group,f)) do local x=c.extra or {};local snapshot=x.mailSnapshot
  if snapshot then
   for _,list in ipairs({snapshot.mails or {},x.incoming or {}}) do
    for index,m in ipairs(list) do
     local details={m.subject or "",m.bodyRead and (m.body or "") or T("Body not collected; collecting it marks mail read.","A levéltörzs nincs gyűjtve; beolvasása olvasottnak jelöl."),m.cod and m.cod>0 and ("COD: "..m.cod) or ""}
     for _,a in ipairs(m.attachments or {}) do details[#details+1]=(a.link or a.name or "?").." x"..(a.count or 1) end
     local expired=m.expires and m.expires<=time()
     local state=m.unconfirmed and T("Incoming / unconfirmed","Érkező / nem igazolt") or expired and T("Expired snapshot","Lejárt mentés") or m.returned and T("Returned","Visszaküldött") or "Inbox"
     if not f.mailDays or f.mailDays=="" or m.expires and m.expires<=time()+tonumber(f.mailDays)*86400 then
      add(v,{c.name.." #"..index,(m.sender or "?").." / "..(m.subject or ""),#(m.attachments or {}).." / "..string.format("%.2fg",(m.money or 0)/10000),state,V.Stamp(m.expires)},{character=c.key,letter=m,detail=table.concat(details,"\n"),sortValues={c.name,m.sender or "",#(m.attachments or {}),state,m.expires or 0}})
      if f.mailAttachments then for _,a in ipairs(m.attachments or {}) do add(v,{"  #"..index,a.name or a.link,a.count,"Attachment",V.Stamp(m.lastCheck)},{character=c.key,link=a.link,detail=m.subject}) end end
     end
    end
   end
   v.note=T("One row per letter; attachment rows can be expanded. Loaded / total letters: ","Levélenként egy sor; a mellékletsorok kibonthatók. Betöltött / összes levél: ")..snapshot.loaded.." / "..snapshot.total
  else
   local raw=P:Source("Mails",c)
   for _,name in ipairs({"Mails","MailCache"}) do for _,m in ipairs(raw and raw[name] or {}) do local expires=m.lastCheck and m.daysLeft and m.lastCheck+m.daysLeft*86400
    add(v,{c.name,(m.sender or "?").." / "..(m.subject or ""),m.link and ((m.link).." x"..(m.count or 1)) or string.format("%.2fg",(m.money or 0)/10000),T("Legacy flattened entry","Régi, szétbontott bejegyzés"),V.Stamp(expires)},{character=c.key,link=m.link,detail=m.text,sortValues={c.name,m.sender or "",m.count or 0,name,expires or 0}})
   end end
   v.note=T("Legacy DataStore splits attachments. Letter count becomes exact after this character opens its mailbox.","A régi DataStore külön tárolja a mellékleteket. A levélszám a karakter következő postaláda-megnyitása után pontos.")
  end
 end;return v
end
function handlers.agenda(page,key,q,group,f)
 local v=view(page,{T("Character","Karakter"),T("Event","Esemény"),T("Type","Típus"),T("Time","Idő"),T("Context","Környezet")})
 for _,r in ipairs(C:Events(key,group,f)) do
  if not f.eventKind or f.eventKind=="" or r.kind==f.eventKind then
   local day,hour;if r.epoch then day,hour=C:Date(r.epoch,P:DB().settings.calendarServerTime~=false) end
   add(v,{r.characterName,r.title,r.kind,(day or r.day or "?").." "..(hour or r.hour or "?"),r.detail},{character=r.character,detail=r.detail,sortValues={r.characterName,r.title,r.kind,r.epoch or 0,r.detail or ""},jump=r.kind=="Mail expiry" and "mail" or "calendarboard"})
  end
 end
 if page=="agenda" then for _,c in ipairs(P:Characters(key,group,f)) do
  for _,module in ipairs({"Auctions","Mails"}) do local s=P:Source(module,c);if s and s.lastUpdate then add(v,{c.name,module,T("Last visit","Utolsó látogatás"),V.Stamp(s.lastUpdate),"Snapshot"},{character=c.key,jump=module=="Mails" and "mail" or "auctions"}) end end
  add(v,{c.name,T("Login / logout","Belépés / kilépés"),"Activity",V.Stamp(c.lastLogin),V.Stamp(c.extra and c.extra.logout)},{character=c.key,jump="summary"})
 end end
 return v
end
handlers.calendar=handlers.agenda
function handlers.spells(page,key,q,group,f)
 local v=view(page,{T("Character","Karakter"),"Spell",T("Rank","Rank"),T("School","Iskola"),T("Observed","Megfigyelve")})
 if not P:Module("Spells") then v.missing="DataStore_Spells" end
 for _,c in ipairs(P:Characters(key,group,f)) do local s=P:Source("Spells",c)
  for school,list in pairs(s and s.Spells or {}) do for _,raw in ipairs(list) do local id,rank=tostring(raw):match("^(%d+)|?(.*)$");id=tonumber(id);if id then add(v,{c.name,spell(id),rank,school,V.Stamp(s.lastUpdate)},{character=c.key,link="spell:"..id}) end end end
 end;return v
end
local function skills(page,key,q,group,f)
 local v=view(page,{T("Character","Karakter"),"Skill",T("Rank / cap","Rank / cap"),T("Category","Kategória"),T("Observed","Megfigyelve")})
 if not P:Module("Skills") then v.missing="DataStore_Skills" end
 for _,c in ipairs(P:Characters(key,group,f)) do local s=P:Source("Skills",c)
  for category,list in pairs(s and s.Skills or {}) do for name,rank in pairs(list) do
   local lower=tostring(category):lower();local wanted=page=="weapons" and lower:find("weapon",1,true) or page=="languages" and lower:find("language",1,true) or page=="skills"
   if wanted then add(v,{c.name,name,tostring(rank):gsub("|"," / "),category,V.Stamp(s.lastUpdate)},{character=c.key}) end
  end end
 end;return v
end
handlers.skills=skills;handlers.weapons=skills;handlers.languages=skills
function handlers.pets(page,key,q,group,f)
 local matrix=page=="petcompare";local characters=chars(key,group,f,matrix and 4 or nil)
 local columns=matrix and {"Mount / companion"} or {T("Character","Karakter"),"Mount / companion",T("Type","Típus"),T("Knowledge / learning","Ismeret / tanulás"),T("Observed","Megfigyelve")}
 if matrix then for _,c in ipairs(characters) do columns[#columns+1]=c.name end end
 local v=view(page,columns)
 local known={}
 for _,c in ipairs(characters) do local raw=P:Source("Pets",c)
  for _,kind in ipairs({"MOUNT","CRITTER"}) do for _,line in ipairs(raw and raw[kind] or {}) do
   local _,name,id=tostring(line):match("^([^|]*)|([^|]*)|(%d+)");id=tonumber(id)
   if id then known[id]={spell=id,name=name,kind=kind} end
  end end
 end
 for id,r in pairs(known) do
  if matrix then local cells={r.name.." / "..r.kind};local visible=not f.knownOnly and (not f.collectionState or f.collectionState=="")
   for _,c in ipairs(characters) do local state,known,learning=R:CollectionState(c,id,r.kind);cells[#cells+1]=state;if (not f.knownOnly or known) and (not f.collectionState or f.collectionState=="" or f.collectionState==learning) then visible=true end end
   if visible then add(v,cells,{link="spell:"..id}) end
  else for _,c in ipairs(characters) do local state,known,learning=R:CollectionState(c,id,r.kind)
   if (not f.knownOnly or known) and (not f.collectionState or f.collectionState=="" or f.collectionState==learning) then local raw=P:Source("Pets",c);add(v,{c.name,r.name,r.kind,state,V.Stamp(raw and raw.lastUpdate)},{character=c.key,link="spell:"..id,spellID=id}) end
  end end
 end
 v.note=T("Known mounts and companions of your characters.","A saját karaktereid ismert mountjai és companionjei.");return v
end
handlers.petcompare=handlers.pets
function handlers.recipecatalog(page,key,q,group,f)
 local v=view(page,{T("Character","Karakter"),T("Recipe","Recept"),T("Profession","Szakma"),T("Knowledge / requirements","Ismeret / feltételek"),T("Reference skill","Referencia skill")})
 for id,r in pairs(F.skills) do
  if (not f.profession or f.profession=="" or f.profession==r[1]) and (r[3]>0 or r[4]>0) then
   for _,c in ipairs(P:Characters(key,group,f)) do
    local state=R:Knowledge(c,id,r[1],r[2]>0 and r[2] or nil)
    if not f.knownOnly or state==T("Known","Ismeri") then add(v,{c.name,spell(id),r[1],state,r[2].." / yellow "..r[4].." / grey "..r[3]},{character=c.key,spellID=id,link="spell:"..id,detail=T("Original build 12340 skill reference. Trainer, reputation, specialization, race/class and server availability still need checking.","Eredeti build 12340 skillreferencia. Trainer, reputáció, specializáció, race/class és szerverelérhetőség továbbra is ellenőrzendő.")}) end
   end
  end
 end;return v
end
function handlers.skillguide(page,key,q,group,f)
 local v=view(page,{T("Character","Karakter"),T("Profession / recipe","Szakma / recept"),T("Current / yellow / grey","Jelenlegi / yellow / grey"),T("Knowledge","Ismeret"),T("Reagents per cast","Reagens / cast")})
 for _,c in ipairs(P:Characters(key,group,f)) do local s=P:Source("Skills",c)
  for _,list in pairs(s and s.Skills or {}) do for profession,value in pairs(list) do local rank=tonumber(tostring(value):match("^(%d+)"))
   if rank and (not f.profession or f.profession=="" or f.profession==profession) then
    local candidates={}
    for id,r in pairs(F.skills) do if r[1]==profession and r[2]<=rank and r[3]>rank and r[3]>0 then candidates[#candidates+1]={id=id,data=r} end end
    table.sort(candidates,function(a,b) if a.data[4]~=b.data[4] then return a.data[4]<b.data[4] end return a.id<b.id end)
    for _,r in ipairs(candidates) do local output,reagents=P:Call("GetCraftInfo",r.id)
     add(v,{c.name,profession.." / "..spell(r.id),rank.." / "..r.data[4].." / "..r.data[3],R:Knowledge(c,r.id,profession,r.data[2]),reagents},{character=c.key,spellID=r.id,link="spell:"..r.id,detail=T("Skill-up candidates from original client data; choose by known recipes and local reagent stock. No guaranteed skill gain or market-cost claim.","Skill-up jelöltek az eredeti kliensadatból; válassz az ismert receptek és helyi reagenskészlet alapján. Nincs garantált skillpont vagy piaci költségállítás.")})
    end
    if #candidates==0 then add(v,{c.name,profession,rank,T("No crafting candidate at this rank","Nincs craftingjelölt ezen a rankon"),T("Use the appropriate trainer / gather skill-appropriate nodes","Megfelelő trainer / skillhez illő gyűjtés")},{character=c.key}) end
   end
  end end
 end
 v.note=T("Historical build 12340 route candidates; current skill-up colours override reference thresholds for observed recipes.","Történeti build 12340 útvonaljelöltek; megfigyelt receptnél az aktuális skill-up szín felülírja a referenciaküszöböt.");return v
end
local repSources={
 ["The Aldor"]="Marks of Kil'jaeden / Marks of Sargeras / Fel Armament",
 ["The Scryers"]="Firewing Signet / Sunfury Signet / Arcane Tome",
 ["Netherwing"]="Shadowmoon Valley · Netherwing daily quests / Netherwing Egg",
 ["Honor Hold"]="Hellfire Peninsula · Hellfire Ramparts / The Blood Furnace / The Shattered Halls",
 ["Thrallmar"]="Hellfire Peninsula · Hellfire Ramparts / The Blood Furnace / The Shattered Halls",
 ["Cenarion Expedition"]="Zangarmarsh · Unidentified Plant Parts / Coilfang Armaments / The Steamvault",
 ["Keepers of Time"]="Old Hillsbrad Foothills / The Black Morass",
 ["The Sha'tar"]="The Botanica / The Mechanar / The Arcatraz",
 ["Lower City"]="Arakkoa Feather / Shadow Labyrinth / Auchenai Crypts / Sethekk Halls",
 ["The Consortium"]="Oshu'gun Crystal Fragment / Pair of Ivory Tusks / Obsidian Warbeads / Zaxxis Insignia / Mana-Tombs",
 ["Kirin Tor"]="Tabard of the Kirin Tor / Northrend dungeon championing",
 ["The Wyrmrest Accord"]="Tabard of the Wyrmrest Accord / Dragonblight daily quests",
 ["Knights of the Ebon Blade"]="Tabard of the Ebon Blade / Icecrown daily quests",
 ["Argent Crusade"]="Tabard of the Argent Crusade / Icecrown daily quests",
 ["The Sons of Hodir"]="Storm Peaks daily quests / Relic of Ulduar / Everfrost Chip",
 ["The Ashen Verdict"]="Icecrown Citadel",
 ["The Kalu'ak"]="Borean Tundra / Dragonblight / Howling Fjord daily quests",
 ["The Oracles"]="Sholazar Basin daily quests",["Frenzyheart Tribe"]="Sholazar Basin daily quests",
}
function handlers.repguide(page,key,q,group,f)
 local v=view(page,{"Faction",T("Character","Karakter"),T("Current / goal","Jelenlegi / cél"),T("Remaining","Hiányzik"),T("Reference activities","Referencia tevékenység")})
 local target=tonumber(f.repTarget) or 42000
 for _,c in ipairs(P:Characters(key,group,f)) do local raw=P:Source("Reputations",c)
  for faction,value in pairs(raw and raw.Factions or {}) do local earned=tonumber(tostring(value):match("^[^|]*|[^|]*|([^|]*)"))
   add(v,{faction,c.name,tostring(earned or "?").." / "..target,earned and math.max(0,target-earned),repSources[faction] or T("No verified activity reference","Nincs igazolt tevékenységreferencia")},{character=c.key,detail=T("Original-era activity reference; availability, rank caps, rewards and rates depend on the server. Numeric progress uses this character's snapshot.","Eredeti korszakbeli tevékenységreferencia; elérhetőség, rangkorlát, jutalom és szorzó szerverfüggő. A számszerű progress ennek a karakternek a mentése.")})
  end
 end;return v
end
function handlers.loot(page,key,q,group,f)
 local v=view(page,{T("Item","Tárgy"),T("Source","Forrás"),"ilvl / required level",T("Provider","Szolgáltató"),T("Slot","Slot")})
 if not R.ready then v.note=T("Load / refresh loot providers using Local actions. No bundled loot database is required.","A Helyi műveleteknél töltsd/frissítsd a lootforrásokat. Nem szükséges beépített lootadatbázis.");return v end
 for _,r in ipairs(R.sources) do
  local name,link,quality,level,required,kind,subtype,stack,slot=GetItemInfo(r.id)
  local query=(tostring(name or "").." "..r.id.." "..r.source.." "..r.provider):lower()
  if (q=="" or query:find(q:lower(),1,true)) and (not f.slot or f.slot=="" or slot==f.slot) and (not f.quality or f.quality=="" or tonumber(f.quality)==quality)
   and (not f.minIlvl or level and level>=tonumber(f.minIlvl)) and (not f.minLevel or required and required>=tonumber(f.minLevel)) and (not f.maxLevel or required and required<=tonumber(f.maxLevel))
   and (not f.kind or f.kind=="" or f.kind==kind) and (not f.subtype or f.subtype=="" or f.subtype==subtype) then
   add(v,{name or ("item:"..r.id),r.source,tostring(level or "?").." / "..tostring(required or "?"),r.provider,slot},{itemID=r.id,link=link or ("item:"..r.id),detail=r.detail,provider=r.provider,source=r.source})
  end
 end;return v
end
function handlers.upgrades(page,key,q,group,f)
 local v=view(page,{T("Item / slot","Tárgy / slot"),T("Character","Karakter"),"ilvl delta",T("GearLens delta / profile","GearLens delta / profil"),T("Source","Forrás")})
 local chosen=key and P:Get(key);if not chosen then v.note=T("Choose one character, an equipment row and Find an upgrade. Select a slot in Filters.","Válassz karaktert, felszereléssort és Upgrade keresést. A slot a Szűrőkben is megadható.");return v end
 local slot=tonumber(f.equipmentSlot) or 1;local inventory=P:Source("Inventory",chosen);local baseline=inventory and inventory.Inventory and inventory.Inventory[slot]
 if type(baseline)=="number" then baseline="item:"..baseline end
 local _,_,_,oldLevel=baseline and GetItemInfo(baseline)
 -- Lua multiple returns must not pass through an 'and' expression.
 if baseline then oldLevel=select(4,GetItemInfo(baseline)) end
 local slots={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_BODY={4},INVTYPE_CHEST={5},INVTYPE_ROBE={5},INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15},INVTYPE_WEAPON={16,17},INVTYPE_2HWEAPON={16},INVTYPE_WEAPONMAINHAND={16},INVTYPE_WEAPONOFFHAND={17},INVTYPE_SHIELD={17},INVTYPE_HOLDABLE={17},INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},INVTYPE_THROWN={18},INVTYPE_RELIC={18},INVTYPE_TABARD={19}}
 local candidates={};for id in pairs(I.byItem) do candidates[id]=true end;for id in pairs(R.byItem) do candidates[id]=true end
 for id in pairs(candidates) do
  local name,link,quality,level,required,kind,subtype,stack,equip=GetItemInfo(id);local matches=false;for _,n in ipairs(slots[equip] or {}) do if n==slot then matches=true end end
  if matches and (q=="" or (name or tostring(id)):lower():find(q:lower(),1,true)) and (not required or not chosen.level or required<=chosen.level) then
   local delta=level and oldLevel and level-oldLevel;local compared,profile=R:Compare(chosen,slot,link or ("item:"..id))
   if coroutine.running() then coroutine.yield() end
   local status=compared and string.format("%+.2f",compared.delta).." / "..profile..(compared.partial and " [partial]" or "") or ("? · "..tostring(profile))
   if not f.positiveOnly or compared and compared.delta>0 then
    local sources={};for _,r in ipairs(R:Sources(id)) do sources[#sources+1]=r.source end
    add(v,{(name or ("item:"..id)).." / "..slot,chosen.name,delta and string.format("%+d",delta),status,#sources>0 and table.concat(sources," / ") or T("Saved own stock","Mentett saját készlet")},{character=chosen.key,itemID=id,link=link or ("item:"..id),slot=slot,detail=(R:StatDiff(link or ("item:"..id),baseline) or T("Stat difference unknown","Ismeretlen statkülönbség")).."\n"..T("ilvl alone is not an upgrade verdict.","Az ilvl önmagában nem upgrade-minősítés."),sortValues={name or id,chosen.name,delta or "?",compared and compared.delta or "?",id}})
   end
  end
  yield(id)
 end;return v
end
local oldGet=V.Get
function V:Get(page,key,query,group,filters)
 local f=filters or {};query=tostring(query or "");local h=handlers[page]
 local v=h and h(page,key,query,group,f) or oldGet(self,page,key,query,group,f)
 if page=="summary" then
  local groups={}
  for _,r in ipairs(v.rows) do local c=r.character and P:Get(r.character)
   if c then local raw=P:Source("Characters",c) or {};local x=c.extra or {};local played=x.played or {}
    if c.key==P:SelfKey() then r.cells[1]="* "..r.cells[1];r.current=true end
    local total=played.total or raw.played;local level=played.level
    r.detail=(r.detail or "").."\nPlayed total / this level: "..tostring(total or "?").." / "..tostring(level or "?").."s\n"..T("DataStore gear snapshot; ilvl is not GS/GLS.","DataStore gearmentés; az ilvl nem GS/GLS.")
    local s=P:Source("Inventory",c);local sum,n=0,0
    for slot,link in pairs(s and s.Inventory or {}) do if slot~=4 and slot~=19 then local ilvl=select(4,GetItemInfo(link));if ilvl then sum=sum+ilvl;n=n+1 end end end
    r.detail=r.detail.."\nKnown item ilvl average: "..(n>0 and string.format("%.1f (%d slots)",sum/n,n) or "?")
    local token=c.account.." / "..c.realm;groups[token]=groups[token] or {money=0,known=0,unknown=0,rows={}}
    local g=groups[token];if raw.money~=nil then g.money=g.money+raw.money;g.known=g.known+1 else g.unknown=g.unknown+1 end;g.rows[#g.rows+1]=r
   end
  end
  if f.grouped then
   local rows={};local tokens={};for token in pairs(groups) do tokens[#tokens+1]=token end;table.sort(tokens)
   for _,token in ipairs(tokens) do local g=groups[token];rows[#rows+1]={cells={token,g.known.." / ? "..g.unknown,string.format("%.2fg",g.money/10000),"",""},groupHeader=token,groupOrder=#rows+1}
    if not (P:DB().settings.collapsed or {})["summary:"..token] then for _,r in ipairs(g.rows) do rows[#rows+1]=r end end
   end
   for _,r in ipairs(v.rows) do if r.pinned then rows[#rows+1]=r end end;v.rows=rows;v.preserveOrder=true
  end
 elseif page=="capacity" then
  for _,r in ipairs(v.rows) do r.detail=T("Capacity belongs to the container, separately from its contents.","A foglaltság a tárolóé, külön a tartalmától.");r.jump="bags" end
 elseif page=="guildbank" then
  local rows={};local visits=P:DB().bankVisits or {}
  for _,r in ipairs(v.rows) do
   local tab=r.tab
   if (not f.guild or f.guild=="" or r.guild==f.guild) and (not f.bankTab or f.bankTab=="" or tostring(tab)==tostring(f.bankTab)) then
    local bank=visits[r.guild];r.detail=(r.detail or "").."\nMoney observed: "..V.Stamp(bank and bank.moneyAt).."\nVisited by: "..tostring(bank and bank.visitedBy or "?")
    if bank and tab and bank.tabs[tab] then r.detail=r.detail.."\nIcon: "..tostring(bank.tabs[tab].icon) end
    rows[#rows+1]=r
   end
  end;v.rows=rows
 elseif page=="quests" then
  local active={}
  for _,c in ipairs(P:Characters(key,group,f)) do local raw=P:Source("Quests",c);local map={};active[c.key]=map
   for index=1,#(raw and raw.Quests or {}) do local _,link=P:Call("GetQuestLogInfo",c.key,index);local id=link and tonumber(link:match("quest:(%d+)"));if id then map[id]=index end end
  end
  for n,r in ipairs(v.rows) do yield(n);local id=r.link and tonumber(r.link:match("quest:(%d+)"));r.questID=id
   local index=id and active[r.character] and active[r.character][id]
   if index then local details={r.detail or ""}
    for reward=1,P:Call("GetQuestLogNumRewards",r.character,index) or 0 do local kind,rewardID,count=P:Call("GetQuestLogRewardInfo",r.character,index,reward);details[#details+1]=tostring(kind)..": "..tostring(rewardID).." x"..tostring(count) end;r.detail=table.concat(details,"\n")
   end
  end
 elseif page=="recipes" then
  for n,r in ipairs(v.rows) do yield(n);local ref=F.skills[r.spellID];local c=P:Get(r.character);local output,reagents=P:Call("GetCraftInfo",r.spellID)
   local native=c and c.extra and c.extra.craftOutputs and c.extra.craftOutputs[r.spellID]
   r.detail=(r.detail or "").."\nOutput / cast: "..(native and (native.min.." - "..native.max) or "?").."\n"..(ref and R:Knowledge(c,r.spellID,ref[1],ref[2]) or "")
   local s=c and P:Source("Crafts",c);local profession=s and s.Professions and s.Professions[r.profession or ref and ref[1]]
   r.professionLink=profession and profession.FullLink;r.recipeOutput=output;r.jump="craftplan"
  end
  if f.grouped then
   local groups,keys={},{ };for _,r in ipairs(v.rows) do local token=r.cells[1].." / "..r.cells[3];if not groups[token] then groups[token]={};keys[#keys+1]=token end;groups[token][#groups[token]+1]=r end;table.sort(keys)
   local rows={};for _,token in ipairs(keys) do rows[#rows+1]={cells={token,"","","",""},groupHeader=token};if not (P:DB().settings.collapsed or {})["recipes:"..token] then for _,r in ipairs(groups[token]) do rows[#rows+1]=r end end end;v.rows=rows;v.preserveOrder=true
  end
 elseif page=="craftplan" then
  local c=key and P:Get(key);local id=tonumber(f.recipe);local raw=c and c.extra and c.extra.craftOutputs and c.extra.craftOutputs[id]
  if id then local output=P:Call("GetCraftInfo",id);local casts=math.min(10000,math.max(1,math.floor(tonumber(f.casts) or 1)))
   v.note=(v.note or "").."\n"..T("Output / cast: ","Késztermék / cast: ")..(raw and (raw.min.." - "..raw.max) or "?").." · "..T("Planned base output: ","Tervezett alapmennyiség: ")..(raw and (raw.min*casts.." - "..raw.max*casts) or "?").." · "..(output and ("item:"..output) or T("Enchant / unknown output","Enchant / ismeretlen késztermék"))
  end
 elseif page=="achievements" then
  local rows,seen={},{}
  for n,r in ipairs(v.rows) do yield(n);local c=r.character and P:Get(r.character);local id=r.achievementID;local pair=F.achievementPairs[id];local token=r.character..":"..tostring(pair and math.min(pair,id) or id)
   if not seen[token] then
    if pair and c and c.faction and F.achievementFaction and F.achievementFaction[id]~=c.faction then
     local raw=P:Source("Achievements",c);local value=raw and raw.Achievements and raw.Achievements[pair]
     r.achievementID=pair;r.cells[2]=select(2,GetAchievementInfo(pair)) or ("achievement:"..pair);r.cells[3]=value==true and T("Complete","Kész") or value and T("Partial","Részleges") or raw and raw.lastUpdate and T("Not started","Nem kezdte") or "?";r.link=P:Call("GetAchievementLink",c.key,pair)
    end
    rows[#rows+1]=r;seen[token]=true
   end
  end;v.rows=rows
 elseif page=="achievementcompare" then
  local selected=chars(key,group,f,4);local rows,seen={},{}
  for n,r in ipairs(v.rows) do yield(n);local id=r.achievementID;local pair=F.achievementPairs[id];local canonical=pair and math.min(pair,id) or id
   if not seen[canonical] then seen[canonical]=true
    for index,c in ipairs(selected) do local raw=P:Source("Achievements",c);local value=raw and raw.Achievements and (raw.Achievements[id] or pair and raw.Achievements[pair]);r.cells[index+1]=value==true and T("Complete","Kész") or value and T("Partial","Részleges") or raw and raw.lastUpdate and T("Not started","Nem kezdte") or "?" end
    if pair then r.cells[1]=r.cells[1].." / "..(select(2,GetAchievementInfo(pair)) or pair);r.detail="Alliance / Horde IDs: "..id.." / "..pair end;rows[#rows+1]=r
   end
  end;v.rows=rows
 end
 if h and query~="" and page~="loot" and page~="upgrades" then local rows={};for _,r in ipairs(v.rows) do if table.concat(r.cells," "):lower():find(query:lower(),1,true) then rows[#rows+1]=r end end;v.rows=rows end
 return v
end
-- Multiple independent sources share exactly the same index predicate in every view.
local oldMatches=I.Matches
function I:Matches(r,f)
 if f and f.sources and f.sources[r.source]==false then return false end
 if r.guild and P:DB().settings.tooltipGuildBanks~=true and f and f.tooltip then return false end
 return oldMatches(self,r,f)
end
