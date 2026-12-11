if not GRM335 or not GRM335.Enabled then return end
local G,P=GRM335,GRM335.Personal
function P:PurgePreview(account,realm)
 if type(account)~="string" or account=="" or type(realm)~="string" or realm=="" then return nil,"Choose one account and realm" end
 local preview={account=account,realm=realm,characters={},guilds={},protected={},moduleRecords=0}
 for _,c in ipairs(self:Characters(nil,nil,{account=account,realm=realm})) do
  if c.key==self:SelfKey() then preview.protected[#preview.protected+1]=c.key
  else preview.characters[#preview.characters+1]=c.key
   for _,m in ipairs(self.modules) do if self:Source(m,c) then preview.moduleRecords=preview.moduleRecords+1 end end
  end
 end
 for _,c in ipairs(self:Guilds({account=account,realm=realm})) do preview.guilds[#preview.guilds+1]=c.key end
 return preview
end
function P:PurgeRealm(preview,deleteSource)
 if type(preview)~="table" then return false,"Preview required" end
 local fresh,err=self:PurgePreview(preview.account,preview.realm);if not fresh then return false,err end
 -- Reject a stale confirmation if new characters/banks appeared in the meantime.
 if table.concat(fresh.characters,"\n")~=table.concat(preview.characters or {},"\n") or table.concat(fresh.guilds,"\n")~=table.concat(preview.guilds or {},"\n") then return false,"Scope changed; review the new preview" end
 for _,key in ipairs(fresh.characters) do local ok,why=self:Delete(key,deleteSource);if not ok then return false,why end end
 for _,key in ipairs(fresh.guilds) do local ok,why=self:DeleteGuild(key,false);if not ok then return false,why end end
 return true
end
local oldSource=P.Source
function P:Source(name,c)
 local native=oldSource(self,name,c);local imported=c and self:DB().imports and self:DB().imports[c.key]
 imported=imported and imported[name]
 if imported and (not native or (tonumber(imported.lastUpdate) or 0)>(tonumber(native.lastUpdate) or 0)) then return imported end
 return native
end
function P:ExportLocal(filters,key,group)
 local archive={format="GRM_LOCAL_1",at=time(),characters={},modules={},guilds={}}
 for _,c in ipairs(self:Characters(key,group,filters)) do
  archive.characters[c.key]=G.Util.DeepCopy(c);archive.modules[c.key]={}
  for _,m in ipairs(self.modules) do local value=self:Source(m,c);if value then archive.modules[c.key][m]=G.Util.DeepCopy(value) end end
 end
 local scope={};for k,v in pairs(filters or {}) do scope[k]=v end
 local character=key and self:Get(key);if character then scope.realm=character.realm;scope.account=character.account end
 for _,c in ipairs(self:Guilds(scope)) do if c.data and (not scope.guild or scope.guild=="" or scope.guild==c.key) then archive.guilds[c.key]={name=c.name,realm=c.realm,account=c.account,data=G.Util.DeepCopy(c.data)} end end
 return G.Json.Encode(archive)
end
local function valid(value,depth,budget)
 if depth>20 then return false end
 local kind=type(value)
 if kind=="number" then return value==value and math.abs(value)<1e15 end
 if kind=="string" then return #value<=65536 end
 if kind=="boolean" or kind=="nil" then return true end
 if kind~="table" then return false end
 for k,v in pairs(value) do budget[1]=budget[1]+1;if budget[1]>250000 or (type(k)~="string" and type(k)~="number") or not valid(v,depth+1,budget) then return false end end
 return true
end
local function numericKeys(value)
 if type(value)~="table" then return end
 local moves={}
 for k,v in pairs(value) do numericKeys(v);if type(k)=="string" and k:match("^%-?%d+$") and tostring(tonumber(k))==k then moves[#moves+1]={key=k,value=v} end end
 for _,r in ipairs(moves) do value[tonumber(r.key)]=r.value;value[r.key]=nil end
end
local function guildStamp(record)
 local at=tonumber(record and record.lastUpdate)
 for _,tab in pairs(record and record.Tabs or {}) do local n=tonumber(tab.ClientTime or tab.lastUpdate);if n and (not at or n>at) then at=n end end
 return at
end
local function importDecision(current,incoming,guild)
 if not current then return true,"new snapshot" end
 local old,new=tonumber(current.lastUpdate or current.at),tonumber(incoming.lastUpdate or incoming.at)
 if guild then old,new=guildStamp(current),guildStamp(incoming) end
 if old and new and new>old then return true,"newer snapshot" end
 return false,old and new and "existing snapshot is same or newer" or "observation time is unknown; existing data retained"
end
function P:PreviewImport(text)
 if type(text)~="string" or #text>5000000 then return nil,"Local archive exceeds 5 MB" end
 local ok,a=pcall(G.Json.Decode,text)
 if not ok or type(a)~="table" or a.format~="GRM_LOCAL_1" or not valid(a,0,{0}) or type(a.characters)~="table" or type(a.modules)~="table" then return nil,"Invalid local archive" end
 local allowed={};for _,m in ipairs(self.modules) do allowed[m]=true end
 local preview={archive=a,characters=0,modules=0,excluded=0,decisions={}}
 numericKeys(a.modules);numericKeys(a.guilds)
 for key,c in pairs(a.characters) do
  if type(c)~="table" or type(c.name)~="string" or type(c.realm)~="string" or type(c.account)~="string" or self:Key(c.name,c.realm,c.account)~=key then return nil,"Invalid character key" end
  c.key=key
  if c.level~=nil and (type(c.level)~="number" or c.level<1 or c.level>80) or c.extra~=nil and type(c.extra)~="table" then return nil,"Invalid character metadata" end
  local existing=self:Get(key);if existing and existing.guid and c.guid and existing.guid~=c.guid then return nil,"GUID conflict: "..key end
  numericKeys(c.extra)
  local excluded=(self:DB().deleted or {})[key] or key==self:SelfKey()
  if excluded then preview.excluded=preview.excluded+1 else preview.characters=preview.characters+1 end
  for name,record in pairs(a.modules[key] or {}) do
   if not allowed[name] or type(record)~="table" then return nil,"Unknown data module" end
   local fields=({Containers={"Containers"},Inventory={"Inventory"},Talents={"TalentTrees","Glyphs"},Skills={"Skills"},Spells={"Spells"},Crafts={"Professions"},Mails={"Mails","MailCache"},Auctions={"Auctions","Bids"},Currencies={"Currencies"},Quests={"Quests","History","Rewards"},Reputations={"Factions"},Achievements={"Achievements","CompletionDates"},Pets={"MOUNT","CRITTER"},Stats={"Stats"}})[name] or {}
   for _,field in ipairs(fields) do if record[field]~=nil and type(record[field])~="table" then return nil,"Invalid "..name.."."..field end end
   local nested=({Containers="Containers",Crafts="Professions",Skills="Skills",Talents="TalentTrees",Mails="Mails"})[name]
   if nested then for _,value in pairs(record[nested] or {}) do if type(value)~="table" then return nil,"Invalid nested "..name end end end
   preview.modules=preview.modules+1
   local target=self:Source(name,existing or c);local apply,reason=importDecision(target,record)
   preview.decisions[#preview.decisions+1]={character=c.name,realm=c.realm,module=name,incoming=record.lastUpdate,current=target and target.lastUpdate,apply=not excluded and apply,reason=excluded and "protected logged-in or removed character" or reason}
  end
 end
 local guilds={};for _,c in ipairs(self:Guilds({},true)) do guilds[c.key]=c end
 for key,c in pairs(a.guilds or {}) do
  if type(c)~="table" or type(c.name)~="string" or type(c.realm)~="string" or type(c.account)~="string" or self:Key(c.name,c.realm,c.account)~=key or type(c.data)~="table" or c.data.Tabs~=nil and type(c.data.Tabs)~="table" then return nil,"Invalid guild bank" end
  for _,tab in pairs(c.data.Tabs or {}) do if type(tab)~="table" then return nil,"Invalid guild bank tab" end end
  local target=guilds[key] and guilds[key].data;local apply,reason=importDecision(target,c.data,true)
  local excluded=(self:DB().deletedGuilds or {})[key]
  preview.decisions[#preview.decisions+1]={character=c.name,realm=c.realm,module="Guild bank",incoming=guildStamp(c.data),current=guildStamp(target),apply=not excluded and apply,reason=excluded and "protected logged-in or removed character" or reason}
 end
 table.sort(preview.decisions,function(a,b) if a.character~=b.character then return a.character<b.character end;return a.module<b.module end)
 return preview
end
function P:ImportLocal(preview)
 local a=preview and preview.archive;if not a then return false,"Preview required" end
 for key,c in pairs(a.characters) do local current=self:Get(key);if current and current.guid and c.guid and current.guid~=c.guid then return false,"GUID conflict; preview again: "..key end end
 local d=self:DB();d.imports=d.imports or {};d.importedGuilds=d.importedGuilds or {}
 for key,c in pairs(a.characters) do if not d.deleted[key] and key~=self:SelfKey() then
  if not d.characters[key] then d.characters[key]=G.Util.DeepCopy(c) end
  local target=d.characters[key];target.key=key;d.imports[key]=d.imports[key] or {}
  for name,record in pairs(a.modules[key] or {}) do
   if importDecision(self:Source(name,target),record) then d.imports[key][name]=G.Util.DeepCopy(record) end
  end
  target.extra=target.extra or {}
  for name,record in pairs(c.extra or {}) do
   local existing=target.extra[name]
   if existing==nil or type(record)=="table" and type(existing)=="table" and importDecision(existing,record) then target.extra[name]=G.Util.DeepCopy(record) end
  end
 end end
 for key,c in pairs(a.guilds or {}) do if type(c)=="table" and type(c.data)=="table" and self:Key(c.name,c.realm,c.account)==key and not (d.deletedGuilds or {})[key] then
  local current;for _,bank in ipairs(self:Guilds({},true)) do if bank.key==key then current=bank.data;break end end
  if importDecision(current,c.data,true) then d.importedGuilds[key]=G.Util.DeepCopy(c) end
 end end
 self:Invalidate();return true
end
local function bankView(record) local view={};for k,v in pairs(record) do view[k]=v end;return view end
local oldGuilds=P.Guilds
function P:Guilds(filters,includeDeleted,scopes)
 local list=oldGuilds(self,filters,includeDeleted,scopes);local seen={};for index,c in ipairs(list) do
  seen[c.key]=true;local imported=(self:DB().importedGuilds or {})[c.key]
  if imported and importDecision(c.data,imported.data,true) then local copy=bankView(imported);copy.key=c.key;copy.faction=copy.data.faction;list[index]=copy end
 end
 for key,c in pairs(self:DB().importedGuilds or {}) do if not seen[key] and self:Matches(c,filters) and (includeDeleted or not (self:DB().deletedGuilds or {})[key]) then
  local copy=bankView(c);copy.key=key;copy.faction=copy.data.faction;list[#list+1]=copy
 end end
 -- Old bank snapshots stay stored, but only guilds represented by an owned
 -- character belong in personal views, selectors, totals and tooltips.
 if not includeDeleted then
  local active=self:ActiveGuildKeys();local keep={}
  for _,c in ipairs(list) do if active[c.key] then keep[#keep+1]=c end end;list=keep
 end
 table.sort(list,function(a,b) return a.key<b.key end);return list
end
