if not GRM335 or not GRM335.Enabled then return end
local G,P=GRM335,GRM335.Personal
local function same(a,b) return tostring(a or ""):lower()==tostring(b or ""):lower() end
function P:Matches(c,f)
 f=f or {}
 for _,key in ipairs({"account","realm","faction","class"}) do if f[key] and f[key]~="" and f[key]~="*" and not same(c[key],f[key]) then return false end end
 return true
end
function P:Characters(key,group,filters)
 local out={};for _,c in ipairs(self:Refresh()) do
  if (not key or c.key==key) and (not group or group=="" or c.group==group) and self:Matches(c,filters) then out[#out+1]=c end
 end;return out
end
function P:GuildName(c)
 if not c then return end
 if c.guildAt then return c.guild~="" and c.guild or nil,true end
 local raw=self:Source("Characters",c)
 local name=raw and raw.guildName or c.guild
 return name and name~="" and name or nil,false
end
function P:ActiveGuildKeys()
 self:Refresh()
 if self.activeGuildRevision==self.revision and self.activeGuildKeys and self.activeGuildScopes then return self.activeGuildKeys end
 local keys,scopes={},{}
 for _,c in ipairs(self.records) do
  local name,confirmed=self:GuildName(c);if name and confirmed then
   keys[self:Key(name,c.realm,c.account)]=true
   scopes[c.account]=scopes[c.account] or {};scopes[c.account][c.realm]=true
  end
 end
 self.activeGuildKeys=keys;self.activeGuildScopes=scopes;self.activeGuildRevision=self.revision;return keys
end
function P:Guilds(filters,includeDeleted,scopes)
 local out,seen={},{};local module=self:Module("Containers")
 local accounts=scopes or self:Call("GetAccounts") or {Default=true}
 for account in pairs(accounts) do
  local realms=scopes and scopes[account] or self:Call("GetRealms",account) or {}
  if not scopes and account=="Default" then realms[GetRealmName()]=true end
  for realm in pairs(realms) do
   for name,key in pairs(self:Call("GetGuilds",realm,account) or {}) do
    if type(key)=="string" and not seen[key] then
     seen[key]=true;local c={key=key,name=name,realm=realm,account=account}
     c.data=module and module.Guilds and rawget(module.Guilds,key);c.faction=c.data and c.data.faction
     if self:Matches(c,filters) and (includeDeleted or not (self:DB().deletedGuilds or {})[key]) then
      out[#out+1]=c
     end
    end
   end
  end
 end
 table.sort(out,function(a,b) return a.key<b.key end);return out
end
-- The index needs only represented guilds; keep each producer bank read fresh.
function P:IndexGuilds()
 self:ActiveGuildKeys()
 return self:Guilds(nil,false,self.activeGuildScopes)
end
function P:ExcludeGuild(key,value)
 local d=self:DB();d.excludedGuilds=d.excludedGuilds or {};d.excludedGuilds[key]=value and true or nil
 self:Invalidate("guilds")
end
function P:DeleteGuild(key,deleteSource)
 local selected;for _,c in ipairs(self:Guilds(nil,true)) do if c.key==key then selected=c end end
 if not selected then return false,"Guild snapshot not found" end
 if deleteSource then
  if not DataStore or not DataStore.DeleteGuild then return false,"DataStore deletion unavailable" end
  local ok,err=pcall(DataStore.DeleteGuild,DataStore,selected.name,selected.realm,selected.account);if not ok then return false,tostring(err) end
 end
 local d=self:DB();d.deletedGuilds=d.deletedGuilds or {};d.deletedGuilds[key]=time();self:Invalidate("guilds");return true
end
function P:ClearAuctions(key,zone)
 local c=self:Get(key);if not c then return false,"Choose a local character" end
 if not DataStore or not DataStore.ClearAuctionEntries then return false,"DataStore_Auctions unavailable" end
 if zone~="Faction" and zone~="Neutral" and zone~="Both" then return false,"Choose Faction, Neutral or Both" end
 for _,kind in ipairs({"Auctions","Bids"}) do
  if zone=="Both" then self:Call("ClearAuctionEntries",key,kind,0);self:Call("ClearAuctionEntries",key,kind,1)
  else self:Call("ClearAuctionEntries",key,kind,zone=="Neutral" and 1 or 0) end
 end
 self:Invalidate(key);return true
end
