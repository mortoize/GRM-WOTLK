-- Local character registry. Raw DataStore records remain owned by DataStore.
if not GRM335 or not GRM335.Enabled then return end
local G,U=GRM335,GRM335.Util
local P={revision=0,dirty=true,records={},byKey={},modules={
 "Characters","Containers","Inventory","Talents","Stats","Crafts","Skills","Spells",
 "Mails","Auctions","Currencies","Quests","Reputations","Achievements","Pets",
}}
G.Personal=P
local function now() return time and time() or 0 end
local function db()
 if type(GRM335PersonalDB)~="table" then GRM335PersonalDB={} end
 local d=GRM335PersonalDB
 d.version=2;d.characters=d.characters or {};d.deleted=d.deleted or {};d.settings=d.settings or {}
 d.unverifiedCharacters=d.unverifiedCharacters or {}
 -- This GRM mode deliberately never enables the providers' old full guild exchange.
 d.settings.localOnly=true
 d.settings.itemTooltips=d.settings.itemTooltips~=false
 return d
end
P.DB=db
function P:Key(name,realm,account) return tostring(account or "Default").."."..tostring(realm or GetRealmName()).."."..tostring(name or UnitName("player")) end
function P:SelfKey() return self:Key(UnitName("player"),GetRealmName(),"Default") end
function P:Call(method,...)
 local ds=_G.DataStore
 if type(ds)~="table" or type(ds[method])~="function" then return end
 local function pack(...) return {n=select("#",...),...} end
 local result=pack(pcall(ds[method],ds,...))
 if result[1] then return unpack(result,2,result.n) end
 self.callFailures=(self.callFailures or 0)+1
end
function P:Module(name)
 local modules=self:Call("GetModules")
 return type(modules)=="table" and rawget(modules,"DataStore_"..name) or nil
end
function P:Source(name,character)
 local m=self:Module(name)
 if not m or type(m.Characters)~="table" or not character then return end
 return rawget(m.Characters,character.key)
end
local registryDataDomains={Containers=true,Inventory=true,Stats=true,Achievements=true,Quests=true}
function P:Invalidate(key,metadataOnly,domain)
 local c=key and key~="guilds" and self.byKey and self.byKey[key]
 local scoped=c and registryDataDomains[domain]
 if scoped then
  local d=db()
  scoped=self.registryProvider==_G.DataStore and self.registryDB==d and self.registryCharacters==d.characters
   and d.characters[key]==c and not d.deleted[key] and self:Ownership(c)~=nil
 end
 if not scoped then self.dirty=true end
 self.revision=self.revision+1
 G.Emit("PERSONAL_UPDATED",self.revision,key,metadataOnly,domain or "All")
end
-- DataStore core keys can be auto-created by lookups of inspected/guild characters.
-- A key, level, class, gear snapshot or compact report is not an ownership record.
function P:Ownership(c)
 if type(c)~="table" or type(c.name)~="string" or type(c.realm)~="string" or type(c.account)~="string" or c.key~=self:Key(c.name,c.realm,c.account) then return end
 if c.key==self:SelfKey() then return "login" end
 local login,generation=tonumber(c.lastLogin),tonumber(c.generation)
 if type(c.guid)=="string" and c.guid~="" and login and login>0 and generation and generation>0 then return "login" end
 local owned=c.ownership
 if type(owned)=="table" and (owned.kind=="login" or owned.kind=="personal-snapshot" or owned.kind=="local-archive") and type(owned.at)=="number" and owned.at>0 then return owned.kind end
 local imports=db().imports;local imported=imports and rawget(imports,c.key)
 if type(imported)=="table" and next(imported) then return "local-archive" end
 local raw=self:Source("Characters",c)
 if raw and type(raw.lastUpdate)=="number" and raw.lastUpdate>0 and type(raw.money)=="number" and raw.money>=0 and type(raw.XP)=="number" and raw.XP>=0 then return "personal-snapshot" end
end
local function rememberOwnership(c,kind)
 local old=c.ownership
 if type(old)~="table" or old.kind~=kind or type(old.at)~="number" or old.at<=0 then c.ownership={kind=kind,at=now()} end
