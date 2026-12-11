-- Extra local collectors for information the original DataStore flattens or omits.
if not GRM335 or not GRM335.Enabled then return end
local G,P=GRM335,GRM335.Personal
local N={};G.PersonalNative=N
local function current()
 local c=P:Get(P:SelfKey());if not c then return end
 c.extra=c.extra or {};return c,c.extra
end
function N:BodyEnabled()
 local s=P:DB().settings
 if s.mailBody==nil then s.mailBody=P:Call("GetOption","DataStore_Mails","ScanMailBody")==1 end
 return s.mailBody==true
end
function N:SetMailBody(value)
 P:DB().settings.mailBody=value==true
 P:Call("SetOption","DataStore_Mails","ScanMailBody",value and 1 or 0)
end
function N:ReadMail()
 if not self.mailOpen or not GetInboxNumItems or not GetInboxHeaderInfo then return end
 local c,x=current();if not c then return end
 local n,total=GetInboxNumItems();local mails={}
 for i=1,n do
  local _,icon,sender,subject,money,cod,days,attachments,read,returned,text=GetInboxHeaderInfo(i)
  if sender or subject then
   local m={sender=sender,subject=subject,money=money,cod=cod,read=read,returned=returned,hasText=text,icon=icon,lastCheck=time(),expires=days and time()+days*86400,attachments={}}
   for slot=1,12 do
    local name,texture,count=GetInboxItem(i,slot);local link=GetInboxItemLink(i,slot)
    if name or link then m.attachments[#m.attachments+1]={slot=slot,link=link,count=count or 1,icon=texture,name=name} end
   end
   if self:BodyEnabled() and GetInboxText then m.body=GetInboxText(i);m.bodyRead=true end
   mails[#mails+1]=m
  end
 end
 x.mailSnapshot={at=time(),total=total or n,loaded=n,mails=mails}
 local pending={};local used={};local signatures={}
 local function signature(m)
  local parts={tostring(m.sender or ""),tostring(m.subject or ""),tostring(m.money or 0),tostring(m.cod or 0)}
  for _,a in ipairs(m.attachments or {}) do parts[#parts+1]=tostring(a.link and a.link:match("item:(%d+)")).."x"..tostring(a.count or 1) end
  return table.concat(parts,"|")
 end
 for _,incoming in ipairs(x.incoming or {}) do
  local matched,wanted=false,nil
  for index,m in ipairs(mails) do if not used[index] then
   wanted=wanted or signature(incoming);signatures[index]=signatures[index] or signature(m)
   if wanted==signatures[index] then used[index]=true;matched=true;break end
  end end
  if not matched and (not incoming.expires or incoming.expires>time()) then pending[#pending+1]=incoming end
 end
 x.incoming=pending
 P:Invalidate(c.key)
end
function N:Compose(recipient,subject,body)
 local c=P:Get(P:SelfKey());if not c then return end
 recipient=tostring(recipient or ""):match("^%s*(.-)%s*$")
 local target
 for _,r in ipairs(P:Refresh()) do
  if r.key~=c.key and r.realm==c.realm and r.faction==c.faction and r.name:lower()==recipient:lower() then target=r;break end
 end
 if not target then self.pending=nil;return end
 local m={target=target.key,sender=c.name,subject=subject or "",lastCheck=time(),expires=time()+30*86400,money=GetSendMailMoney and GetSendMailMoney() or 0,cod=GetSendMailCOD and GetSendMailCOD() or 0,attachments={}}
 if self:BodyEnabled() then m.body=body;m.bodyRead=true end
 for slot=1,12 do
  local name,icon,count=GetSendMailItem(slot);local link=GetSendMailItemLink(slot)
  if name or link then m.attachments[#m.attachments+1]={slot=slot,name=name,icon=icon,count=count or 1,link=link} end
 end
 self.pending=m
end
function N:MailSent(success)
 local m=self.pending;self.pending=nil;if not success or not m then return end
 local target=P:Get(m.target);if not target then return end
 target.extra=target.extra or {};local x=target.extra;x.incoming=x.incoming or {}
 m.target=nil;m.unconfirmed=true;x.incoming[#x.incoming+1]=m
 -- Bound observations; this is a local delivery cache, never proof of delivery.
 while #x.incoming>200 do table.remove(x.incoming,1) end
 P:Invalidate(target.key)
end
function N:Recipients(prefix)
 local self=P:Get(P:SelfKey());local out={};prefix=tostring(prefix or ""):lower()
 for _,c in ipairs(P:Refresh()) do
  if self and c.realm==self.realm and c.faction==self.faction and c.name:lower():sub(1,#prefix)==prefix then out[#out+1]=c.name end
 end
 table.sort(out);return out
end
function N:CaptureBank(event)
 if event~="BANKFRAME_OPENED" and event~="GUILDBANKFRAME_OPENED" and event~="GUILDBANK_UPDATE_MONEY" and event~="GUILDBANK_UPDATE_TABS" then return end
 local c,x=current();if not c then return end
 if event=="BANKFRAME_OPENED" then x.bankVisit=time();P:Invalidate(c.key,true,"Calendar") end
 local guild=GetGuildInfo("player");if not guild then return end
 local key=P:Key(guild,c.realm,c.account);local d=P:DB();d.bankVisits=d.bankVisits or {}
 local r=d.bankVisits[key] or {tabs={}};d.bankVisits[key]=r
 if event=="GUILDBANK_UPDATE_MONEY" or event=="GUILDBANKFRAME_OPENED" then
  r.money=GetGuildBankMoney and GetGuildBankMoney();r.moneyAt=time()
 end
 if event=="GUILDBANKFRAME_OPENED" then r.visit=time();r.visitedBy=c.name end
 if GetNumGuildBankTabs and GetGuildBankTabInfo then
  for i=1,GetNumGuildBankTabs() do local name,icon,view,deposit=GetGuildBankTabInfo(i);r.tabs[i]={name=name,icon=icon,view=view,deposit=deposit,at=time()} end
 end
 P:Invalidate("guilds")
end
function N:QueryHistory()
 if InCombatLockdown and InCombatLockdown() then return false,"After combat" end
 if not QueryQuestsCompleted then return false,"Quest history API unavailable" end
 QueryQuestsCompleted();self.historyPending=true;return true
end
function N:ReadCraftOutputs()
 if not GetNumTradeSkills or not GetTradeSkillRecipeLink or IsTradeSkillLinked and IsTradeSkillLinked() then return end
 local c,x=current();if not c then return end
 x.craftOutputs=x.craftOutputs or {}
 for index=1,GetNumTradeSkills() do
  local link=GetTradeSkillRecipeLink(index);local id=link and tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
  if id and GetTradeSkillNumMade then local low,high=GetTradeSkillNumMade(index);if low and high then x.craftOutputs[id]={min=low,max=high,at=time()} end end
 end
 P:Invalidate(c.key,true,"Crafts")
end
function N:ReadReputationCategories(silent)
 if not GetNumFactions or not GetFactionInfo then return end
 local c,x=current();if not c then return end
 x.reputationCategories=x.reputationCategories or {factions={}};local saved=x.reputationCategories
 saved.factions=saved.factions or {};local category;local changed=false
 for index=1,GetNumFactions() do
  local name,_,_,_,_,_,_,_,header,_,hasRep=GetFactionInfo(index)
  if header then category=name end
  if name and (not header or hasRep) and category and saved.factions[name]~=category then saved.factions[name]=category;changed=true end
 end
 if changed then saved.at=time();if not silent then P:Invalidate(c.key,true,"Reputations") end end
end
function N:InstallHooks()
 if not hooksecurefunc then return end
 if SendMail and not self.sendHooked then hooksecurefunc("SendMail",function(recipient,subject,body) N:Compose(recipient,subject,body) end);self.sendHooked=true end
 if SendMailNameEditBox and SendMailNameEditBox.HookScript and not self.recipientHooked then
  self.recipientHooked=true
  SendMailNameEditBox:HookScript("OnTabPressed",function(box)
   local names=N:Recipients(box:GetText());if #names==1 then box:SetText(names[1]);box:HighlightText() end
  end)
 end
end
function N:ObserveProfessionSpecs()
 local c,x=current();local profiles=G.GuildProfiles
 if not c or not profiles or not profiles.BuildProfile then return end
 local report=profiles:BuildProfile();x.professionSpecializations={at=time(),skills={}}
 for _,profession in ipairs(report.p or {}) do x.professionSpecializations.skills[profession[1]]=profession[3] end
 P:Invalidate(c.key,true,"Calendar")
end
local frame=CreateFrame("Frame");N.frame=frame
for _,e in ipairs({"PLAYER_LOGIN","ADDON_LOADED","TIME_PLAYED_MSG","PLAYER_LEVEL_UP","PLAYER_LOGOUT","MAIL_SHOW","MAIL_INBOX_UPDATE","MAIL_CLOSED","MAIL_SEND_SUCCESS","MAIL_FAILED","BANKFRAME_OPENED","GUILDBANKFRAME_OPENED","GUILDBANK_UPDATE_MONEY","GUILDBANK_UPDATE_TABS","QUEST_QUERY_COMPLETE","TRADE_SKILL_UPDATE","SKILL_LINES_CHANGED"}) do pcall(frame.RegisterEvent,frame,e) end
frame:SetScript("OnEvent",function(_,event,a,b)
 if event=="PLAYER_LOGIN" or event=="ADDON_LOADED" then N:InstallHooks();if event=="PLAYER_LOGIN" then N:ObserveProfessionSpecs();N:ReadReputationCategories() end
 elseif event=="SKILL_LINES_CHANGED" then N:ObserveProfessionSpecs()
 elseif event=="MAIL_SHOW" then N.mailOpen=true;N:ReadMail()
 elseif event=="MAIL_INBOX_UPDATE" then N:ReadMail()
 elseif event=="MAIL_CLOSED" then N.mailOpen=false;N.pending=nil
 elseif event=="MAIL_SEND_SUCCESS" then N:MailSent(true)
 elseif event=="MAIL_FAILED" then N:MailSent(false)
 elseif event=="TIME_PLAYED_MSG" then local c,x=current();if c then x.played={total=a,level=b,at=time()};P:Invalidate(c.key,true,"Calendar") end
 elseif event=="PLAYER_LEVEL_UP" then local c,x=current();if c then x.played={level=0,at=time()};P:Invalidate(c.key,true,"Calendar") end
 elseif event=="PLAYER_LOGOUT" then local c,x=current();if c then x.logout=time();x.zone=GetRealZoneText and GetRealZoneText();x.subZone=GetSubZoneText and GetSubZoneText() end
 elseif event=="QUEST_QUERY_COMPLETE" then local c,x=current();if c then x.historyQuery={at=time(),build=select(2,GetBuildInfo())};P:Invalidate(c.key,true,"Calendar") end;N.historyPending=nil
 elseif event=="TRADE_SKILL_UPDATE" then N.craftAt=GetTime()+.3;frame:Show()
 else N:CaptureBank(event) end
end)
frame:Hide()
frame:SetScript("OnUpdate",function()
 if N.craftAt and GetTime()<N.craftAt then return end
 if N.craftAt then N.craftAt=nil;N:ReadCraftOutputs() end;frame:Hide()
end)
