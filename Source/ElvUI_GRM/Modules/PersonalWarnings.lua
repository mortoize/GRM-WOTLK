-- Local optional reminders. Threshold checks are scheduled, never driven by hover.
if not GRM335 or not GRM335.Enabled then return end
local G,P,C=GRM335,GRM335.Personal,GRM335.PersonalCalendar
local W={queue={},types={"Mail expiry","Cooldown","Lockout","Calendar","Item timer","Imported"}};G.PersonalWarnings=W
function W:Settings()
 local s=P:DB().settings;s.warnings=s.warnings or {enabled=false,thresholds={}}
 for _,kind in ipairs(self.types) do if s.warnings.thresholds[kind]==nil then s.warnings.thresholds[kind]=kind=="Mail expiry" and {72,24,1} or kind=="Calendar" and {24,1,0.25} or {1,0} end end
 return s.warnings
end
function W:SetThresholds(kind,text)
 local allowed=false;for _,name in ipairs(self.types) do if name==kind then allowed=true end end;if not allowed then return false end
 local values,seen={},{}
 for v in tostring(text or ""):gmatch("[^,%s]+") do local n=tonumber(v);if n and n>=0 and n<=8760 and not seen[n] then values[#values+1]=n;seen[n]=true end end
 table.sort(values,function(a,b) return a>b end);while #values>8 do table.remove(values) end
 self:Settings().thresholds[kind]=values;self:Schedule();return true
end
function W:Deliver(event,hours)
 local item={character=event.character,page=event.kind=="Mail expiry" and "mail" or "calendarboard",title=event.title,kind=event.kind,hours=hours}
 self.queue[#self.queue+1]=item;while #self.queue>30 do table.remove(self.queue,1) end
 self:Flush()
end
function W:Flush()
 if InCombatLockdown and InCombatLockdown() then return end
 for _,r in ipairs(self.queue) do
  local c=P:Get(r.character)
  G.Print((c and c.name or "?").." · "..r.kind..": "..r.title.." · "..string.format("%.2fh",r.hours))
 end
 self.last=self.queue;self.queue={}
end
function W:Check()
 local s=self:Settings();self.nextAt=nil
 if not s.enabled then return end
 local d=P:DB();d.warningSeen=d.warningSeen or {};local now=time()
 for _,r in ipairs(C:Events(nil,nil,s.scope)) do if r.epoch then
  local remain=r.epoch-now;local chosen
  for _,hours in ipairs(s.thresholds[r.kind] or {}) do
   local at=r.epoch-hours*3600;local token=r.token..":"..hours
   if now<at then self.nextAt=math.min(self.nextAt or at,at)
   elseif remain>=-300 and not d.warningSeen[token] then chosen={hours=hours,token=token} end
  end
  if chosen then
   -- Mark every threshold already passed; login never dumps several reminders for one event.
   for _,hours in ipairs(s.thresholds[r.kind] or {}) do if now>=r.epoch-hours*3600 then d.warningSeen[r.token..":"..hours]=now end end
   self:Deliver(r,remain/3600)
  end
 end end
 for token,at in pairs(d.warningSeen) do if now-at>45*86400 then d.warningSeen[token]=nil end end
end
function W:Schedule() self.pending=GetTime()+1;self.frame:Show() end
local frame=CreateFrame("Frame");W.frame=frame;frame:Hide()
frame:RegisterEvent("PLAYER_LOGIN");frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:SetScript("OnEvent",function(_,event) if event=="PLAYER_REGEN_ENABLED" then W:Flush() else W:Schedule() end end)
frame:SetScript("OnUpdate",function()
 local now=GetTime();if W.tick and now<W.tick then return end;W.tick=now+1
 if W.pending and now>=W.pending or W.nextAt and time()>=W.nextAt then W.pending=nil;W:Check() end
 if not W.pending and not W.nextAt then frame:Hide() end
end)
G.On("PERSONAL_UPDATED",function() if W:Settings().enabled then W:Schedule() end end)
