-- Character-oriented presentations of the existing local snapshots.
if not GRM335 or not GRM335.Enabled then return end
local G=GRM335
local P,M,V,R=G.Personal,G.PersonalWorkspaceModels,G.PersonalViews,G.PersonalProviders
local function T(a,b) return G.Translate(a,b) end
local function val(x) return x~=nil and tostring(x) or T("Unknown","Ismeretlen") end
local work,deadline=0,nil
local function pause()
 work=work+1
 local clock=debugprofilestop and debugprofilestop() or 0;deadline=deadline or clock+1
 if coroutine.running() and (work%64==0 or debugprofilestop and clock>=deadline) then
  coroutine.yield();deadline=(debugprofilestop and debugprofilestop() or 0)+1
 end
end
local function matches(q,text) return q=="" or tostring(text):lower():find(q:lower(),1,true)~=nil end
local function view(page,screen,c)
 return {page=page,title=G.PersonalPanels:Title(page),characterScreen=screen,character=c,rows={},columns={},kind="character",note=c and (c.name.." / "..c.realm.." / "..c.account) or T("Choose one saved character on the left.","Válassz egy mentett karaktert a bal oldalon.")}
end
local function bridge() local m=_G.MortoizeCarboniteRevisited;return m and m.CharacterBridge end
local spellNames={}
local function spell(id)
 local old=spellNames[id];if old then return old.name,old.icon end
 local name,_,icon=GetSpellInfo(id)
 if name then spellNames[id]={name=name,icon=icon} end
 return name or ("spell:"..id),icon
