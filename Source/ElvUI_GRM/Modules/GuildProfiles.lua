local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end
local G,U,P=GRM335,GRM335.Util,GRM335.Personal
local E=ElvUI[1]
local C={prefix="GRMSELF1",incoming={},sequence=0,revision=0,lastRequests={},outboundLinks={},profileReplies={},received=0,rejected=0}
G.GuildProfiles=C
local skills={[164]=true,[165]=true,[171]=true,[182]=true,[186]=true,[197]=true,[202]=true,[333]=true,[393]=true,[755]=true,[773]=true}
local linkSkills={[129]=3273,[164]=2018,[165]=2108,[171]=2259,[185]=2550,[186]=2575,[197]=3908,[202]=4036,[333]=7411,[755]=25229,[773]=45357}
local gathering={[182]=2366,[393]=8613}
-- Passive specialization spells verified against the local original 3.3.5 Spell.dbc.
-- Most specific Blacksmithing branch wins; these are not talent-tree payloads.
local specializations={
 [164]={17039,17040,17041,9788,9787},[165]={10656,10658,10660},
 [171]={28672,28675,28677},[197]={26797,26798,26801},[202]={20219,20222},
}
local function professionSpec(skill)
 if not IsSpellKnown then return false end
 for _,spell in ipairs(specializations[skill] or {}) do if IsSpellKnown(spell) then return spell end end
 return 0
end
function C.ProfessionName(id) local spell=linkSkills[id] or gathering[id];return spell and GetSpellInfo(spell) end
local function validTrade(link,skill)
 if type(link)~="string" or #link>2048 then return false end
 local spell,rank,max=link:match("^|c%x%x%x%x%x%x%x%x|Htrade:(%d+):(%d+):(%d+):%x+:[A-Za-z0-9+/]+|h%[[^%[%]|]+%]|h|r$")
 return spell and tonumber(rank)<=450 and tonumber(max)<=450 and GetSpellInfo(tonumber(spell))==C.ProfessionName(skill)
end
local function integer(v,lo,hi) return type(v)=="number" and v==math.floor(v) and v>=lo and v<=hi end
local function array(value,size)
 if type(value)~="table" or #value~=size then return false end
 for k in pairs(value) do if not integer(k,1,size) then return false end end
 return true
end
local function T(en,hu) return G.Translate(en,hu) end
local function now() return time() end
local function member(name)
 return G.Permissions and G.Permissions.Member(name)
end
local function online(name)
 local key=G.Roster.ResolveCharacterKey(name);local record=key and G.Roster.GetRecord(key)
 return record and record.status=="member" and record.online==true,record,key
end
local function enabled() return G.Store.IsSyncEnabled() and P:DB().settings.shareProfile~=false end
local function scope() return G.Permissions.guildKey end
local function selfKey() return U.CharacterKey(UnitName("player"),GetRealmName()) end
function C:CanSend(packet)
 if packet.expires and packet.expires<GetTime() then return false end
 if packet.guildKey~=scope() or not G.Store.IsSyncEnabled() or not member(UnitName("player")) then return false end
 if packet.characterKind=="QUERY" then return packet.channel=="GUILD" and self.discoveryUntil and self.discoveryUntil>=GetTime() end
 if packet.characterKind=="PROFILE" then return enabled() and (not packet.target or online(packet.target)) end
 local isOnline=packet.target and online(packet.target)
 if not isOnline then return false end
 if packet.characterKind=="LINK" then
  local lease=self.outboundLinks[packet.characterToken]
  return lease and lease.expires>=GetTime() and lease.target==packet.target
 end
 local pending=self.pending
 return packet.characterKind=="REQUEST" and pending and pending.token==packet.characterToken and pending.target==packet.target and pending.expires>=GetTime()
