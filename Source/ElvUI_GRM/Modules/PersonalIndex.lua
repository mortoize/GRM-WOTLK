-- Event-driven local index. No addon communication and no scans from hover.
if not GRM335 or not GRM335.Enabled then return end
local G,P,V=GRM335,GRM335.Personal,GRM335.PersonalViews
local I={cache={},rows={},byItem={},recipes={},collections={},info={},ready=false,revision=0,dirty={},domains={},state="not_loaded",hasSnapshot=false}
G.PersonalIndex=I
local function yield() if coroutine.running() then coroutine.yield() end end
local inputNames={"Containers","Inventory","Mails","Auctions","Currencies","Crafts","Pets"}
local function itemID(link) return type(link)=="string" and tonumber(link:match("item:(%d+)")) end
local function info(id)
 local name,link,quality,level,required,kind,subtype,stack,slot,icon=GetItemInfo(id)
 return {id=id,name=name or ("item:"..id),link=link or ("item:"..id),quality=quality,level=level,required=required,kind=kind,subtype=subtype,slot=slot,icon=icon,known=name~=nil}
end
function I:Metadata(id) return self.info[id] or {id=id,name="item:"..tostring(id),link="item:"..tostring(id),known=false} end
function I:DisplayName(id)
 local m=self:Metadata(id);local color=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[m.quality]
 return color and color.hex and (color.hex..m.name.."|r") or m.name
