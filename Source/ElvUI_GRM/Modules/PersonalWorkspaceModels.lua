-- Screen-specific local models. No network, inspect request, or native write occurs here.
if not GRM335 or not GRM335.Enabled then return end
local G,P,V,I=GRM335,GRM335.Personal,GRM335.PersonalViews,GRM335.PersonalIndex
local M={};G.PersonalWorkspaceModels=M
local function T(a,b) return G.Translate(a,b) end
local function unknown() return T("Unknown","Ismeretlen") end
local function value(v) return v==nil and unknown() or tostring(v) end
local function copy(t) local r={};for k,v in pairs(t or {}) do r[k]=v end;return r end
local function yield(n) if n%64==0 and coroutine.running() then coroutine.yield() end end
local function add(v,cells,data)
 local r=data or {};r.cells=cells
 for i=1,#v.columns do cells[i]=value(cells[i]) end
 v.rows[#v.rows+1]=r;yield(#v.rows);return r
end
local function view(page,cols,widths,kind)
 return {page=page,title=V:PageName(page),columns=cols,widths=widths,rows={},kind=kind or "table"}
end
function M:Money(n) return tonumber(n) and string.format("%.2fg",n/10000) or unknown() end
function M:Duration(n)
 n=tonumber(n);if not n then return unknown() end
 return string.format(T("%dd %dh","%dn %dó"),math.floor(n/86400),math.floor(n/3600)%24)
end
function M:Class(c)
 local names={DEATHKNIGHT="Death Knight",PALADIN="Paladin",MAGE="Mage",PRIEST="Priest",DRUID="Druid",HUNTER="Hunter",WARLOCK="Warlock",WARRIOR="Warrior",ROGUE="Rogue",SHAMAN="Shaman"}
 return names[tostring(c.class):upper()] or c.class or unknown()
end
function M:Spec(c,group)
 local raw=P:Source("Talents",c);if not raw then return unknown(),"?/?/?",group or 1 end
 if not group and G.PersonalScores then local _,_,observed=G.PersonalScores:Get(c,tonumber(raw.ActiveTalents),raw.lastUpdate);group=observed end
 group=group or tonumber(raw.ActiveTalents) or 1
 local points={};for n in tostring(raw.PointsSpent or ""):gmatch("[^,]+") do points[#points+1]=tonumber(n) or 0 end
 local best,maximum=1,-1;local distribution={}
 for n=1,3 do local p=points[(group-1)*3+n];distribution[n]=p and tostring(p) or "?";if p and p>maximum then best,maximum=n,p end end
 local name=maximum>=0 and P:Call("GetTreeNameByID",raw.Class or c.class,best)
 return maximum==0 and T("Unspent","Nincs kiosztott pont") or name or unknown(),table.concat(distribution,"/"),group
end
function M:Score(c)
 local talents=P:Source("Talents",c)
 local observed,metric,active=G.PersonalScores:Get(c,tonumber(talents and talents.ActiveTalents),talents and talents.lastUpdate)
 local gs=observed and observed.value
 local text="GS: "..value(gs).." / GLS: "..value(metric and metric.value).."\n"..T("Build: ","Build: ")..active
 if observed then text=text.."\nGS · "..V.Stamp(observed.stamp).." · "..T("Last observed","Utoljára megfigyelt").." · "..(observed.source=="personal" and T("Own character","Saját karakter") or T("Guild archive","Guildarchívum")) end
 if metric then text=text.."\n"..value(metric.profile).." · v"..value(metric.version).." · "..V.Stamp(metric.stamp).."\nSnapshot: "..value(metric.snapshot)..(metric.partial and T(" · PARTIAL"," · RÉSZLEGES") or "")..(metric.staleModel and T(" · OLD MODEL"," · RÉGI MODELL") or "").." · "..T("Last observed","Utoljára megfigyelt").." · "..(metric.source=="personal" and T("Own character","Saját karakter") or T("Guild archive","Guildarchívum")) end
 return gs,metric,text
end
function M:Capacity(c)
 local raw=P:Source("Containers",c);local bags,free,bank,bfree=0,0,0,0
 local seen,bseen=false,false
 for name,r in pairs(raw and raw.Containers or {}) do
  local id=tonumber(tostring(name):match("Bag(%-?%d+)"));local size=tonumber(r.size);local n=tonumber(r.freeslots)
  if id and id>=0 and id<=4 and size and n then bags=bags+size;free=free+n;seen=true
  elseif id~=-2 and size and n then bank=bank+size;bfree=bfree+n;bseen=true end
 end
 return seen and (free.." / "..bags) or unknown(),bseen and (bfree.." / "..bank) or unknown(),seen and free,seen and bags
end
function M:Skills(c)
 local raw=P:Source("Skills",c);local primary=P:Call("GetPrimaryProfessions",c.key);local all={};local first={}
 for category,list in pairs(raw and raw.Skills or {}) do
  for name,rank in pairs(list) do
   local a,b=tostring(rank):match("^(%d+)|(%d+)");all[name]=a and (a.."/"..b) or tostring(rank)
   if category=="Professions" or primary and primary[name] then first[#first+1]=name end
  end
 end
 table.sort(first);return all,first,raw
end
function M:RecipeDetail(r)
 local id=r.spellID or r.link and tonumber(r.link:match("spell:(%d+)"));if not id then return r.detail end
 r.spellID=id
 local output,reagents
 self.recipeInfoCache=self.recipeInfoCache or {};self.recipeInfoOrder=self.recipeInfoOrder or {}
 local cached=self.recipeInfoCache[id]
 if cached then output,reagents=cached[1],cached[2] else
  output,reagents=P:Call("GetCraftInfo",id)
  if reagents then self.recipeInfoCache[id]={output,reagents};self.recipeInfoOrder[#self.recipeInfoOrder+1]=id;if #self.recipeInfoOrder>1024 then self.recipeInfoCache[table.remove(self.recipeInfoOrder,1)]=nil end end
 end
 local lines={r.detail or "",T("Output: ","Késztermék: ")..(output and (GetItemInfo(output) or ("item:"..output)) or unknown())}
 r.outputID=output;r.reagents={}
 for item,count in tostring(reagents or ""):gmatch("(%d+)x(%d+)") do
  item,count=tonumber(item),tonumber(count)
  local f=copy(G.PersonalUI and G.PersonalUI.filters);f.sources=copy(f.sources);f.sources.GuildBank=false
  local counts=I:Counts(item,f);local name=GetItemInfo(item) or ("item:"..item)
  local owned=counts and counts.total
  lines[#lines+1]=name..": "..count..T(" needed / known "," szükséges / ismert ")..value(owned)
  r.reagents[#r.reagents+1]={id=item,count=count,known=owned}
 end
 if not reagents then lines[#lines+1]=T("Reagents have not been supplied by a verified provider.","Az alapanyagokról nincs igazolt szolgáltatói adat.") end
 r.detail=table.concat(lines,"\n");return r.detail
end
function M:Summary(key,query,group,f)
 local v=view("summary",{T("Character / class","Karakter / class"),"Spec",T("Money","Pénz"),"XP / rested","Played","ilvl","GS / GLS",T("Free bags","Szabad táska"),T("Tasks","Teendők"),T("Last seen","Utoljára látta")},{174,110,90,145,90,65,110,94,100,135})
 local total,known,missing=0,0,0
 local deadlines={};for _,event in ipairs(G.PersonalCalendar:Events(key,group,f)) do if event.epoch and event.epoch>=time() and event.epoch<=time()+3*86400 then deadlines[event.character]=(deadlines[event.character] or 0)+1 end end
 for _,c in ipairs(P:Characters(key,group,f)) do
  local raw=P:Source("Characters",c) or {};local inventory=P:Source("Inventory",c) or {}
  local xp=unknown();local max=tonumber(raw.XPMax)
  if tonumber(c.level)==80 then xp=T("Max level","Max. szint")
  elseif max and max>0 and tonumber(raw.XP) then xp=string.format("%.1f%%",raw.XP/max*100).." / "..(tonumber(raw.RestXP) and string.format("%.1f%%",raw.RestXP/max*100) or "?") end
  local played=c.extra and c.extra.played;local spec,distribution=self:Spec(c)
  local ilvl=inventory.lastUpdate and (tonumber(inventory.averageItemLvl) or tonumber((P:Call("GetAverageItemLevel",c.key))))
  local gs,gls,scoreDetail=self:Score(c)
  local bags=self:Capacity(c)
  local at=c.lastLogin or raw.lastLogoutTimestamp or raw.lastUpdate
  if raw.money~=nil then total=total+raw.money;known=known+1 else missing=missing+1 end
  local detail={c.name.." / "..c.realm.." / "..c.account,self:Class(c).." / "..value(c.race or raw.englishRace).." / "..value(c.faction),T("Guild: ","Guild: ")..value(P:GuildName(c)),spec.." · "..distribution,T("Zone: ","Zóna: ")..value(raw.zone).." / "..value(raw.subZone),T("Level played: ","Szintidő: ")..self:Duration(played and played.level),T("Observed: ","Megfigyelve: ")..V.Stamp(raw.lastUpdate)}
  detail[#detail+1]=scoreDetail
  add(v,{c.name.."\n"..self:Class(c).." "..value(c.level).."\n"..c.realm,spec,self:Money(raw.money),xp,self:Duration(played and played.total or raw.played),ilvl and string.format("%.1f",ilvl),value(gs).." / "..value(gls and gls.value),bags,tostring(deadlines[c.key] or 0)..T(" observed"," ismert"),V.Stamp(at)},
   {character=c.key,jump="dashboard",detail=table.concat(detail,"\n"),sortValues={c.name,spec,raw.money or "?",raw.XP or "?",played and played.total or raw.played or "?",ilvl or "?",gs or "?",select(3,self:Capacity(c)) or "?",deadlines[c.key] or 0,at or 0}})
 end
 v.summary=T("Characters: ","Karakterek: ")..#v.rows.."    "..T("Known money: ","Ismert pénz: ")..self:Money(total).."    "..known..T(" known / "," ismert / ")..missing..T(" unknown"," ismeretlen")
 v.note=T("Click a character to open its dashboard. Totals use the current scope.","Kattintás a karakterlaphoz. Az összeg a jelenlegi hatókörre vonatkozik.")
 return v
end
function M:Dashboard(c)
 local v=view("dashboard",{},nil,"dashboard");v.title=c.name..T(" · character dashboard"," · karakterlap");v.cards={};v.hero={}
 local raw=P:Source("Characters",c) or {};local bags,bank=self:Capacity(c);local played=c.extra and c.extra.played
 local gear=P:Source("Inventory",c);local gs,gls=self:Score(c);local spec=self:Spec(c)
 v.hero={
  {label=self:Class(c).." · "..value(c.race or raw.englishRace).." · "..value(c.faction),value=c.name.." · "..value(c.level),text=value(raw.zone).." · "..value(P:GuildName(c)),jump="summary",character=c.key},
  {label=T("Money","Pénz"),value=self:Money(raw.money),text="Played: "..self:Duration(played and played.total or raw.played).." · "..T("level: ","szintidő: ")..self:Duration(played and played.level),jump="levelguide",character=c.key},
  {label=T("Equipment · observed: ","Felszerelés · megfigyelve: ")..V.Stamp(gear and gear.lastUpdate),value=value(gear and gear.lastUpdate and gear.averageItemLvl).." ilvl",text="GS "..value(gs).." · GLS "..value(gls and gls.value).." · "..spec,jump="charactersheet",character=c.key}}
 local function card(title) local r={title=title,lines={},character=c.key};v.cards[#v.cards+1]=r;return r end
 local function line(card,text,detail,jump,role) card.lines[#card.lines+1]={text=text,detail=detail,jump=jump,character=c.key,role=role} end
 local talents=P:Source("Talents",c);local t=card(T("Talent groups","Talentcsoportok"))
 for build=1,2 do local name,points=self:Spec(c,build);local active=talents and tonumber(talents.ActiveTalents)==build
  line(t,build.." · "..name.." · "..points,(active and T("ACTIVE","AKTÍV") or points=="?/?/?" and T("Not observed","Nincs megfigyelés") or T("Saved build","Mentett build")).." · "..V.Stamp(talents and talents.lastUpdate),"talentboard",active and "success" or "muted");t.lines[#t.lines].build=build
 end
 local all,primary=self:Skills(c);local skills=card(T("Professions","Szakmák"))
 for _,name in ipairs(primary) do line(skills,name.." · "..value(all[name]),nil,"recipes") end
 local secondary={};for _,name in ipairs({"Cooking","First Aid","Fishing","Riding"}) do if all[name] then secondary[#secondary+1]=name.." "..all[name] end end
 line(skills,#secondary>0 and table.concat(secondary," · ") or unknown(),nil,"skills","muted")
 local storage=card(T("Storage and deadlines","Tárolók és lejáratok"))
 line(storage,T("Bags: ","Táskák: ")..bags..T(" free"," szabad"),nil,"bags")
 line(storage,T("Bank: ","Bank: ")..bank..T(" free"," szabad"),nil,"bags")
 storage.lines[2].storageSource="Bank"
 local mail=P:Source("Mails",c);local native=c.extra and c.extra.mailSnapshot
 line(storage,T("Mailbox","Postaláda"),T("Observed: ","Megfigyelve: ")..V.Stamp(native and native.at or mail and mail.lastUpdate),"mail")
 local events=G.PersonalCalendar:Events(c.key);local nextEvent
 for _,event in ipairs(events) do if event.epoch and event.epoch>=time() and (not nextEvent or event.epoch<nextEvent.epoch) then nextEvent=event end end
 line(storage,nextEvent and (nextEvent.title.." · "..V.Stamp(nextEvent.epoch)) or T("Open observed cooldowns / lockouts","Megfigyelt cooldownok / raidmentések"),nil,"agenda")
 local progress=card(T("Progress","Haladás"));local reps=self:Reputation(c.key,nil,{})
 local reputation=reps.rows[1]
 line(progress,reputation and table.concat(reputation.cells," · ") or T("Reputations: unknown","Reputációk: ismeretlen"),nil,"reputation")
 local currencies=P:Source("Currencies",c)
 line(progress,T("Currency","Currency"),T("Observed: ","Megfigyelve: ")..V.Stamp(currencies and currencies.lastUpdate),"currency")
 local quests=P:Source("Quests",c)
 local questCount=0;for n=1,#(quests and quests.Quests or {}) do local header,link=P:Call("GetQuestLogInfo",c.key,n);if not header and link then questCount=questCount+1 end end
 line(progress,T("Quest log: ","Questnapló: ")..value(quests and questCount).." / 25",nil,"quests")
 local achievements=P:Source("Achievements",c);local complete=0;for _,done in pairs(achievements and achievements.Achievements or {}) do if done==true then complete=complete+1 end end
 line(progress,"Achievements: "..(achievements and (complete..T(" completed"," kész")) or unknown()),nil,"achievements")
 local health=card(T("Data freshness","Adatfrissesség"))
 for _,entry in ipairs({{"Inventory",T("Equipment","Felszerelés"),"charactersheet"},{"Containers",T("Bags / bank","Táskák / bank"),"bags"},{"Mails",T("Mailbox","Postaláda"),"mail"},{"Auctions",T("Auctions","Aukciók"),"auctions"}}) do
  local source=P:Source(entry[1],c);line(health,entry[2].." · "..V.Stamp(source and source.lastUpdate),nil,entry[3],"muted")
 end
 line(health,T("All data categories","Minden adatkör"),nil,"health")
 return v
end
function M:Professions(key,group,f)
 local v=view("skills",{T("Character","Karakter"),T("Primary 1","Primary 1"),T("Primary 2","Primary 2"),"Cooking","First Aid","Fishing","Riding",T("Observed","Megfigyelve")},{150,180,180,95,95,95,95,138})
 if not P:Module("Skills") then v.missing="DataStore_Skills" end
 for _,c in ipairs(P:Characters(key,group,f)) do
  local all,primary,raw=self:Skills(c)
  local a,b=primary[1],primary[2];local specialization={}
  local saved=c.extra and c.extra.professionSpecializations
  for id,spell in pairs(saved and saved.skills or {}) do local name=G.GuildProfiles.ProfessionName(id);if name then specialization[name]=tonumber(spell) and spell>0 and GetSpellInfo(spell) or spell==0 and T("No specialization","Nincs specializáció") or unknown() end end
  local details={c.name};for name,n in pairs(all) do details[#details+1]=name.." · "..n end;table.sort(details)
  add(v,{c.name,a and (a.."\n"..value(all[a])..(specialization[a] and (" · "..specialization[a]) or "")),b and (b.."\n"..value(all[b])..(specialization[b] and (" · "..specialization[b]) or "")),all.Cooking,all["First Aid"],all.Fishing,all.Riding,V.Stamp(raw and raw.lastUpdate)},
   {character=c.key,profession=a,detail=table.concat(details,"\n"),jump="recipes"})
 end;return v
end
function M:Reputation(key,group,f)
 local v=view("reputation",{"Faction","Standing",T("Progress / next rank","Haladás / következő rang")},{290,145,200},"reputation")
 if not P:Module("Reputations") then v.missing="DataStore_Reputations" end
 for _,c in ipairs(P:Characters(key,group,f)) do local raw=P:Source("Reputations",c)
  for faction,record in pairs(raw and raw.Factions or {}) do
   local a,b,n=tostring(record):match("^([^|]*)|([^|]*)|([^|]*)");a,b,n=tonumber(a),tonumber(b),tonumber(n)
   local progress=a and b and n and b>a and ((n-a).." / "..(b-a)) or unknown()
   local rank=P:Call("GetReputationInfo",c.key,faction)
   add(v,{faction,rank,progress},{character=c.key,percent=a and b and n and b>a and math.max(0,math.min(1,(n-a)/(b-a))),detail=c.name.."\n"..faction.."\n"..value(rank).."\n"..progress.."\n"..T("Remaining: ","Hiányzik: ")..(b and n and value(math.max(0,b-n)) or unknown()).."\n"..V.Stamp(raw.lastUpdate),jump="repguide"})
  end
 end;return v
end
function M:Stock(key,q,group,f)
 local v=view("stock",{T("Item","Tárgy"),T("Known own","Ismert saját"),T("Bag","Táska"),"Bank","Inbox","Equipped",T("Incoming / expired","Érkező / lejárt")},{270,110,90,90,90,95,145})
 if not I.ready and not I.hasSnapshot then v.indexState=I.state;v.error=I.lastError;return v end
 local options=copy(f);options.character=key;options.group=group
 local totals={}
 for _,r in ipairs(I:Find(q,options) or {}) do
  local t=totals[r.id] or {total=0,sources={},incoming=0,expired=0,owners={}};totals[r.id]=t
  if r.expires and r.expires<=time() then t.expired=t.expired+r.count
  elseif r.incoming then t.incoming=t.incoming+r.count
  else
   if r.source~="GuildBank" then t.total=t.total+r.count end
   t.sources[r.source]=(t.sources[r.source] or 0)+r.count
  end
  t.owners[#t.owners+1]=value(r.character and P:Get(r.character) and P:Get(r.character).name or r.name).." · "..r.location.." · "..r.count.." · "..V.Stamp(r.stamp)
 end
 for id,t in pairs(totals) do local meta=I:Metadata(id)
  add(v,{meta.name,t.total,t.sources.Bag or 0,t.sources.Bank or 0,t.sources.Mail or 0,t.sources.Equipped or 0,t.incoming.." / "..t.expired},{itemID=id,link="item:"..id,detail=meta.name.."\n"..table.concat(t.owners,"\n").."\nGuildbank: "..value(t.sources.GuildBank),jump="search"})
 end
 v.note=T("Known personal subtotal. Guild bank, incoming and expired observations are separate; unobserved storage can contain additional items.","Ismert személyes részösszeg. Guildbank, érkező és lejárt megfigyelések külön; a nem megfigyelt tárolókban további tárgyak lehetnek.")
 if not I.ready or I.state~="ready" then v.indexState=I.state;v.error=I.lastError;v.stale=true end
 return v
end
function M:Health(key,group,f)
 local v=view("health",{T("Character","Karakter"),T("Category","Adatkör"),T("State","Állapot"),T("Observed","Megfigyelve"),T("To refresh","Frissítéshez szükséges")},{135,180,155,145,280})
 local labels={Characters={"Character","Karakter"},Containers={"Bags / bank","Táskák / bank"},Inventory={"Equipment","Felszerelés"},Talents={"Talents / glyphs","Talent / glyph"},Stats={"Character stats","Karakterstatok"},Crafts={"Recipes","Receptek"},Skills={"Professions / skills","Szakmák / skillek"},Spells={"Spellbook","Spellbook"},Mails={"Mail","Levelek"},Auctions={"Auctions / bids","Aukciók / bids"},Currencies={"Currency","Currency"},Quests={"Quests / history","Questek / előzmény"},Reputations={"Reputations","Reputációk"},Achievements={"Achievements","Achievementek"},Pets={"Mounts / companions","Mount / companion"}}
 local jumps={Characters="dashboard",Containers="bags",Inventory="charactersheet",Talents="talentboard",Stats="charactersheet",Crafts="recipes",Skills="skills",Spells="spells",Mails="mail",Auctions="auctions",Currencies="currency",Quests="quests",Reputations="reputation",Achievements="achievements",Pets="pets"}
 for _,c in ipairs(P:Characters(key,group,f)) do
  for _,module in ipairs(P.modules) do
   local loaded=P:Module(module);local raw=P:Source(module,c);local at=raw and raw.lastUpdate
   local state=not loaded and T("Missing collector","Hiányzó adatgyűjtő") or not at and T("Not observed","Nincs megfigyelés") or time()-at>7*86400 and T("Old snapshot","Régi mentés") or T("Saved snapshot","Mentett adat")
   local step=module=="Containers" and T("Log in; open bank for bank data","Belépés; bankadathoz banknyitás") or module=="Crafts" and T("Log in and open profession","Belépés és szakmaablak megnyitása") or module=="Mails" and T("Log in and open mailbox","Belépés és postaláda megnyitása") or module=="Auctions" and T("Log in and open the AH","Belépés és AH megnyitása") or T("Log in on this character","Belépés ezzel a karakterrel")
   if not loaded then step=T("Enable the collector, then log in","Adatgyűjtő bekapcsolása, majd belépés") end
   add(v,{c.name,T(labels[module][1],labels[module][2]),state,V.Stamp(at),step},{character=c.key,jump=jumps[module],detail="DataStore_"..module.."\n"..state.."\n"..step})
  end
 end
 if I.lastError then v.note=T("Item index failed; other categories remain usable. ","A tárgyindex hibás; a többi adatkör használható. ")..I.lastError end
 return v
end
function M:CapacityTable(key,group,f)
 local v=view("capacity",{T("Character","Karakter"),T("Free bags / total","Szabad táska / összes"),T("Free bank / total","Szabad bank / összes"),"Keyring",T("Bank observed","Bank megfigyelése")},{150,190,190,120,165})
 if not P:Module("Containers") then v.missing="DataStore_Containers" end
 for _,c in ipairs(P:Characters(key,group,f)) do
  local bags,bank,free,size=self:Capacity(c);local raw=P:Source("Containers",c);local keys=raw and raw.Containers and raw.Containers["Bag-2"]
  local at=c.extra and c.extra.bankVisit;local details={c.name}
  for name,bag in pairs(raw and raw.Containers or {}) do
   details[#details+1]=name..": "..value(bag.freeslots).." / "..value(bag.size).." · "..T("type ","típus ")..value(bag.bagtype).." · "..V.Stamp(bag.lastUpdate or raw.lastUpdate)
   local id=tonumber(tostring(name):match("Bag(%-?%d+)"));if id and (id<0 and id~=-2 or id>4) and tonumber(bag.lastUpdate) then at=math.max(at or 0,bag.lastUpdate) end
  end
  add(v,{c.name,bags,bank,keys and (value(keys.freeslots).." / "..value(keys.size)) or unknown(),V.Stamp(at)},
   {character=c.key,jump="bags",detail=table.concat(details,"\n"),percent=size and size>0 and (1-free/size),sortValues={c.name,free or "?",select(2,self:Capacity(c)),keys and keys.freeslots or "?",at or 0}})
 end
 v.note=T("Free slots include their container types. Specialized slots are not general-purpose capacity; see the selected character's breakdown.","A szabad slotoknak tárolótípusa van. A speciális slot nem általános kapacitás; a kijelölt karakter bontása a részleteknél látszik.")
 return v
end
function M:Auctions(key,group,f)
 local v=view("auctions",{T("Item","Tárgy"),T("Character","Karakter"),T("Count","Darab"),"Bid / buyout",T("Unit price","Darabár"),T("Market / type","Piac / típus"),T("Observed","Megfigyelve")},{245,130,65,150,100,180,145})
 if not P:Module("Auctions") then v.missing="DataStore_Auctions" end
 for _,c in ipairs(P:Characters(key,group,f)) do local raw=P:Source("Auctions",c)
  for _,kind in ipairs({"Auctions","Bids"}) do for _,line in ipairs(raw and raw[kind] or {}) do
   local house,id,count,who,bid,buyout,remaining=tostring(line):match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
   id,count,bid,buyout=tonumber(id),tonumber(count),tonumber(bid),tonumber(buyout)
   if id and (not f.market or f.market=="" or f.market==house) and (not f.auctionKind or f.auctionKind=="" or f.auctionKind==kind) then
    local name=GetItemInfo(id) or ("item:"..id);local price=buyout and buyout>0 and buyout or bid
    add(v,{name,c.name,count,self:Money(bid).." / "..self:Money(buyout),price and count and count>0 and self:Money(price/count),kind.." / "..(house=="1" and "Neutral" or "Faction"),V.Stamp(raw.lastUpdate)},
     {character=c.key,itemID=id,link="item:"..id,detail=T("Saved price, not a live offer.\n","Mentett ár, nem élő ajánlat.\n")..T("Seller / bidder: ","Eladó / licitáló: ")..value(who).."\n"..T("Remaining category: ","Hátralévő kategória: ")..value(remaining),sortValues={name,c.name,count,buyout or bid or "?",price and count and count>0 and price/count or "?",house,raw.lastUpdate or 0}})
   end
  end end
 end;return v
end
function M:EquipmentMatrix(characters,f)
 local v=view("gearcompare",{T("Slot","Slot")},{130},"equipment_matrix")
 local rows={};local order={1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18,4,19}
 local names={"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet","Wrist","Hands","Finger 1","Finger 2","Trinket 1","Trinket 2","Back","Main Hand","Off Hand","Ranged / Relic","Tabard"}
 for _,c in ipairs(characters) do v.columns[#v.columns+1]=c.name;v.widths[#v.widths+1]=190 end
 for _,slot in ipairs(order) do
  if not f.equipmentSlot or tonumber(f.equipmentSlot)==slot then
   local r={cells={names[slot]},slot=slot,cellLinks={},cellCharacters={},cellDetails={}}
   for col,c in ipairs(characters) do
    local raw=P:Source("Inventory",c);local link=raw and raw.Inventory and raw.Inventory[slot]
    if type(link)=="number" then link="item:"..link end
    local name,_,_,ilvl;if link then name,_,_,ilvl=GetItemInfo(link) end
    r.cells[col+1]=link and (value(ilvl).."\n"..(name or link)) or raw and raw.lastUpdate and T("Empty","Üres") or unknown()
    r.cellLinks[col+1]=link;r.cellCharacters[col+1]=c.key
    r.cellDetails[col+1]=c.name.." / "..names[slot].."\n"..value(name or link).."\nilvl: "..value(ilvl).."\n"..V.Stamp(raw and raw.lastUpdate)
   end
   add(v,r.cells,r)
  end
 end
 return v
end
function M:Get(page,key,q,group,filters)
 local f=copy(filters);f.grouped=page=="recipes" and f.grouped==true or false;q=tostring(q or "")
 local v
 if page=="summary" then v=self:Summary(key,q,group,f)
 elseif page=="dashboard" then local c=key and P:Get(key);if c then return self:Dashboard(c) else v=view(page,{});v.chooseCharacter=true end
 elseif page=="skills" then v=self:Professions(key,group,f)
 elseif page=="capacity" then v=self:CapacityTable(key,group,f)
 elseif page=="health" then v=self:Health(key,group,f)
 elseif page=="auctions" then v=self:Auctions(key,group,f)
 elseif page=="reputation" then v=self:Reputation(key,group,f)
 elseif page=="stock" then return self:Stock(key,q,group,f)
 elseif page=="bags" then
  v=view(page,{},nil,"containers");v.characterScreen="storage";v.character=key and P:Get(key);v.allowAll=true;v.containerSlots,v.capacities,v.characterCount=G.PersonalContainers:BuildSlots(key,group,f,q)
  if not P:Module("Containers") then v.missing="DataStore_Containers" end
  return v
 elseif page=="guildbank" and key then
  local c=P:Get(key);local raw=c and P:Source("Characters",c);local guild=raw and raw.guildName or c and c.guild
  if not guild or guild=="" then
   v=view(page,{T("Guild bank","Guildbank")});v.emptyReason=T("This character's guild has not been observed. Choose All characters to browse saved guild-bank snapshots.","Ennek a karakternek nincs megfigyelt guildadata. Az Összes karakter a mentett guildbankok böngészésére vált.")
  else
   local bank=P:Key(guild,c.realm,c.account);local wanted=f.guild
   f.account=c.account;f.realm=c.realm;f.guild=bank
   v=V:Get(page,key,q,group,f)
   if wanted and wanted~="" and wanted~=bank then v.rows={};v.emptyReason=T("The selected guild-bank filter does not match this character's guild.","A guildbankszűrő nem egyezik a kiválasztott karakter guildjével.") end
  end
 else
  local matrix=page:find("compare",1,true)
  if matrix then
   local characters=P:Characters(key,group,f);local selected={}
   for _,c in ipairs(characters) do if key or not f.compare or not next(f.compare) or f.compare[c.key] then selected[#selected+1]=c end end
   local start=math.max(0,tonumber(f.characterOffset) or 0);f.compare={}
   local cohort={};for n=start+1,math.min(#selected,start+4) do f.compare[selected[n].key]=true;cohort[#cohort+1]=selected[n] end
   if #cohort==0 then v=view(page,{T("No matching characters","Nincs megfelelő karakter")})
   else v=page=="gearcompare" and self:EquipmentMatrix(cohort,f) or V:Get(page,key,q,group,f) end
   v.characterCount=#selected;v.characterOffset=start
   if page~="gearcompare" then for _,r in ipairs(v.rows) do
    r.cellCharacters={};r.cellDetails={}
    r.cellStates={}
    for n,c in ipairs(cohort) do
     local text=r.cells[n+1];r.cellStates[n+1]=text==T("Complete","Kész") and "success" or text==T("Partial","Részleges") and "warning" or text==T("Not started","Nem kezdte") and "muted" or nil
     r.cellCharacters[n+1]=c.key;r.cellDetails[n+1]=c.name.."\n"..value(r.cells[1]).."\n"..value(text);if page=="repcompare" then r.faction=r.cells[1] end
    end
   end end
  else v=V:Get(page,key,q,group,f);if page=="upgrades" and not key then v.chooseCharacter=true end end
  if page=="recipes" or page=="recipecompare" or page=="recipecatalog" then for _,r in ipairs(v.rows) do self:RecipeDetail(r) end end
  if page=="gear" then v.widths={130,310,120,110,145} end
  if page=="recipes" then v.widths={130,310,160,110,145} end
  if page=="mail" then v.widths={170,270,170,140,145} end
  if page=="agenda" then v.widths={130,270,155,155,260} end
 end
 if q~="" then
  local keep={};for _,r in ipairs(v.rows or {}) do if table.concat(r.cells," "):lower():find(q:lower(),1,true) then keep[#keep+1]=r end end;v.rows=keep
 end
 return v
end