end
function C:Queue(kind,id,text,channel,target,token)
 local total=math.ceil(#text/160)
 if total<1 or total>16 then return false,"Message too large" end
 local packets={}
 for index=1,total do
  local message=table.concat({kind,id,index,total,text:sub((index-1)*160+1,index*160)},"|")
  if #message>245 then return false,"Packet too large" end
  packets[#packets+1]={characterKind=kind=="P" and "PROFILE" or kind=="R" and "QUERY" or kind=="L" and "LINK" or "REQUEST",prefix=self.prefix,message=message,channel=channel,target=target,guildKey=scope(),characterToken=token,expires=GetTime()+(kind=="P" and 60 or 12)}
 end
 return G.Sync.QueueCharacterPackets(packets)
end
function C:BuildProfile()
 local raw=G.Profile.GetProfile(selfKey()) or {}
 local map={};local byName={}
 for id in pairs(skills) do local name=C.ProfessionName(id);if name then byName[name]=id end end
 if GetNumSkillLines and GetSkillLineInfo then
  for index=1,GetNumSkillLines() do
   local name,header,_,rank=GetSkillLineInfo(index)
   local id=byName[name]
   if not header and rank and rank>0 and id then map[#map+1]={id,rank,professionSpec(id)} end
  end
 end
 table.sort(map,function(a,b) return a[1]<b[1] end)
 while #map>2 do table.remove(map) end
 local report={v=1,c=UnitGUID("player") or "",r=1,a=raw.activeTalentGroup==2 and 2 or 1,s={raw.spec or "",raw.offSpec or ""},g={tonumber(raw.gearScore) or false,tonumber(raw.offGearScore) or false},l={false,"",false,""},p=map,t=0}
 report.o={tonumber(raw.specDetectedAt) or 0,tonumber(raw.offSpecDetectedAt) or 0,tonumber(raw.gearScoreDetectedAt) or 0,tonumber(raw.offGearScoreDetectedAt) or 0}
 if GetActiveTalentGroup then local active=GetActiveTalentGroup();if active==1 or active==2 then report.a=active end end
 for group=1,2 do
  local metric=G.Profile.GetStoredGearLensScore(selfKey(),group)
  if metric then report.l[(group-1)*2+1]=metric.value;report.l[(group-1)*2+2]=raw[group==1 and "gearLensMeta" or "offGearLensMeta"] or "" end
 end
 if report.g[1]==0 then report.g[1]=false end;if report.g[2]==0 then report.g[2]=false end
 return report
end
function C:Publish(target)
 if not enabled() or not scope() or not member(UnitName("player")) then return false end
 local report=self:BuildProfile();local digest=G.Json.Encode(report)
 local same=digest==self.lastDigest
 if same and not target then return true end
 if same then report=self.currentReport else self.revision=self.revision+1;report.r=self.revision;report.t=now() end
 local text=G.Json.Encode(report)
 if #text>512 then return false,"Profile exceeds 512-byte payload budget" end
 self.sequence=self.sequence+1
 local ok=self:Queue("P",tostring(self.sequence),text,target and "WHISPER" or "GUILD",target)
 if ok and not target then self.lastDigest=digest;self.currentReport=report end
 if ok then self.lastPayloadBytes=#text end
 return ok
end
function C:RequestProfiles()
 if not scope() or not G.Store.IsSyncEnabled() or not member(UnitName("player")) then return false end
 if self.lastDiscovery and GetTime()-self.lastDiscovery<60 then return false end
 self.sequence=self.sequence+1;self.discoveryUntil=GetTime()+30;self.lastDiscovery=GetTime();self.frame:Show()
 local ok=self:Queue("R",tostring(self.sequence),"1","GUILD")
 if ok then self.discoveredScope=scope() end
 return ok
end
function C:OnProfileQuery(sender,payload)
 if payload~="1" or not online(sender) or not enabled() then return false end
 local old=self.profileReplies[sender]
 if old and GetTime()-old<60 then return false end
 self.profileReplies[sender]=GetTime()
 return self:Publish(sender)
end
function C:AcceptProfile(sender,body)
 if type(body)~="table" then return false end
 local allowed={v=true,c=true,r=true,a=true,s=true,g=true,l=true,p=true,t=true,o=true}
 for field in pairs(body) do if not allowed[field] then return false end end
 if body.v~=1 or not integer(body.r,1,2147483647) then return false end
 if body.a~=1 and body.a~=2 then return false end
 if type(body.c)~="string" or #body.c>40 or not body.c:match("^[%w%-]+$") then return false end
 if not array(body.s,2) or not array(body.g,2) or not array(body.l,4) or type(body.p)~="table" or #body.p>2 or not array(body.p,#body.p) then return false end
 if not array(body.o,4) then return false end
 for _,stamp in ipairs(body.o) do if not integer(stamp,0,now()+300) then return false end end
 if type(body.t)~="number" or body.t<0 or body.t>now()+300 or body.t~=math.floor(body.t) then return false end
 local _,record,key=online(sender);if not record or not member(sender) then return false end
 for _,spec in ipairs(body.s) do
  if type(spec)~="string" or #spec>48 then return false end
  if spec~="" and (not G.SpecModel or not G.SpecModel.Id(record.classFile,spec) or G.SpecModel.Normalize(record.classFile,spec)~=spec) then return false end
 end
 for _,value in ipairs(body.g) do if value~=false and (type(value)~="number" or value<0 or value>10000 or value~=math.floor(value)) then return false end end
 local gls={scoreDataVersion=1}
 for group=1,2 do
  local value,meta=body.l[(group-1)*2+1],body.l[(group-1)*2+2]
  if type(meta)~="string" or #meta>96 then return false end
  if value~=false then gls[group==1 and "gearLensScore" or "offGearLensScore"]=value;gls[group==1 and "gearLensMeta" or "offGearLensMeta"]=meta elseif meta~="" then return false end
 end
 if not G.Profile.ValidateGearLensFields(gls) then return false end
 local seen={}
 for _,entry in ipairs(body.p) do
  if not array(entry,3) or not skills[entry[1]] or seen[entry[1]] or not integer(entry[2],0,450) then return false end
  if entry[3]~=false and entry[3]~=0 then local valid=false;for _,id in ipairs(specializations[entry[1]] or {}) do if id==entry[3] then valid=true end end;if not valid then return false end end
  seen[entry[1]]=true
 end
 local service=E.InspectData
 if not service or not service.SetReportedProfile then return false end
 local old=service:GetReportedProfile(key)
 if old and old.data.c==body.c and (old.data.t>body.t or old.data.t==body.t and old.data.r>=body.r) then return false end
 -- Store separately. This must never call SetMetric or synthesize raw gear.
 if not service:SetReportedProfile(key,body,sender) then return false end
 self.received=self.received+1;G.Emit("REPORTED_PROFILE",key);return true
end
function C:ClearLink()
 if self.pending then G.Sync.DropCharacterPackets("REQUEST",self.pending.token) end
 self.pending=nil;self.link=nil;self.linkOwner=nil
 for key in pairs(self.incoming) do if key:find(":L:",1,true) then self.incoming[key]=nil end end
 if self.linkLabel then self.linkLabel:SetText("") end
 if self.openLink then self.openLink:Disable() end
end
function C:RequestLink(target,skill)
 self:ClearLink()
 local isOnline=online(target)
 if not scope() or not isOnline or not member(target) or not linkSkills[skill] then return false,"Online guild character and a linkable profession required" end
 local clock=GetTime()
 if clock-(self.lastRequests[target] or -100)<5 then return false,"Please wait before requesting again" end
 self.lastRequests[target]=clock;self.sequence=self.sequence+1
 local token=tostring(self.sequence)
 self.pending={token=token,target=target,skill=skill,expires=clock+12,guildKey=scope()}
 self.frame:Show()
 local ok,err=self:Queue("Q",token,tostring(skill),"WHISPER",target,token)
 if not ok then self:ClearLink() end
 return ok,err
end
function C:OnRequest(sender,id,payload)
 if not online(sender) or not member(sender) then return false end
 local skill=tonumber(payload);if not linkSkills[skill] then return false end
 local clock=GetTime()
 self.lastAnswers=self.lastAnswers or {}
 if clock-(self.lastAnswers[sender] or -100)<5 then return false end
 self.lastAnswers[sender]=clock
 local name=GetSpellInfo(linkSkills[skill]);local link=name and select(2,GetSpellLink(name))
 if link and not validTrade(link,skill) then return false end
 local token=sender..":"..id
 self.outboundLinks[token]={target=sender,expires=clock+12}
 self.frame:Show()
 -- Native link text is transient. Do not route through DataStore's saving handler.
 return self:Queue("L",id,tostring(skill).."\t"..(link or ""),"WHISPER",sender,token)
end
function C:OnLink(sender,id,payload)
 local pending=self.pending
 if not pending or pending.token~=id or pending.target~=sender or pending.guildKey~=scope() or pending.expires<GetTime() or not online(sender) then return false end
 local skill,link=payload:match("^(%d+)\t(.*)$")
 if tonumber(skill)~=pending.skill then return false end
 if link=="" then self:ClearLink();if self.linkLabel then self.linkLabel:SetText(T("No native profession link is available. Ask the character to open the profession.","Nincs elérhető natív szakmalink. A karakter nyissa meg a szakmát.")) end;return true end
 if not validTrade(link,tonumber(skill)) then return false end
 self.pending=nil;self.link=link;self.linkOwner=sender;self.linkExpires=GetTime()+60
 if self.linkLabel then self.linkLabel:SetText(link) end;if self.openLink then self.openLink:Enable() end
 return true
end
function C:OnMessage(prefix,message,distribution,sender)
 if prefix~=self.prefix or type(message)~="string" or #message>245 or not G.Store.IsSyncEnabled() or not member(sender) or sender==UnitName("player") then return end
 self.frame:Show()
 local kind,id,index,total,payload=message:match("^([PQLR])|(%d+)|(%d+)|(%d+)|(.*)$")
 index,total=tonumber(index),tonumber(total)
 if not kind or #id>12 or not index or not total or index<1 or index>total or total>16 then self.rejected=self.rejected+1;return end
 if kind=="P" then
  if total>4 or distribution~="GUILD" and (distribution~="WHISPER" or not self.discoveryUntil or self.discoveryUntil<GetTime()) then return end
 elseif kind=="R" then if distribution~="GUILD" or total~=1 then return end
 elseif distribution~="WHISPER" then return end
 if kind=="L" and (not self.pending or self.pending.target~=sender or self.pending.token~=id) then return end
 local key=sender..":"..kind..":"..id;local session=self.incoming[key]
 if not session then
  local count=0;for _ in pairs(self.incoming) do count=count+1 end
  if count>=16 then return end
  session={chunks={},total=total,count=0,bytes=0,expires=GetTime()+12,guildKey=scope()};self.incoming[key]=session
 end
 if session.total~=total or session.guildKey~=scope() then self.incoming[key]=nil;return end
 if not session.chunks[index] then session.chunks[index]=payload;session.count=session.count+1;session.bytes=session.bytes+#payload end
 local limit=kind=="P" and 512 or 2100
 if session.bytes>limit then self.incoming[key]=nil;return end
 if session.count~=total then return end
 self.incoming[key]=nil;local data=table.concat(session.chunks)
 local ok=false
 if kind=="P" then local body=G.Json.Decode(data);ok=self:AcceptProfile(sender,body)
 elseif kind=="R" then ok=self:OnProfileQuery(sender,data)
 elseif kind=="Q" then ok=self:OnRequest(sender,id,data)
 elseif kind=="L" then ok=self:OnLink(sender,id,data) end
 if not ok then self.rejected=self.rejected+1 end
end
function C:OpenLinkWindow(target)
 self:ClearLink()
 if not self.window then
  local S=G.Style;local f=CreateFrame("Frame","GRM335ProfessionLink",UIParent);self.window=f;f:SetSize(510,260);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true);S:Frame(f)
  local function label(value,x,y,width) local t=f:CreateFontString(nil,"OVERLAY");t:SetPoint("TOPLEFT",x,y);t:SetWidth(width);t:SetJustifyH("LEFT");S:Font(t);t:SetText(value);return t end
  label(T("Online profession link · not saved","Online szakmalink · nincs mentés"),15,-15,470)
  local function edit(x,width) local e=CreateFrame("EditBox",nil,f,"InputBoxTemplate");e:SetSize(width,26);e:SetPoint("TOPLEFT",x,-50);e:SetAutoFocus(false);S:Control(e);return e end
  self.target=edit(15,270);self.skill=edit(300,190);self.skill:SetText(__m("Engineering"))
  self.target:SetScript("OnTextChanged",function() C:ClearLink() end);self.skill:SetScript("OnTextChanged",function() C:ClearLink() end)
  self.linkLabel=label("",15,-100,475);self.linkLabel:SetHeight(75)
  local function button(value,x,y,width,func) local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate");b:SetSize(width,26);b:SetPoint("TOPLEFT",x,y);b:SetText(value);S:Control(b);b:SetScript("OnClick",func);return b end
  button(T("Request link","Szakmalink kérése"),15,-195,180,function()
   local skillText=C.skill:GetText();local skill=tonumber(skillText)
   if not skill then for id,spellID in pairs(linkSkills) do local name=GetSpellInfo(spellID);if name and name:lower()==skillText:lower() then skill=id end end end
   local ok,err=C:RequestLink(U.Trim(C.target:GetText()),skill)
   C.linkLabel:SetText(ok and T("Waiting for the online character...","Válaszra vár az online karaktertől...") or tostring(err))
  end)
  self.openLink=button(T("Open profession","Szakma megnyitása"),205,-195,170,function()
   if C.link then local token=C.link:match("|H([^|]+)|h");if token and SetItemRef then SetItemRef(token,C.link,"LeftButton") end end
  end);self.openLink:Disable()
  button(T("Close","Bezárás"),385,-195,105,function() f:Hide() end)
  f:SetScript("OnHide",function() C:ClearLink();C.incoming={} end)
  table.insert(UISpecialFrames,"GRM335ProfessionLink")
 end
 self.target:SetText(target or UnitName("target") or "");self.window:Show()
end
local frame=CreateFrame("Frame")
C.frame=frame;frame:Hide()
function C:SchedulePublish(delay) self.publishAt=GetTime()+(delay or 5);frame:Show() end
frame:RegisterEvent("CHAT_MSG_ADDON");frame:RegisterEvent("PLAYER_GUILD_UPDATE");frame:RegisterEvent("PLAYER_ENTERING_WORLD");frame:RegisterEvent("SKILL_LINES_CHANGED");frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent",function(_,event,...)
 if event=="PLAYER_GUILD_UPDATE" then local unit=...;if unit and unit~="player" then return end end
 if event=="CHAT_MSG_ADDON" then C:OnMessage(...)
 elseif event=="PLAYER_LOGOUT" then C:ClearLink();G.Sync.DropCharacterPackets();C.incoming={};C.outboundLinks={};C.publishAt=nil;frame:Hide()
 elseif event=="PLAYER_GUILD_UPDATE" then C:ClearLink();G.Sync.DropCharacterPackets();C.incoming={};C.outboundLinks={};C.lastDigest=nil;C.discoveryUntil=nil;C.lastDiscovery=nil;C.discoveredScope=nil;C.profileReplies={};C:SchedulePublish(10)
 else C:SchedulePublish(10) end
end)
local elapsed=0
frame:SetScript("OnUpdate",function(_,delta)
 elapsed=elapsed+delta;if elapsed<0.25 then return end;elapsed=0
 local clock=GetTime()
 if C.publishAt and clock>=C.publishAt then C.publishAt=nil;C:Publish();if C.discoveredScope~=scope() then C:RequestProfiles() end end
 if C.pending and C.pending.expires<clock then C:ClearLink();if C.linkLabel then C.linkLabel:SetText(T("Request timed out.","A kérés lejárt.")) end end
 if C.link and (C.linkExpires<clock or not online(C.linkOwner)) then C:ClearLink() end
 for key,s in pairs(C.incoming) do if s.expires<clock or s.guildKey~=scope() then C.incoming[key]=nil end end
 for key,s in pairs(C.outboundLinks) do if s.expires<clock then G.Sync.DropCharacterPackets("LINK",key);C.outboundLinks[key]=nil end end
 if not C.publishAt and not C.pending and not C.link and not next(C.incoming) and not next(C.outboundLinks) then frame:Hide() end
end)
G.On("PROFILE_UPDATED",function(key) if key==selfKey() then C:SchedulePublish(5) end end)
G.On("ROSTER_UPDATED",function() if C.discoveredScope~=scope() then C:SchedulePublish(5) end end)
G.On("REPORTED_PROFILE",function() if G.UI and G.UI.ScheduleRefresh then G.UI.ScheduleRefresh("ROSTER") end end)
if RegisterAddonMessagePrefix then pcall(RegisterAddonMessagePrefix,C.prefix) end
