if not GRM335 or not GRM335.Enabled then return end
local G,P=GRM335,GRM335.Personal
local C={};G.PersonalCalendar=C
local function parts(value)
 local out={};for v in (tostring(value).."|"):gmatch("(.-)|") do out[#out+1]=v end;return out
end
function C:Days(year,month)
 if month==2 then return year%4==0 and (year%100~=0 or year%400==0) and 29 or 28 end
 return ({31,28,31,30,31,30,31,31,30,31,30,31})[month]
end
function C:Weekday(year,month,day)
 local t={0,3,2,5,0,3,5,1,4,6,2,4};if month<3 then year=year-1 end
 return (year+math.floor(year/4)-math.floor(year/100)+math.floor(year/400)+t[month]+day)%7+1
end
function C:Month(year,month,delta)
 local n=year*12+month-1+delta;return math.floor(n/12),n%12+1
end
function C:ServerOffset()
 if not CalendarGetDate or not GetGameTime then return 0,false end
 local _,m,d,y=CalendarGetDate();local h,min=GetGameTime()
 if type(y)~="number" or y<2000 or not m or not d or not h or not min then return 0,false end
 local current=time();local seconds=tonumber(date("%S",current)) or 0
 local offset=time({year=y,month=m,day=d,hour=h,min=min,sec=seconds})-current
 if math.abs(offset)>86400 then return 0,false end
 return offset,true
end
function C:Date(epoch,server)
 return date("%Y-%m-%d",epoch+(server and self:ServerOffset() or 0)),date("%H:%M",epoch+(server and self:ServerOffset() or 0))
end
function C:Events(key,group,filters)
 local out,seen={},{}
 local serverOffset,knownOffset=self:ServerOffset()
 local function add(c,kind,title,epoch,day,hour,detail,unique)
  local token=c.key..":"..kind..":"..tostring(unique or title)..":"..tostring(epoch or day)
  if seen[token] then seen[token].title=seen[token].title.." / "..title;return end
  local r={character=c.key,characterName=c.name,realm=c.realm,kind=kind,title=title,epoch=epoch,day=day,hour=hour,detail=detail,token=token};seen[token]=r;out[#out+1]=r
 end
 for _,c in ipairs(P:Characters(key,group,filters)) do
  local x=c.extra or {}
  for _,r in ipairs(x.lockouts or {}) do add(c,"Lockout",r.name,r.expires,nil,nil,"ID "..tostring(r.id).." · difficulty "..tostring(r.difficulty).." · size "..tostring(r.size).." · extended "..tostring(r.extended),r.id) end
  for name,value in pairs(x.SavedInstance or {}) do local f=parts(value);if tonumber(f[1]) and tonumber(f[2]) then add(c,"Lockout",name,tonumber(f[1])+tonumber(f[2]),nil,nil,"Legacy Altoholic snapshot") end end
  for _,value in ipairs(x.Calendar or {}) do local f=parts(value);if f[1] and f[1]:match("^%d%d%d%d%-%d%d%-%d%d$") then
   local y,m,d=f[1]:match("^(%d+)%-(%d+)%-(%d+)$");local h,min=tostring(f[2]):match("^(%d+):(%d+)$");local epoch
   if knownOffset and h then epoch=time({year=tonumber(y),month=tonumber(m),day=tonumber(d),hour=tonumber(h),min=tonumber(min),sec=0})-serverOffset end
   add(c,"Calendar",f[3] or "Calendar",epoch,f[1],f[2],"Native server calendar date · type "..tostring(f[4]).." · invite "..tostring(f[5]))
  end end
  for _,value in ipairs(x.Timers or {}) do local f=parts(value);if tonumber(f[2]) and tonumber(f[3]) then add(c,"Item timer",f[1],tonumber(f[2])+tonumber(f[3]),nil,nil,"Legacy observed item timer") end end
  for id,r in pairs(x.itemTimers or {}) do add(c,"Item timer",r.link or ("item:"..id),r.expires,nil,nil,"Native self-loot observation",id) end
  local crafts=P:Source("Crafts",c)
  for profession,raw in pairs(crafts and crafts.Professions or {}) do
   for _,value in ipairs(raw.Cooldowns or {}) do local f=parts(value);if tonumber(f[2]) and tonumber(f[3]) then
    local epoch=tonumber(f[2])+tonumber(f[3]);local shared=profession=="Alchemy" and f[1]:match("^Transmute")
    add(c,"Cooldown",f[1],epoch,nil,nil,profession.." · lastCheck "..f[3],shared and ("Alchemy transmute:"..math.floor(epoch/60)) or f[1])
   end end
  end
  local mail=P:Source("Mails",c)
  for _,r in ipairs(mail and mail.Mails or {}) do if r.lastCheck and r.daysLeft then add(c,"Mail expiry",r.subject or r.link or "Mail",r.lastCheck+r.daysLeft*86400,nil,nil,r.sender) end end
 end
 table.sort(out,function(a,b) return (a.day or tostring(a.epoch or ""))..a.token<(b.day or tostring(b.epoch or ""))..b.token end)
 return out
end
function C:LoadNative()
 if InCombatLockdown and InCombatLockdown() then return false,"Open the native calendar after combat" end
 if not _G.CalendarFrame and not LoadAddOn then return false,"Blizzard_Calendar unavailable" end
 if not _G.CalendarFrame and LoadAddOn then local ok=LoadAddOn("Blizzard_Calendar");if not ok then return false,"Blizzard_Calendar unavailable" end end
 P:CaptureExtra("CALENDAR_UPDATE_EVENT_LIST");return true
end
local tracked={[39878]=590400,[44717]=590400}
local function lootPattern(template)
 if not template then return end
 return "^"..template:gsub("%%s","\001"):gsub("%%d","\002"):gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])","%%%1"):gsub("\001","(.+)"):gsub("\002","(%%d+)").."$"
end
local frame=CreateFrame("Frame");frame:RegisterEvent("CHAT_MSG_LOOT")
C.lootFrame=frame
frame:SetScript("OnEvent",function(_,_,message)
 if type(message)~="string" then return end
 local own=false
 for _,template in ipairs({LOOT_ITEM_SELF or "",LOOT_ITEM_SELF_MULTIPLE or ""}) do if template~="" and message:match(lootPattern(template)) then own=true end end
 if not own then return end
 local id=tonumber(message:match("item:(%d+)"));if not tracked[id] then return end
 local c=P:Get(P:SelfKey());if not c then return end
 c.extra=c.extra or {};c.extra.itemTimers=c.extra.itemTimers or {};c.extra.itemTimers[id]={link=message:match("(|c%x+|Hitem:[^|]+|h.-|h|r)") or ("item:"..id),start=time(),expires=time()+tracked[id]}
 P:Invalidate(c.key)
end)
