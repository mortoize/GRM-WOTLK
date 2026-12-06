if not GRM335 or not GRM335.Enabled then return end
local G,P=GRM335,GRM335.Personal
local V={}
G.PersonalViews=V
local function T(en,hu) return G.Translate and G.Translate(en,hu) or en end
local function text(v) if v==nil then return "—" end return tostring(v) end
local function fields(s,separator)
 local out={};for value in (tostring(s or "")..separator):gmatch("(.-)"..separator) do out[#out+1]=value end
 return out
end
local function stamp(n) n=tonumber(n);return n and n>0 and date("%Y-%m-%d %H:%M",n) or T("Unknown","Ismeretlen") end
V.Stamp=stamp
local function item(id,link)
 if type(link)=="number" then id=link;link=nil end
 if link then return (GetItemInfo and GetItemInfo(link)) or link,link end
 if not id then return T("Unknown","Ismeretlen") end
 return (GetItemInfo and GetItemInfo(id)) or ("item:"..id),"item:"..id
end
local function spell(id) return (GetSpellInfo and GetSpellInfo(id)) or ("spell:"..tostring(id)) end
local function add(view,c,cells,link,detail,at,source)
 for i=1,(view.columns and #view.columns or 5) do cells[i]=text(cells[i]) end
 view.rows[#view.rows+1]={cells=cells,character=c and c.key,link=link,detail=detail,stamp=at,source=source}
 if coroutine.running() and #view.rows%128==0 then coroutine.yield() end
end
local function characters(key,group,filters)
 if P.Characters then return P:Characters(key,group,filters) end
 local result={};for _,c in ipairs(P:Refresh()) do
  if (not key or c.key==key) and (not group or group=="" or c.group==group) then result[#result+1]=c end
 end;return result
end
V.Pages={
 {"summary","Overview","Összesítő"},{"bags","Bags / bank / keyring","Táskák / bank / keyring"},
 {"capacity","Container capacity","Tárolók foglaltsága"},{"gear","Equipment","Felszerelés"},
 {"stats","Character stats","Karakterstatok"},{"talents","Talents / glyphs","Talent / glyph"},
 {"skills","Skills / spells","Skills / spellek"},{"recipes","Professions / recipes","Szakmák / receptek"},
 {"reputation","Reputations","Reputációk"},{"repcompare","Reputation comparison","Reputáció-összevetés"},
 {"currency","Currencies","Currency"},{"quests","Quest log / history","Questnapló / előzmény"},
 {"achievements","Achievements","Achievementek"},{"pets","Mounts / companions","Mountok / companionök"},
 {"mail","Mail","Levelek"},{"auctions","Auctions / bids","Aukciók / bids"},
 {"agenda","Activity / cooldowns","Aktivitás / cooldownok"},{"calendar","Calendar / lockouts","Naptár / raidmentések"},
 {"friends","Friends","Friends"},{"guildbank","Own guild bank snapshots","Saját guildbank-mentések"},
 {"search","Item search","Tárgykereső"},{"health","Data / characters","Adatok / karakterek"},
}
function V:PageName(key) for _,v in ipairs(self.Pages) do if v[1]==key then return T(v[2],v[3]) end end return key end
function V:ItemRows(key,group,filters)
 local view={rows={}}
 for _,c in ipairs(characters(key,group,filters)) do
  local s=P:Source("Containers",c)
  for bagName,bag in pairs(s and s.Containers or {}) do
   local bagID=tonumber(tostring(bagName):match("Bag(%-?%d+)"))
   local location=bagID==-2 and "Keyring" or bagID and bagID>=0 and bagID<=4 and "Bag" or "Bank"
   for slot,id in pairs(bag.ids or {}) do
    local name,link=item(id,bag.links and bag.links[slot])
    local count=bag.counts and bag.counts[slot] or 1
    add(view,c,{name,c.name,location,count,stamp(bag.lastUpdate or (s and s.lastUpdate))},link,nil,bag.lastUpdate or (s and s.lastUpdate),location)
   end
  end
  s=P:Source("Inventory",c)
  for slot,link in pairs(s and s.Inventory or {}) do local name,full=item(nil,link);add(view,c,{name,c.name,"Equipped "..slot,1,stamp(s.lastUpdate)},full,nil,s.lastUpdate,"Equipped") end
  s=P:Source("Mails",c)
  for _,list in ipairs({"Mails","MailCache"}) do
   for _,m in ipairs(s and s[list] or {}) do if m.link then
    local name,link=item(nil,m.link)
    local expires=(m.lastCheck or 0)+(m.daysLeft or 0)*86400
    add(view,c,{name,c.name,list=="MailCache" and T("Mail: incoming / unconfirmed","Levél: érkező / nem igazolt") or "Mail",m.count or 1,stamp(m.lastCheck)},link,expires>0 and (T("Expiry: ","Lejárat: ")..stamp(expires)) or nil,m.lastCheck,"Mail")
    if m.lastCheck and m.lastCheck>0 and m.daysLeft then view.rows[#view.rows].expires=expires end
   end end
  end
  s=P:Source("Auctions",c)
  for _,entry in ipairs(s and s.Auctions or {}) do
   local f=fields(entry,"|");local name,link=item(tonumber(f[2]))
   add(view,c,{name,c.name,f[1]=="1" and "Neutral AH" or "AH",tonumber(f[3]) or 1,stamp(s.lastUpdate)},link,nil,s.lastUpdate,"AH")
   if s.lastUpdate and s.lastUpdate>0 then view.rows[#view.rows].expires=s.lastUpdate+(({1800,7200,43200,172800})[tonumber(f[7])] or 172800) end
  end
 end
 return view.rows
end
local requirements={bags="Containers",capacity="Containers",gear="Inventory",stats="Stats",talents="Talents",skills="Skills",recipes="Crafts",reputation="Reputations",repcompare="Reputations",currency="Currencies",quests="Quests",achievements="Achievements",pets="Pets",mail="Mails",auctions="Auctions",guildbank="Containers"}
function V:Get(page,key,query,group,filters)
 local cols={T("Character","Karakter"),T("Name","Név"),T("Value","Érték"),T("Context","Környezet"),T("Observed","Megfigyelve")}
 local view={rows={},columns=cols,title=self:PageName(page),note=T("Local saved data. Opening a view does not send addon messages.","Helyi mentett adatok. A nézet megnyitása nem küld addonüzenetet.")}
 local chars=characters(key,group,filters)
 local required=requirements[page]
 if required and not P:Module(required) then view.missing="DataStore_"..required;return view end
 if page=="search" or page=="bags" then
  view.columns={T("Item","Tárgy"),T("Character","Karakter"),T("Location","Hely"),T("Count","Darab"),T("Observed","Megfigyelve")}
  for _,r in ipairs(self:ItemRows(key,group,filters)) do if page=="search" or r.source=="Bag" or r.source=="Bank" or r.source=="Keyring" then view.rows[#view.rows+1]=r end end
 elseif page=="repcompare" then
  if filters and filters.compare and next(filters.compare) then local wanted={};for _,c in ipairs(chars) do if filters.compare[c.key] then wanted[#wanted+1]=c end end;chars=wanted end
  local selected={};for i=1,math.min(4,#chars) do selected[i]=chars[i] end
  view.columns={"Faction"};local factions={}
  for _,c in ipairs(selected) do view.columns[#view.columns+1]=c.name;local s=P:Source("Reputations",c);for faction in pairs(s and s.Factions or {}) do factions[faction]=true end end
  for faction in pairs(factions) do
   local cells={faction}
   for _,c in ipairs(selected) do
    local s=P:Source("Reputations",c);local raw=s and s.Factions and rawget(s.Factions,faction)
    if raw then local f=fields(raw,"|");cells[#cells+1]=text(P:Call("GetReputationInfo",c.key,faction)).." "..text(tonumber(f[3]) and tonumber(f[1]) and tonumber(f[3])-tonumber(f[1])).." / "..text(tonumber(f[2]) and tonumber(f[1]) and tonumber(f[2])-tonumber(f[1]))
    else cells[#cells+1]=T("Unknown","Ismeretlen") end
   end
   add(view,nil,cells)
  end
  view.note=T("Up to four local characters. Choose one character to see its complete faction list.","Legfeljebb négy saját karakter. Egy karakter kiválasztásával a teljes factionlista látható.")
 else
  for _,c in ipairs(chars) do
   local s=required and P:Source(required,c)
   local at=s and s.lastUpdate
   if page=="summary" then
    s=P:Source("Characters",c) or {};view.columns={T("Character / realm","Karakter / realm"),"Class / level",T("Money","Pénz"),"XP / rested",T("Last login / data","Belépés / adat")}
    add(view,c,{c.name.." / "..c.realm,text(c.class).." "..text(c.level),s.money and string.format("%.2fg",s.money/10000),s.XP and (s.XP.." / "..text(s.XPMax).." · rest "..text(s.RestXP)),stamp(c.lastLogin or s.lastUpdate)},nil,T("Played: ","Played: ")..text(s.played).."s\n"..text(s.zone).." / "..text(s.subZone))
   elseif page=="reputation" and s then
    view.columns={T("Character","Karakter"),"Faction","Standing",T("Progress / next rank","Progress / következő rang"),T("Observed","Megfigyelve")}
    for faction,raw in pairs(s.Factions or {}) do
     local f=fields(raw,"|");local bottom,top,earned=tonumber(f[1]),tonumber(f[2]),tonumber(f[3])
     local rank=P:Call("GetReputationInfo",c.key,faction)
     add(view,c,{c.name,faction,rank,bottom and top and earned and ((earned-bottom).." / "..(top-bottom)),stamp(at)},nil,bottom and top and earned and (T("Remaining: ","Hiányzik: ")..math.max(0,top-earned)),at)
    end
   elseif page=="capacity" and s then
    for name,bag in pairs(s.Containers or {}) do add(view,c,{c.name,name,text(bag.freeslots).." / "..text(bag.size),bag.link or bag.bagtype,stamp(bag.lastUpdate or at)},bag.link) end
   elseif page=="gear" and s then
    for slot,link in pairs(s.Inventory or {}) do local name,full=item(nil,link);local ilvl=GetItemInfo and select(4,GetItemInfo(link));add(view,c,{c.name,name,"Slot "..slot,ilvl and ("ilvl "..ilvl) or T("Unknown ilvl","Ismeretlen ilvl"),stamp(at)},full,nil,at) end
   elseif page=="stats" and s then
    for category,value in pairs(s.Stats or {}) do add(view,c,{c.name,category,tostring(value):gsub("|"," / "),T("Saved stats","Mentett statok"),stamp(at)}) end
   elseif page=="skills" then
    s=P:Source("Skills",c)
    for category,skills in pairs(s and s.Skills or {}) do for skill,value in pairs(skills) do add(view,c,{c.name,skill,tostring(value):gsub("|"," / "),category,stamp(s.lastUpdate)}) end end
    local spells=P:Source("Spells",c)
    for school,list in pairs(spells and spells.Spells or {}) do for _,value in ipairs(list) do local f=fields(value,"|");local id=tonumber(f[1]);if id then add(view,c,{c.name,spell(id),f[2],school,stamp(spells.lastUpdate)},"spell:"..id) end end end
   elseif page=="talents" and s then
    for tree,ranks in pairs(s.TalentTrees or {}) do
     local treeName,build=tree:match("^(.*)|(%d+)$")
     for index,rank in pairs(ranks) do if tonumber(rank) and rank>0 then
      local id,name,_,tier,column,max=P:Call("GetTalentInfo",s.Class,treeName,index)
      add(view,c,{c.name,name or (tree.." #"..index),rank.." / "..text(max),"Spec "..text(build).." · "..text(treeName)..(tonumber(build)==s.ActiveTalents and " [ACTIVE]" or ""),stamp(at)},id and ("talent:"..id..":"..(rank-1)),"Tier "..text(tier).." / "..text(column))
     end end
    end
    for index,raw in pairs(s.Glyphs or {}) do local f=fields(raw,"|");local id=tonumber(f[3]);add(view,c,{c.name,id and id>0 and spell(id) or T("Empty / locked glyph","Üres / zárt glyph"),f[2]=="1" and "Major" or f[2]=="2" and "Minor" or T("Unknown type","Ismeretlen típus"),"Spec "..(index>6 and "2" or "1"),stamp(at)},id and id>0 and ("spell:"..id)) end
   elseif page=="recipes" and s then
    for profession,raw in pairs(s.Professions or {}) do
     for index,line in ipairs(raw.Crafts or {}) do
      local f=fields(line,"|");local id=tonumber(f[2]);if f[1]~="0" and id then
       local itemID,reagents=P:Call("GetCraftInfo",id)
       local color=({["1"]="Orange",["2"]="Yellow",["3"]="Green",["4"]="Grey"})[f[1]] or ""
       add(view,c,{c.name,spell(id),profession,color,stamp(at)},"spell:"..id,T("Known recipe","Ismert recipe").."\n"..text(reagents)..(itemID and ("\nitem:"..itemID) or ""),at)
      end
     end
    end
   elseif page=="currency" and s then
    for i=1,#(s.Currencies or {}) do local header,name,count,id=P:Call("GetCurrencyInfo",c.key,i);if not header then add(view,c,{c.name,name,count,"Currency",stamp(at)},id and ("item:"..id)) end end
   elseif page=="quests" and s then
    for i=1,#(s.Quests or {}) do
     local header,link,tag,size,money,complete=P:Call("GetQuestLogInfo",c.key,i)
     if not header and link then add(view,c,{c.name,link,complete==1 and T("Complete","Kész") or T("Active","Aktív"),text(tag).." / "..text(size),stamp(at)},link,"Reward money: "..text(money)) end
    end
    for id,complete in pairs(s.History or {}) do if complete then add(view,c,{c.name,"quest:"..id,T("Completed history","Completed előzmény"),"build "..text(s.HistoryBuild),stamp(s.HistoryLastUpdate)},"quest:"..id..":80") end end
   elseif page=="achievements" and s then
    for id,value in pairs(s.Achievements or {}) do
     local name=GetAchievementInfo and select(2,GetAchievementInfo(id))
     local detail={};if GetAchievementNumCriteria and GetAchievementCriteriaInfo then
      for n=1,GetAchievementNumCriteria(id) do local label,_,_,_,required=GetAchievementCriteriaInfo(id,n);local _,done,amount=P:Call("GetCriteriaInfo",c.key,id,n);detail[#detail+1]=text(label)..": "..(done and "OK" or text(amount).." / "..text(required)) end
     end
     add(view,c,{c.name,name or ("achievement:"..id),value==true and T("Complete","Kész") or T("Partial","Részleges"),s.CompletionDates and s.CompletionDates[id],stamp(at)},P:Call("GetAchievementLink",c.key,id),table.concat(detail,"\n"))
    end
   elseif page=="pets" and s then
    for _,kind in ipairs({"MOUNT","CRITTER"}) do for _,raw in ipairs(s[kind] or {}) do local f=fields(raw,"|");add(view,c,{c.name,f[2],kind,f[3],stamp(at)},f[3] and ("spell:"..f[3])) end end
   elseif page=="mail" and s then
    for _,list in ipairs({"Mails","MailCache"}) do for _,m in ipairs(s[list] or {}) do
     local name,link=item(nil,m.link);if not m.link then name=m.subject or T("Money / text","Pénz / szöveg") end
     local expires=(m.lastCheck or 0)+(m.daysLeft or 0)*86400
     add(view,c,{c.name,name,m.count or (m.money and string.format("%.2fg",m.money/10000)),m.sender,stamp(expires)},link,text(m.subject).."\n"..text(m.text).."\n"..(list=="MailCache" and T("Incoming / unconfirmed","Érkező / nem igazolt") or "Mail")..(m.returned and "\nReturned" or ""),m.lastCheck)
    end end
   elseif page=="auctions" and s then
    for _,list in ipairs({"Auctions","Bids"}) do for _,raw in ipairs(s[list] or {}) do
     local f=fields(raw,"|");local name,link=item(tonumber(f[2]));add(view,c,{c.name,name,f[3],list..(f[1]=="1" and " · Neutral AH" or " · Faction AH"),stamp(at)},link,"Bid / buyout: "..text(f[5]).." / "..text(f[6]).."\nTime category: "..text(f[7]))
    end end
   elseif page=="agenda" or page=="calendar" then
    local x=c.extra or {};for _,entry in ipairs(x.lockouts or {}) do add(view,c,{c.name,entry.name,"Lockout",text(entry.size).." / "..text(entry.difficulty),stamp(entry.expires)}) end
    for id,raw in pairs(x.SavedInstance or {}) do local f=fields(raw,"|");local expires=tonumber(f[1]) and tonumber(f[2]) and tonumber(f[1])+tonumber(f[2]);add(view,c,{c.name,id,"Legacy lockout",nil,stamp(expires)}) end
    for _,raw in ipairs(x.Calendar or {}) do local f=fields(raw,"|");add(view,c,{c.name,f[3],"Calendar",f[1],f[2]}) end
    for _,raw in ipairs(x.Timers or {}) do local f=fields(raw,"|");local expires=tonumber(f[2]) and tonumber(f[3]) and tonumber(f[2])+tonumber(f[3]);add(view,c,{c.name,f[1],"Item timer",nil,stamp(expires)}) end
    local crafts=P:Source("Crafts",c)
    for name,prof in pairs(crafts and crafts.Professions or {}) do for _,raw in ipairs(prof.Cooldowns or {}) do local f=fields(raw,"|");local expires=tonumber(f[2]) and tonumber(f[3]) and tonumber(f[2])+tonumber(f[3]);add(view,c,{c.name,f[1],name,"Cooldown",stamp(expires)}) end end
    if page=="agenda" then
     local mail=P:Source("Mails",c);for _,m in ipairs(mail and mail.Mails or {}) do local expires=(m.lastCheck or 0)+(m.daysLeft or 0)*86400;if expires>0 and expires-time()<3*86400 then add(view,c,{c.name,m.subject or m.link or "Mail",T("Mail expiry","Levél lejárata"),nil,stamp(expires)},m.link) end end
    end
   elseif page=="friends" then for _,name in ipairs(c.extra and c.extra.Friends or {}) do add(view,c,{c.name,name,"Friends",T("Local snapshot","Helyi mentés"),stamp(c.lastLogin)}) end
   elseif page=="health" then
    for _,module in ipairs(P.modules) do local raw=P:Source(module,c);local condition=module=="Containers" and T("Open bank to refresh bank","Bank frissítéséhez banknyitás") or module=="Mails" and T("Open mailbox","Mailbox megnyitása") or module=="Crafts" and T("Open profession","Szakmalap megnyitása") or T("Native character event","Natív karakteresemény");add(view,c,{c.name,"DataStore_"..module,raw and T("Saved","Mentett") or T("Unknown / missing","Ismeretlen / hiányzó"),condition,stamp(raw and raw.lastUpdate)}) end
   end
  end
 end
 if page=="guildbank" then
  local module=P:Module("Containers");local core=P:Call("GetGuilds") or {}
  for guild,keyGuild in pairs(core) do
   local raw=module and module.Guilds and rawget(module.Guilds,keyGuild)
   for tab,bag in pairs(raw and raw.Tabs or {}) do
    for slot,id in pairs(bag.ids or {}) do local name,link=item(id,bag.links and bag.links[slot]);add(view,nil,{guild,name,bag.counts and bag.counts[slot] or 1,text(bag.name or tab)..":"..slot,stamp(bag.ClientTime or bag.lastUpdate)},link) end
   end
  end
 end
 query=string.lower(tostring(query or ""));local filtered={}
 for _,row in ipairs(view.rows) do
  local joined=table.concat(row.cells," "):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
  if query=="" or string.find(string.lower(joined),query,1,true) then filtered[#filtered+1]=row end
 end
 view.rows=filtered
 table.sort(view.rows,function(a,b) return table.concat(a.cells," ")<table.concat(b.cells," ") end)
 return view
end