end
function I:ReadCharacter(c,previous,itemsOnly)
 local reuse=itemsOnly and previous
 local result={rows={},recipes=reuse and reuse.recipes or {},collections=reuse and reuse.collections or {}}
 for index,r in ipairs(V:ItemRows(c.key)) do
  local id=itemID(r.link)
  if id then result.rows[#result.rows+1]={id=id,link=r.link,count=tonumber(r.cells[4]) or 1,source=r.source,location=r.cells[3],stamp=r.stamp,expires=r.expires,character=c.key,realm=c.realm,account=c.account,faction=c.faction,class=c.class,incoming=r.source=="Mail" and r.cells[3]:find("unconfirmed",1,true)~=nil} end
  if index%64==0 then yield() end
 end
 -- Keep incoming cache separate from observed inbox, also in HU.
 local mails=P:Source("Mails",c)
 for index,r in ipairs(result.rows) do
  if r.source=="Mail" and (r.location:find("érkező",1,true) or r.location:find("unconfirmed",1,true)) then r.source="Incoming";r.incoming=true end
  if index%64==0 then yield() end
 end
 local currencies=P:Source("Currencies",c)
 for index=1,#(currencies and currencies.Currencies or {}) do
  local header,_,count,id=P:Call("GetCurrencyInfo",c.key,index)
  if not header and id and count then result.rows[#result.rows+1]={id=id,link="item:"..id,count=count,source="Currency",location="Currency",stamp=currencies.lastUpdate,character=c.key,realm=c.realm,account=c.account,faction=c.faction,class=c.class} end
  if index%64==0 then yield() end
 end
 if reuse then return result end
 local crafts=P:Source("Crafts",c)
 for profession,raw in pairs(crafts and crafts.Professions or {}) do
  local category=""
  for index,line in ipairs(raw.Crafts or {}) do
   local color,value=tostring(line):match("^(%d+)|(.+)$");local spell=tonumber(value)
   if color=="0" then category=value or "" elseif spell then
    result.recipes[#result.recipes+1]={spell=spell,color=tonumber(color),profession=profession,category=category,character=c.key,stamp=crafts.lastUpdate,index=index}
   end
   if index%64==0 then yield() end
  end
 end
 local pets=P:Source("Pets",c)
 for _,kind in ipairs({"MOUNT","CRITTER"}) do
  for index,raw in ipairs(pets and pets[kind] or {}) do
   local _,name,spell=tostring(raw):match("^([^|]*)|([^|]*)|(%d+)")
   if spell then result.collections[#result.collections+1]={spell=tonumber(spell),name=name,kind=kind,character=c.key,stamp=pets.lastUpdate} end
   if index%64==0 then yield() end
  end
 end
 return result
end
function I:Build()
 local dirty,all,domains=self.dirty,self.full,self.domains;self.dirty={};self.full=false;self.domains={}
 self.workDirty=dirty;self.workFull=all;self.workDomains=domains
 local cache={};local chars=P:Refresh()
 local provider,db,reader,caller=_G.DataStore,_G.GRM335PersonalDB,P.Source,P.Call
 local failures=P.callFailures or 0
 local modules=P.Call and P:Call("GetModules")
 if self.sourceProvider~=provider or self.sourceDB~=db or self.sourceModules~=modules
  or self.sourceReader~=P.Source or self.sourceCaller~=P.Call then all=true end
 local inputModules,inputCharacters={},{}
 for index,name in ipairs(inputNames) do
  local module=modules and rawget(modules,"DataStore_"..name);local characters=module and module.Characters
  inputModules[index]=module;inputCharacters[index]=characters
  if not self.inputModules or self.inputModules[index]~=module or self.inputCharacters[index]~=characters then all=true end
 end
 self.workFull=all
 local keys,records,guids={},{},{};local same=self.characterKeys and #self.characterKeys==#chars
 local recipesSame,collectionsSame=same,same
 self.progress={done=0,total=#chars};self.state="building";self.ready=false
 for index,c in ipairs(chars) do
  local old=self.cache[c.key];keys[index]=c.key
  records[c.key]=c;guids[c.key]=c.guid
  local ownerSame=self.characterRecords and self.characterRecords[c.key]==c and self.characterGuids[c.key]==c.guid
  cache[c.key]=(not all and ownerSame and not dirty[c.key] and old) or self:ReadCharacter(c,old,not all and ownerSame and domains[c.key]=="items")
  if not same or self.characterKeys[index]~=c.key or not old or old.recipes~=cache[c.key].recipes then recipesSame=false end
  if not same or self.characterKeys[index]~=c.key or not old or old.collections~=cache[c.key].collections then collectionsSame=false end
  self.progress.done=index
  yield()
 end
 local rows,byItem,recipes,collections,metadata={},{},{},{},{}
 if recipesSame then recipes=self.recipes end;if collectionsSame then collections=self.collections end
 local merged=0
 local function checkpoint()merged=merged+1;if merged%64==0 then yield() end end
 local function add(r)
  rows[#rows+1]=r;byItem[r.id]=byItem[r.id] or {};byItem[r.id][#byItem[r.id]+1]=r
  if not metadata[r.id] then metadata[r.id]=self.info[r.id] or info(r.id) end
  if #rows%64==0 then yield() end
 end
 for _,c in ipairs(chars) do
  for _,r in ipairs(cache[c.key].rows) do add(r) end
  if not recipesSame then for _,r in ipairs(cache[c.key].recipes) do recipes[r.spell]=recipes[r.spell] or {};recipes[r.spell][#recipes[r.spell]+1]=r;checkpoint() end end
  if not collectionsSame then for _,r in ipairs(cache[c.key].collections) do collections[r.spell]=collections[r.spell] or {};collections[r.spell][#collections[r.spell]+1]=r;checkpoint() end end
 end
 for _,c in ipairs(P.IndexGuilds and P:IndexGuilds() or P:Guilds()) do
  for tab,bag in pairs(c.data and c.data.Tabs or {}) do
   for slot,id in pairs(bag.ids or {}) do add({id=id,link=bag.links and bag.links[slot] or ("item:"..id),count=bag.counts and bag.counts[slot] or 1,source="GuildBank",location="GuildBank",guild=c.key,name=c.name,realm=c.realm,account=c.account,faction=c.faction,visitedBy=bag.visitedBy,stamp=bag.ClientTime or bag.lastUpdate or (c.data and c.data.lastUpdate),tab=tab}) end
   checkpoint()
  end
  checkpoint()
 end
 if (P.callFailures or 0)~=failures then error("Personal index provider read failed") end
 self.cache=cache;self.rows=rows;self.byItem=byItem;self.recipes=recipes;self.collections=collections;self.info=metadata
 self.characterKeys=keys;self.characterRecords=records;self.characterGuids=guids
 self.sourceProvider=provider;self.sourceDB=db;self.sourceModules=modules;self.inputModules=inputModules;self.inputCharacters=inputCharacters
 self.sourceReader=reader;self.sourceCaller=caller
 self.ready=true;self.hasSnapshot=true;self.state="ready";self.lastError=nil;self.completedAt=time();self.revision=self.revision+1;G.Emit("PERSONAL_INDEX_READY",self.revision)
 self.workDirty=nil;self.workFull=nil;self.workDomains=nil
end
function I:Invalidate(key,domain)
 if not key then self.full=true elseif key~="guilds" then self.dirty[key]=true end
 if key and key~="guilds" then
  local mode=(domain=="Containers" or domain=="Inventory") and "items" or "all"
  self.domains[key]=(self.domains[key]=="all" or mode=="all") and "all" or "items"
 end
 -- Finish the current bounded job; events during it become the next dirty batch.
 -- Cancelling on every BAG_UPDATE could starve a multi-frame read indefinitely.
 if self.job then self.rerun=true;return end
 self.ready=false;self.state="scheduled"
 local clock=GetTime();self.pendingSince=self.pendingSince or clock
 self.pendingAt=math.min(clock+.3,self.pendingSince+.8);self.frame:Show()
end
function I:Matches(r,f)
 f=f or {}
 local c=r.character and P:Get(r.character) or r
 if not c or not P:Matches(c,f) then return false end
 if f.character and r.character~=f.character then return false end
 if f.group and f.group~="" and c.group~=f.group then return false end
 if f.source and f.source~="" and f.source~=r.source then return false end
 if r.guild and not P:ActiveGuildKeys()[r.guild] then return false end
 if r.guild and not f.includeExcluded and (P:DB().excludedGuilds or {})[r.guild] then return false end
 if r.guild and f.guild and f.guild~="" and r.guild~=f.guild then return false end
 local m=self:Metadata(r.id)
 if f.quality and f.quality~="" and tonumber(f.quality)~=(m.quality or -1) then return false end
 for _,field in ipairs({"kind","subtype","slot"}) do if f[field] and f[field]~="" and m[field]~=f[field] then return false end end
 if tonumber(f.minIlvl) and (not m.level or m.level<tonumber(f.minIlvl)) then return false end
 if tonumber(f.minLevel) and (not m.required or m.required<tonumber(f.minLevel)) then return false end
 if tonumber(f.maxLevel) and (not m.required or m.required>tonumber(f.maxLevel)) then return false end
 return true
end
function I:Find(query,filters)
 if not self.ready and not self.hasSnapshot then return nil end
 local out={};query=tostring(query or ""):lower()
 for index,r in ipairs(self.rows) do
  if self:Matches(r,filters) then
   local m=self:Metadata(r.id);local c=r.character and P:Get(r.character)
   local hay=(m.name.." "..(c and c.name or r.name or "").." "..r.source.." "..r.location.." "..r.id):lower()
   if query=="" or hay:find(query,1,true) then out[#out+1]=r end
  end
  if index%128==0 then yield() end
 end
 return out
end
function I:Counts(id,filters)
 if not self.ready and not self.hasSnapshot then return nil end
 local result={total=0,incoming=0,expired=0,byCharacter={},bySource={}}
 for _,r in ipairs(self.byItem[id] or {}) do if self:Matches(r,filters) then
  local expired=r.expires and r.expires<=time();local source=expired and ("Expired "..r.source) or r.source
  if expired then result.expired=result.expired+r.count
  elseif r.incoming then result.incoming=result.incoming+r.count
  else result.total=result.total+r.count;local key=r.character or r.guild;result.byCharacter[key]=(result.byCharacter[key] or 0)+r.count end
  result.bySource[source]=(result.bySource[source] or 0)+r.count
 end end
 return result
end
function I:RecipeOwners(spell,filters)
 if not self.ready and not self.hasSnapshot then return nil end
 local out={};for _,r in ipairs(self.recipes[spell] or {}) do local c=P:Get(r.character);if c and P:Matches(c,filters) then out[#out+1]=r end end
 return out
end
function I:RetryUnknown()
 local attempts=0
 for id,m in pairs(self.info) do if not m.known then self.info[id]=info(id);attempts=attempts+1;if attempts%16==0 then yield() end;if attempts>=128 then break end end end
 G.Emit("PERSONAL_INDEX_READY",self.revision)
end
local frame=CreateFrame("Frame");I.frame=frame;frame:Hide()
pcall(frame.RegisterEvent,frame,"GET_ITEM_INFO_RECEIVED")
frame:SetScript("OnEvent",function(_,_,id,success)
 local old=I.info[id]
 if I.ready and old and not old.known and success~=false then
  local value=info(id);if value.known then I.info[id]=value;I.revision=I.revision+1;G.Emit("PERSONAL_INDEX_READY",I.revision) end
 end
end)
frame:SetScript("OnUpdate",function()
 if I.pendingAt then if GetTime()<I.pendingAt then return end;I.pendingAt=nil;I.pendingSince=nil;I.job=coroutine.create(function() I:Build() end) end
 if not I.job then frame:Hide();return end
 local started=debugprofilestop and debugprofilestop() or 0;local steps=0
 repeat
  local ok,err=coroutine.resume(I.job);steps=steps+1
  if not ok then
   I.full=I.full or I.workFull;for key in pairs(I.workDirty or {}) do
    I.dirty[key]=true
    I.domains[key]=(I.domains[key]=="all" or not I.workDomains or I.workDomains[key]~="items") and "all" or "items"
   end;I.workDirty=nil;I.workFull=nil;I.workDomains=nil
   I.lastError=tostring(err);I.state="error";I.ready=false;I.job=nil;I.rerun=nil;I.pendingAt=nil;frame:Hide()
   G.Emit("PERSONAL_INDEX_STATE",I.state,I.lastError);return
  end
  if coroutine.status(I.job)=="dead" then
   I.job=nil
   if I.rerun then I.rerun=nil;I.pendingAt=GetTime()+.05;I.state="scheduled" else frame:Hide() end
   return
  end
 until steps>=2 or debugprofilestop and debugprofilestop()-started>=2
end)
local unrelatedIDomains={Stats=true,Achievements=true,Quests=true}
G.On("PERSONAL_UPDATED",function(_,key,metadataOnly,domain)
 if metadataOnly then return end
 -- Full/guild scope and unknown domains retain the original refresh path.
 if key and key~="guilds" and unrelatedIDomains[domain] then return end
 I:Invalidate(key,domain)
end)
I:Invalidate()
