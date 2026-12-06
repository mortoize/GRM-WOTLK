-- Optional read-only providers. No copied loot database and no tooltip-time scans.
if not GRM335 or not GRM335.Enabled then return end
local G,P,I=GRM335,GRM335.Personal,GRM335.PersonalIndex
local R={sources={},byItem={},ready=false,adapters={}};G.PersonalProviders=R
local function T(a,b) return G.Translate(a,b) end
local function call(object,method,...)
 if type(object)=="table" and type(object[method])=="function" then
  local ok,a,b,c,d=pcall(object[method],...);if ok then return a,b,c,d end
 end
end
R.Call=call
function R:Register(name,adapter) if type(name)=="string" and type(adapter)=="table" then self.adapters[name]=adapter;self.ready=false end end
local scanWork=0
local function scanPause()
 scanWork=scanWork+1
 if scanWork%64==0 and coroutine.running() then coroutine.yield() end
end
local function emit(out,id,source,provider,detail,metadata)
 id=tonumber(id)
 if id and id>0 and id<1000000 then local r={id=id,source=tostring(source),provider=provider,detail=detail};for k,v in pairs(metadata or {})do r[k]=v end;out[#out+1]=r end
end
function R:ScanMerfin(out)
 local a=_G.MerfinAtlasLoot;local storage=a and a.ItemDB and a.ItemDB.Storage
 for module,data in pairs(storage or {}) do
  for content,instance in pairs(data) do
   if type(instance)=="table" and type(instance.items)=="table" and not instance.IgnoreAsSource then
    for bossIndex,boss in ipairs(instance.items) do
     if type(boss)=="table" and not boss.IgnoreAsSource then
      for diff,items in pairs(boss) do
       if type(diff)=="number" and type(items)=="table" then
        local difficulty=data.GetDifficultyData and data:GetDifficultyData(diff)
        local unique=difficulty and difficulty.uniqueName;local size=({r10=10,r10h=10,r25=25,r25h=25})[unique]
        local types=data.GetContentTypes and data:GetContentTypes();local contentType=types and types[instance.ContentType]
        local dungeon=contentType and contentType[1]==(a.Locales and a.Locales["Dungeons"]or "Dungeons")
        if not size and dungeon and(unique=="n"or unique=="h")then size=5 end
        local instanceName,bossName,diffName=instance.name or content,boss.name or tostring(bossIndex),difficulty and difficulty.name
        if a.ItemDB.GetNameData_UNSAFE then
         local ok,x,y,z=pcall(a.ItemDB.GetNameData_UNSAFE,a.ItemDB,module,content,bossIndex,diff)
         if ok then instanceName,bossName,diffName=x or instanceName,y or bossName,z or diffName end
        end
        local metadata={module=module,instanceKey=content,bossIndex=bossIndex,difficultyIndex=diff,instanceName=instanceName,bossName=bossName,
         difficultyName=diffName,groupSize=size,mapID=instance.MapID,npcID=boss.npcID,sourceKind=dungeon and "dungeon"or size and "raid"or "other"}
        local typeID=items.TableType or boss.TableType or instance.items.TableType or instance.TableType or 1
        local format=data.GetItemTableType and data:GetItemTableType(typeID) or {"Item"}
        for _,row in ipairs(items) do
         if type(row)=="table" then
          local source=tostring(instanceName).." / "..tostring(bossName).." / "..tostring(diffName or diff)
          if format and format[1]=="Item" and type(row[2])=="number" then emit(out,row[2],source,"MerfinAtlasLoot",module,metadata) end
          if format and format[2]=="Item" and type(row[3])=="number" then emit(out,row[3],source,"MerfinAtlasLoot",module,metadata) end
         end
         scanPause()
        end
       end
      end
     end
    end
   end
  end
 end
end
function R:ScanAtlas(out)
 -- Original AtlasLoot 5.x table shape, distinct from modern AtlasLoot.
 for tableName,data in pairs(_G.AtlasLoot_Data or {}) do
  if type(data)=="table" then
   for _,row in pairs(data) do
    if type(row)=="table" and type(row[2])=="number" then emit(out,row[2],data.Name or tableName,"AtlasLoot") end
   end
  end
  scanPause()
 end
end
function R:Build(mode)
 local rows={};self:ScanMerfin(rows);if mode~="merfin" then self:ScanAtlas(rows) end
 for name,adapter in pairs(self.adapters) do
  if mode~="merfin" and adapter.Scan then adapter:Scan(function(id,source,detail) emit(rows,id,source,name,detail) end) end
 end
 local index,seen={},{}
 for _,r in ipairs(rows) do local key=r.id..":"..r.provider..":"..r.source
  if not seen[key] then seen[key]=true;index[r.id]=index[r.id] or {};index[r.id][#index[r.id]+1]=r end;scanPause()
 end
 self.sources={};for _,list in pairs(index) do for _,r in ipairs(list) do self.sources[#self.sources+1]=r end end
 self.byItem=index;self.ready=true;self.scanMode=mode;self.revision=(self.revision or 0)+1;G.Emit("PERSONAL_PROVIDERS_READY",self.revision)
end
function R:Start(loadModules)
 if self.job then return end
 self.lastError=nil
 if self.ready and loadModules=="merfin" and #self.sources>0 then G.Emit("PERSONAL_PROVIDERS_READY",self.revision);return true end
 if loadModules and LoadAddOn and not (InCombatLockdown and InCombatLockdown()) then
  local modules=loadModules=="merfin" and {"MerfinAtlasLoot","MerfinAtlasLoot_Data","MerfinAtlasLoot_DungeonsAndRaids"}or {"MerfinAtlasLoot_Data","MerfinAtlasLoot_DungeonsAndRaids","MerfinAtlasLoot_Crafting","MerfinAtlasLoot_Collections","MerfinAtlasLoot_Factions","MerfinAtlasLoot_PvP","AtlasLoot_WrathoftheLichKing","AtlasLoot_BurningCrusade","AtlasLoot_OriginalWoW","AtlasLoot_Crafting","AtlasLoot_WorldEvents"}
  for _,name in ipairs(modules)do
   if GetAddOnInfo and GetAddOnInfo(name) and not IsAddOnLoaded(name) then pcall(LoadAddOn,name) end
  end
 end
 self.ready=false;self.job=coroutine.create(function() self:Build(loadModules) end);self.frame:Show();return true
end
function R:Sources(id) return self.byItem[id] or {} end
function R:OpenSource(source)
 local a=_G.MerfinAtlasLoot;local gui=a and a.GUI
 if not source or source.provider~="MerfinAtlasLoot"or not gui or InCombatLockdown and InCombatLockdown()then return false end
 if not gui.frame and gui.Create then local ok=pcall(gui.Create,gui);if not ok then return false end end
 local frame=gui.frame;if not frame then return false end
 local ok=pcall(function()
  frame:Show();frame.moduleSelect:SetSelected(source.module);frame.subCatSelect:SetSelected(source.instanceKey)
  frame.boss:SetSelected(source.bossIndex);frame.difficulty:SetSelected(source.difficultyIndex)
 end)
 return ok
end
function R:Recipe(spell,item)
 local d=_G.MerfinAtlasLoot and MerfinAtlasLoot.Data
 local prof=call(d and d.Profession,"GetProfessionData",spell)
 -- Profession data: profession ID, specialization, required skill, output, reagents.
 return {skill=type(prof)=="table" and tonumber(prof[3]),profession=type(prof)=="table" and prof[1],provider=prof and "MerfinAtlasLoot" or nil,
  item=item or call(d and d.Recipe,"GetRecipeForSpell",spell),data=prof}
end
function R:Knowledge(c,spell,profession,required)
 for _,r in ipairs(I.recipes[spell] or {}) do if r.character==c.key then return T("Known","Ismeri") end end
 local s=P:Source("Skills",c);local rank
 for _,skills in pairs(s and s.Skills or {}) do for name,value in pairs(skills) do if name==profession then rank=tonumber(tostring(value):match("^(%d+)")) end end end
 if not rank then return T("Profession not observed / unknown conditions","Nincs megfigyelt szakma / ismeretlen feltételek") end
 if required and rank<required then return T("Needs skill ","Szükséges skill ")..required.." ("..rank..")" end
 return (required and T("Skill met; ","Skill teljesül; ") or "")..T("Not known; other learning conditions unknown","Nem ismert; további tanulási feltételek ismeretlenek")
end
function R:CollectionCatalog()
 local out={}
 for _,kind in ipairs({"MOUNT","CRITTER"}) do
  local list=P:Call(kind=="MOUNT" and "GetMountList" or "GetCompanionList")
  for _,spell in ipairs(type(list)=="table" and list or {}) do if type(spell)=="number" then out[spell]={spell=spell,kind=kind,name=GetSpellInfo(spell) or ("spell:"..spell)} end end
 end
 for spell,list in pairs(I.collections) do local r=list[1];out[spell]=out[spell] or {spell=spell,kind=r.kind,name=r.name} end
 return out
end
local function readCollectionItem(id,fact)
 local name,_,_,_,required=GetItemInfo(id)
 fact.item=id;fact.required=required;fact.known=name~=nil
 fact.usable=nil;if name and IsUsableItem then fact.usable=not not IsUsableItem(id) end
end
function R:UpdateCollectionItem(id)
 local changed=false
 for _,index in ipairs({self.collectionItems or {},self.collectionBuildingItems or {}}) do
  for _,fact in ipairs(index[id] or {}) do readCollectionItem(id,fact);changed=true end
 end
 return changed
end
function R:RefreshCollections()
 local facts,items={},{};local provider=_G.DataStore_Pets;self.collectionBuildingItems=items
 for _,field in ipairs({"MountToSpellID","CompanionToSpellID"}) do
  for id,spell in pairs(provider and provider[field] or {}) do
   local fact={};readCollectionItem(id,fact)
   facts[spell]=facts[spell] or {};facts[spell][#facts[spell]+1]=fact
   items[id]=items[id] or {};items[id][#items[id]+1]=fact
   scanPause()
  end
 end
 self.collectionFacts=facts;self.collectionItems=items;self.collectionBuildingItems=nil;self.collectionSelf=P:SelfKey()
end
function R:CollectionState(c,spell,kind)
 for _,r in ipairs(I.collections[spell] or {}) do if r.character==c.key then return T("Known","Ismeri"),true,"known" end end
 local raw=P:Source("Pets",c)
 if not (raw and raw.lastUpdate) then return T("Unknown snapshot","Ismeretlen mentés"),false,"unknown" end
 local list=self.collectionFacts and self.collectionFacts[spell] or {};local blocked,levelBlocked=#list>0,#list>0
 for _,item in ipairs(list) do
  if not (item.required and c.level and item.required>c.level) then levelBlocked=false end
  if not (item.known and c.key==P:SelfKey() and item.usable==false) then blocked=false end
  if item.required and c.level and item.required>c.level then
  elseif c.key==self.collectionSelf and c.key==P:SelfKey() and item.known and item.usable then return T("Unlearned; native teaching item usable","Nem ismert; a tanító tárgy natívan használható"),false,"learnable"
  end
 end
 if levelBlocked then return T("Level requirement not met","A szintfeltétel nem teljesül"),false,"blocked" end
 if blocked then return T("Teaching item currently unusable","A tanító tárgy jelenleg nem használható"),false,"blocked" end
 return T("Not known; learning conditions need checking","Nem ismeri; tanulási feltételek ellenőrzendők"),false,"unknown"
end
function R:TeachingSpell(id)
 local spell=P:Call("GetMountSpellID",id);if spell then return spell,"MOUNT" end
 spell=P:Call("GetCompanionSpellID",id);if spell then return spell,"CRITTER" end
end
local function sameItem(a,b)
 if not a or not b then return not a and not b end
 if type(a)=="number" then a="item:"..a end;if type(b)=="number" then b="item:"..b end
 local function fields(link)
  local payload=type(link)=="string" and link:match("item:([^|]+)");if not payload then return end
  local out={};for value in (payload..":"):gmatch("(.-):") do out[#out+1]=tonumber(value) or 0 end;return out
 end
 local x,y=fields(a),fields(b);if not x or not y then return false end
 for i=1,7 do if (x[i] or 0)~=(y[i] or 0) then return false end end
 return (x[7] or 0)==0 or (x[8] or 0)==(y[8] or 0)
end
function R:BeginComparison(c,bulk)
 local e=_G.ElvUI and ElvUI[1];local gl=e and e.GearLens;local inspect=e and e.InspectData
 if not gl or not gl.Item or not gl.Compare then return nil,T("GearLens unavailable","A GearLens nem érhető el") end
 if bulk and (not gl.CreateComparisonBatch or not gl.CompareInBatch) then return nil,T("Update GearLens to use the cooperative upgrade search.","Az upgrade-kereséshez frissítsd a GearLens addont is.") end
 local s=P:Source("Inventory",c)
 if not s or not s.Inventory then return nil,T("Unknown equipment snapshot","Ismeretlen felszerelésmentés") end
 local context
 if c.key==P:SelfKey() then
  context=gl.context
  if context then for equipmentSlot=1,18 do if equipmentSlot~=4 then
   local native;if context.equipped then native=context.equipped[equipmentSlot] elseif GetInventoryItemLink then native=GetInventoryItemLink("player",equipmentSlot) end
   if not sameItem(s.Inventory[equipmentSlot],native) then context=nil;break end
  end end end
 elseif inspect and gl.ContextFromRecord and c.realm==GetRealmName() then
  local record=inspect:GetCharacter(c.guid or c.name)
  local matches=record and record.class==c.class and record.equipment~=nil
  if matches then for equipmentSlot=1,18 do if equipmentSlot~=4 then
   local saved=s.Inventory[equipmentSlot]
   local native=record.equipment[equipmentSlot]
   if not sameItem(saved,native) then matches=false end
  end end end
  if matches then context=gl:ContextFromRecord(record) end
 end
 if not context or context.talentsUnknown then return nil,T("No matching native gear/talent context","Nincs egyező natív gear-/talentkörnyezet") end
 local profile=gl.byID and gl.byID[context.activeProfile]
 if not profile then return nil,T("Unknown item or profile","Ismeretlen tárgy vagy profil") end
 local inventory={};for slot,value in pairs(s.Inventory) do inventory[slot]=value end
 local job={gl=gl,context=context,profile=profile,inventory=inventory,professionRevision=inspect and inspect.professionRevision}
 if context.sourceRecord then
  job.record={};for _,field in ipairs({"guid","gear","ranks","activeGroup","specIndex","level","class","faction","race","pointsText"}) do job.record[field]=context.sourceRecord[field] end
 end
 if bulk and gl.CreateComparisonBatch then job.batch=gl:CreateComparisonBatch(context,profile) end
 if bulk and gl.ContextInputKey then job.key=gl:ContextInputKey(context)..":"..tostring(gl.characterFormulaVersion) end
 return job
end
function R:ComparisonCurrent(c,job)
 local source=P:Source("Inventory",c);local inventory=source and source.Inventory
 if not inventory then return false end
 for slot=1,18 do if slot~=4 and not sameItem(inventory[slot],job.inventory[slot]) then return false end end
 local gl=job.gl;local inspect=ElvUI[1].InspectData
 if inspect and inspect.professionRevision~=job.professionRevision then return false end
 if job.key and gl.ContextInputKey and gl:ContextInputKey(job.context)..":"..tostring(gl.characterFormulaVersion)~=job.key then return false end
 if c.key==P:SelfKey() then return gl.context==job.context end
 local record=inspect and inspect:GetCharacter(c.guid or c.name)
 if not record then return false end
 for _,field in ipairs({"guid","gear","ranks","activeGroup","specIndex","level","class","faction","race","pointsText"}) do if record[field]~=(job.record or {})[field] then return false end end
 for slot=1,18 do if slot~=4 and not sameItem(record.equipment and record.equipment[slot],job.inventory[slot]) then return false end end
 return true
end
function R:Compare(c,slot,link,job)
 local reason
 if not job then job,reason=self:BeginComparison(c) end
 if not job then return nil,reason end
 local gl,context,profile=job.gl,job.context,job.profile
 local baseline=job.inventory[slot]
 if type(baseline)=="number" then baseline="item:"..baseline end
 if not baseline then return nil,T("Unknown or empty baseline slot","Ismeretlen vagy üres eredeti slot") end
 local candidate,old=gl:Item(link),gl:Item(baseline)
 if not candidate or not old then return nil,T("Unknown item or profile","Ismeretlen tárgy vagy profil") end
 if job.batch and gl.CompareInBatch then
  local result,why=gl:CompareInBatch(job.batch,candidate,old,slot)
  return result,result and context.activeProfile or why
 end
 local ok,result,why=pcall(gl.Compare,gl,candidate,old,slot,profile,context,true)
 if not ok or not result then return nil,why or T("Comparison unavailable","Az összevetés nem érhető el") end
 return result,context.activeProfile
end
function R:StatDiff(link,baseline)
 if not GetItemStats or not baseline then return nil end
 if type(baseline)=="number" then baseline="item:"..baseline end
 local a,b=GetItemStats(link),GetItemStats(baseline);if not a or not b then return nil end
 local keys,out={},{};for k in pairs(a) do keys[k]=true end;for k in pairs(b) do keys[k]=true end
 for k in pairs(keys) do local delta=(a[k] or 0)-(b[k] or 0);if delta~=0 then out[#out+1]=(delta>0 and "+" or "")..delta.." "..tostring(_G[k] or k) end end
 table.sort(out);return table.concat(out,"\n")
end
local frame=CreateFrame("Frame");R.frame=frame;frame:Hide()
pcall(frame.RegisterEvent,frame,"GET_ITEM_INFO_RECEIVED")
frame:SetScript("OnEvent",function(_,_,id,success)
 if success==false then return end
 local changed=R:UpdateCollectionItem(id)
 if R.byItem[id] then R.upgradeCache=nil;R.itemRevision=(R.itemRevision or 0)+1 end
 if (changed or R.byItem[id]) and G.PersonalUI then if G.PersonalUI.job then G.PersonalUI.itemRefreshPending=true else G.PersonalUI:RequestRefresh() end end
end)
frame:SetScript("OnUpdate",function()
 if not R.job then frame:Hide();return end
 local start=debugprofilestop and debugprofilestop() or 0
 for n=1,32 do
  local ok,err=coroutine.resume(R.job)
  if not ok then R.lastError=tostring(err);R.job=nil;frame:Hide();G.Emit("PERSONAL_PROVIDERS_READY",R.revision or 0);return end
  if coroutine.status(R.job)=="dead" then R.job=nil;frame:Hide();return end
  if debugprofilestop and debugprofilestop()-start>=2 then return end
 end
end)
local collections=CreateFrame("Frame");collections:Hide();R.collectionFrame=collections
function R:ScheduleCollections(force)
 local provider=_G.DataStore_Pets or {};local old=self.collectionCatalog
 local mounts,companions,key=provider.MountToSpellID,provider.CompanionToSpellID,P:SelfKey()
 if not force and old and old.mounts==mounts and old.companions==companions and old.key==key then return end
 if self.collectionJob then self.collectionDirty=true;return end
 self.collectionCatalog={mounts=mounts,companions=companions,key=key};self.collectionDirty=nil
 self.collectionJob=coroutine.create(function() self:RefreshCollections() end);collections:Show()
end
collections:SetScript("OnUpdate",function()
 if not R.collectionJob then collections:Hide();return end
 local started=debugprofilestop and debugprofilestop() or 0
 for n=1,16 do
  local ok,err=coroutine.resume(R.collectionJob)
  if not ok then R.lastCollectionError=tostring(err);R.collectionJob=nil;R.collectionBuildingItems=nil;R.collectionCatalog=nil;collections:Hide();return end
  if coroutine.status(R.collectionJob)=="dead" then
   R.collectionJob=nil;collections:Hide();G.Emit("PERSONAL_PROVIDERS_READY",R.revision or 0)
   if R.collectionDirty then R:ScheduleCollections(true) end
   return
  end
  if debugprofilestop and debugprofilestop()-started>=2 then return end
 end
end)
for _,event in ipairs({"PLAYER_LEVEL_UP","SKILL_LINES_CHANGED","SPELLS_CHANGED","PLAYER_ENTERING_WORLD"}) do collections:RegisterEvent(event) end
collections:SetScript("OnEvent",function() R:ScheduleCollections(true) end)
G.On("PERSONAL_INDEX_READY",function() R:ScheduleCollections() end)
G.On("PERSONAL_PROVIDERS_READY",function() if G.PersonalUI then if G.PersonalUI.PersonalChanged then G.PersonalUI:PersonalChanged(nil,false,"Providers") else G.PersonalUI:RequestRefresh() end end end)
