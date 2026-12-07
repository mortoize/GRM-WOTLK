local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end
local G,P,U,S=GRM335,GRM335.Personal,GRM335.PersonalUI,GRM335.Style
local function T(a,b) return G.Translate(a,b) end
local function label(parent,text,x,y,width)
 local f=parent:CreateFontString(nil,"OVERLAY");f:SetPoint("TOPLEFT",x,y);f:SetWidth(width);f:SetJustifyH("LEFT");S:Font(f);f:SetText(text);return f
end
local function button(parent,text,x,y,width,fn)
 local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");b:SetPoint("TOPLEFT",x,y);b:SetSize(width,25);b:SetText(text);S:Control(b);b:SetScript("OnClick",fn);return b
end
local function window(name,w,h)
 local f=CreateFrame("Frame",name,UIParent);f:Hide();f:SetSize(w,h);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true);S:Frame(f);table.insert(UISpecialFrames,name);return f
end
local function check(parent,text,x,y,get,set)
 local b=CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate");b:SetPoint("TOPLEFT",x,y);b:SetSize(24,24);S:Control(b)
 label(parent,text,x+29,y-4,300);b:SetScript("OnClick",function(self) set(self:GetChecked()==true or self:GetChecked()==1);U:RequestRefresh() end)
 b:SetScript("OnShow",function(self) self:SetChecked(get()) end);return b
end
function U:Jump(page,character,query)
 self.character=character or self.character;self.charExplicit=true;self:ShowPage(page)
 if query then self.query=query;if self.search then self.search:SetText(query) end;self:BuildView() end
 self:UpdateCharacterLabel()
end
function U:ActivateRow(r)
 if not r then return end
 if r.groupHeader then
  local s=P:DB().settings;s.collapsed=s.collapsed or {};local key=self.page..":"..r.groupHeader;s.collapsed[key]=not s.collapsed[key];self:BuildView();return
 end
 if r.spellID then self.filters.recipe=r.spellID end
 if r.slot then self.filters.equipmentSlot=r.slot end
 if r.jump then self:Jump(r.jump,r.character)
 elseif r.character then self:Jump("summary",r.character)
 elseif r.guild then self.filters.guild=r.guild;self:Jump("guildbank") end
