if not GRM335 or not GRM335.Enabled then return end
local G,P,V,I=GRM335,GRM335.Personal,GRM335.PersonalViews,GRM335.PersonalIndex
local oldGet=V.Get
local function T(a,b) return G.Translate(a,b) end
local function title(spell) return GetSpellInfo(spell) or ("spell:"..spell) end
local function stamp(t) return V.Stamp(t) end
local extras={
 {"stock","Stock totals","Készletösszesítő"},{"recipecompare","Recipe knowledge","Receptismeret"},
 {"craftplan","Craft inputs","Craft alapanyagok"},{"gearcompare","Equipment comparison","Felszerelés-összevetés"},
 {"questcompare","Quest comparison","Quest-összevetés"},{"achievementcompare","Achievement comparison","Achievement-összevetés"},
 {"petcompare","Mount / companion comparison","Mount / companion összevetés"},{"currencycompare","Currency comparison","Currency összevetés"},
 {"repguide","Reputation goals","Reputációcélok"},{"skillguide","Profession skill-up reference","Szakma skill-up referencia"},
}
local handlers={}
for _,p in ipairs(extras) do V.Pages[#V.Pages+1]=p end
local function result(page,columns)
 return {title=V:PageName(page),columns=columns,rows={},note=T("Local saved data; unknown is not a confirmed absence.","Helyi mentett adat; az ismeretlen nem igazolt hiány.")}
end
local function add(v,cells,r)
 local row=r or {};row.cells=cells
 for i=1,#v.columns do cells[i]=cells[i]==nil and "?" or tostring(cells[i]) end
 v.rows[#v.rows+1]=row;if coroutine.running() and #v.rows%32==0 then coroutine.yield() end
end
local function selected(key,group,f,limit)
 local chars=P:Characters(key,group,f)
 if f and f.compare and next(f.compare) then local keep={};for _,c in ipairs(chars) do if f.compare[c.key] then keep[#keep+1]=c end end;chars=keep end
 while #chars>(limit or 4) do table.remove(chars) end
 return chars
end
local function matrix(page,chars,first)
 local columns={first};for _,c in ipairs(chars) do columns[#columns+1]=c.name end
 return result(page,columns)
end
local function matchesQuery(row,q)
 return q=="" or table.concat(row.cells," "):lower():find(q,1,true)
end
function handlers.summary(page,key,q,group,f)
 local v=result(page,{T("Character / realm","Karakter / realm"),"Class / race / level",T("Money","Pénz"),"XP / rested",T("Last seen","Utoljára látta")})
 local money,known,unknown=0,0,0;local format=P:DB().settings.xpDisplay or "percent"
 for _,c in ipairs(P:Characters(key,group,f)) do
  local raw=P:Source("Characters",c) or {};local xp="?";local max=tonumber(raw.XPMax)
  if c.level==80 then xp="Max level"
  elseif max and max>0 and raw.XP~=nil then
   if format=="levels" then xp=string.format("%.2f level",raw.XP/max).." · rest "..(raw.RestXP and string.format("%.2f",raw.RestXP/max) or "?")
   elseif format=="raw" then xp=raw.XP.."/"..max.." · rest "..tostring(raw.RestXP or "?")
   else xp=string.format("%.1f%%",raw.XP/max*100).." · rest "..(raw.RestXP and string.format("%.1f%%",raw.RestXP/max*100) or "?") end
  end
  if raw.money~=nil then money=money+raw.money;known=known+1 else unknown=unknown+1 end
  local detail=table.concat({"Faction: "..tostring(c.faction or "?"),"Guild: "..tostring(raw.guildName or "?"),"Played: "..tostring(raw.played or "?").."s","Zone: "..tostring(raw.zone or "?").." / "..tostring(raw.subZone or "?"),"Logout: "..stamp(raw.lastLogoutTimestamp),"Data: "..stamp(raw.lastUpdate)},"\n")
  add(v,{c.name.." / "..c.realm,tostring(c.class or "?").." / "..tostring(c.race or "?").." / "..tostring(c.level or "?"),raw.money and string.format("%.2fg",raw.money/10000),xp,stamp(c.lastLogin or raw.lastLogoutTimestamp or raw.lastUpdate)},{character=c.key,detail=detail,sortValues={c.name,c.class or "?",raw.money or "?",raw.XP or "?",c.lastLogin or raw.lastUpdate or 0}})
 end
 add(v,{T("KNOWN TOTAL","ISMERT ÖSSZEG"),known..T(" known / "," ismert / ")..unknown..T(" unknown"," ismeretlen"),string.format("%.2fg",money/10000),"",""},{pinned=true})
 v.note=T("Subtotal uses the selected character/account/realm/faction scope; unknown balances are not zero.","A részösszeg a kiválasztott karakter/account/realm/faction hatóköré; az ismeretlen pénz nem nulla.");return v
end
function handlers.stats(page,key,q,group,f)
 local v=result(page,{T("Character","Karakter"),T("Stat","Stat"),T("Value","Érték"),T("Category","Kategória"),T("Observed","Megfigyelve")})
 local labels={Base={"Strength","Agility","Stamina","Intellect","Spirit","Armor"},Resistances={"Holy","Fire","Nature","Frost","Shadow","Arcane"},
  Melee={"Damage","Speed","Attack Power","Hit rating","Crit chance","Expertise"},Ranged={"Damage","Speed","Attack Power","Hit rating","Crit chance"},
  Spell={"Spell Damage","Healing","Hit rating","Crit chance","Haste rating","Mana regen / 5s"},Defense={"Armor","Defense","Dodge","Parry","Block","Resilience"},
  PVP={"Honorable kills","Dishonorable kills","Arena points","Honor points"},MaxPower={"Power type","Maximum power"},HealthMax={"Maximum health"}}
 for _,c in ipairs(P:Characters(key,group,f)) do local raw=P:Source("Stats",c)
  for category,value in pairs(raw and raw.Stats or {}) do local index=0
   for number in (tostring(value).."|"):gmatch("(.-)|") do index=index+1;add(v,{c.name,labels[category] and labels[category][index] or (category.." #"..index),number,category,stamp(raw.lastUpdate)},{character=c.key}) end
  end
 end
 v.note=T("Values captured by DataStore; not recalculated from current buffs or gear.","A DataStore által megfigyelt értékek; nem a jelenlegi buffokból vagy gearből újraszámolva.");return v
end
function handlers.auctions(page,key,q,group,f)
 local v=result(page,{T("Item","Tárgy"),T("Character","Karakter"),T("Count","Darab"),"Bid / buyout (g)",T("Market / observed","Piac / megfigyelve")})
 for _,c in ipairs(P:Characters(key,group,f)) do local raw=P:Source("Auctions",c)
  for _,list in ipairs({"Auctions","Bids"}) do
   for _,value in ipairs(raw and raw[list] or {}) do local house,id,count,name,bid,buyout,remaining=tostring(value):match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
    id=tonumber(id);if id then local m=I:Metadata(id);bid,buyout=tonumber(bid),tonumber(buyout)
     add(v,{m.name,c.name,count,(bid and string.format("%.2f",bid/10000) or "?").." / "..(buyout and string.format("%.2f",buyout/10000) or "?"),list.." / "..(house=="1" and "Neutral" or "Faction").." / "..stamp(raw.lastUpdate)},
      {character=c.key,link="item:"..id,detail="Time category: "..tostring(remaining).."\nBidder / seller: "..tostring(name),sortValues={m.name,c.name,tonumber(count) or "?",buyout or bid or "?",house or "?"}})
    end
   end
  end
 end
 v.note=T("Saved auction and bid prices; not current market offers. Local actions can clear selected cache without cancelling auctions.","Mentett aukciós és bidárak; nem aktuális piaci ajánlatok. A Helyi műveletek az aukciók lemondása nélkül üríthetik a cache-t.");return v
end
local function indexed(page,key,q,group,f)
 local v=result(page,{T("Item","Tárgy"),T("Character / guild","Karakter / guild"),T("Location","Hely"),T("Count","Darab"),T("Observed","Megfigyelve")})
 if not I.ready then v.note=T("Local index is updating; results appear when complete.","Frissül a helyi index; az eredmény a befejezéskor jelenik meg.");return v end
 local options=G.Util.ShallowCopy and G.Util.ShallowCopy(f or {}) or {};for k,value in pairs(f or {}) do options[k]=value end
 options.character=key;options.group=group
 local rows=I:Find(q,options) or {}
 if page=="stock" then
  local totals={};for _,r in ipairs(rows) do
   local k=r.id..":"..r.realm;local t=totals[k] or {id=r.id,realm=r.realm,count=0,incoming=0,expired=0,sources={}}
   if r.expires and r.expires<=time() then t.expired=t.expired+r.count elseif r.incoming then t.incoming=t.incoming+r.count else t.count=t.count+r.count end;t.sources[r.source]=(t.sources[r.source] or 0)+r.count;totals[k]=t
  end
  v.columns={T("Item","Tárgy"),"Realm",T("Known owned","Ismert saját"),T("Incoming / expired","Érkező / lejárt"),T("Locations","Helyek")}
  for _,r in pairs(totals) do local sources={};for source,n in pairs(r.sources) do sources[#sources+1]=source.." "..n end;table.sort(sources)
   add(v,{I:Metadata(r.id).name,r.realm,r.count,r.incoming.." / "..r.expired,table.concat(sources," / ")},{link=I:Metadata(r.id).link,itemID=r.id})
  end
 else
  for _,r in ipairs(rows) do if page=="search" or r.source=="Bag" or r.source=="Bank" or r.source=="Keyring" then
   local c=r.character and P:Get(r.character)
   add(v,{I:DisplayName(r.id),c and c.name or r.name,(r.expires and r.expires<=time() and T("Expired snapshot: ","Lejárt mentés: ") or "")..r.source.." / "..r.location,r.count,stamp(r.stamp)},{character=r.character,guild=r.guild,itemID=r.id,link=r.link,stamp=r.stamp,source=r.source,sortValues={I:Metadata(r.id).name,c and c.name or r.name,r.location,r.count,r.stamp or 0},detail=r.realm.." / "..r.account..(r.expires and ("\nExpiry upper bound: "..stamp(r.expires)) or "")})
  end end
 end
 v.note=T("Observed stock excludes incoming mail from the owned total. Item metadata filters exclude unknown metadata.","Az érkező levélcache nem növeli a saját készletet. Tárgyszűrőnél az ismeretlen metaadat nem feltételezett találat.")
 return v
end
handlers.search=indexed;handlers.bags=indexed;handlers.stock=indexed
function handlers.guildbank(page,key,q,group,f)
 local v=result(page,{T("Guild / realm","Guild / realm"),T("Item / money","Tárgy / pénz"),T("Count","Darab"),T("Tab / slot","Lap / slot"),T("Observed","Megfigyelve")})
 for _,c in ipairs(P:Guilds(f)) do
  local raw=c.data
  if raw and raw.money~=nil then add(v,{c.name.." / "..c.realm,string.format("%.2fg",raw.money/10000),"Money",T("Local snapshot","Helyi mentés"),stamp(raw.lastUpdate)},{guild=c.key}) end
  for tab,bag in pairs(raw and raw.Tabs or {}) do
   for slot,id in pairs(bag.ids or {}) do add(v,{c.name.." / "..c.realm,I:Metadata(id).name,bag.counts and bag.counts[slot] or 1,tab.." ["..tostring(bag.name or "?").."]:"..slot,stamp(bag.ClientTime or bag.lastUpdate)},{link=bag.links and bag.links[slot] or ("item:"..id),guild=c.key,itemID=id,tab=tab,bankSlot=slot,detail=c.account.."\nIcon: "..tostring(bag.icon or "?").."\nVisited by: "..tostring(bag.visitedBy or "?")}) end
  end
 end
 return v
end
function handlers.gearcompare(page,key,q,group,f)
 local chars=selected(key,group,f);local v=matrix(page,chars,"Slot")
 for slot=1,19 do
  local cells={slot};local links={}
  for _,c in ipairs(chars) do local s=P:Source("Inventory",c);local link=s and s.Inventory and s.Inventory[slot];local id=type(link)=="number" and link or type(link)=="string" and tonumber(link:match("item:(%d+)"));local m=id and I:Metadata(id)
   cells[#cells+1]=m and (m.name.." · ilvl "..tostring(m.level or "?")) or s and s.lastUpdate and T("Empty","Üres") or "?";links[#links+1]=link
  end
  add(v,cells,{detail=table.concat(cells,"\n"),compareLinks=links})
 end;return v
end
function handlers.currencycompare(page,key,q,group,f)
 local chars=selected(key,group,f);local v=matrix(page,chars,"Currency");local all,values={},{}
 for _,c in ipairs(chars) do
  local raw=P:Source("Currencies",c);values[c.key]={}
  for index=1,#(raw and raw.Currencies or {}) do local header,name,n,id=P:Call("GetCurrencyInfo",c.key,index);if not header and name then local token=id or name;all[token]=name;values[c.key][token]=n end end
 end
 for id,name in pairs(all) do local cells={name};for _,c in ipairs(chars) do local raw=P:Source("Currencies",c);cells[#cells+1]=values[c.key][id] or (raw and raw.lastUpdate and 0 or "?") end;add(v,cells,{link=type(id)=="number" and ("item:"..id)}) end
 return v
end
function handlers.questcompare(page,key,q,group,f)
 local chars=selected(key,group,f);local v=matrix(page,chars,"QuestID / name");local all,active={},{}
 for _,c in ipairs(chars) do
  local raw=P:Source("Quests",c);active[c.key]={}
  for index=1,#(raw and raw.Quests or {}) do local header,link=P:Call("GetQuestLogInfo",c.key,index);local id=type(link)=="string" and tonumber(link:match("quest:(%d+)"));if not header and id then all[id]=link;active[c.key][id]=true end end
  for id in pairs(raw and raw.History or {}) do all[id]=all[id] or ("quest:"..id..":80") end
 end
 for id,link in pairs(all) do
  local cells={link};for _,c in ipairs(chars) do local raw=P:Source("Quests",c);cells[#cells+1]=active[c.key][id] and T("Active","Aktív") or raw and raw.History and raw.History[id] and T("Completed","Kész") or raw and raw.HistoryLastUpdate and raw.HistoryBuild and T("Not completed","Nem kész") or "?" end
  add(v,cells,{link=link,questID=id})
 end;return v
end
function handlers.petcompare(page,key,q,group,f)
 local chars=selected(key,group,f);local v=matrix(page,chars,"Mount / companion");local all,owned={},{}
 for _,c in ipairs(chars) do local cache=I.cache[c.key];owned[c.key]={};for _,r in ipairs(cache and cache.collections or {}) do all[r.spell]=r;owned[c.key][r.spell]=true end end
 for spell,r in pairs(all) do local cells={r.name.." ("..r.kind..")"};for _,c in ipairs(chars) do local raw=P:Source("Pets",c);cells[#cells+1]=owned[c.key][spell] and T("Known","Ismeri") or raw and raw.lastUpdate and T("Not known","Nem ismeri") or "?" end;add(v,cells,{link="spell:"..spell}) end
 return v
end
local function catalog()
 local out={}
 if GetCategoryList and GetCategoryNumAchievements and GetAchievementInfo then
  for _,cat in ipairs(GetCategoryList()) do
   for index=1,GetCategoryNumAchievements(cat) do
    local id,name=GetAchievementInfo(cat,index);local seen={}
    while id and not seen[id] do seen[id]=true;out[id]={name=name or ("achievement:"..id),category=cat};id=GetPreviousAchievement and GetPreviousAchievement(id);if id then _,name=GetAchievementInfo(id) end end
   end
   if coroutine.running() then coroutine.yield() end
  end
 end
 return out
end
function handlers.achievements(page,key,q,group,f)
 local v=result(page,{T("Character","Karakter"),"Achievement",T("State","Állapot"),T("Category","Kategória"),T("Observed","Megfigyelve")});local all=catalog()
 local chars=P:Characters(key,group,f)
 for _,c in ipairs(chars) do local raw=P:Source("Achievements",c)
  for id in pairs(raw and raw.Achievements or {}) do all[id]=all[id] or {name=GetAchievementInfo and select(2,GetAchievementInfo(id)) or ("achievement:"..id)} end
  for id,r in pairs(all) do
   if not f.category or f.category=="" or tostring(r.category)==tostring(f.category) then
    local value=raw and raw.Achievements and raw.Achievements[id];local state=value==true and T("Complete","Kész") or value and T("Partial","Részleges") or raw and raw.lastUpdate and T("Not started","Nem kezdte") or "?"
    local category=r.category and GetCategoryInfo and GetCategoryInfo(r.category)
    add(v,{c.name,r.name,state,category or r.category,stamp(raw and raw.lastUpdate)},{character=c.key,achievementID=id,link=P:Call("GetAchievementLink",c.key,id),detail=T("Hover: saved criterion details. Native completion on the logged-in character is not used for this alt.","Rámutatás: mentett criterionrészletek. A bejelentkezett karakter natív teljesítése nem lesz az alt adata.")})
   end
  end
 end;return v
end
function handlers.achievementcompare(page,key,q,group,f)
 local chars=selected(key,group,f);local v=matrix(page,chars,"Achievement");local all=catalog()
 for _,c in ipairs(chars) do local raw=P:Source("Achievements",c);for id in pairs(raw and raw.Achievements or {}) do all[id]=all[id] or {name=GetAchievementInfo and select(2,GetAchievementInfo(id)) or ("achievement:"..id)} end end
 for id,r in pairs(all) do
  if not f or not f.category or f.category=="" or tostring(r.category)==tostring(f.category) then
   local cells={r.name};for _,c in ipairs(chars) do local raw=P:Source("Achievements",c);local value=raw and raw.Achievements and raw.Achievements[id]
    cells[#cells+1]=value==true and T("Complete","Kész") or value and T("Partial","Részleges") or raw and raw.lastUpdate and T("Not started","Nem kezdte") or "?"
   end;add(v,cells,{achievementID=id,category=r.category})
  end
 end;return v
end
function handlers.recipecompare(page,key,q,group,f)
 local chars=selected(key,group,f);local v=matrix(page,chars,T("Recipe","Recept"))
 for spell,owners in pairs(I.recipes) do
  local visible=false;local byChar={};for _,r in ipairs(owners) do byChar[r.character]=r;for _,c in ipairs(chars) do if c.key==r.character then visible=true end end end
  if visible then
   local cells={title(spell)};for _,c in ipairs(chars) do local raw=P:Source("Crafts",c);local record=byChar[c.key];local scanned=false
    for _,p in pairs(raw and raw.Professions or {}) do if p.NumCrafts~=nil or #((p or {}).Crafts or {})>0 then scanned=true end end
    cells[#cells+1]=record and (record.profession.." · "..record.color) or scanned and T("Not observed known","Nincs ismertként megfigyelve") or "?"
   end;add(v,cells,{link="spell:"..spell,spellID=spell})
  end
 end;return v
end
function handlers.recipes(page,key,q,group,f)
 local v=result(page,{T("Character","Karakter"),T("Recipe","Recept"),T("Profession / category","Szakma / kategória"),T("Skill-up colour","Skill-up szín"),T("Observed","Megfigyelve")})
 for spell,owners in pairs(I.recipes) do
  local output,reagents=P:Call("GetCraftInfo",spell);local quality,kind,subtype,slot
  if output then local _,_,q,_,_,t,s,_,e=GetItemInfo(output);quality,kind,subtype,slot=q,t,s,e end
  for _,r in ipairs(owners) do local c=P:Get(r.character)
   if c and (not key or key==c.key) and (not group or group=="" or c.group==group) and P:Matches(c,f)
    and (not f.profession or f.profession=="" or f.profession==r.profession)
    and (not f.skillColour or f.skillColour==r.color)
    and (not f.quality or f.quality=="" or tonumber(f.quality)==(quality or -1))
    and (not f.kind or f.kind=="" or f.kind==kind) and (not f.subtype or f.subtype=="" or f.subtype==subtype) and (not f.slot or f.slot=="" or f.slot==slot) then
    add(v,{c.name,title(spell),r.profession.." / "..r.category,({"Orange","Yellow","Green","Grey"})[r.color] or "?",stamp(r.stamp)},
     {character=c.key,spellID=spell,profession=r.profession,link="enchant:"..spell,detail=T("Output: ","Késztermék: ")..tostring(output or "?").."\n"..T("Reagents per cast: ","Reagens/cast: ")..tostring(reagents or "?")})
   end
  end
 end
 v.note=T("Skill-up colour differs from item rarity. Select a recipe, then Craft inputs for quantities and local stock.","A skill-up szín különbözik a tárgyminőségtől. Receptsor után a Craft alapanyagok mutat mennyiséget és helyi készletet.");return v
end
function handlers.craftplan(page,key,q,group,f)
 local v=result(page,{T("Reagent","Reagens"),T("Required","Szükséges"),T("In bags","Táskában"),T("Known stock","Ismert készlet"),T("Missing in bags","Táskából hiányzik")})
 local spell=f and tonumber(f.recipe);local casts=math.min(10000,math.max(1,math.floor(tonumber(f and f.casts) or 1)))
 if not spell then v.note=T("Choose a recipe row, then Craft inputs. Casts specify input batches, not guaranteed output quantity.","Válassz receptsort, majd Craft alapanyagok. A Casts az alapanyag-adagok száma, nem garantált késztermékmennyiség.");return v end
 local output,reagents=P:Call("GetCraftInfo",spell)
 if type(reagents)~="string" then v.note=T("No reagent reference available for this recipe.","Nincs reagensreferencia ehhez a recepthez.");return v end
 local opts={};for k,value in pairs(f or {}) do opts[k]=value end;opts.character=key;opts.group=group;opts.source=nil
 for id,count in reagents:gmatch("(%d+)x(%d+)") do
  id,count=tonumber(id),tonumber(count)*casts;local stock=I:Counts(id,opts);local inBags=stock and ((stock.bySource.Bag or 0)+(stock.bySource.Keyring or 0))
  add(v,{I:Metadata(id).name,count,inBags,stock and stock.total,inBags and math.max(0,count-inBags)},{link="item:"..id,itemID=id})
 end
 v.note=title(spell).." · "..casts..T(" casts. Bank, mail, AH and other characters are supply, not immediately usable bag stock."," cast. A bank, levél, AH és más karakter készlete beszerzési forrás, nem azonnal használható táskatartalom.")
 return v
end
function handlers.repguide(page,key,q,group,f)
 local v=result(page,{"Faction",T("Character","Karakter"),T("Current","Jelenlegi"),T("Target","Cél"),T("Remaining","Hiányzik")})
 local target=tonumber(f and f.repTarget) or 42000
 for _,c in ipairs(P:Characters(key,group,f)) do local raw=P:Source("Reputations",c)
  for faction,value in pairs(raw and raw.Factions or {}) do local earned=tonumber(tostring(value):match("^[^|]*|[^|]*|([^|]*)"));if earned then add(v,{faction,c.name,earned,target,math.max(0,target-earned)},{character=c.key,stamp=raw.lastUpdate}) end end
 end
 v.note=T("Numeric saved goal only. Quest/dungeon/vendor suggestions require a verified faction provider.","Számszerű mentett cél. Quest-/dungeon-/vendorjavaslathoz igazolt factionprovider szükséges.");return v
end
function handlers.skillguide(page,key,q,group,f)
 local v=result(page,{T("Character","Karakter"),T("Profession / recipe","Szakma / recept"),"Orange / yellow / green / grey",T("Observed skill-up colour","Megfigyelt skill-up szín"),T("Source","Forrás")})
 for spell,owners in pairs(I.recipes) do for _,r in ipairs(owners) do local c=P:Get(r.character)
  if c and (not key or key==c.key) and P:Matches(c,f) and (not f or not f.profession or f.profession=="" or r.profession==f.profession) then
   local a,b,d,e=P:Call("GetCraftLevels",spell)
   if a then add(v,{c.name,r.profession.." / "..title(spell),a.." / "..tostring(b).." / "..tostring(d).." / "..tostring(e),r.color,T("Historical DataStore reference","Történeti DataStore-referencia")},{link="spell:"..spell,spellID=spell,character=c.key}) end
  end
 end end;return v
end
function V:Get(page,key,query,group,filters)
 local f=filters or {};local h=handlers[page]
 if not h then return oldGet(self,page,key,query,group,f) end
 local required=({bags="Containers",recipes="Crafts",recipecompare="Crafts",craftplan="Crafts",skillguide="Crafts",repguide="Reputations",guildbank="Containers",gearcompare="Inventory",currencycompare="Currencies",petcompare="Pets",questcompare="Quests",achievementcompare="Achievements",achievements="Achievements",stats="Stats",auctions="Auctions"})[page]
 if required and not P:Module(required) then local v=result(page,{T("Character","Karakter"),T("Data","Adat")});v.missing="DataStore_"..required;return v end
 local view=h(page,key,query or "",group,f)
 local q=tostring(query or ""):lower();local rows={}
 for _,r in ipairs(view.rows) do if h==indexed or matchesQuery(r,q) then rows[#rows+1]=r end end
 view.rows=rows;table.sort(rows,function(a,b) return table.concat(a.cells," ")<table.concat(b.cells," ") end)
 return view
end
G.On("PERSONAL_INDEX_READY",function() if G.PersonalUI then if G.PersonalUI.PersonalChanged then G.PersonalUI:PersonalChanged(nil,false,"Index") else G.PersonalUI:RequestRefresh() end end end)