end
function M:CharacterStats(c)
 local raw=P:Source("Stats",c);local out={};local stats=raw and raw.Stats or {}
 local fields={
  {"HealthMax",{"Health"}}, {"MaxPower",{"Power type","Maximum power"}},
  {"Base",{"Strength","Agility","Stamina","Intellect","Spirit","Base Armor"}},
  {"Melee",{"Damage","Speed","Attack Power","Hit Rating","Crit %","Expertise"}},
  {"Ranged",{"Damage","Speed","Ranged Power","Hit Rating","Crit %"}},
  {"Spell",{"Spell Damage","Healing","Hit Rating","Crit %","Haste Rating","Mana Regen / 5s"}},
  {"Defense",{"Armor","Defense","Dodge %","Parry %","Block %","Resilience"}},
  {"Resistances",{"Holy","Fire","Nature","Frost","Shadow","Arcane"}},
 }
 for _,definition in ipairs(fields) do
  local values={};for part in (tostring(stats[definition[1]] or "").."|"):gmatch("(.-)|") do values[#values+1]=part end
  local lines={};for n,name in ipairs(definition[2]) do lines[#lines+1]=name..": "..val(values[n]~="" and values[n] or nil) end
  local names={HealthMax=T("Health","Health"),MaxPower=T("Power","Power"),Base=T("Attributes","Alapstatok"),Melee="Melee",Ranged="Ranged",Spell="Spell",Defense="Defense",Resistances="Resistances"}
  out[#out+1]={title=names[definition[1]] or definition[1],text=table.concat(lines,"    ")}
 end
 return out,raw and raw.lastUpdate
end
local locations={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_BODY={4},INVTYPE_CHEST={5},INVTYPE_ROBE={5},INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15},INVTYPE_WEAPON={16,17},INVTYPE_2HWEAPON={16},INVTYPE_WEAPONMAINHAND={16},INVTYPE_WEAPONOFFHAND={17},INVTYPE_SHIELD={17},INVTYPE_HOLDABLE={17},INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},INVTYPE_THROWN={18},INVTYPE_RELIC={18},INVTYPE_TABARD={19}}
function M:CharacterUpgrades(c,q,f)
 local out,unknown,checked,uncached={},0,0,0
 local size=(f.instanceSize==10 or f.instanceSize==25) and f.instanceSize or 5
 local target=tonumber(f.upgradeSlot)
 if not target then return out,T("Select an equipped item, choose 5 / 10 / 25 players, then Find upgrades.","Kattints egy felszerelt itemre, válassz 5 / 10 / 25 főt, majd Keress upgrade-et.") end
 if not f.upgradeSearch then return out,T("Search upgrades using Merfin AtlasLoot and GearLens.","Upgrade keresése a Merfin AtlasLoot és a GearLens adataival.") end
 if f.upgradeCharacter and f.upgradeCharacter~=c.key then return out,T("Start an upgrade search for this character.","Indíts upgrade-keresést ehhez a karakterhez.") end
 if not R.ready then return out,R.job and T("Reading Merfin AtlasLoot...","Merfin AtlasLoot olvasása...") or R.lastError or T("Merfin AtlasLoot is unavailable. Enable its Core, Data and Dungeons and Raids modules.","A Merfin AtlasLoot nem érhető el. Engedélyezd a Core, Data és Dungeons and Raids modulokat.") end
 local comparison,why=R:BeginComparison(c,true)
 if not comparison then return out,why end
 local cacheKey=comparison.key and table.concat({c.key,comparison.key,q,tostring(size),tostring(target),tostring(R.revision),tostring(f.upgradeRequest)},"\031")
 local cached=R.upgradeCache
 if cacheKey and cached and cached.key==cacheKey then return cached.rows,cached.note end
 local candidates={}
 for _,source in ipairs(R.sources) do
  if source.provider=="MerfinAtlasLoot" and (source.groupSize==5 or source.groupSize==10 or source.groupSize==25) and size==source.groupSize then
   candidates[source.id]=candidates[source.id] or {};table.insert(candidates[source.id],source)
  end
  pause()
 end
 local candidateCount=0;for _ in pairs(candidates) do candidateCount=candidateCount+1 end
 if candidateCount==0 then return out,T("No 5 / 10 / 25-player loot sources were loaded from Merfin AtlasLoot.","Nem töltődött be 5 / 10 / 25 fős lootforrás a Merfin AtlasLootból.") end
 local lastReason;local processed=0
 for id,sources in pairs(candidates) do
  processed=processed+1
  if G.PersonalUI and G.PersonalUI.status then G.PersonalUI.status:SetText(T("Searching upgrades: ","Upgrade-keresés: ")..processed.." / "..candidateCount.." · "..#out..T(" results"," találat")) end
  local name,link,_,_,_,_,_,_,location=GetItemInfo(id)
  if not name then uncached=uncached+1 end
  if name and locations[location] and matches(q,name.." "..id.." "..sources[1].source) then
   for _,slot in ipairs(locations[location]) do if slot==target then
    local result,profile=R:Compare(c,slot,link or ("item:"..id),comparison);checked=checked+1
    if result and type(result.delta)=="number" and result.delta==result.delta and result.delta<math.huge and result.delta>0 and result.status~="downgrade" then
     out[#out+1]={id=id,name=name,link=link or ("item:"..id),slot=slot,delta=result.delta,profile=profile,result=result,sources=sources}
    elseif not result then unknown=unknown+1;lastReason=profile end
    pause()
   end end
  end
  pause()
 end
 table.sort(out,function(a,b) if a.delta==b.delta then if a.id==b.id then return a.slot<b.slot end;return a.id<b.id end;return a.delta>b.delta end)
 local note=T("GearLens: ","GearLens: ")..checked..T(" comparisons; unavailable: "," összevetés; nem értékelhető: ")..unknown..T("; uncached items: ","; cache-ből hiányzó itemek: ")..uncached..(lastReason and (". "..lastReason) or "")..T(". Positive deltas use the matching saved gear/talent context; partial comparisons are marked.",". A pozitív eltérések egyező gear-/talentkörnyezetből származnak; a részleges összevetéseket jelöljük.")
 if #out==0 then note=T("No verified upgrade found for this item and group size. ","Ehhez az itemhez és létszámhoz nincs igazolt upgrade-találat. ")..note end
 if R.ComparisonCurrent and not R:ComparisonCurrent(c,comparison) then return {},T("Equipment or talents changed; search again.","A felszerelés vagy a talent megváltozott; indíts új keresést.") end
 if cacheKey and uncached==0 and not (comparison.batch and comparison.batch.failed) then R.upgradeCache={key=cacheKey,rows=out,note=note} end
 return out,note
end
function M:CharacterSheet(c,q,group,f)
 local v=view("charactersheet","gear",c);if not c then return v end
 local equipment=self:EquipmentList(c.key,"",group,{})
 v.rows=equipment.rows;v.upgradeSlot=f.upgradeSlot
 for _,row in ipairs(v.rows) do if row.slot==f.upgradeSlot then v.targetItem=row end end
 v.stats,v.statsAt=self:CharacterStats(c);v.summary=equipment.summary;v.spec,v.distribution=self:Spec(c)
 local _,_,score=self:Score(c);v.score=score
 v.upgrades,v.upgradeNote=self:CharacterUpgrades(c,q,f)
 v.upgradeSearched=f.upgradeSearch and (not f.upgradeCharacter or f.upgradeCharacter==c.key)
 if not P:Module("Inventory") then v.missing="DataStore_Inventory" end
 return v
end
local recipeLists,recipeListOrder,recipeListRows={},{},0
function M:ProfessionRecipes(c,q,f)
 local v=view("recipes","recipes",c);v.professions={};if not c then return v end
 local raw=P:Source("Crafts",c);local names={};for name in pairs(raw and raw.Professions or {}) do names[#names+1]=name end;table.sort(names);v.professions=names
 local skills,primary=self:Skills(c)
 v.profession=f.profession;local exists=false;for _,name in ipairs(names) do if name==v.profession then exists=true end end
 if not exists then
  for _,name in ipairs(primary) do if raw and raw.Professions and raw.Professions[name] then v.profession=name;break end end
  if not v.profession or not (raw and raw.Professions and raw.Professions[v.profession]) then v.profession=names[1] end
 end
 v.professionRank=skills[v.profession]
 v.stamp=raw and raw.lastUpdate
 local data=raw and raw.Professions and raw.Professions[v.profession];local category="";v.cooldowns={}
 for _,line in ipairs(data and data.Cooldowns or {}) do local name,duration,at=tostring(line):match("^([^|]*)|([^|]*)|([^|]*)");if tonumber(duration) and tonumber(at) then v.cooldowns[#v.cooldowns+1]=name.." · "..V.Stamp(tonumber(duration)+tonumber(at)) end end
 local token=G.PersonalExperience and G.PersonalExperience:Token("recipes",c.key) or tostring(P.revision)
 local cacheKey=c.key.."\031"..tostring(v.profession).."\031"..token
 local list=recipeLists[cacheKey]
 if not list then
 list={}
 for _,line in ipairs(data and data.Crafts or {}) do
  local color,value=tostring(line):match("^(%d+)|(.+)$");local id=tonumber(value)
  if color=="0" then category=value elseif id then
   local name,icon=spell(id)
   list[#list+1]={name=name,spellID=id,link="spell:"..id,category=category,color=tonumber(color),character=c.key,detail=name.."\n"..category,icon=icon,searchText=(name.." "..category.." "..id):lower()}
  end;pause()
 end
 if #list<=4000 then
  recipeLists[cacheKey]=list;recipeListOrder[#recipeListOrder+1]=cacheKey;recipeListRows=recipeListRows+#list
  while #recipeListOrder>8 or recipeListRows>4000 do local gone=table.remove(recipeListOrder,1);recipeListRows=recipeListRows-#recipeLists[gone];recipeLists[gone]=nil end
 end
 end
 local query=q:lower()
 if query=="" then v.rows=list else
  for index,r in ipairs(list) do if r.searchText:find(query,1,true) then v.rows[#v.rows+1]=r end;if index%256==0 and coroutine.running() then coroutine.yield() end end
 end
 v.recipeCount=#list
 if not P:Module("Crafts") then v.missing="DataStore_Crafts" end
 return v
end
function M:ReputationBook(c,q,f)
 local v=view("reputation","reputation",c);if not c then return v end
 local raw=P:Source("Reputations",c);v.stamp=raw and raw.lastUpdate
 local saved=c.extra and c.extra.reputationCategories;local groups={}
 for name,record in pairs(raw and raw.Factions or {}) do
  if matches(q,name) then
   local a,b,n=tostring(record):match("^([^|]*)|([^|]*)|([^|]*)");a,b,n=tonumber(a),tonumber(b),tonumber(n)
   local standing=4
   if n then if n< -6000 then standing=1 elseif n< -3000 then standing=2 elseif n<0 then standing=3 elseif n<3000 then standing=4 elseif n<9000 then standing=5 elseif n<21000 then standing=6 elseif n<42000 then standing=7 else standing=8 end end
   local rank=P:Call("GetReputationInfo",c.key,name)
   local group=saved and saved.factions and saved.factions[name] or ("Standing: "..tostring(rank or _G["FACTION_STANDING_LABEL"..standing] or standing))
   groups[group]=groups[group] or {};table.insert(groups[group],{name=name,standing=standing,rank=rank,current=a and n and n-a,total=a and b and b-a,percent=a and b and n and b>a and math.max(0,math.min(1,(n-a)/(b-a))) or 0})
  end;pause()
 end
 local names={};for name in pairs(groups) do names[#names+1]=name end;table.sort(names)
 for _,name in ipairs(names) do v.rows[#v.rows+1]={header=true,name=name};table.sort(groups[name],function(a,b)return a.name<b.name end);for _,r in ipairs(groups[name]) do r.category=name;v.rows[#v.rows+1]=r end end
 if not P:Module("Reputations") then v.missing="DataStore_Reputations" end
 return v
end
function M:QuestBook(c,q,f,available)
 local v=view(available and "availablequests" or "quests","quests",c);v.available=available;if not c then return v end
 local b=bridge();v.selfCharacter=c.key==P:SelfKey();local raw=P:Source("Quests",c);v.stamp=raw and raw.lastUpdate
 if available then
  if not v.selfCharacter then v.note=T("Available quests require the logged-in character's verified prerequisites.","Az elérhető Questekhez a belépett karakter ellenőrzött feltételei szükségesek.");return v end
  local list,reason;if b then list,reason=b:AvailableQuests() end
  if not list then v.note=T("Carbonite Revisited and a completed quest-history query are required. Open Carbonite and wait for quest data.","Carbonite Revisited és lekért Quest-előzmény szükséges. Nyisd meg a Carbonite-ot, és várd meg a Quest-adatokat.");return v end
  for _,r in ipairs(list) do if matches(q,r.name.." "..r.id) then v.rows[#v.rows+1]={id=r.id,name=r.name,level=r.level,status=T("Available","Elérhető"),link="quest:"..r.id..":"..tostring(r.level or 80)} end;pause() end
 else
  for index=1,#(raw and raw.Quests or {}) do
   local header,link,tag,size,money,complete=P:Call("GetQuestLogInfo",c.key,index)
   if not header and link then
    local id=tonumber(link:match("quest:(%d+)"));local name=link:match("%[([^%]]+)%]")
    if not name or name=="" then name=b and id and b:QuestName(id) end
    name=name or (T("Quest name unavailable","A Quest neve nem érhető el").." (#"..val(id)..")")
    if matches(q,name.." "..val(id)) then v.rows[#v.rows+1]={id=id,name=name,link=link,status=complete==1 and T("Ready to turn in","Leadható") or T("Active","Aktív"),tag=tag,size=size} end
   end;pause()
  end
 end
 table.sort(v.rows,function(a,b) return a.name<b.name end)
 return v
end
function M:SpellBook(c,q,f)
 local v=view("spells","spells",c);v.categories={};if not c then return v end
 local raw=P:Source("Spells",c);v.stamp=raw and raw.lastUpdate
 for category,list in pairs(raw and raw.Spells or {}) do
  v.categories[#v.categories+1]=category
  for _,value in ipairs(list) do
   local id,rank=tostring(value):match("^(%d+)|([^|]*)");id=tonumber(id)
   if id and (not f.spellCategory or f.spellCategory=="" or f.spellCategory==category) then
    local name,icon=spell(id)
    if matches(q,name.." "..category.." "..id) then v.rows[#v.rows+1]={name=name,rank=rank,category=category,spellID=id,link="spell:"..id,icon=icon} end
   end;pause()
  end
 end
 local grouped,rows={},{}
 for _,r in ipairs(v.rows) do
  local key=r.category.."\031"..r.name;local previous=grouped[key]
  if not previous then r.ranks={r.rank};grouped[key]=r
  else
   local ranks=previous.ranks;ranks[#ranks+1]=r.rank
   if (tonumber(tostring(r.rank):match("%d+")) or 0)>(tonumber(tostring(previous.rank):match("%d+")) or 0) then r.ranks=ranks;grouped[key]=r end
  end
 end
 for _,r in pairs(grouped) do r.detail=T("Known ranks: ","Ismert rankok: ")..table.concat(r.ranks,", ");rows[#rows+1]=r end;v.rows=rows
 v.skillGroups={};local skills=P:Source("Skills",c)
 for category,list in pairs(skills and skills.Skills or {}) do
  if category=="Weapon Skills" or category=="Languages" then local lines={};for name,rank in pairs(list) do lines[#lines+1]=name.." · "..tostring(rank):gsub("|"," / ") end;table.sort(lines);v.skillGroups[#v.skillGroups+1]={title=category,text=table.concat(lines,"\n")} end
 end
 table.sort(v.categories);table.sort(v.rows,function(a,b) if a.category==b.category then if a.name==b.name then return a.spellID<b.spellID end;return a.name<b.name end;return a.category<b.category end)
 if not P:Module("Spells") then v.missing="DataStore_Spells" end
 return v
end

function M:StorageBank(c,q,group,f)
 local v=view("guildbank","storage",c);v.allowAll=true;v.containerSlots={};v.banks={}
 local options={account=f.account,realm=f.realm,faction=f.faction};local wanted=c and P:GuildName(c)
 for _,bank in ipairs(P:Guilds(options,f.archived==true)) do
  if not (P:DB().deletedGuilds or {})[bank.key] and (not c or wanted and bank.key==P:Key(wanted,c.realm,c.account)) then
   v.banks[#v.banks+1]=bank;local names={};for tab in pairs(bank.data and bank.data.Tabs or {}) do names[#names+1]=tab end;table.sort(names,function(a,b)return tostring(a)<tostring(b)end)
   for _,tab in ipairs(names) do local bag=bank.data.Tabs[tab];local at=tonumber(bag.ClientTime);if not at or at<=0 then at=tonumber(bag.lastUpdate) end;if at and at<=0 then at=nil end;local highest=0
    for slot in pairs(bag.ids or {}) do if type(slot)=="number" then highest=math.max(highest,slot) end end
    local capacity=tonumber(bag.size);if not capacity or capacity<=0 then capacity=at and 98 or 0 end
    for slot=1,math.max(highest,capacity) do
     local id=bag.ids and bag.ids[slot];local meta=id and G.PersonalIndex:Metadata(id);local name,link,quality,_,_,_,_,_,_,icon
     if id then name,link,quality,_,_,_,_,_,_,icon=GetItemInfo(id) end
     if id and (q=="" or matches(q,(name or meta.name).." "..id.." "..bank.name)) or not id and at and q=="" then
      v.containerSlots[#v.containerSlots+1]={id=id,link=bag.links and bag.links[slot] or link or meta and meta.link,count=bag.counts and bag.counts[slot] or id and 1,icon=icon or meta and meta.icon,quality=quality or meta and meta.quality,source="GuildBank",guild=bank.key,characterName=bank.name,container=tostring(tab),slot=slot,at=at,known=at~=nil}
     end;pause()
    end
   end
  end
 end
 v.note=c and (c.name.." / "..c.realm) or T("Saved guild banks of your characters","A saját karaktereid mentett guildbankjai")
 if #v.banks==0 then v.emptyReason=T("No saved guild bank belongs to a character in this scope.","Ebben a hatókörben egyik saját karakterhez sem tartozik mentett guildbank.") end
 if not P:Module("Containers") then v.missing="DataStore_Containers" end
 return v
end
function M:KnownCompanions(c,q,f)
 local v=view("pets","pets",c);if not c then return v end
 local raw=P:Source("Pets",c);v.stamp=raw and raw.lastUpdate;v.collectionKind=f.collectionKind or "MOUNT"
 local seen={}
 for _,line in ipairs(raw and raw[v.collectionKind] or {}) do
  local creature,name,id,icon=tostring(line):match("^([^|]*)|([^|]*)|(%d+)|([^|]*)");id=tonumber(id)
  if id and not seen[id] then
   seen[id]=true;local title,texture=spell(id);if name and name~="" then title=name end
   if matches(q,title.." "..id) then v.rows[#v.rows+1]={name=title,spellID=id,link="spell:"..id,icon=texture or icon,category=v.collectionKind=="MOUNT" and "Mount" or "Companion"} end
  end;pause()
 end
 table.sort(v.rows,function(a,b)return a.name<b.name end)
 if not P:Module("Pets") then v.missing="DataStore_Pets" end
 return v
end
local achievementInfoCache={}
local achievementCatalogue
local function achievementMeta(id,category)
 local meta=achievementInfoCache[id];if meta then return meta end
 local _,name,points,_,_,_,_,description,_,icon=GetAchievementInfo(id)
 category=category or GetAchievementCategory and GetAchievementCategory(id)
 local categoryName=category and GetCategoryInfo and GetCategoryInfo(category) or "Achievement"
 meta={name=name or ("achievement:"..id),points=points,description=description or "",icon=icon,category=categoryName}
 if name then achievementInfoCache[id]=meta end
 return meta
end
local function achievementIDs()
 if achievementCatalogue then return achievementCatalogue end
 local ids,seen={},{}
 if not (GetCategoryList and GetCategoryNumAchievements and GetAchievementInfo) then return ids end
 local function add(id,category)
  if type(id)~="number" or id<=0 or seen[id] then return end
  seen[id]=true;ids[#ids+1]=id;achievementMeta(id,category)
 end
 for _,category in ipairs(GetCategoryList() or {}) do
  local categoryName=GetCategoryInfo and GetCategoryInfo(category) or "Achievement"
  for index=1,(GetCategoryNumAchievements(category) or 0) do
   local id,name,points,_,_,_,_,description,_,icon=GetAchievementInfo(category,index)
   if id and name and not achievementInfoCache[id] then achievementInfoCache[id]={name=name,points=points,description=description or "",icon=icon,category=categoryName} end
   add(id,category);pause()
  end
 end
 -- Category APIs can expose only the current step. Include the whole chain,
 -- independently of the logged-in character's completion state.
 local index=1
 while index<=#ids do
  local id=ids[index]
  if GetPreviousAchievement then add(GetPreviousAchievement(id)) end
  if GetNextAchievement then local nextID=GetNextAchievement(id);add(nextID) end
  index=index+1;pause()
 end
 if #ids>0 then achievementCatalogue=ids end
 return ids
end
function M:AchievementBook(c,q,f)
 local v=view("achievements","achievements",c);if not c then return v end
 local raw=P:Source("Achievements",c);v.stamp=raw and raw.lastUpdate
 v.total=raw and raw.lastUpdate and raw.numAchievements;v.completed=raw and raw.lastUpdate and raw.numCompletedAchievements;v.points=raw and raw.lastUpdate and raw.numAchievementPoints
 local seen,all,eligible={},{},0;local reference=G.PersonalReference or {}
 for _,id in ipairs(achievementIDs()) do all[id]=true end
 for id in pairs(raw and raw.Achievements or {}) do all[id]=true end
 local observed=raw and tonumber(raw.lastUpdate) and tonumber(raw.lastUpdate)>0
 for original in pairs(all) do
  local id=original;local pair=reference.achievementPairs and reference.achievementPairs[id]
  if pair and c.faction and reference.achievementFaction and reference.achievementFaction[pair]==c.faction then id=pair end
  local state=raw and raw.Achievements and raw.Achievements[id]
  local pair=reference.achievementPairs and reference.achievementPairs[id];local canonical=pair and math.min(id,pair) or id
  if not seen[canonical] then
   seen[canonical]=true
   eligible=eligible+1;local meta=achievementMeta(id)
   local name,points,description,icon,category=meta.name,meta.points,meta.description,meta.icon,meta.category
   local progress=false
   for token in tostring(state or ""):gmatch("[^,]+") do local n,qty=token:match("^(%d+):?(%d*)$");if n and (qty=="" or tonumber(qty)>0) then progress=true end end
   local status=state==true and T("Completed","Teljesítve") or not observed and T("Not observed","Nincs megfigyelés") or progress and T("In progress","Folyamatban") or T("Not started","Nincs elkezdve")
   meta.searchText=meta.searchText or (name.." "..category.." "..id.." "..description):lower()
   if q=="" or meta.searchText:find(q:lower(),1,true) then v.rows[#v.rows+1]={achievementID=id,name=name,points=points,description=description,icon=icon,category=category,complete=state==true,observed=observed,progress=progress,status=status,savedState=state,date=raw and raw.CompletionDates and raw.CompletionDates[id],character=c.key,detail=name.."\n"..status.."\n"..description} end
  end;pause()
 end
 table.sort(v.rows,function(a,b) if a.complete~=b.complete then return not a.complete end;if a.category==b.category then return a.name<b.name end;return a.category<b.category end)
 v.catalogueCount=eligible
 if not P:Module("Achievements") then v.missing="DataStore_Achievements" end
 return v
end
function M:AchievementCriteria(r)
 local rows={};local state={}
 for token in tostring(r.savedState or ""):gmatch("[^,]+") do local n,qty=token:match("^(%d+):?(%d*)$");if n then state[tonumber(n)]=qty=="" and true or tonumber(qty) end end
 for i=1,(GetAchievementNumCriteria and GetAchievementNumCriteria(r.achievementID) or 0) do
  local name,_,_,_,required=GetAchievementCriteriaInfo(r.achievementID,i);local recorded=state[i];local done=r.complete or recorded==true
  rows[#rows+1]={name=name or "?",done=done,quantity=done and required or tonumber(recorded) or r.observed and 0 or nil,required=required}
 end
 return rows
end

local previous=M.Get
function M:Get(page,key,q,group,f)
 f=f or {};q=q or "";local c=key and P:Get(key)
 if page=="summary" then return previous(self,page,nil,q,nil,{})
 elseif page=="guildbank" then return self:StorageBank(c,q,group,f)
 elseif page=="achievements" then return self:AchievementBook(c,q,f)
 elseif page=="pets" then return self:KnownCompanions(c,q,f)
 elseif page=="charactersheet" then return self:CharacterSheet(c,q,group,f)
 elseif page=="recipes" and c then return self:ProfessionRecipes(c,q,f)
 elseif page=="reputation" and c then return self:ReputationBook(c,q,f)
 elseif page=="quests" or page=="availablequests" then return self:QuestBook(c,q,f,page=="availablequests")
 elseif page=="spells" then return self:SpellBook(c,q,f) end
 return previous(self,page,key,q,group,f)
end
