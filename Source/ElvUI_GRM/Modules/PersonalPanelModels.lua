-- Compact presentations of the existing local readers; never request remote data.
if not GRM335 or not GRM335.Enabled then return end
local G=GRM335
local P,M,N,I,V=G.Personal,G.PersonalWorkspaceModels,G.PersonalPanels,G.PersonalIndex,G.PersonalViews
local function T(a,b) return G.Translate(a,b) end
local function unknown() return T("Unknown","Ismeretlen") end
local function copy(t) local out={};for k,v in pairs(t or {}) do out[k]=v end;return out end
local function append(v,r) v.rows[#v.rows+1]=r;if #v.rows%64==0 and coroutine.running() then coroutine.yield() end end
local order={1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18,4,19}
local slots={"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet","Wrist","Hands","Finger 1","Finger 2","Trinket 1","Trinket 2","Back","Main Hand","Off Hand","Ranged / Relic","Tabard"}
function M:Enhancements(link)
 local fields={};local payload=type(link)=="string" and link:match("item:([^|]+)")
 for field in ((payload or "")..":"):gmatch("(.-):") do fields[#fields+1]=field end
 -- Numeric IDs and short links do not say whether enchantments or gems were recorded.
 if #fields<6 then return unknown(),unknown(),unknown() end
 local enchant=tonumber(fields[2]);local name=unknown()
 if enchant==0 then name=T("None recorded","Nincs rögzítve")
 elseif enchant then
  local lens=ElvUI[1].GearLens;local ok,result
  if lens and lens.PlanEnchantName then ok,result=pcall(lens.PlanEnchantName,lens,enchant) end
  name=ok and result or ("Enchant #"..enchant)
 end
 local gems={};local count=0
 for n=3,6 do local id=tonumber(fields[n]);if not id then return name,unknown(),unknown() end
  if id>0 then
   -- WotLK link fields contain gem enchant effects, not gem item IDs.
   local lens=ElvUI[1].GearLens;local item=lens and lens.gemEnchantIDs and lens.gemEnchantIDs[id]
   local gem=item and lens.gemInfo and lens.gemInfo[item]
   count=count+1;gems[#gems+1]=gem and gem.name or item and GetItemInfo(item) or ("Gem effect #"..id)
  end
 end
 return name,tostring(count),#gems>0 and table.concat(gems,"\n") or T("No gem IDs recorded","Nincs rögzített gemazonosító")
end
function M:EquipmentList(key,q,group,f)
 local single=key~=nil
 local columns={T("Slot","Slot"),T("Item","Tárgy"),"ilvl","Enchant",T("Gems","Gemek")}
 local widths={116,280,55,155,65}
 if not single then table.insert(columns,1,T("Character","Karakter"));table.insert(widths,1,125) end
 local v={page="gear",title=N:Title("gear"),columns=columns,widths=widths,rows={},kind="table",fixedOrder=true,iconColumn=single and 2 or 3,numericColumns={[single and 3 or 4]=true,[single and 5 or 6]=true},rowHeight=36}
 if not P:Module("Inventory") then v.missing="DataStore_Inventory" end
 local dates={}
 for _,c in ipairs(P:Characters(key,group,f)) do
  local raw=P:Source("Inventory",c);local at=raw and raw.lastUpdate
  dates[#dates+1]=c.name.." · "..V.Stamp(at)
  for _,slot in ipairs(order) do if not f.equipmentSlot or tonumber(f.equipmentSlot)==slot then
   local link=raw and raw.Inventory and raw.Inventory[slot]
   if type(link)=="number" then link="item:"..link end
   local name,_,_,ilvl;if link then name,_,_,ilvl=GetItemInfo(link) end
   name=name or link or (at and T("Empty","Üres") or unknown())
   local enchant,gems,gemDetail=self:Enhancements(link)
   if not link and at then enchant,gems="","" end
   local cells={slots[slot],name,ilvl and tostring(ilvl) or link and unknown() or "",enchant,gems}
   if not single then table.insert(cells,1,c.name) end
   local detail=c.name.." / "..c.realm.."\n"..slots[slot].."\n"..name.."\nilvl: "..tostring(ilvl or unknown())
   if link then detail=detail.."\nEnchant: "..enchant.."\n"..T("Recorded gems: ","Rögzített gemek: ")..gems.."\n"..gemDetail end
   detail=detail.."\n"..T("Observed: ","Megfigyelve: ")..V.Stamp(at)
   if q=="" or (table.concat(cells," ").." "..tostring(link or "")):lower():find(q:lower(),1,true) then
    append(v,{cells=cells,character=c.key,slot=slot,itemID=link and tonumber(link:match("item:(%d+)")),link=link,stamp=at,detail=detail,detailRich=true,detailTitle=name})
   end
  end end
 end
 v.note=T("Recorded gems are not a socket-capacity check. A short item link leaves enhancements unknown.","A rögzített gemek száma nem socketellenőrzés. Rövid tárgylinknél az enchant és a gem ismeretlen.")
 if single then v.summary=table.concat(dates," · ") end
 return v
end
function M:StockLocations(key,q,group,f)
 local v={page="search",title=N:Title("stock"),columns={T("Item","Tárgy"),T("Character","Karakter"),T("Location","Hely"),T("Count","Darab"),T("Observed","Megfigyelve")},widths={265,125,175,65,145},rows={},kind="table",iconColumn=1,numericColumns={[4]=true}}
 if not I.ready and not I.hasSnapshot then v.indexState=I.state;v.error=I.lastError;return v end
 local options=copy(f);options.character=key;options.group=group
 for _,r in ipairs(I:Find(q,options) or {}) do
  local c=r.character and P:Get(r.character);local meta=I:Metadata(r.id)
  local state=r.expires and r.expires<=time() and T("Expired observation","Lejárt megfigyelés") or r.incoming and T("Incoming / unconfirmed","Érkező / nem igazolt") or ""
  append(v,{cells={meta.name,c and c.name or r.name or unknown(),r.location,tostring(r.count),V.Stamp(r.stamp)},character=r.character,guild=r.guild,itemID=r.id,link="item:"..r.id,source=r.source,location=r.location,stamp=r.stamp,detail=state~="" and state or nil})
 end
 if not I.ready or I.state~="ready" then v.indexState=I.state;v.error=I.lastError;v.stale=true end
 return v
end
-- Remove only constant scope/observation columns. Expiry and completion dates remain data.
function M:CompactColumns(v,key)
 if not key or v.kind and v.kind~="table" or #v.rows==0 or v.page=="summary" then return v end
 local remove={};local c=P:Get(key);local at,stampColumn
 for n,label in ipairs(v.columns) do
  if label==T("Character","Karakter") then
   local constant=true;for _,r in ipairs(v.rows) do if r.character~=key or r.cells[n]~=(c and c.name) then constant=false;break end end
   if constant then remove[n]=true end
  elseif label==T("Observed","Megfigyelve") then
   local constant=true;at=v.rows[1].cells[n]
   for _,r in ipairs(v.rows) do if r.cells[n]~=at then constant=false;break end end
   if constant and at and at~=unknown() and at~="" then remove[n]=true;stampColumn=at end
  end
 end
 local map={};for n=1,#v.columns do if not remove[n] then map[#map+1]=n end end
 local function project(a) local b={};for n,old in ipairs(map) do b[n]=a[old] end;return b end
 v.columns=project(v.columns);if v.widths then v.widths=project(v.widths) end
 local numeric={};for n,old in ipairs(map) do if v.numericColumns and v.numericColumns[old] then numeric[n]=true end;if v.iconColumn==old then v.iconColumn=n end end;v.numericColumns=numeric
 for _,r in ipairs(v.rows) do
  -- Stable identity is captured before changing presentation columns.
  r.detailId=r.detailId or G.PersonalUI:RecordKey(r)
  r.observation=stampColumn or r.observation
  r.cells=project(r.cells);if r.sortValues then r.sortValues=project(r.sortValues) end
 end
 if stampColumn then v.summary=(v.summary and v.summary.." · " or "")..T("Observed: ","Megfigyelve: ")..stampColumn end
 return v
end
local previous=M.Get
function M:Get(page,key,q,group,filters)
 local v
 if page=="gear" then v=self:EquipmentList(key,tostring(q or ""),group,filters or {})
 elseif page=="search" then v=self:StockLocations(key,tostring(q or ""),group,filters or {})
 else v=previous(self,page,key,q,group,filters) end
 if page=="gearcompare" then v.fixedOrder=true end
 if page=="recipecompare" and filters and filters.profession and filters.profession~="" then
  local rows={};for _,r in ipairs(v.rows) do local matches=false;for _,owner in ipairs(I.recipes[r.spellID] or {}) do if owner.profession==filters.profession then matches=true;break end end;if matches then rows[#rows+1]=r end end;v.rows=rows
 end
 if page=="currency" then
  v.columns={T("Character","Karakter"),"Currency",T("Amount","Mennyiség"),T("Type","Típus"),T("Observed","Megfigyelve")};v.numericColumns={[3]=true}
  -- The constant type adds no information; keep a single meaningful quantity.
  for _,r in ipairs(v.rows) do r.cells[4]=r.cells[5];r.cells[5]=nil end
  table.remove(v.columns,4);if v.widths then table.remove(v.widths,4) end
 elseif page=="quests" then v.columns={T("Character","Karakter"),T("Quest","Quest"),T("State","Állapot"),T("Type / group · history build","Típus / csoport · előzménybuild"),T("Observed","Megfigyelve")}
 elseif page=="summary" then
  v.widths[1]=180;v.numericColumns={[3]=true,[5]=true,[6]=true,[7]=true,[8]=true,[9]=true}
  for _,r in ipairs(v.rows) do r.cells[1]=r.cells[1]:gsub("\n([^\n]+)\n","\n%1 / ");r.detailRich=true end
 elseif page=="recipes" then v.iconColumn=2
 elseif page=="stock" then v.numericColumns={[2]=true,[3]=true,[4]=true,[5]=true,[6]=true} end
 if page~="gear" then self:CompactColumns(v,key) end
 if page~="dashboard" then v.title=N:Title(page) end
 return v
end
