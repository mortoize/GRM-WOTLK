-- Public task panels. Legacy reader routes remain available to integrations.
if not GRM335 or not GRM335.Enabled then return end
local G=GRM335;local N={};G.PersonalPanels=N
local function T(en,hu) return G.Translate(en,hu) end
N.chapters={
 {"Overview","Áttekintés",{"summary"}},
 {"Character","Karakter",{"dashboard","gear","talentboard","knowledge"}},
 {"Storage","Tárolók",{"storage"}},
 {"Professions","Szakmák",{"recipes"}},
 {"Quests","Questek",{"quests"}},
 {"Collections","Gyűjtemény",{"pets","achievements"}},
}
-- A mode is a presentation of one task, rather than another navigation tab.
-- {id, EN, HU, reader}; auto resolves against the current character scope.
N.families={
 bags={title={"Containers","Tárolók"},default="bags",modes={{"bags","Bags","Táskák","bags"},{"bank","Bank","Bank","bags"},{"keyring","Keyring","Keyring","bags"}}},
 stock={title={"Item stock / search","Készlet / keresés"},default="totals",modes={{"totals","Totals","Összesítés","stock"},{"locations","Owners / locations","Tulajdonosok / helyek","search"}}},
 gear={title={"Equipment","Felszerelés"},default="sheet",modes={{"sheet","Equipment","Felszerelés","charactersheet"}}},
 recipes={title={"Recipes","Receptek"},default="list",modes={{"list","Known recipes","Ismert receptek","recipes"}}},
 reputation={title={"Reputations","Reputációk"},default="auto",modes={{"auto","Automatic","Automatikus"},{"list","Progress","Haladás","reputation"},{"compare","Alt matrix","Altmátrix","repcompare"},{"goals","Goals / remaining","Célok / hiány","repguide"}}},
 currency={title={"Currencies","Currency"},default="auto",modes={{"auto","Automatic","Automatikus"},{"list","List","Lista","currency"},{"compare","Alt matrix","Altmátrix","currencycompare"}}},
 quests={title={"Quests","Questek"},default="list",modes={{"list","Quest log","Quest log","quests"},{"available","Available quests","Elérhető Questek","availablequests"}}},
 achievements={title={"Achievements","Achievementek"},default="list",modes={{"list","Achievements","Achievementek","achievements"}}},
 pets={title={"Mounts / companions","Mount / companion"},default="list",modes={{"list","Known mounts / companions","Ismert mountok / companionök","pets"}}},
 knowledge={title={"Spellbook / skills","Spellbook / skillek"},default="spells",modes={{"spells","Spellbook","Spellbook","spells"}}},
}
N.routes={};N.titles={
 storage={"Storage","Tárolók"},summary={"Characters","Karakterek"},dashboard={"Character dashboard","Karakterlap"},capacity={"Storage capacity","Foglaltság"},
 talentboard={"Talents / glyphs","Talent / glyph"},stats={"Character stats","Karakterstatok"},loot={"Loot sources","Lootforrások"},upgrades={"Upgrade candidates","Upgrade-ek"},
 skills={"Professions / skills","Szakmák / skillek"},craftplan={"Craft plan","Gyártási terv"},skillguide={"Skill-up reference","Skill útmutató"},
 levelguide={"Leveling reference","Szintfejlődés"},agenda={"Tasks / cooldowns","Teendők / cooldown"},mail={"Mail","Levelek"},auctions={"Auctions / bids","Aukciók / licitek"},
 calendarboard={"Calendar","Naptár"},health={"Data freshness","Adatfrissesség"},friends={"Friends","Friends"},guildbank={"Saved guild banks","Mentett guildbankok"},archive={"Local archive","Helyi archívum"},
}
for family,definition in pairs(N.families) do
 N.titles[family]=definition.title
 for _,mode in ipairs(definition.modes) do if mode[4] and family~="bags" then N.routes[mode[4]]={family=family,mode=mode[1]} end end
end
N.routes.bags={family="bags"};N.routes.talents={family="talentboard"};N.routes.calendar={family="calendarboard"}
function N:Family(reader) return self.routes[reader] and self.routes[reader].family or reader end
function N:Title(reader)
 local name=self.titles[self:Family(reader)];return name and T(name[1],name[2]) or G.PersonalViews:PageName(reader)
end
function N:Mode(ui,family)
 if family=="bags" then return ({Bag="bags",Bank="bank",Keyring="keyring"})[ui.storageSource] or "bags" end
 return ui.displayModes and ui.displayModes[family] or self.families[family] and self.families[family].default
end
function N:Reader(ui,family)
 local definition=self.families[family];if not definition then return family end
 local choice=self:Mode(ui,family)
 if choice=="auto" then choice=ui.character and (family=="gear" and "sheet" or "list") or "compare" end
 for _,mode in ipairs(definition.modes) do if mode[1]==choice then return mode[4] end end
 return family
end
function N:Choices(ui)
 local out={};local definition=self.families[ui.surface]
 for _,mode in ipairs(definition and definition.modes or {}) do out[#out+1]={value=mode[1],label=T(mode[2],mode[3])} end
 return out
end
function N:ModeLabel(ui)
 local selected=self:Mode(ui,ui.surface)
 for _,choice in ipairs(self:Choices(ui)) do if choice.value==selected then return T("View: ","Nézet: ")..choice.label end end
 return ""
end
function N:Destinations()
 local out={};for _,chapter in ipairs(self.chapters) do for _,name in ipairs(chapter[3]) do out[#out+1]={value=name,label=self:Title(name)} end end;return out
end
