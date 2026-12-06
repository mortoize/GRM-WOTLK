-- Local own-character score history. InspectData/GearLens remain the producers;
-- this archive does not inspect, calculate, publish, or write a guild profile.
if not GRM335 or not GRM335.Enabled then return end
local G,P,E=GRM335,GRM335.Personal,ElvUI[1]
local S={};G.PersonalScores=S
local function number(v,maximum)
 return type(v)=="number" and v==v and v>=0 and v<=maximum and v==math.floor(v)
end
local function metric(m)
 if type(m)~="table" or not number(m.value,100000000) or not number(m.version,1000000) or m.version==0
  or not number(m.stamp,1000000000000) or m.stamp==0 or type(m.profile)~="string" or #m.profile>32
  or type(m.snapshot)~="string" or #m.snapshot>64 then return end
 if m.signature~=nil and (type(m.signature)~="string" or #m.signature>4096) then return end
 return {value=m.value,version=m.version,stamp=m.stamp,profile=m.profile,snapshot=m.snapshot,
  signature=m.signature,partial=m.partial==true}
end
local function history(c)
 local h=c and c.scores
 if type(c and c.guid)=="string" and c.guid~="" and type(h)=="table" and h.version==1 and h.guid==c.guid and type(h.builds)=="table" then return h end
end
local function build(h,group) return h and (h.builds[group] or h.builds[tostring(group)]) end
local function equal(a,b)
 if not a or not b then return a==b end
 for _,k in ipairs({"value","version","stamp","profile","snapshot","signature","partial"}) do if a[k]~=b[k] then return false end end
 return true
end
local function newer(old,new)
 if new and (not old or new.stamp>old.stamp or new.stamp==old.stamp and new.version>old.version) then return new end
 return old
end
function S:Capture()
 local I=E.InspectData
 if not I or not I.GetScores or not I.GetCharacter then return false end
 local key=P:SelfKey();local c=P:DB().characters[key]
 if not c or not P:Ownership(c) or c.guid~=UnitGUID("player") then return false end
 local r,state=I:GetCharacter("player")
 if not r or state~="U" or r.guid~=c.guid or r.class~=c.class then return false end
 local pair,pairState=I:GetScores("player");local group=pair and pair.activeGroup
 if not pair or pairState~="U" or (group~=1 and group~=2) or group~=r.activeGroup then return false end
 local fingerprint=I:Fingerprint(r)
 if pair.snapshot~=fingerprint then return false end
 local gs,gls=metric(pair.gearScore),metric(pair.gearLensScore)
 if gs and (gs.snapshot~=fingerprint or gs.profile~=c.class or gs.version~=1 or gs.signature~="GearScoreLite-3x04") then gs=nil end
 if gls and (gls.snapshot~=fingerprint or gls.stamp~=r.stamp) then gls=nil end
 if gs and gs.stamp~=r.stamp then gs=nil end
 local evaluated=gls and E.GearLens and E.GearLens.byID and E.GearLens.byID[gls.profile]
 if evaluated and evaluated.class~=c.class then gls=nil end
 if not gs and not gls then return false end
 local h=history(c)
 if not h then h={version=1,guid=c.guid,builds={}};c.scores=h end
 local old=build(h,group);local current=type(old)=="table" and old or {}
 local changed=false
 for kind,m in pairs({gs=gs,gls=gls}) do
  local previous=metric(current[kind])
  if m and (not previous or m.stamp>previous.stamp or m.stamp==previous.stamp and m.version>=previous.version) and not equal(previous,m) then
   current[kind]=m;changed=true
  end
 end
 if changed then h.builds[group]=current;h.builds[tostring(group)]=nil end
 local stamp=math.max(gs and gs.stamp or 0,gls and gls.stamp or 0)
 if stamp>=(tonumber(h.stamp) or 0) and (h.activeGroup~=group or h.stamp~=stamp) then h.activeGroup=group;h.stamp=stamp;changed=true end
 if changed then P:Invalidate(key,true,"Scores") end
 return changed
end
function P:CaptureScores() return S:Capture() end

-- Read already stored guild history by exact realm/name for verified own
-- characters, without switching the managed guild or mutating old profiles.
local function profiles(c)
 local out={};local key=G.Util.CharacterKey(c.name,c.realm)
 for _,guild in pairs(type(GRM335DB)=="table" and GRM335DB.guilds or {}) do
  if type(guild)=="table" and type(guild.realm)=="string" and G.Util.NormalizeRealm(guild.realm)==G.Util.NormalizeRealm(c.realm) then
   local p=guild.profiles and guild.profiles[key];local r=guild.roster and guild.roster[key]
   if type(p)=="table" and (not p.classFile or p.classFile==c.class) and (not r or not r.guid or not c.guid or r.guid==c.guid) then out[#out+1]=p end
  end
 end
 return out
end
local function legacy(p,group)
 local prefix=group==2 and "off" or ""
 local value=p[prefix=="" and "gearLensScore" or "offGearLensScore"]
 local text=p[prefix=="" and "gearLensMeta" or "offGearLensMeta"]
 local gls
 if type(text)=="string" and #text<=96 then
  local version,profile,stamp,snapshot,partial=text:match("^(%d+);([%w_]+);(%d+);(%d+);([01])$")
  if version then gls=metric({value=value,version=tonumber(version),profile=profile,stamp=tonumber(stamp),snapshot=snapshot,partial=partial=="1"}) end
 end
 local gs=p[group==2 and "offGearScore" or "gearScore"]
 local at=tonumber(p[group==2 and "offGearScoreDetectedAt" or "gearScoreDetectedAt"])
 at=at and at>0 and at or tonumber(p[group==2 and "offCapturedAt" or "capturedAt"])
 if not number(gs,100000000) or gs<=0 or not number(at,1000000000000) or at==0 then gs=nil end
 return gs and {value=gs,version=1,stamp=at,profile=p.classFile or "",snapshot="",source="guildArchive"},gls
end
function S:Get(c,group,talentStamp)
 if not c or not P:Ownership(c) then return nil,nil,group or 1 end
 local h=history(c);local archived=profiles(c);local latest,latestGroup=0,1
 for _,p in ipairs(archived) do
  if (tonumber(p.capturedAt) or 0)>latest then latest=p.capturedAt;latestGroup=p.activeTalentGroup==2 and 2 or 1 end
 end
 if h and (tonumber(h.stamp) or 0)>=latest then latest=tonumber(h.stamp) or 0;latestGroup=h.activeGroup==2 and 2 or 1 end
 if group~=1 and group~=2 or talentStamp~=nil and latest>(tonumber(talentStamp) or 0) then group=latestGroup end
 group=group==2 and 2 or 1
 local b=build(h,group);local gs,gls
 if type(b)=="table" then gs=metric(b.gs);gls=metric(b.gls) end
 if gs then gs.source="personal" end;if gls then gls.source="personal" end
 for _,p in ipairs(archived) do
  local oldGS,oldGLS=legacy(p,group);if oldGLS then oldGLS.source="guildArchive" end
  gs=newer(gs,oldGS);gls=newer(gls,oldGLS)
 end
 if gls then
  local lens=E.GearLens
  if lens and lens.CharacterMetricCompatibility then
   local current,reason=lens:CharacterMetricCompatibility(gls);gls.staleModel=not current;gls.compatibility=reason
  else gls.staleModel=lens and gls.version~=lens.characterFormulaVersion or false end
  gls.state="C"
 end
 return gs,gls,group
end
function S:Initialize()
 local I=E.InspectData
 if I and I.RegisterCallback and self.service~=I then
  self.service=I
  I:RegisterCallback(self,function(_,event,guid)
   if (event=="UPDATE" or event=="PROFESSIONS" or event=="METRIC") and guid==UnitGUID("player") then S:Capture() end
  end)
 end
end
S:Initialize()
G.On("GUILD_CONTEXT_CHANGED",function() P:Invalidate(nil,true,"Scores") end)
