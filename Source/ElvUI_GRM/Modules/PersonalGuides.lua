-- Independently authored historical activity references; not server-verified rates.
if not GRM335 or not GRM335.Enabled then return end
local G,P,V=GRM335,GRM335.Personal,GRM335.PersonalViews
local function T(a,b) return G.Translate(a,b) end
local routes={
 Mining={{65,"Copper Vein"},{125,"Tin Vein / Silver Vein / Incendicite Mineral Vein"},{175,"Iron Deposit / Gold Vein"},{250,"Mithril Deposit / Truesilver Deposit"},{300,"Small Thorium Vein / Rich Thorium Vein"},{330,"Fel Iron Deposit · Hellfire Peninsula / Zangarmarsh"},{375,"Adamantite Deposit · Nagrand / Terokkar Forest"},{450,"Cobalt Deposit / Saronite Deposit · Northrend"}},
 Herbalism={{50,"Silverleaf / Peacebloom"},{70,"Mageroyal / Earthroot"},{100,"Briarthorn"},{115,"Bruiseweed"},{125,"Wild Steelbloom"},{160,"Kingsblood"},{185,"Fadeleaf"},{205,"Khadgar's Whisker"},{230,"Firebloom"},{250,"Sungrass"},{270,"Gromsblood"},{285,"Dreamfoil"},{300,"Plaguebloom / Icecap"},{330,"Felweed · Hellfire Peninsula / Zangarmarsh"},{375,"Outland · Zangarmarsh / Terokkar Forest"},{450,"Goldclover / Tiger Lily / Talandra's Rose / Lichbloom / Icethorn · Northrend"}},
 Lockpicking={{85,"Alther's Mill (Alliance) / Ratchet (Horde)"},{150,"Westfall / The Barrens"},{185,"Wetlands · murloc camps"},{225,"Desolace · Sar'theris Strand"},{250,"Badlands · Angor Fortress"},{275,"Searing Gorge · Slag Pit"},{300,"Tanaris · Lost Rigger Cove / Azshara · Bay of Storms"},{325,"Zangarmarsh · Feralfen Village"},{350,"Nagrand · Kil'sorrow Fortress"},{400,"Northrend · pickpocketed lockboxes"}},
 Riding={{75,"Apprentice Riding · level 20"},{150,"Journeyman Riding · level 40"},{225,"Expert Riding · level 60"},{300,"Artisan Riding · level 70 / Cold Weather Flying · level 77"}},
 Fishing={{75,"Capital-city water / starting zones"},{150,"Hillsbrad Foothills"},{225,"Desolace / Arathi Highlands"},{250,"The Hinterlands / Tanaris"},{300,"Felwood / Azshara"},{345,"Zangarmarsh"},{375,"Terokkar Forest"},{450,"Northrend · check effective fishing skill and lure"}},
}
local levels={{10,"Starting zones"},{20,"Loch Modan / Westfall / Darkshore / Bloodmyst Isle / Silverpine Forest / The Barrens / Ghostlands"},{30,"Wetlands / Redridge Mountains / Ashenvale / Stonetalon Mountains / Hillsbrad Foothills / Duskwood"},{40,"Thousand Needles / Stranglethorn Vale / Arathi Highlands / Desolace / Badlands / Dustwallow Marsh"},{50,"Tanaris / Feralas / The Hinterlands / Searing Gorge / Azshara"},{58,"Un'Goro Crater / Felwood / Burning Steppes / Western Plaguelands / Winterspring"},{60,"Eastern Plaguelands / Silithus"},{62,"Hellfire Peninsula"},{64,"Zangarmarsh / Terokkar Forest"},{67,"Nagrand / Terokkar Forest"},{70,"Blade's Edge Mountains / Netherstorm / Shadowmoon Valley"},{72,"Borean Tundra / Howling Fjord"},{74,"Dragonblight / Grizzly Hills"},{76,"Zul'Drak / Dragonblight"},{78,"Sholazar Basin / Zul'Drak"},{80,"The Storm Peaks / Icecrown"}}
V.Pages[#V.Pages+1]={"levelguide","Leveling reference","Szintezési referencia"}
local old=V.Get
function V:Get(page,key,query,group,filters)
 local f=filters or {}
 if page=="levelguide" then
  local result={title=V:PageName(page),columns={T("Character","Karakter"),T("Level","Szint"),T("Next reference bracket","Következő referenciasáv"),T("Zones","Zónák"),T("Source","Forrás")},rows={},note=T("Original-era zone reference; faction, quest prerequisites and server rates must be checked locally.","Eredeti korszakbeli zónareferencia; faction, questfeltételek és szerveres szorzók helyben ellenőrzendők.")}
  for _,c in ipairs(P:Characters(key,group,f)) do
   local suggestion;for _,r in ipairs(levels) do if c.level and c.level<r[1] then suggestion=r;break end end
   result.rows[#result.rows+1]={character=c.key,cells={c.name,tostring(c.level or "?"),suggestion and tostring(suggestion[1]) or c.level==80 and "Max level" or "?",suggestion and suggestion[2] or "",T("Historical reference","Történeti referencia")}}
  end
  if query and query~="" then local rows={};for _,r in ipairs(result.rows) do if table.concat(r.cells," "):lower():find(query:lower(),1,true) then rows[#rows+1]=r end end;result.rows=rows end
  return result
 end
 local result=old(self,page,key,query,group,f)
 if page=="skillguide" then
  local rows={}
  for _,r in ipairs(result.rows) do
   local observed;for _,owner in ipairs(G.PersonalIndex.recipes[r.spellID] or {}) do if owner.character==r.character then observed=owner.color;break end end
   if observed~=4 then if observed then r.cells[4]=r.cells[4].." · "..({"Orange","Yellow","Green","Grey"})[observed] end;rows[#rows+1]=r end
  end;result.rows=rows
  for _,c in ipairs(P:Characters(key,group,f)) do local raw=P:Source("Skills",c)
   for _,list in pairs(raw and raw.Skills or {}) do for skill,value in pairs(list) do
    if (not f.profession or f.profession=="" or f.profession==skill) and (routes[skill] or skill=="Skinning") then
     local rank=tonumber(tostring(value):match("^(%d+)"));local target
     for _,r in ipairs(routes[skill] or {}) do if rank and rank<r[1] then target=r;break end end
     if target or skill=="Skinning" and rank then
      result.rows[#result.rows+1]={character=c.key,cells={c.name,skill,tostring(rank).." / "..tostring(target and target[1] or 450),T("Historical activity reference","Történeti tevékenységreferencia"),target and target[2] or T("Skin eligible beasts near level ","Nyúzható beast célpontszint kb. ")..math.floor(rank/5)},detail=T("Historical suggestion; verify orange/yellow/green difficulty and trainer rank in the native skill window. No map database is installed.","Történeti javaslat; az orange/yellow/green nehézséget és a trainerrankot a natív skillablakban ellenőrizd. Nem telepít térképadatbázist.")}
     end
    end
   end end
  end
 end
 if page=="skillguide" and query and query~="" then local rows={};for _,r in ipairs(result.rows) do if table.concat(r.cells," "):lower():find(query:lower(),1,true) then rows[#rows+1]=r end end;result.rows=rows end
 return result
end