end
function P:Refresh()
 if not self.dirty then return self.records end
 local revision,provider,failures=self.revision,_G.DataStore,self.callFailures or 0
 local d=db();local found={}
 local incomplete=false
 local function values(method,...)
  local result=self:Call(method,...)
  if type(result)=="table" then return result end
  if type(provider)=="table" then incomplete=true end
  return {}
 end
 if type(provider)=="table" and type(self:Call("GetModules"))~="table" then incomplete=true end
 local accounts=values("GetAccounts")
 for account in pairs(accounts) do
  for realm in pairs(values("GetRealms",account)) do
   for name,key in pairs(values("GetCharacters",realm,account)) do
    if type(key)=="string" and not d.deleted[key] then
     local c=d.characters[key] or d.unverifiedCharacters[key] or {key=key,name=name,realm=realm,account=account}
     c.key=key;c.name=name;c.realm=realm;c.account=account
     local ownership=self:Ownership(c)
     if ownership then
     rememberOwnership(c,ownership);d.characters[key]=c;d.unverifiedCharacters[key]=nil
     local raw=self:Source("Characters",c)
     if raw then
      c.level=raw.level or c.level;c.class=raw.englishClass or raw.class or c.class
      c.faction=raw.faction or c.faction;c.lastUpdate=raw.lastUpdate or c.lastUpdate
      c.race=raw.englishRace or c.race
      if not c.guildAt then c.guild=raw.guildName or "" end
     end
     self:ImportLegacy(c)
     found[key]=c
     end
    end
   end
  end
 end
 for key,c in pairs(d.characters) do if not d.deleted[key] then
  local ownership=self:Ownership(c)
  if ownership then rememberOwnership(c,ownership);found[key]=c
  else d.unverifiedCharacters[key]=c;d.characters[key]=nil end
 end end
 self.records={};self.byKey=found
 for _,c in pairs(found) do self.records[#self.records+1]=c end
 table.sort(self.records,function(a,b) if a.realm~=b.realm then return a.realm<b.realm end return a.name<b.name end)
 self.registryProvider=provider;self.registryDB=d;self.registryCharacters=d.characters
 self.dirty=incomplete or self.revision~=revision or _G.DataStore~=provider or (self.callFailures or 0)~=failures
 return self.records
end
function P:Get(key) self:Refresh();return self.byKey[key] end
-- Explicit native membership also records leaving a guild. DataStore_Characters
-- retains guildName on gquit in this old fork, so its sticky value is not current proof.
function P:CaptureGuild(explicit)
 local c=db().characters[self:SelfKey()];if not c then return end
 local guild=GetGuildInfo and GetGuildInfo("player")
 if guild and IsInGuild and not IsInGuild() then return end
 if explicit and IsLoggedIn and not IsLoggedIn() then return end
 if not guild and (not explicit or IsInGuild and IsInGuild()) then return end
 local changed=c.guild~=(guild or "") or not c.guildAt
 c.guild=guild or "";c.guildAt=now()
 if changed then self:Invalidate("guilds",false,"Membership") end
end
function P:Login()
 local d=db();local key=self:SelfKey();local c=d.characters[key] or d.unverifiedCharacters[key] or {}
 c.key=key;c.name=UnitName("player");c.realm=GetRealmName();c.account="Default"
 c.guid=UnitGUID("player");c.level=UnitLevel("player");c.class=select(2,UnitClass("player"))
 c.faction=UnitFactionGroup("player");c.lastLogin=now();c.generation=(c.generation or 0)+1
 c.ownership={kind="login",at=now()};d.characters[key]=c;d.deleted[key]=nil;d.unverifiedCharacters[key]=nil
 self:CaptureGuild();self:ImportLegacy(c);self:Invalidate(key)
 if self.CaptureScores then self:CaptureScores() end
end
function P:ImportLegacy(c)
 local legacy=_G.AltoholicDB
 local raw=type(legacy)=="table" and legacy.global and legacy.global.Characters and rawget(legacy.global.Characters,c.key)
 if not raw then return end
 c.extra=c.extra or {}
 for _,field in ipairs({"Friends","SavedInstance","Calendar","Timers","ConnectMMO"}) do
  if c.extra[field]==nil and type(raw[field])=="table" then c.extra[field]=U.DeepCopy(raw[field]) end
 end
end
function P:Delete(key,deleteSource)
 local d=db();local c=self:Get(key)
 if not c then return false,"Character not found" end
 if key==self:SelfKey() then return false,"Cannot remove the logged-in character" end
 if deleteSource then
  local ds=_G.DataStore
  if not ds or type(ds.DeleteCharacter)~="function" then return false,"DataStore unavailable" end
  local ok,err=pcall(ds.DeleteCharacter,ds,c.name,c.realm,c.account)
  if not ok then return false,tostring(err) end
 end
 d.deleted[key]={at=now(),guid=c.guid};d.characters[key]=nil
 if d.imports then d.imports[key]=nil end
 self:Invalidate(key);return true
end
function P:SetGroup(key,group)
 local c=self:Get(key);if not c then return false end
 if group~="" and group~="raid" and group~="craft" and group~="bank" then return false end
 c.group=group;self:Invalidate(key,true);return true
end
function P:CaptureExtra(event)
 local c=db().characters[self:SelfKey()];if not c then return end
 c.extra=c.extra or {};local x=c.extra
 if event=="UPDATE_INSTANCE_INFO" and GetNumSavedInstances and GetSavedInstanceInfo then
  x.lockouts={}
  x.SavedInstance=nil
  for i=1,GetNumSavedInstances() do
   local name,id,reset,difficulty,_,extended,_,raid,size=GetSavedInstanceInfo(i)
   if name and reset and reset>0 then x.lockouts[#x.lockouts+1]={name=name,id=id,expires=now()+reset,difficulty=difficulty,extended=extended,raid=raid,size=size} end
  end
 elseif event=="FRIENDLIST_UPDATE" and GetNumFriends and GetFriendInfo then
  x.Friends={};for i=1,GetNumFriends() do local name=GetFriendInfo(i);if name then x.Friends[#x.Friends+1]=name end end
 elseif event=="CALENDAR_UPDATE_EVENT_LIST" and _G.CalendarFrame and CalendarGetDate then
  local _,month,day,year=CalendarGetDate();local viewMonth,viewYear=CalendarGetMonth()
  if not month or not day or not year or not viewMonth or not viewYear then return end
  -- Read relative to the existing native view. SetAbsMonth here can emit another
  -- UPDATE_EVENT_LIST after this handler returns, creating a background loop.
  local base=(year-viewYear)*12+month-viewMonth
  if self.scanningCalendar then return end
  self.scanningCalendar=true;local ok=pcall(function()
   local events={}
   for offset=0,6 do
    local relative=base+offset;local m,y,days=CalendarGetMonth(relative)
    for n=(offset==0 and day or 1),days do
     for index=1,CalendarGetNumDayEvents(relative,n) do
      local title,hour,minute,kind,_,eventType,_,_,invite=CalendarGetDayEvent(relative,n,index)
      if title and kind~="HOLIDAY" and kind~="RAID_LOCKOUT" and kind~="RAID_RESET" and invite~=_G.CALENDAR_INVITESTATUS_DECLINED then
       events[#events+1]=string.format("%04d-%02d-%02d|%02d:%02d|%s|%s|%s",y,m,n,hour,minute,title,eventType or "",invite or "")
      end
     end
    end
   end
   x.Calendar=events
  end)
  self.scanningCalendar=false
  if not ok then return end
 end
 local indexed={BAG_UPDATE=true,PLAYER_ALIVE=true,PLAYER_EQUIPMENT_CHANGED=true,SKILL_LINES_CHANGED=true,MAIL_CLOSED=true,TRADE_SKILL_CLOSE=true,CURRENCY_DISPLAY_UPDATE=true,COMPANION_UPDATE=true,AUCTION_OWNED_LIST_UPDATE=true,AUCTION_BIDDER_LIST_UPDATE=true,AUCTION_HOUSE_CLOSED=true,GUILDBANKFRAME_OPENED=true,GUILDBANKBAGSLOTS_CHANGED=true,GUILDBANK_UPDATE_MONEY=true}
 if event=="UPDATE_FACTION" and G.PersonalNative then G.PersonalNative:ReadReputationCategories(true) end
 local domains={BAG_UPDATE="Containers",PLAYER_EQUIPMENT_CHANGED="Inventory",PLAYER_TALENT_UPDATE="Talents",SKILL_LINES_CHANGED="Skills",SPELLS_CHANGED="Spells",LEARNED_SPELL_IN_TAB="Spells",UPDATE_FACTION="Reputations",CHAT_MSG_COMBAT_FACTION_CHANGE="Reputations",MAIL_CLOSED="Mails",TRADE_SKILL_CLOSE="Crafts",CURRENCY_DISPLAY_UPDATE="Currencies",ACHIEVEMENT_EARNED="Achievements",COMPANION_UPDATE="Pets",UPDATE_INSTANCE_INFO="Calendar",CALENDAR_UPDATE_EVENT_LIST="Calendar",QUEST_LOG_UPDATE="Quests",QUEST_QUERY_COMPLETE="Quests",AUCTION_OWNED_LIST_UPDATE="Auctions",AUCTION_BIDDER_LIST_UPDATE="Auctions",AUCTION_HOUSE_CLOSED="Auctions",PLAYER_MONEY="Characters",PLAYER_XP_UPDATE="Characters",PLAYER_LEVEL_UP="Characters",TIME_PLAYED_MSG="Characters",FRIENDLIST_UPDATE="Friends",PLAYER_GUILD_UPDATE="Membership"}
 self:Invalidate(event:match("^GUILDBANK") and "guilds" or self:SelfKey(),not indexed[event],event:match("^GUILDBANK") and "Guilds" or domains[event])
end

-- Suppress legacy addon traffic on the provider objects, never on the global API.
-- Also unregister their own receivers: equipment requests must not fill old guild caches.
local shield={}
local providerMessages={}
function P:WatchProviderUpdates()
 local bridge=MortoizeCarboniteRevisited and MortoizeCarboniteRevisited.CharacterBridge
 if type(bridge)=="table" and not providerMessages[bridge] and type(bridge.RegisterCallback)=="function" then
  bridge:RegisterCallback(self,function()P:Invalidate(P:SelfKey(),false,"Quests")end)
  providerMessages[bridge]=true
 end
 for _,name in ipairs({"Inventory","Stats","Achievements"}) do
  local addon=_G["DataStore_"..name]
  if type(addon)=="table" and not providerMessages[addon] and type(addon.RegisterMessage)=="function" then
   addon:RegisterMessage("MORTOIZE_DATASTORE_UPDATED",function(_,domain)
    P:Invalidate(P:SelfKey(),false,domain)
   end)
   providerMessages[addon]=true
  end
 end
end
function P:ApplyLocalMode()
 self:WatchProviderUpdates()
 if not db().settings.localOnly then return end
 local names={"DataStore","Altoholic"}
 for _,name in ipairs(self.modules) do names[#names+1]="DataStore_"..name end
 for _,name in ipairs(names) do
  local addon=_G[name]
  if type(addon)=="table" and not shield[addon] and type(addon.SendCommMessage)=="function" then
   shield[addon]={send=addon.SendCommMessage,register=addon.RegisterComm}
   addon.SendCommMessage=function() P.blockedLegacy=(P.blockedLegacy or 0)+1;return false end
   if type(addon.UnregisterAllComm)=="function" then pcall(addon.UnregisterAllComm,addon) end
   if type(addon.RegisterComm)=="function" then addon.RegisterComm=function() return false end end
  end
 end
end
function P:LocalModeStatus()
 local count=0;for _ in pairs(shield) do count=count+1 end
 return count,self.blockedLegacy or 0
end
local frame=CreateFrame("Frame")
P.eventFrame=frame
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_GUILD_UPDATE","PLAYER_ALIVE","PLAYER_LEVEL_UP","TIME_PLAYED_MSG","BAG_UPDATE","PLAYER_EQUIPMENT_CHANGED","PLAYER_MONEY","PLAYER_XP_UPDATE","PLAYER_TALENT_UPDATE","SPELLS_CHANGED","LEARNED_SPELL_IN_TAB","SKILL_LINES_CHANGED","UPDATE_FACTION","CHAT_MSG_COMBAT_FACTION_CHANGE","MAIL_CLOSED","TRADE_SKILL_CLOSE","CURRENCY_DISPLAY_UPDATE","ACHIEVEMENT_EARNED","COMPANION_UPDATE","UPDATE_INSTANCE_INFO","FRIENDLIST_UPDATE","CALENDAR_UPDATE_EVENT_LIST","QUEST_LOG_UPDATE","QUEST_QUERY_COMPLETE","AUCTION_OWNED_LIST_UPDATE","AUCTION_BIDDER_LIST_UPDATE","AUCTION_HOUSE_CLOSED","GUILDBANKFRAME_OPENED","GUILDBANKBAGSLOTS_CHANGED","GUILDBANK_UPDATE_MONEY"}) do pcall(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent",function(_,event,arg)
 local revision=P.revision
 if event=="ADDON_LOADED" then
  if arg=="ElvUI_GRM" or arg=="ElvUI_CarboniteRevisited" or arg=="Altoholic" or tostring(arg):match("^DataStore") then P:ApplyLocalMode();P:Invalidate() end
 elseif event=="PLAYER_LOGIN" then P:Login();P:ApplyLocalMode()
 elseif event=="PLAYER_ENTERING_WORLD" then
  if not db().characters[P:SelfKey()] then P:Login() end
  P:ApplyLocalMode();if RequestRaidInfo then RequestRaidInfo() end
 else
  if event=="GUILDBANKFRAME_OPENED" then local guild=GetGuildInfo("player");local d=db();if guild and d.deletedGuilds then d.deletedGuilds[P:Key(guild)]=nil end end
  if event=="PLAYER_GUILD_UPDATE" or event=="PLAYER_ALIVE" then P:CaptureGuild(event=="PLAYER_GUILD_UPDATE") end
   P:CaptureExtra(event)
 end
 if P.revision==revision then P.dirty=true end
end)