end
function U:OpenRowActions()
 if not self.rowActions then
  local f=window("GRM335PersonalRowActions",620,400);self.rowActions=f
  self.rowActionTitle=label(f,"",16,-16,585)
  self.jumpMenu=self.Dropdown(f,16,-78,585,function() if G.PersonalPanels then return G.PersonalPanels:Destinations() end;local list={};for _,p in ipairs(G.PersonalViews.Pages) do list[#list+1]={value=p[1],label=T(p[2],p[3])} end;return list end,function(page)
   local r=U.selected;if r and r.spellID then U.filters.recipe=r.spellID end;if U.JumpSurface then U:JumpSurface(page,r and r.character) else U:Jump(page,r and r.character) end;f:Hide()
  end)
  label(f,T("Open another view with this character and the same filters","Másik nézet ezzel a karakterrel és a jelenlegi szűrőkkel"),16,-53,585)
  self.rowRecipeAction=button(f,T("Recipe reagents / output","Recept alapanyagai / készterméke"),16,-127,585,function() local r=U.selected;if r and r.spellID then U.filters.recipe=r.spellID;U:Jump("craftplan",r.character);f:Hide() end end)
  self.rowUpgradeAction=button(f,T("Find an upgrade for this equipment slot","Upgrade keresése ehhez a felszerelési helyhez"),16,-166,585,function() local r=U.selected;local slot=r and (r.slot or r.cells[3] and tonumber(r.cells[3]:match("Slot (%d+)")));if slot then U.filters.equipmentSlot=slot end;U:Jump("upgrades",r and r.character);G.PersonalProviders:Start(true);f:Hide() end)
  self.rowQuestAction=button(f,T("Quest on my characters","Quest a saját karaktereimen"),16,-205,585,function() local r=U.selected;local id=r and (r.questID or r.link and tonumber(r.link:match("quest:(%d+)")));if id then U.character=nil;U:ShowPage("questcompare");U.query=tostring(id);U.search:SetText(U.query);U:BuildView();f:Hide() end end)
  self.rowProfessionAction=button(f,T("Insert own profession link into an open chat edit box","Saját szakmalink beszúrása a nyitott chatszerkesztőbe"),16,-244,585,function()
   local r=U.selected;local c=r and r.character and P:Get(r.character);local chat=ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow()
   if r and r.professionLink and c and c.realm==GetRealmName() and chat and chat:IsShown() then chat:Insert(r.professionLink) end
  end)
  self.rowSourceAction=button(f,T("Sources for this item","A tárgy forrásai"),16,-283,585,function() local r=U.selected;local id=r and (r.itemID or r.link and tonumber(r.link:match("item:(%d+)")));if id then U:Jump("loot",nil,tostring(id));G.PersonalProviders:Start(true);f:Hide() end end)
  self.rowActionClose=button(f,T("Close","Bezárás"),440,-350,160,function() f:Hide() end)
 end
 self.rowActionTitle:SetText(self.selected and table.concat(self.selected.cells," / ") or T("Select a row first","Előbb válassz sort"));self.rowActions:Show()
 if self.workspaceReady then
  local r=self.selected or {};local y=-127
  local recipe=r.spellID and (self.surface=="recipes" or self.page=="craftplan" or self.page=="skillguide")
  for _,entry in ipairs({{self.rowRecipeAction,recipe},{self.rowUpgradeAction,tonumber(r.slot)~=nil},{self.rowQuestAction,r.questID~=nil},{self.rowProfessionAction,r.professionLink~=nil},{self.rowSourceAction,r.itemID~=nil or r.link and r.link:find("item:",1,true)~=nil}}) do
   if entry[2] then entry[1]:ClearAllPoints();entry[1]:SetPoint("TOPLEFT",16,y);entry[1]:Show();y=y-39 else entry[1]:Hide() end
  end
  self.rowActionClose:ClearAllPoints();self.rowActionClose:SetPoint("TOPLEFT",440,y-8);self.rowActions:SetHeight(50-y)
  self.rowActionTitle:SetText(r.detailTitle or r.cells and r.cells[1] or T("Select a row first","Előbb válassz sort"))
 end
end
function U:OpenViewSettings()
 if self.workspaceReady and self.OpenPanelOptions then return self:OpenPanelOptions() end
 if not self.viewSettings then
  local f=window("GRM335PersonalViewSettings",800,650);self.viewSettings=f
  label(f,T("View, independent sources and local collectors","Nézet, külön források és helyi adatgyűjtők"),16,-16,760)
  check(f,T("Group / collapse account, realm and recipe category","Account/realm és receptkategória csoportosítása"),16,-48,function() return U.filters.grouped~=false end,function(v) U.filters.grouped=v;U:BuildView() end)
  check(f,T("One attachment row under each letter","Mellékletsorok megjelenítése a levelek alatt"),16,-82,function() return U.filters.mailAttachments end,function(v) U.filters.mailAttachments=v end)
  check(f,T("Only known recipes / collections","Csak ismert receptek / gyűjteményelemek"),16,-116,function() return U.filters.knownOnly end,function(v) U.filters.knownOnly=v end)
  check(f,T("Only positive GearLens comparisons","Csak pozitív GearLens-összevetések"),16,-150,function() return U.filters.positiveOnly end,function(v) U.filters.positiveOnly=v end)
  if not U.workspaceReady then check(f,T("Container grid instead of combined item list","Tárolórács az összevont tárgylista helyett"),16,-184,function() return U.filters.containerGrid end,function(v) U.filters.containerGrid=v end) end
  label(f,T("Include stock locations independently","Készlethelyek külön be-/kikapcsolása"),420,-48,355)
  for index,source in ipairs({"Bag","Keyring","Bank","Equipped","Mail","Incoming","AH","Currency","GuildBank"}) do local name=source
   check(f,name,420,-76-(index-1)*29,function() return not U.filters.sources or U.filters.sources[name]~=false end,function(v) U.filters.sources=U.filters.sources or {};U.filters.sources[name]=v end)
  end
  label(f,T("Own guild bank","Saját guildbank"),16,-230,370)
  self.bankMenu=self.Dropdown(f,16,-253,370,function() local list={{value="",label=T("All saved banks","Minden mentett bank")}};for _,c in ipairs(P:Guilds(U.filters)) do list[#list+1]={value=c.key,label=c.name.." / "..c.realm.." / "..c.account} end;return list end,function(value) U.filters.guild=value;U.filters.bankTab=nil;UIDropDownMenu_SetText(U.bankTabMenu,T("All tabs","Minden lap"));U:RequestRefresh() end)
  label(f,T("Bank tab","Banklap"),16,-292,370)
  self.bankTabMenu=self.Dropdown(f,16,-315,370,function()
   local list={{value="",label=T("All tabs","Minden lap")}};for _,c in ipairs(P:Guilds(U.filters)) do if not U.filters.guild or U.filters.guild=="" or c.key==U.filters.guild then for tab,r in pairs(c.data.Tabs or {}) do list[#list+1]={value=tostring(tab),label=tostring(tab).." / "..tostring(r.name or "?")} end end end;return list
  end,function(value) U.filters.bankTab=value;U:RequestRefresh() end)
  label(f,T("Equipment slot (upgrade search)","Felszerelési hely (upgrade keresése)"),16,-355,370)
  self.slotMenu=self.Dropdown(f,16,-378,370,function() local out={};for slot=1,19 do out[#out+1]={value=slot,label=tostring(slot).." / "..tostring(_G[({"HEADSLOT","NECKSLOT","SHOULDERSLOT","SHIRTSLOT","CHESTSLOT","WAISTSLOT","LEGSSLOT","FEETSLOT","WRISTSLOT","HANDSSLOT","FINGER0SLOT","FINGER1SLOT","TRINKET0SLOT","TRINKET1SLOT","BACKSLOT","MAINHANDSLOT","SECONDARYHANDSLOT","RANGEDSLOT","TABARDSLOT"})[slot]] or "Slot")} end;return out end,function(v) U.filters.equipmentSlot=v;U:RequestRefresh() end)
  button(f,T("Read native quest history","Natív questelőzmény lekérése"),16,-428,370,function() local ok,why=G.PersonalNative:QueryHistory();if not ok then G.Error(why) end end)
  button(f,T("Read total / level played time","Teljes / jelenlegi szint played lekérése"),16,-467,370,function() if RequestTimePlayed then RequestTimePlayed() end end)
  button(f,T("Load / refresh loot sources","Lootforrások betöltése / frissítése"),420,-377,355,function() G.PersonalProviders:Start(true) end)
  button(f,T("Remove realm snapshots...","Realmmentések eltávolítása..."),420,-428,355,function() U:OpenRealmPurge() end)
  button(f,T("Export / import local archive...","Helyi archívum export / import..."),420,-467,355,function() U:OpenLocalArchive() end)
  button(f,T("Settings / local reminders","Beállítások / helyi figyelmeztetések"),16,-513,759,function() G.OpenOptions("personal") end)
  button(f,T("Mail expiry / event-type filters...","Levéllejárat / eseménytípus szűrése..."),16,-554,759,function() U:OpenDetailFilters() end)
  button(f,T("Close","Bezárás"),610,-602,165,function() f:Hide();U:BuildView() end)
 end
 UIDropDownMenu_SetText(self.bankMenu,self.filters.guild or T("All saved banks","Minden mentett bank"));UIDropDownMenu_SetText(self.bankTabMenu,self.filters.bankTab or T("All tabs","Minden lap"));UIDropDownMenu_SetText(self.slotMenu,tostring(self.filters.equipmentSlot or 1));self.viewSettings:Show()
end
function U:OpenDetailFilters()
 if not self.detailFilters then
  local f=window("GRM335PersonalDetailFilters",640,400);self.detailFilters=f
  self.mailDaysLabel=label(f,T("Mail: show expiry within","Levél: lejárat ennyi napon belül"),16,-20,600)
  self.mailDaysMenu=self.Dropdown(f,16,-48,600,function() local list={{value="",label=T("All snapshots","Minden mentés")}};for _,days in ipairs({0,1,3,7,15,30}) do list[#list+1]={value=days,label=days==0 and T("Expired","Lejárt") or days..T(" days"," nap")} end;return list end,function(v) U.filters.mailDays=v;U:RequestRefresh() end)
  self.eventKindLabel=label(f,T("Calendar / activity event type","Naptár / aktivitás eseménytípusa"),16,-100,600)
  self.eventKindMenu=self.Dropdown(f,16,-128,600,function() local list={{value="",label=T("All types","Minden típus")}};for _,kind in ipairs(G.PersonalWarnings.types) do list[#list+1]={value=kind,label=kind} end;return list end,function(v) U.filters.eventKind=v;U:RequestRefresh() end)
  self.collectionLabel=label(f,T("Collection knowledge / learning","Gyűjteményismeret / tanulhatóság"),16,-180,600)
  self.collectionMenu=self.Dropdown(f,16,-208,600,function() return {{value="",label=T("All states","Minden állapot")},{value="known",label=T("Known","Ismert")},{value="learnable",label=T("Unlearned; native teaching item usable (current character)","Nem ismert; a tanító tárgy natívan használható (aktuális karakter)")},{value="blocked",label=T("Known requirement not met","Ismert feltétel nem teljesül")},{value="unknown",label=T("Unknown requirements","Ismeretlen feltételek")}} end,function(v) U.filters.collectionState=v;U:RequestRefresh() end)
  self.detailFilterNote=label(f,T("Unknown expiry is excluded by deadline filters. Offline alt learning conditions remain unknown when no verified provider can decide.","A határidőszűrés kizárja az ismeretlen lejáratot. Az offline alt tanulási feltételei ismeretlenek maradnak, ha nincs döntésre képes igazolt szolgáltató."),16,-275,600)
  self.detailFilterClose=button(f,T("Close","Bezárás"),440,-350,180,function() f:Hide();U:BuildView() end)
 end
 UIDropDownMenu_SetText(self.mailDaysMenu,tostring(self.filters.mailDays or T("All snapshots","Minden mentés")));UIDropDownMenu_SetText(self.eventKindMenu,self.filters.eventKind or T("All types","Minden típus"));UIDropDownMenu_SetText(self.collectionMenu,self.filters.collectionState or T("All states","Minden állapot"));self.detailFilters:Show()
 if self.workspaceReady then
  local kind=self.surface=="pets" and "collection" or self.surface=="mail" and "mail" or "event"
  for _,entry in ipairs({{"mail",self.mailDaysLabel,self.mailDaysMenu},{"event",self.eventKindLabel,self.eventKindMenu},{"collection",self.collectionLabel,self.collectionMenu}}) do
   if entry[1]==kind then entry[2]:ClearAllPoints();entry[2]:SetPoint("TOPLEFT",16,-20);entry[2]:Show();self.PlaceDropdown(entry[3],16,-48,600);entry[3]:Show() else entry[2]:Hide();entry[3]:Hide() end
  end
  self.detailFilterNote:SetText(kind=="collection" and T("Offline learning requirements remain unknown without verified data.","Az offline tanulási feltételek igazolt adat hiányában ismeretlenek.") or T("Unknown expiry is excluded by deadline filters.","A határidőszűrés kizárja az ismeretlen lejáratot."));self.detailFilterNote:ClearAllPoints();self.detailFilterNote:SetPoint("TOPLEFT",16,-92)
  self.detailFilterClose:ClearAllPoints();self.detailFilterClose:SetPoint("TOPLEFT",440,-150);self.detailFilters:SetHeight(200)
 end
end
function U:OpenRealmPurge()
 local account=self.filters.account;local realm=self.filters.realm
 local c=self.character and P:Get(self.character);account=account and account~="" and account or c and c.account;realm=realm and realm~="" and realm or c and c.realm
 local preview,err=P:PurgePreview(account,realm);if not preview then G.Error(T("Choose one character or filter to one account and realm first.","Előbb válassz karaktert vagy egyetlen account/realm szűrést."));return end
 if not self.purgeFrame then
  local f=window("GRM335PersonalRealmPurge",700,450);self.purgeFrame=f
  self.purgeText=label(f,"",16,-16,668);self.purgeText:SetHeight(300)
  self.purgeDataSource=check(f,T("Also delete these characters from DataStore / Altoholic","Ezeket a karaktereket a DataStore / Altoholic alól is törlöm"),16,-326,function() return false end,function() end)
  button(f,T("Remove the previewed local snapshots","Az előnézet helyi mentéseinek eltávolítása"),16,-390,460,function()
   local yes=U.purgeDataSource:GetChecked();local ok,why=P:PurgeRealm(U.purgePreview,yes==true or yes==1);if not ok then G.Error(why);return end;f:Hide();U.character=nil;U:UpdateCharacterLabel();U:RequestRefresh()
  end)
  button(f,T("Cancel","Mégse"),500,-390,180,function() f:Hide() end)
 end
 self.purgePreview=preview
 self.purgeText:SetText(account.." / "..realm.."\n\n"..T("Characters:","Karakterek:").."\n"..table.concat(preview.characters,"\n")..__m("\n\nGuild banks:\n")..table.concat(preview.guilds,"\n").."\n\n"..T("Protected logged-in character: ","Védett bejelentkezett karakter: ")..table.concat(preview.protected,", ").."\n"..T("Module records: ","Modulbejegyzések: ")..preview.moduleRecords.."\n"..T("Guild roster, notes and history are retained.","A guildtaglista, note-ok és előzmények megmaradnak."));self.purgeFrame:Show()
end
function U:OpenLocalArchive()
 if not self.archiveFrame then
  local f=window("GRM335PersonalArchive",800,620);self.archiveFrame=f
  label(f,T("Local archive; copy/paste only, no network transfer","Helyi archívum; csak másolás/beillesztés, nincs hálózati küldés"),16,-16,765)
  local scroll=CreateFrame("ScrollFrame","GRM335PersonalArchiveScroll",f,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",20,-60);scroll:SetPoint("BOTTOMRIGHT",-44,290)
  local edit=CreateFrame("EditBox",nil,scroll);edit:SetWidth(710);edit:SetMultiLine(true);edit:SetAutoFocus(false);edit:SetMaxLetters(5000000);S:Font(edit);scroll:SetScrollChild(edit);S:ViewportInput(edit,scroll);self.archiveEdit=edit
  edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  self.archiveStatus=label(f,"",16,-506,765)
  local previewScroll=CreateFrame("ScrollFrame","GRM335PersonalArchivePreviewScroll",f,"UIPanelScrollFrameTemplate");previewScroll:SetPoint("TOPLEFT",20,-348);previewScroll:SetPoint("BOTTOMRIGHT",-44,130)
  local previewChild=CreateFrame("Frame",nil,previewScroll);previewChild:SetSize(710,140);previewScroll:SetScrollChild(previewChild)
  self.archivePreviewText=label(previewChild,"",0,0,700);self.archivePreviewText:SetHeight(140)
  edit:SetScript("OnTextChanged",function() U.archiveImport=nil;U.archivePreviewText:SetText("");U.archiveStatus:SetText(T("Preview the pasted archive before merging.","Egyesítés előtt kérj előnézetet a beillesztett archívumról.")) end)
  button(f,T("Export current scope","Jelenlegi hatókör exportálása"),16,-553,235,function() U.archiveEdit:SetText(P:ExportLocal(U.filters,U.character,U.group));U.archiveEdit:HighlightText();U.archiveImport=nil end)
  button(f,T("Preview import","Import előnézete"),260,-553,210,function()
   local p,err=P:PreviewImport(U.archiveEdit:GetText());U.archiveImport=p;U.archiveStatus:SetText(p and (p.characters..T(" characters / "," karakter / ")..p.modules..T(" domain records / "," adatkör / ")..p.excluded..T(" protected or removed"," védett vagy eltávolított")) or tostring(err))
   local reasons={['new snapshot']=T("New snapshot","Új mentés"),['newer snapshot']=T("Newer snapshot","Újabb mentés"),['existing snapshot is same or newer']=T("Existing data is same or newer","A meglévő adat azonos korú vagy újabb"),['observation time is unknown; existing data retained']=T("Unknown time; keeping existing data","Ismeretlen idő; meglévő adat marad"),['protected logged-in or removed character']=T("Logged-in or removed character is protected","Bejelentkezett vagy eltávolított karakter védett")}
   local lines={};for _,r in ipairs(p and p.decisions or {}) do lines[#lines+1]=r.character.." / "..r.realm.." / "..r.module..": "..(r.apply and T("Import","Import") or T("Keep / skip","Megtart / kihagy")).." · "..(reasons[r.reason] or r.reason).." · "..G.PersonalViews.Stamp(r.incoming).." vs "..G.PersonalViews.Stamp(r.current) end
   U.archivePreviewText:SetText(table.concat(lines,"\n"));U.archivePreviewText:SetHeight(math.max(140,#lines*30));local h=math.max(140,U.archivePreviewText:GetStringHeight()+16);U.archivePreviewText:SetHeight(h);previewChild:SetHeight(h);previewScroll:SetVerticalScroll(0)
  end)
  button(f,T("Merge preview","Előnézet egyesítése"),480,-553,185,function() local ok,why=P:ImportLocal(U.archiveImport);if not ok then G.Error(why) else U.archiveStatus:SetText(T("Imported locally","Helyben importálva"));U:RequestRefresh() end end)
  button(f,T("Close","Bezárás"),675,-553,100,function() f:Hide() end)
 end;self.archiveImport=nil;self.archiveFrame:Show()
end
local oldSort=U.SortRows
function U:SortRows(v)
 if not v.preserveOrder then return oldSort(self,v) end
 if v.sortedColumn==self.sortColumn and v.sortedDescending==self.sortDescending then return end
 local out,segment={},{}
 local function flush() local temp={rows=segment};oldSort(U,temp);for _,r in ipairs(segment) do out[#out+1]=r end;segment={} end
 for _,r in ipairs(v.rows) do if r.groupHeader or r.pinned then flush();out[#out+1]=r else segment[#segment+1]=r end end;flush();v.rows=out;v.sortedColumn=self.sortColumn;v.sortedDescending=self.sortDescending
end
local oldCreate=U.Create
function U:Create(content)
 oldCreate(self,content);if self.parityReady then return end;self.parityReady=true
 self:ConfigurePageMenu()
 if self.filters.grouped==nil then self.filters.grouped=true end
 button(self.frame,T("Row actions...","Sor műveletei..."),10,-425,168,function() U:OpenRowActions() end)
 button(self.frame,T("View / sources...","Nézet / források..."),10,-456,168,function() U:OpenViewSettings() end)
 for _,row in ipairs(self.rows) do
  row:RegisterForClicks("LeftButtonUp","RightButtonUp")
  local click=row:GetScript("OnClick")
  row:SetScript("OnClick",function(self,which)
   U.selected=self.data
   if self.data and self.data.groupHeader then U:ActivateRow(self.data)
   elseif which=="RightButton" then U:OpenRowActions() elseif click then click(self,which) end
  end)
  row:SetScript("OnDoubleClick",function(self) if not IsShiftKeyDown() and not IsControlKeyDown() then U:ActivateRow(self.data) end end)
 end
 self.frame:HookScript("OnHide",function() for _,name in ipairs({"rowActions","viewSettings","detailFilters","archiveFrame","purgeFrame","filterFrame","compareFrame","actionsFrame","confirmFrame","deleteFrame"}) do if U[name] then U[name]:Hide() end end;if G.PersonalBoards.dayFrame then G.PersonalBoards.dayFrame:Hide() end end)
end
function U:ConfigurePageMenu()
 local groups={
  {T("Overview / activity","Összesítő / aktivitás"),{"summary","health","levelguide","agenda","calendar","calendarboard","friends"}},
  {T("Items / storage / upgrades","Tárgyak / tárolók / upgrade"),{"bags","capacity","stock","search","guildbank","gear","gearcompare","loot","upgrades"}},
  {T("Professions / recipes","Szakmák / receptek"),{"skills","recipes","recipecompare","recipecatalog","craftplan","skillguide"}},
  {T("Talents / stats / spells","Talent / stat / spell"),{"talentboard","talents","stats","spells","weapons","languages"}},
  {T("Reputation / currency / quests","Reputáció / currency / quest"),{"reputation","repcompare","repguide","currency","currencycompare","quests","questcompare"}},
  {T("Collections / achievements / mail","Gyűjtemény / achievement / levél"),{"pets","petcompare","achievements","achievementcompare","mail","auctions"}},
 }
 self.pageGroups=groups
 UIDropDownMenu_Initialize(self.pageMenu,function(_,level)
  level=level or 1
  if level==1 then
   for index,group in ipairs(groups) do local info=UIDropDownMenu_CreateInfo();info.text=group[1];info.value=index;info.hasArrow=true;info.notCheckable=true;UIDropDownMenu_AddButton(info,1) end
  else
   local group=groups[UIDROPDOWNMENU_MENU_VALUE]
   for _,page in ipairs(group and group[2] or {}) do local target=page;local info=UIDropDownMenu_CreateInfo();info.text=G.PersonalViews:PageName(page);info.value=page;info.checked=U.page==page;info.func=function() U:ShowPage(target);CloseDropDownMenus() end;UIDropDownMenu_AddButton(info,level) end
  end
 end)
 UIDropDownMenu_SetText(self.pageMenu,G.PersonalViews:PageName(self.page))
end
local originalDay=G.PersonalBoards.OpenDay
function G.PersonalBoards:OpenDay(r)
 originalDay(self,r);self.selectedDay=r.title
 if not self.dayJump then
  self.dayJump=U.Dropdown(self.dayFrame,15,-388,400,function()
   local list={};local server=P:DB().settings.calendarServerTime~=false
   for _,event in ipairs(G.PersonalCalendar:Events(U.character,U.group,U.filters)) do
    local day=event.epoch and G.PersonalCalendar:Date(event.epoch,server) or event.day
    if day==G.PersonalBoards.selectedDay then list[#list+1]={value=event,label=event.characterName.." / "..event.kind.." / "..event.title} end
   end;return list
  end,function(event) U:Jump(event.kind=="Mail expiry" and "mail" or "agenda",event.character,event.title);G.PersonalBoards.dayFrame:Hide() end)
 end
 UIDropDownMenu_SetText(self.dayJump,T("Open an event's character...","Esemény karakterének megnyitása..."))
end
local oldShow=G.UI.Show
function G.UI.Show(...)
 oldShow(...)
 local main=G.UI.frames.main;if not main or main.grmParityReady then return end;main.grmParityReady=true
 local settings=P:DB().settings;local saved=settings.windowSize
 if saved then main:SetSize(math.min(math.max(1040,UIParent:GetWidth()-40),math.max(1040,saved.w or 1240)),math.min(math.max(680,UIParent:GetHeight()-40),math.max(680,saved.h or 740))) end
 main:SetResizable(true);main:SetMinResize(1040,680)
 local grip=CreateFrame("Button",nil,main);grip:SetSize(12,12);grip:SetPoint("BOTTOMRIGHT",-3,3);grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up");grip:RegisterForDrag("LeftButton")
 grip:SetScript("OnDragStart",function() main:StartSizing("BOTTOMRIGHT") end)
 grip:SetScript("OnDragStop",function() main:StopMovingOrSizing();settings.windowSize={w=main:GetWidth(),h=main:GetHeight()} end)
 main:HookScript("OnShow",function() main:SetAlpha(P:DB().settings.opacity or 1) end);main:SetAlpha(settings.opacity or 1)
end
