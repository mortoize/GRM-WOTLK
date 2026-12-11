-- Native ElvUI workspace for the approved local-character screens.
if not GRM335 or not GRM335.Enabled then return end
local G,P,U,M,S=GRM335,GRM335.Personal,GRM335.PersonalUI,GRM335.PersonalWorkspaceModels,GRM335.Style
local V=G.PersonalViews
local I=G.PersonalIndex
local E=ElvUI[1]
local N=G.PersonalPanels
local function T(a,b) return G.Translate(a,b) end
local function label(parent,text,x,y,w,role)
 local f=parent:CreateFontString(nil,"OVERLAY");f:SetPoint("TOPLEFT",x,y);f:SetSize(w,20);f:SetJustifyH("LEFT");S:Font(f,nil,role);f:SetText(text or "");return f
end
local function button(parent,text,fn)
 local f=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");f.grmTextButton=true;f:SetSize(105,26);f:SetText(text);S:Control(f);f:SetScript("OnClick",fn);return f
end
local function shown(frame,visible) if visible then frame:Show() else frame:Hide() end end
local function same(a,b)
 if type(a)~=type(b) then return false end
 if type(a)~="table" then return a==b end
 for key,value in pairs(a) do if not same(value,b[key]) then return false end end
 for key in pairs(b) do if a[key]==nil then return false end end
 return true
end
function U:RecordKey(row)
 if not row then return end
 if row.detailId then return self.page..":"..row.detailId end
 local cells=row.cells or {};local link=type(row.link)=="string" and (row.link:match("item:[^|]+") or row.link) or ""
 local id=row.itemID or row.spellID or row.achievementID or row.questID or row.faction or link
 if id=="" or id==nil then id=tostring(cells[1] or "")..(self.page:find("compare",1,true) and "" or ":"..tostring(cells[2] or "")) end
 local slot=row.slot or row.bankSlot or tostring(cells[3] or ""):match("Slot (%d+)") or ""
 return table.concat({self.page,tostring(row.character or ""),tostring(row.guild or ""),tostring(id),tostring(slot),tostring(row.tab or ""),tostring(row.source or ""),tostring(row.location or row.source and cells[3] or "")},"\031")
end
local chapters=N.chapters
U.chapters=chapters
local short={summary={"Characters","Karakterlista"},dashboard={"Dashboard","Karakterlap"},capacity={"Capacity","Foglaltság"},agenda={"Tasks / cooldowns","Teendők / cooldown"},bags={"Bags / bank","Táskák / bank"},gearcompare={"Gear matrix","Gearmátrix"},gear={"Equipped","Felszerelés"},talentboard={"Talents / glyphs","Talent / glyph"},calendarboard={"Calendar","Naptár"},archive={"Local archive","Helyi archívum"},stock={"Stock","Készlet"},health={"Data freshness","Adatfrissesség"}}
short.settings={"Settings","Beállítások"};short.help={"Help","Súgó"}
short.recipecompare={"Recipe knowledge","Receptismeret"};short.recipecatalog={"Catalogue","Katalógus"};short.craftplan={"Craft plan","Gyártási terv"}
short.achievementcompare={"Alt matrix","Altmátrix"};short.petcompare={"Mount / pet matrix","Mount / pet mátrix"};short.questcompare={"Quest history","Questelőzmény"}
short.currencycompare={"Alt matrix","Altmátrix"};short.repcompare={"Alt matrix","Altmátrix"};short.skillguide={"Skill guide","Skill útmutató"}
short.levelguide={"Level guide","Szintfejlődés"};short.upgrades={"Upgrades","Upgrade-ek"};short.loot={"Loot sources","Lootforrások"}
function U:PageLabel(page) if N.titles[N:Family(page)] then return N:Title(page) end;local names=short[page];return names and T(names[1],names[2]) or V:PageName(page) end
function U:ChapterFor(page)
 page=N:Family(page)
 if self.chapter and chapters[self.chapter] then for _,name in ipairs(chapters[self.chapter][3]) do if name==page then return self.chapter end end end
 for i,c in ipairs(chapters) do for _,name in ipairs(c[3]) do if name==page then return i end end end
 return 1
end
function U:RequestRefresh()
 self.dirty=true
 if self.frame and self.frame:IsShown() then
  local clock=GetTime();self.refreshSince=self.refreshSince or clock
  self.pendingAt=math.min(clock+.1,self.refreshSince+.4)
 end
end
function U:BuildView()
 if not self.workspaceReady then return end
 self.pendingAt=nil;self.refreshSince=nil;self.dirty=false
 local page,key,query,group=self.page,self.character,self.query,self.group
 local context={page=page,character=key,query=query,group=group,filters=G.Util.DeepCopy(self.filters),source=page=="bags" and self.storageSource or nil,sort=self.sortColumn,descending=self.sortDescending}
 if self.job and same(context,self.requestContext) then self.refreshAfterJob=true;return end
 if not same(context,self.requestContext) then
  self.offset=0;self.gridOffset=0;self.selected=nil;self.detailKey=nil
  self.detailScroll:SetVerticalScroll(0);self.dashboardScroll:SetVerticalScroll(0)
  if G.PersonalBoards.scroll then G.PersonalBoards.scroll:SetVerticalScroll(0) end
 end
 self.requestContext=context
 local f=G.Util.DeepCopy(context.filters)
 if page=="bags" then f={account=f.account,realm=f.realm,faction=f.faction,class=f.class,source=self.storageSource or "Bag"} end
 self.job=coroutine.create(function() return M:Get(page,key,query,group,f) end)
 self.status:SetText(self.view and T("Reading local data; keeping the last successful view.","Helyi adatok olvasása; az utolsó sikeres eredmény megmarad.") or T("Reading the selected local data...","A kiválasztott helyi adatok olvasása..."))
end
function U:ShowSurface(surface,preserveQuery)
 if surface=="archive" or surface=="settings" or surface=="help" then return self:ShowPage(surface) end
 self.surface=surface;self.displayModes=self.displayModes or {}
 return self:ShowPage(N:Reader(self,surface),true,preserveQuery)
end
function U:SetDisplayMode(mode)
 local found=false;for _,choice in ipairs(N:Choices(self)) do if choice.value==mode then found=true end end;if not found then return end
 if self.surface=="bags" then self.storageSource=({bags="Bag",bank="Bank",keyring="Keyring"})[mode];self.filters.containerKey=nil
 else self.displayModes[self.surface]=mode end
 self:ShowSurface(self.surface,true)
end
function U:JumpSurface(surface,character)
 if character then self.character=character;self.charExplicit=true end
 self:ShowSurface(surface)
end
function U:ShowPage(page,fromSurface,preserveQuery)
 if page=="talents" then page="talentboard" elseif page=="calendar" then page="calendarboard" end
 if page=="archive" then self:OpenLocalArchive();return end
 if page=="settings" then G.OpenOptions("personal");return end
 if page=="help" then G.OpenHelp("personal");return end
 if N.families[page] and not N.routes[page] then return self:ShowSurface(page) end
 self.panelQueries=self.panelQueries or {}
 if self.page then self.panelQueries[self.page]=self.query or "" end
 self.surface=N:Family(page);self.displayModes=self.displayModes or {}
 if not fromSurface and N.routes[page] and N.routes[page].mode then self.displayModes[self.surface]=N.routes[page].mode end
 self.page=page;self.chapter=self:ChapterFor(page);self.offset=0;self.columnOffset=0;self.gridOffset=0;self.selected=nil
 for _,name in ipairs({"panelOptions","filterFrame","viewSettings","detailFilters","rowActions","actionsFrame","compareFrame","containerChooser","deleteFrame","confirmFrame"}) do if self[name] then self[name]:Hide() end end
 if self.dashboardScroll then self.dashboardScroll:SetVerticalScroll(0) end
 self.filters.characterOffset=0
 if not preserveQuery then self.query=self.panelQueries[page] or "";if self.search then self.search:SetText(self.query) end end
 local sort=P:DB().settings.viewSort and P:DB().settings.viewSort[page]
 self.sortColumn=sort and sort.column or 1;self.sortDescending=sort and sort.descending or false
 if self.workspaceReady then self:UpdateCharacterLabel();self:ConfigureActions();self:BuildView() end
end
function U:UpdateCharacterLabel()
 if not self.workspaceReady then return end
 local c=self.page~="summary" and self.character and P:Get(self.character)
 local names={};if not c and self.page:find("compare",1,true) then for _,character in ipairs(P:Characters(nil,self.group,self.filters)) do if self.filters.compare and self.filters.compare[character.key] then names[#names+1]=character.name end end end
 self.scope:SetText(c and (c.name.." / "..c.realm.." / "..c.account) or #names>0 and (T("Selected: ","Kijelölve: ")..table.concat(names,", ")) or T("All own characters","Összes saját karakter"))
 self.title:SetText(self:PageLabel(self.page));self:PaintSidebar();self:Layout()
end
function U:SelectCharacter(key)
 if key~=self.character then self.filters.upgradeSlot=nil;self.filters.upgradeSearch=nil;self.filters.upgradeCharacter=nil end
 self.character=key;self.charExplicit=true;self.filters.characterOffset=0;self.filters.compare=nil
 self.filters.containerKey=nil;self.offset=0;self.gridOffset=0;self.selected=nil;self.view=nil;self.lastViewError=nil
 if self.surface and N.families[self.surface] then self.page=N:Reader(self,self.surface) end
 for _,name in ipairs({"rowActions","deleteFrame","confirmFrame","actionsFrame","groupPicker","containerChooser","compareFrame","filterFrame","viewSettings","panelOptions","detailFilters"}) do if self[name] then self[name]:Hide() end end
 self:UpdateCharacterLabel();self:ConfigureActions();self:BuildView();self:Paint()
end
function U:OpenCharacterDashboard()
 local key=self.character or self.selected and self.selected.character
 if key then self.character=key;self.charExplicit=true end
 self:ShowPage("dashboard")
end
function U:ClearFilters()
 self.filters={grouped=false,containerGrid=true};self.group=nil;self.character=nil;self.charExplicit=false;self.query="";self.columnOffset=0;self.gridOffset=0
 if self.search then self.search:SetText("") end
 UIDropDownMenu_SetText(self.accountMenu,T("All accounts","Minden account"));UIDropDownMenu_SetText(self.realmMenu,T("All realms","Minden realm"));UIDropDownMenu_SetText(self.groupMenu,T("All groups","Minden csoport"))
 self:SelectCharacter(nil)
end
function U:PaintSidebar()
 if not self.workspaceReady then return end
 local characters=P:Characters(nil,self.group,self.filters);self.sidebarCharacters=characters
 local font=tonumber(E.db and E.db.general and E.db.general.fontSize) or 11;local step=math.max(38,font*2+14)
 local available=math.max(1,math.floor(((self.height or self.frame:GetHeight())-175)/step))
 self.charOffset=math.max(0,math.min(self.charOffset or 0,math.max(0,#characters-available)))
 for i,b in ipairs(self.characterButtons) do
  local c=i<=available and characters[self.charOffset+i];b.character=c
  if c then local selected=c.key==self.character or not self.character and self.page:find("compare",1,true) and self.filters.compare and self.filters.compare[c.key]
   b:SetSize(164,step-2);b:ClearAllPoints();b:SetPoint("TOPLEFT",8,-48-(i-1)*step);b.nameLabel:SetHeight(font+4);b.metaLabel:ClearAllPoints();b.metaLabel:SetPoint("TOPLEFT",7,-font-5);b.metaLabel:SetHeight(font+1);b:SetText("");b.nameLabel:SetText(c.name);b.metaLabel:SetText(tostring(c.level or "?").." · "..M:Class(c).." / "..c.realm);b:Show();S:Select(b,selected,true);S:Font(b.nameLabel,nil,selected and "blue" or nil) else b:Hide() end
 end
 self.allCharacters:SetText(T("All characters","Összes karakter").." ("..#characters..")")
 S:Select(self.allCharacters,not self.character and not (self.page:find("compare",1,true) and self.filters.compare and next(self.filters.compare)))
end
function U:Layout()
 if not self.workspaceReady or self.layingOut then return end;self.layingOut=true
 local width,height=self.frame:GetWidth(),self.frame:GetHeight()
 if width<300 then width=self.frame:GetParent():GetWidth() end;if height<250 then height=self.frame:GetParent():GetHeight() end
 self.width,self.height=width,height
 local side=180;local x=side+14;local content=math.max(300,width-x-12)
 local chapterWidth=(width-4*(#chapters-1))/#chapters
 for i,b in ipairs(self.chapterButtons) do b:SetText(T(chapters[i][1],chapters[i][2]));b:ClearAllPoints();b:SetPoint("TOPLEFT",(i-1)*(chapterWidth+4),0);b:SetSize(chapterWidth,27) end
 self.side:SetSize(side,math.max(250,height-68));self.side:ClearAllPoints();self.side:SetPoint("TOPLEFT",0,-40)
 self.scope:ClearAllPoints();self.scope:SetPoint("TOPLEFT",x,-39);self.scope:SetWidth(math.max(160,content-390))
 self.title:ClearAllPoints();self.title:SetPoint("TOPLEFT",x,-59);self.title:SetWidth(math.max(160,content-390));self.title:SetHeight(24)
 local searchWidth=math.min(220,content*.27)
 self.refreshButton:ClearAllPoints();self.refreshButton:SetPoint("TOPRIGHT",-12,-49);self.refreshButton:SetSize(70,26)
 self.searchButton:ClearAllPoints();self.searchButton:SetPoint("TOPRIGHT",-86,-49);self.searchButton:SetSize(65,26)
 self.search:ClearAllPoints();self.search:SetPoint("TOPRIGHT",-155,-49);self.search:SetSize(searchWidth,26)
 self.searchHint:SetWidth(searchWidth-12)
 local hints={bags={"Search items...","Item keresése..."},guildbank={"Search items...","Item keresése..."},recipes={"Search recipes...","Recept keresése..."},spells={"Search spells...","Spell keresése..."},achievements={"Search achievements...","Achievement keresése..."},pets={"Search known mounts...","Ismert mount keresése..."}}
 local hint=hints[self.page];self.searchHint:SetText(hint and T(hint[1],hint[2]) or T("Search this category...","Keresés ezen a lapon..."))
 local pages=chapters[self.chapter or 1][3];local modes=#N:Choices(self)>1;local tabSpace=content-(modes and #pages>1 and 224 or 0);local tabWidth=math.min(158,(tabSpace-4*(#pages-1))/#pages)
 for i,b in ipairs(self.subButtons) do
  if i<=#pages and #pages>1 then b.target=pages[i];b:SetText(self:PageLabel(pages[i]));b:ClearAllPoints();b:SetPoint("TOPLEFT",x+(i-1)*(tabWidth+4),-91);b:SetSize(tabWidth,25);b:Show();S:Select(b,pages[i]==self.surface) else b:Hide() end
 end
 if modes then self.PlaceDropdown(self.modeMenu,#pages==1 and x or x+content-210,-91,210);UIDropDownMenu_SetText(self.modeMenu,N:ModeLabel(self));UIDropDownMenu_SetSelectedValue(self.modeMenu,N:Mode(self,self.surface));self.modeMenu:Show() else self.modeMenu:Hide() end
 for i,b in ipairs(self.chapterButtons) do S:Select(b,i==self.chapter) end
 local toolbarTop=#pages>1 and 125 or 91
 local cursor,y=x,-toolbarTop
 for _,b in ipairs(self.actionButtons) do if b.active then
  local w=b.preferredWidth or 100;if cursor>x and cursor+w>x+content then cursor=x;y=y-29 end
  b:ClearAllPoints();b:SetPoint("TOPLEFT",cursor,y);b:SetSize(w,24);cursor=cursor+w+5
 end end
 local top=toolbarTop;for _,b in ipairs(self.actionButtons) do if b.active then top=-y+36;break end end
 self.contentRule:ClearAllPoints();self.contentRule:SetPoint("TOPLEFT",x,-top+6);self.contentRule:SetSize(content,1)
 self.notice:ClearAllPoints();self.notice:SetPoint("TOPLEFT",x,-top);self.notice:SetSize(content,24)
 if self.noticeVisible then top=top+29 end
 self.body:ClearAllPoints();self.body:SetPoint("TOPLEFT",x,-top);self.body:SetSize(content,math.max(90,height-top-45))
 self.dashboardScroll:SetSize(math.max(100,content-26),self.body:GetHeight());self.dashboardChild:SetWidth(math.max(100,content-26))
 local detail=not (self.view and self.view.characterScreen or self.page=="summary" or self.page=="dashboard" or self.page=="bags" and content<650 or self.page=="talentboard" or self.page=="calendarboard")
 self.detailWidth=detail and math.min(290,math.max(220,content*.25)) or 0
 local tableWidth=content-(detail and self.detailWidth+12 or 0)
 self.tableArea:ClearAllPoints();self.tableArea:SetPoint("TOPLEFT",self.body,"TOPLEFT",0,0);self.tableArea:SetSize(tableWidth,self.body:GetHeight())
 self.detailFrame:ClearAllPoints();self.detailFrame:SetPoint("TOPRIGHT",self.body,"TOPRIGHT",0,0);self.detailFrame:SetSize(self.detailWidth,self.body:GetHeight())
 if detail then self.detailFrame:Show() else self.detailFrame:Hide() end
 self.detailScroll:SetSize(math.max(80,self.detailWidth-34),math.max(40,self.body:GetHeight()-65));self.detailChild:SetWidth(math.max(80,self.detailWidth-40));self.detailText:SetWidth(math.max(80,self.detailWidth-46));self.detailTitle:SetWidth(math.max(80,self.detailWidth-20))
 self.tableHeader:SetSize(tableWidth,28)
 self.empty:SetAllPoints(self.tableArea);self.emptyText:SetWidth(math.max(140,tableWidth-40))
 self.layingOut=false
end
function U:Detail(row)
 if not row then self.detailKey=nil;self.detailScroll:SetVerticalScroll(0);self.detailTitle:SetText(T("Details","Részletek"));self.detailText:SetText(T("Select a record to see its data, source and observation time.","Válassz egy bejegyzést az adatokhoz, eredethez és megfigyelési időhöz."));return end
 local key=self:RecordKey(row);local scroll=key==self.detailKey and self.detailScroll.GetVerticalScroll and self.detailScroll:GetVerticalScroll() or 0
 local text={}
 if not row.detailRich then for i,name in ipairs(self.view and self.view.columns or {}) do text[#text+1]=name..": "..tostring(row.cells and row.cells[i] or "?") end end
 if row.detail and row.detail~="" then text[#text+1]="";text[#text+1]=row.detail end
 if row.achievementID and row.character and GetAchievementNumCriteria then
  for i=1,GetAchievementNumCriteria(row.achievementID) do
   local name,_,_,_,required=GetAchievementCriteriaInfo(row.achievementID,i)
   local _,done,amount=P:Call("GetCriteriaInfo",row.character,row.achievementID,i)
   text[#text+1]=tostring(name or "?")..": "..(done and T("Complete","Kész") or tostring(amount or "?").." / "..tostring(required or "?"))
  end
 end
 local at=row.stamp and V.Stamp(row.stamp) or row.observation
 if at and not table.concat(text,"\n"):find(at,1,true) then text[#text+1]=T("Observed: ","Megfigyelve: ")..at end
 local owner=row.character and P:Get(row.character)
 local title=row.detailTitle or row.cells and (owner and row.cells[1]==owner.name and row.cells[2] or row.cells[1]) or T("Details","Részletek")
 self.detailTitle:SetText((owner and owner.name~=title and (owner.name.." · ") or "")..title)
 self.detailText:SetText(table.concat(text,"\n"));self.detailText:SetHeight(math.max(60,#text*32))
 local height=self.detailText.GetStringHeight and self.detailText:GetStringHeight() or #text*32
 self.detailChild:SetHeight(math.max(80,height+20));self.detailText:SetHeight(math.max(60,height+10));self.detailKey=key
 self.detailScroll:SetVerticalScroll(math.min(scroll,math.max(0,self.detailChild:GetHeight()-self.detailScroll:GetHeight())))
end
function U:Sort(column)
 if self.sortColumn==column then self.sortDescending=not self.sortDescending else self.sortColumn=column;self.sortDescending=false end
 local settings=P:DB().settings;settings.viewSort=settings.viewSort or {};settings.viewSort[self.page]={column=self.sortColumn,descending=self.sortDescending}
 self:BuildView()
end
function U:RebindSelection(view)
 local old=self.selected;if not old or view.kind=="containers" then return end
 local key=self:RecordKey(old._record or old)
 for _,row in ipairs(view.rows or {}) do if self:RecordKey(row)==key then
  if old._record then for column,character in pairs(row.cellCharacters or {}) do if character==old.character then self:SelectCell(row,column);return end end
  else self.selected=row;return end
 end end
 self.selected=nil
end
function U:ActivateRow(row)
 if not row then return end
 if row.groupHeader then local settings=P:DB().settings;settings.collapsed=settings.collapsed or {};local key=self.page..":"..row.groupHeader;settings.collapsed[key]=not settings.collapsed[key];self:BuildView();return end
 if row.spellID then self.filters.recipe=row.spellID end
 if row.slot then self.filters.equipmentSlot=row.slot end
 local destination=row.jump or ({gearcompare="gear",repcompare="reputation",currencycompare="currency",achievementcompare="achievements",questcompare="quests",petcompare="pets",recipecompare="recipes",recipecatalog="recipes"})[self.page]
 if destination then self:Jump(destination,row.character)
 elseif row.itemID then self:Jump("search",row.character,tostring(row.itemID))
 else self:Detail(row) end
end
function U:SelectCell(record,column)
 local row={};for key,v in pairs(record) do row[key]=v end
 row.character=record.cellCharacters and record.cellCharacters[column] or record.character
 row.link=record.cellLinks and record.cellLinks[column] or record.link
 local extra=record.detail or "";if extra==table.concat(record.cells or {},"\n") then extra="" end
 row.detail=(record.cellDetails and record.cellDetails[column] or "")..(extra~="" and ("\n"..extra) or "");row.detailRich=true
 row._record=record;self.selected=row;self:Detail(row);self:MarkSelection(record)
end
function U:MarkSelection(record)
 for _,row in ipairs(self.rows) do row.selection:SetAlpha(row.data==record and .12 or 0) end
end
function U:ColumnMap(view)
 local total=0;local widths={};for i=1,#view.columns do widths[i]=view.widths and view.widths[i] or (i==1 and 205 or 150);total=total+widths[i]+5 end
 local available=self.tableArea:GetWidth();local map={};local used=0
 if total<=available then local grow=(available-total)/math.max(1,#view.columns);for i=1,#view.columns do map[#map+1]={i=i,x=used,w=widths[i]+grow};used=used+widths[i]+grow+5 end
 else
  map[1]={i=1,x=0,w=math.min(widths[1],available*.4)};used=map[1].w+5
  local start=2+(self.columnOffset or 0)
  for i=start,#view.columns do local w=math.min(widths[i],available-used);if w<55 then break end;map[#map+1]={i=i,x=used,w=w};used=used+w+5 end
 end
 self.columnMap=map;self.columnOverflow=total>available
 return map
end
function U:CellButton(row,j)
 local cell=row.cellButtons[j];if cell then return cell end
 cell=CreateFrame("Button",nil,row);cell.icon=cell:CreateTexture(nil,"ARTWORK");cell.icon:SetPoint("LEFT",3,0);cell.icon:SetSize(24,24)
 cell:SetScript("OnClick",function(a) if a.record then U:SelectCell(a.record,a.column) end end)
 cell:SetScript("OnDoubleClick",function(a) if a.record then U:SelectCell(a.record,a.column);U:ActivateRow(U.selected) end end)
 cell:SetScript("OnEnter",function(a) local link=a.record and a.record.cellLinks and a.record.cellLinks[a.column];if link then GameTooltip:SetOwner(a,"ANCHOR_RIGHT");pcall(GameTooltip.SetHyperlink,GameTooltip,link);GameTooltip:Show() end end)
 cell:SetScript("OnLeave",function() GameTooltip:Hide() end);cell:Hide();row.cellButtons[j]=cell;return cell
end
function U:PaintTable(view)
 local map=self:ColumnMap(view);local font=tonumber(E.db and E.db.general and E.db.general.fontSize) or 11
 local multiline=self.page=="summary" or self.page=="recipes" or self.page=="skills" or view.kind=="equipment_matrix"
 local rowHeight=view.rowHeight and math.max(view.rowHeight,font+12) or (self.page=="summary" and math.max(40,font*2+12) or multiline and math.max(40,font*2+12) or self.page=="reputation" and math.max(38,font+14) or math.max(30,font+10))
 local visible=math.min(#self.rows,math.max(1,math.floor((self.tableArea:GetHeight()-32)/rowHeight)))
 self.visible=visible;self.offset=math.max(0,math.min(self.offset or 0,math.max(0,#view.rows-visible)))
 for index,h in ipairs(self.headers) do
  local c=map[index];local b=self.sortButtons[index]
  if c then h:SetText(view.columns[c.i]);h:ClearAllPoints();h:SetPoint("TOPLEFT",self.tableArea,"TOPLEFT",c.x+8,-3);h:SetSize(c.w-16,22);h:SetJustifyH(view.numericColumns and view.numericColumns[c.i] and "RIGHT" or "LEFT");h:Show();b.column=c.i;b:ClearAllPoints();b:SetPoint("TOPLEFT",self.tableArea,"TOPLEFT",c.x,0);b:SetSize(c.w,27);shown(b,not view.fixedOrder) else h:Hide();b:Hide() end
 end
 for n,row in ipairs(self.rows) do local r=n<=visible and view.rows[self.offset+n];row.data=r
  if r then
   row:ClearAllPoints();row:SetPoint("TOPLEFT",self.tableArea,"TOPLEFT",0,-30-(n-1)*rowHeight);row:SetSize(self.tableArea:GetWidth(),rowHeight-1);row:Show()
   row.shade:SetAlpha(n%2==0 and .025 or 0);row.selection:SetAlpha(self.selected and (self.selected==r or self.selected._record==r) and .12 or 0)
   local iconColumn=view.iconColumn or ((self.page=="gear" or self.page=="recipes") and 2) or ((self.page=="stock" or self.page=="search") and 1)
   row.icon:Hide();row.bar:Hide();for _,b in ipairs(row.cellButtons) do b:Hide() end
   for j,font in ipairs(row.cells) do local c=map[j]
    if c then
     local indent=0
     if c.i==iconColumn and r.link then local texture=r.itemID and select(10,GetItemInfo(r.itemID)) or r.spellID and select(3,GetSpellInfo(r.spellID)) or r.link:find("item:",1,true) and select(10,GetItemInfo(r.link))
      row.icon:ClearAllPoints();row.icon:SetPoint("LEFT",row,"LEFT",c.x+3,0);row.icon:SetSize(24,24);row.icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark");row.icon:Show();indent=29
     end
     font:ClearAllPoints();font:SetPoint("LEFT",row,"LEFT",c.x+8+indent,0);font:SetSize(math.max(20,c.w-16-indent),rowHeight-3);font:SetJustifyH(view.numericColumns and view.numericColumns[c.i] and "RIGHT" or "LEFT");font:SetText(r.cells[c.i] or "");S:Font(font,nil,r.cellStates and r.cellStates[c.i]);font:Show()
     if r.cellCharacters and r.cellCharacters[c.i] then
      local cell=self:CellButton(row,j);cell.record=r;cell.column=c.i;cell:ClearAllPoints();cell:SetPoint("LEFT",row,"LEFT",c.x,0);cell:SetSize(c.w,rowHeight-1);cell:Show()
      if r.cellLinks and r.cellLinks[c.i] then
       cell.icon:SetTexture(select(10,GetItemInfo(r.cellLinks[c.i])) or "Interface\\Icons\\INV_Misc_QuestionMark");cell.icon:Show()
       font:ClearAllPoints();font:SetPoint("LEFT",row,"LEFT",c.x+31,0);font:SetWidth(math.max(20,c.w-36))
      else cell.icon:Hide() end
     end
    else font:Hide() end
   end
   if r.percent then row.bar:ClearAllPoints();row.bar:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",4,1);row.bar:SetSize(math.max(1,math.min(270,self.tableArea:GetWidth())*r.percent),3);row.bar:SetTexture(unpack(S.blue));row.bar:Show() end
  else row:Hide();for _,b in ipairs(row.cellButtons) do b:Hide() end end
 end
 if self.selected then self:Detail(self.selected) elseif view.rows[1] and view.rows[1].cellCharacters then self:SelectCell(view.rows[1],2) elseif view.rows[1] then self:Detail(view.rows[1]) else self:Detail(nil) end
end
function U:PaintGrid(view)
 self:EnsureLegacyGrid()
 for _,list in ipairs({self.rows,self.headers,self.sortButtons}) do for _,w in ipairs(list) do w:Hide() end end
 local slots=view.containerSlots or {};local width=self.tableArea:GetWidth();local cols=math.max(3,math.floor(width/48));local visible=math.min(#self.grid,cols*math.max(1,math.floor((self.tableArea:GetHeight()-28)/48)))
 self.gridTitle:SetWidth(width)
 self.visible=visible;self.gridColumns=cols;self.gridOffset=math.max(0,math.min(self.gridOffset or 0,math.max(0,#slots-visible)))
 self.gridTitle:SetText((view.characterCount or 0)..T(" character(s) · "," karakter · ")..#slots..T(" slots"," slot"));self.gridTitle:Show()
 for i,b in ipairs(self.grid) do local r=i<=visible and slots[self.gridOffset+i];b.data=r
  if r then
   b:ClearAllPoints();b:SetPoint("TOPLEFT",self.tableArea,"TOPLEFT",((i-1)%cols)*48,-28-math.floor((i-1)/cols)*48);b:Show()
   b.icon:SetTexture(r.icon or (r.id and "Interface\\Icons\\INV_Misc_QuestionMark" or nil));b.count:SetText(r.count and r.count>1 and r.count or "")
   b.location:SetText("")
  else b:Hide() end
 end
 self:Detail(self.selected)
end
function U:PaintDashboard(view)
 for _,list in ipairs({self.rows,self.headers,self.sortButtons}) do for _,w in ipairs(list) do w:Hide() end end
 local available=self.dashboardChild:GetWidth();local columns=available>=900 and 3 or 2;local gap=12
 local font=tonumber(E.db and E.db.general and E.db.general.fontSize) or 11
 local heroHeight=math.max(86,font*5+28);local height=math.max(240,font*17+42)
 for n,hero in ipairs(self.hero) do
  local data=view.hero[n];hero.data=data;hero:ClearAllPoints();hero:SetPoint("TOPLEFT",self.dashboardChild,"TOPLEFT",(n-1)*(available/3),0);hero:SetSize(available/3-8,heroHeight-4)
  hero.caption:SetText(data.label);hero.caption:SetWidth(available/3-20);hero.value:SetText(data.value);hero.value:SetWidth(available/3-20);hero.description:SetText(data.text);hero.description:SetWidth(available/3-20);hero:Show()
  hero.caption:SetHeight(font+4);hero.value:ClearAllPoints();hero.value:SetPoint("TOPLEFT",0,-font-12);hero.value:SetHeight(font+14);hero.description:ClearAllPoints();hero.description:SetPoint("TOPLEFT",0,-font*2-30);hero.description:SetHeight(font*2+4)
 end
 self.heroRule:ClearAllPoints();self.heroRule:SetPoint("TOPLEFT",self.dashboardChild,"TOPLEFT",0,-heroHeight+3);self.heroRule:SetSize(available,1);self.heroRule:Show()
 local rows=columns==3 and 2 or 3
 self.dashboardChild:SetHeight(math.max(self.body:GetHeight(),heroHeight+rows*(height+gap)));self.dashboardScroll:Show()
 for n,card in ipairs(self.cards) do local data=view.cards[n];card.data=data
  if data then
   local wide=columns==3 and n>3 or columns==2 and n==5
   local count=wide and (columns==3 and 2 or 1) or columns;local width=(available-gap*(count-1))/count
   local column=columns==3 and (n<=3 and n-1 or n-4) or ((n-1)%2);local row=columns==3 and (n<=3 and 0 or 1) or math.floor((n-1)/2)
   card:SetSize(width,height);card:ClearAllPoints();card:SetPoint("TOPLEFT",self.dashboardChild,"TOPLEFT",column*(width+gap),-heroHeight-row*(height+gap));card.title:SetText(data.title);card.title:SetWidth(width-24);card:Show()
   local y=38
   for i,entry in ipairs(card.entries) do local record=data.lines[i];entry.data=record
    if record then local entryHeight=record.detail and math.max(50,font*3+18) or math.max(36,font*2+10)
     entry:ClearAllPoints();entry:SetPoint("TOPLEFT",10,-y);entry:SetSize(width-20,entryHeight);entry.title:SetWidth(width-28);entry.title:SetHeight(record.detail and font+4 or math.max(32,font*2+4));entry.title:SetText(record.text);S:Font(entry.title,nil,record.detail and "blue" or record.role or "blue");entry.description:ClearAllPoints();entry.description:SetPoint("TOPLEFT",2,-font-8);entry.description:SetHeight(math.max(23,(font-2)*2+4));entry.description:SetText(record.detail or "");entry.description:SetWidth(width-28);S:Font(entry.description,9,record.role or "muted");entry.rule:SetWidth(width-28);entry:Show();y=y+entryHeight
    else entry:Hide() end
   end
  else card:Hide() end
 end
end
function U:SortRows(view)
 if view.preserveOrder or view.fixedOrder then return end
 local col,desc=self.sortColumn or 1,self.sortDescending
 -- Keys live only for this sort; rows and later column changes stay independent.
 local keys={}
 local function key(row)
  local k=keys[row]
  if not k then local value=(row.sortValues or row.cells)[col] or "";k={value=value,numeric=tonumber(value)};keys[row]=k end
  return k
 end
 table.sort(view.rows,function(a,b)
  if a.pinned~=b.pinned then return not a.pinned end
  local ka,kb=key(a),key(b);local x,y=ka.numeric,kb.numeric
  if not x or not y then
   ka.text=ka.text or tostring(ka.value):lower();kb.text=kb.text or tostring(kb.value):lower();x,y=ka.text,kb.text
  end
  if x==y then ka.tie=ka.tie or table.concat(a.cells," ");kb.tie=kb.tie or table.concat(b.cells," ");return ka.tie<kb.tie end
  if desc then return x>y end;return x<y
 end)
end
function U:Paint()
 if not self.workspaceReady or self.painting then return end;self.painting=true
 local v=self.view
 self.noticeVisible=self.lastViewError or v and (v.missing or v.error or v.stale) or false
 self.notice:SetText(self.lastViewError and T("Local view failed. Previous results retained; use Refresh to retry.","A helyi nézet olvasása megszakadt. Korábbi eredmény megmarad; újrapróbálás: Frissítés.") or v and (v.missing and (T("Missing collector: ","Hiányzó adatgyűjtő: ")..v.missing) or v.error and T("Local refresh failed; previous data is retained. Retry or open Data freshness.","A helyi frissítés megszakadt; a korábbi adatok megmaradtak. Próbáld újra vagy nyisd meg az Adatfrissességet.") or v.stale and T("Refreshing; showing the last successful snapshot.","Frissítés alatt; az utolsó sikeres mentést mutatjuk.") or "") or "")
 self:Layout();self:PaintSidebar()
 for _,b in ipairs(self.grid) do b:Hide() end;for _,b in ipairs(self.cards) do b:Hide() end;for _,b in ipairs(self.hero) do b:Hide() end;self.heroRule:Hide();self.dashboardScroll:Hide();self.gridTitle:Hide();self.empty:Hide()
 shown(self.tableHeader,v and v.kind~="dashboard" and v.kind~="containers" and self.page~="talentboard" and self.page~="calendarboard")
 if not (v and v.characterScreen) and G.PersonalCharacterUI and G.PersonalCharacterUI.root then G.PersonalCharacterUI.root:Hide() end
 if G.PersonalBoards.root then G.PersonalBoards.root:Hide() end
 if G.PersonalBoards.scroll then G.PersonalBoards.scroll:Hide() end
 if not v then
  for _,pool in ipairs({self.rows,self.headers,self.sortButtons}) do for _,frame in ipairs(pool) do frame:Hide() end end
  for _,frame in ipairs({self.previous,self.next,self.columnsPrevious,self.columnsNext,self.characterPrevious,self.characterNext}) do frame:Hide() end
  self:Detail(nil);self.emptyText:SetText(self.lastViewError and T("This character's local data could not be read. Use Refresh to retry.","Ennek a karakternek a helyi adatai nem olvashatók. Újrapróbálás: Frissítés.") or T("Reading the selected local data...","A kiválasztott helyi adatok olvasása..."));self.empty:Show();self.painting=false;return
 end
 self.title:SetText(v.title or self:PageLabel(self.page))
 if v.characterScreen then
  for _,pool in ipairs({self.rows,self.headers,self.sortButtons}) do for _,f in ipairs(pool) do f:Hide() end end
  for _,f in ipairs({self.tableHeader,self.detailFrame,self.previous,self.next,self.columnsPrevious,self.columnsNext,self.characterPrevious,self.characterNext}) do f:Hide() end
  G.PersonalCharacterUI:Paint(v);self.painting=false;return
 end
 if self.page=="talentboard" or self.page=="calendarboard" then
  shown(self.columnsPrevious,false);shown(self.columnsNext,false);shown(self.characterPrevious,false);shown(self.characterNext,false)
  G.PersonalBoards:Paint();self.painting=false;return
 end
 if v.kind=="dashboard" then self:PaintDashboard(v)
 elseif v.kind=="containers" then self:PaintGrid(v)
 else self:SortRows(v);self:PaintTable(v) end
 local count=v.kind=="containers" and #(v.containerSlots or {}) or #(v.rows or {})
 if v.kind~="dashboard" and count==0 then
  local text
  if v.chooseCharacter then text=T("Choose a character in the left sidebar. This page will remain open.","Válassz karaktert a bal oldali listából. Ez a nézet megnyitva marad.")
  elseif v.emptyReason then text=v.emptyReason
  elseif v.missing then text=T("This category needs ","Ehhez az adatkörhöz szükséges: ")..v.missing.."\n"..T("Enable the collector, log in on this character, and observe the relevant data.","Kapcsold be az adatgyűjtőt, lépj be ezzel a karakterrel, és nyisd meg az érintett adatforrást.")
  elseif v.error then text=T("The local read failed. Open Data freshness for details, or retry. This is not an empty inventory.","A helyi olvasás megszakadt. Részletek az Adatfrissességnél; a frissítés újrapróbálható. Ez nem üres készletet jelent.")
  elseif self.page=="bags" and self.storageSource=="Bank" and self.query=="" then text=T("No bank slots are saved for this scope. Log in on the character and open the bank to record its bags and slots.","Ehhez a hatókörhöz nincs mentett bankslot. Lépj be a karakterrel, és nyisd meg a bankot a banktáskák és slotok rögzítéséhez.")
  elseif v.indexState then text=T("Reading local data...","Helyi adatok olvasása...").."\n"..(I.progress and (I.progress.done.." / "..I.progress.total) or "")
  elseif #P:Characters(nil,self.group,self.filters)==0 or self.query~="" then text=T("No records match the selected scope and filters.","Nincs találat a kiválasztott hatókörrel és szűrőkkel.").."\n"..#P:Refresh()..T(" local characters are known. Clear filters to return."," saját karakter ismert. A szűrők törlésével visszatérhetsz.")
  else text=T("There is no observed record in this category. Open Data freshness to see how this character can refresh it.","Ebben az adatkörben nincs megfigyelt bejegyzés. Az Adatfrissesség megmutatja, hogyan frissíthető ezzel a karakterrel.") end
  self.emptyText:SetText(text);self.empty:Show()
 end
 local rows=v.rows or {};local first=count>0 and ((v.kind=="containers" and self.gridOffset or self.offset)+1) or 0
 local last=math.min(count,first+(self.visible or 0)-1)
 self.status:SetText(first.."-"..math.max(0,last).." / "..count.." · "..(v.summary or v.note or T("Local observed data","Helyi megfigyelt adat")))
 shown(self.previous,count>(self.visible or 0));shown(self.next,count>(self.visible or 0))
 shown(self.columnsPrevious,self.columnOverflow==true and v.kind~="containers" and v.kind~="dashboard");shown(self.columnsNext,self.columnOverflow==true and v.kind~="containers" and v.kind~="dashboard")
 shown(self.characterPrevious,(v.characterCount or 0)>4);shown(self.characterNext,(v.characterCount or 0)>4)
 self.painting=false
end
function U:ConfigureActions()
 if not self.workspaceReady then return end
 local actions={}
 local function action(en,hu,fn,w) actions[#actions+1]={T(en,hu),fn,w} end
 if self.page:find("compare",1,true) then action("Open character details","Karakter részletei",function() self:ActivateRow(self.selected) end,135)
 elseif self.page=="gear" or self.page=="loot" or self.page=="upgrades" or self.page=="stock" or self.page=="search" then
  action("Item stock","Tárgy készlete",function() local row=self.selected;if row and row.itemID then self:Jump("search",row.character,tostring(row.itemID)) end end,115)
 elseif self.page=="health" then action("Open category","Adatkör megnyitása",function() self:ActivateRow(self.selected or self.view and self.view.rows[1]) end,145) end
 if self.page=="charactersheet" then
  action("Find upgrades for selected item","Keress upgrade-et",function()
   if not self.filters.upgradeSlot then self.status:SetText(T("Select an equipped item first.","Előbb kattints arra a felszerelt itemre, amit le szeretnél cserélni."));return end
   G.PersonalCharacterUI.showUpgradeResults=true;self.status:SetText(T("Starting upgrade search...","Upgrade-keresés indítása..."))
   self.filters.upgradeSearch=true;self.filters.upgradeCharacter=self.character;self.filters.upgradeRequest=(self.filters.upgradeRequest or 0)+1
   G.PersonalProviders:Start("merfin");self:BuildView()
  end,145)
  for _,size in ipairs({5,10,25}) do local value=size;action(size.." players",size.." fő",function() self.filters.instanceSize=value;if self.filters.upgradeSearch then G.PersonalCharacterUI.showUpgradeResults=true end;self:BuildView() end,65) end
 elseif self.page=="bags" then
  for _,source in ipairs({{"Bags","Táskák","Bag"},{"Bank","Bank","Bank"},{"Keyring","Keyring","Keyring"}}) do local choice=source;action(choice[1],choice[2],function() self.storageSource=choice[3];self.filters.containerKey=nil;self:BuildView() end,85) end
  action("Guild bank","Guildbank",function() self:ShowPage("guildbank") end,95)
 elseif self.page=="recipes" or self.page=="recipecompare" or self.page=="recipecatalog" then

  
 elseif self.page=="health" then
  action("Remove...","Eltávolítás...",function() if self.selected and self.selected.character then self.character=self.selected.character end;self:OpenDelete() end,112)
  action("Group...","Csoport...",function() self:OpenGroupPicker() end,85)
  action("Local archive","Helyi archívum",function() self:OpenLocalArchive() end,125)
  action("Realm...","Realm...",function() self:OpenRealmPurge() end,85)
 elseif self.page=="auctions" or self.page=="guildbank" then action("Local data...","Helyi adatok...",function() if self.selected and self.selected.character then self.character=self.selected.character end;self:OpenActions() end,125)
 elseif self.page=="talentboard" or self.page=="calendarboard" then
  action("Data freshness","Adatfrissesség",function() self:ShowPage("health") end,125)
 elseif self.page=="summary" or self.page=="dashboard" then
 else
 end
 if self.page=="loot" or self.page=="upgrades" then action("Read catalogue","Katalógus olvasása",function() G.PersonalProviders:Start(true);self:RequestRefresh() end,145) end
 if self.page:find("compare",1,true) then action("Characters...","Karakterek...",function() self:OpenCompare() end,110) end
 for i,b in ipairs(self.actionButtons) do local a=actions[i];b.active=a~=nil;if a then b:SetText(a[1]);b.action=a[2];b.preferredWidth=a[3];b:Show() else b:Hide() end end
 self:Layout()
end
function U:OpenGroupPicker()
 local key=self.selected and self.selected.character or self.character;local c=key and P:Get(key)
 if not c then G.Error(T("Choose a local character first.","Előbb válassz saját karaktert."));return end
 if not self.groupPicker then
  local f=CreateFrame("Frame","GRM335WorkspaceGroupPicker",UIParent);self.groupPicker=f;f:SetSize(430,170);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true);S:Frame(f)
  self.groupPickerTitle=label(f,"",14,-14,400,"gold")
  self.groupPickerMenu=self.Dropdown(f,14,-51,400,function() return {{value="",label=T("No group","Nincs csoport")},{value="raid",label="Raid"},{value="craft",label="Craft"},{value="bank",label="Bank"}} end,function(group) self.groupDraft=group end)
  local save=button(f,T("Save group","Csoport mentése"),function() P:SetGroup(self.groupTarget,self.groupDraft or "");f:Hide();self:RequestRefresh() end);save:SetPoint("BOTTOMLEFT",14,14);save:SetWidth(220)
  local cancel=button(f,T("Cancel","Mégse"),function() f:Hide() end);cancel:SetPoint("BOTTOMRIGHT",-14,14)
  table.insert(UISpecialFrames,"GRM335WorkspaceGroupPicker")
 end
 self.groupTarget=key;self.groupDraft=c.group or "";self.groupPickerTitle:SetText(c.name.." / "..c.realm);UIDropDownMenu_SetText(self.groupPickerMenu,self.groupDraft~="" and self.groupDraft or T("No group","Nincs csoport"));self.groupPicker:Show()
end
function U:OpenContainerChooser()
 if not self.containerChooser then
  local f=CreateFrame("Frame","GRM335WorkspaceContainerChooser",UIParent);self.containerChooser=f;f:SetSize(570,140);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");S:Frame(f);f:EnableMouse(true)
  label(f,T("Choose an observed container","Megfigyelt tároló kiválasztása"),14,-12,530,"gold")
  self.containerMenu=self.Dropdown(f,14,-47,530,function()
   local out={{value="",label=T("All containers of this source","E forrás minden tárolója")}}
   for _,c in ipairs(P:Characters(self.character,self.group,self.filters)) do local raw=P:Source("Containers",c)
    for name,r in pairs(raw and raw.Containers or {}) do
     local id=tonumber(tostring(name):match("Bag(%-?%d+)"));local source=id==-2 and "Keyring" or id and id>=0 and id<=4 and "Bag" or "Bank"
     if source==(self.storageSource or "Bag") then out[#out+1]={value=c.key.."/"..name,label=c.name.." / "..name.." · "..tostring(r.freeslots or "?").." / "..tostring(r.size or "?")} end
    end
   end;return out
  end,function(key) self.filters.containerKey=key;self.gridOffset=0;f:Hide();self:BuildView() end)
  local close=button(f,T("Close","Bezárás"),function() f:Hide() end);close:SetPoint("BOTTOMRIGHT",-15,12)
  table.insert(UISpecialFrames,"GRM335WorkspaceContainerChooser")
 end
 UIDropDownMenu_SetText(self.containerMenu,T("Select container...","Válassz tárolót..."));self.containerChooser:Show()
end
function U:Create(content)
 if self.workspaceReady then return end
 local frame=CreateFrame("Frame",nil,content);frame:SetAllPoints(content);self.frame=frame;G.UI.frames.contentTabs.PERSONAL=frame
 self.rows={};self.headers={};self.sortButtons={};self.grid={};self.cards={};self.hero={};self.chapterButtons={};self.subButtons={};self.actionButtons={};self.characterButtons={}
 self.filters=self.filters or {};self.filters.grouped=false;self.filters.containerGrid=true;self.filters.source=nil;self.storageSource="Bag";self.filters.instanceSize=self.filters.instanceSize or 5
 self.page="summary";self.surface="summary";self.displayModes={};self.chapter=1;self.character=nil;self.charExplicit=false;self.group=nil;self.query="";self.offset=0
 self.side=CreateFrame("Frame",nil,frame);S:Frame(self.side)
 local function scopeMenu(field,en,hu,y)
  label(self.side,T(en,hu),9,y,150,"gold")
  return self.Dropdown(self.side,8,y-20,164,function()
   local values,seen={{value="",label=T("All","Mind")}},{}
   for _,c in ipairs(P:Refresh()) do local value=c[field];if value and not seen[value] then seen[value]=true;values[#values+1]={value=value,label=value} end end;return values
  end,function(value) self.filters[field]=value;self:SelectCharacter(nil) end)
 end
 self.accountMenu=scopeMenu("account","Account","Account",-8);self.realmMenu=scopeMenu("realm","Realm","Realm",-65)
 label(self.side,T("Group","Csoport"),9,-122,150,"gold")
 self.groupMenu=self.Dropdown(self.side,8,-142,164,function() return {{value="",label=T("All groups","Minden csoport")},{value="raid",label="Raid"},{value="craft",label="Craft"},{value="bank",label="Bank"}} end,function(value) self.group=value;self:SelectCharacter(nil) end)
 UIDropDownMenu_SetText(self.accountMenu,T("All accounts","Minden account"));UIDropDownMenu_SetText(self.realmMenu,T("All realms","Minden realm"));UIDropDownMenu_SetText(self.groupMenu,T("All groups","Minden csoport"))
 self.allCharacters=button(self.side,T("All characters","Összes karakter"),function() self:SelectCharacter(nil) end);self.allCharacters:SetPoint("TOPLEFT",8,-8);self.allCharacters:SetSize(164,30)
 for n=1,24 do local b=button(self.side,"",function() end);b:SetSize(164,36);b:SetPoint("TOPLEFT",8,-223-(n-1)*38);b.nameLabel=label(b,"",7,-1,150);b.metaLabel=label(b,"",7,-17,150,"muted");S:Font(b.metaLabel,9,"muted");b:SetScript("OnClick",function(row) if row.character then self:SelectCharacter(row.character.key) end end);self.characterButtons[n]=b end
 self.side:EnableMouseWheel(true);self.side:SetScript("OnMouseWheel",function(_,d) self.charOffset=math.max(0,(self.charOffset or 0)-d*3);self:PaintSidebar() end)
 self.healthButton=button(self.side,T("Data freshness","Adatfrissesség"),function() self:ShowPage("health") end);self.healthButton:SetPoint("BOTTOMLEFT",8,8);self.healthButton:SetSize(164,26)
 self.resetButton=button(self.side,T("Data / settings","Adatok / beállítások"),function() self:OpenPersonalDataMenu() end);self.resetButton:SetPoint("BOTTOMLEFT",8,38);self.resetButton:SetSize(164,24)
 self.dashboardButton=button(self.side,T("Character dashboard","Karakterlap"),function() self:OpenCharacterDashboard() end);self.dashboardButton:SetPoint("BOTTOMLEFT",8,66);self.dashboardButton:SetSize(164,24)
 self.scope=label(frame,"",184,-39,500,"blue");S:Font(self.scope,10,"blue");self.title=label(frame,"",184,-59,500,"gold");S:Font(self.title,15,"gold")
 self.search=CreateFrame("EditBox",nil,frame,"InputBoxTemplate");self.search:SetAutoFocus(false);self.search:SetMaxLetters(160);S:Control(self.search)
 self.search:SetTextInsets(6,6,0,0)
 self.searchHint=label(self.search,T("Item, recipe or ID","Item, recept vagy ID"),6,-3,180,"muted");self.searchHint:SetHeight(20)
 self.search:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
 self.search:SetScript("OnTextChanged",function(box) self.query=box:GetText() or "";shown(self.searchHint,self.query=="");self:RequestRefresh() end)
 local function search() self.query=self.search:GetText() or "";self.search:ClearFocus();self:BuildView() end
 self.search:SetScript("OnEnterPressed",search)
 self.searchButton=button(frame,T("Search","Keresés"),search)
 self.refreshButton=button(frame,T("Refresh","Frissítés"),function()
  local m=_G.MortoizeCarboniteRevisited;local b=m and m.CharacterBridge
  if self.page=="availablequests" and b and b.InvalidateQuests then b:InvalidateQuests() end
  P:Invalidate();self:BuildView()
 end)
 for i,c in ipairs(chapters) do local index=i;local b=button(frame,T(c[1],c[2]),function() self.chapter=index;self:ShowSurface(chapters[index][3][1]) end);self.chapterButtons[i]=b end
 for i=1,10 do local b=button(frame,"",function() end);b:SetScript("OnClick",function(a) if a.target then self:ShowSurface(a.target) end end);self.subButtons[i]=b end
 self.modeMenu=self.Dropdown(frame,0,0,210,function() return N:Choices(self) end,function(mode) self:SetDisplayMode(mode) end);self.modeMenu:Hide()
 for i=1,8 do local b=button(frame,"",function() end);b:SetScript("OnClick",function(a) if a.action then a.action() end end);self.actionButtons[i]=b end
 self.notice=label(frame,"",184,-155,700,"gold")
 self.contentRule=S:Rule(frame)
 self.body=CreateFrame("Frame",nil,frame);self.tableArea=CreateFrame("Frame",nil,self.body)
 self.tableHeader=CreateFrame("Frame",nil,self.tableArea);self.tableHeader:SetPoint("TOPLEFT");S:Raised(self.tableHeader)
 self.dashboardScroll=CreateFrame("ScrollFrame","GRM335WorkspaceDashboardScroll",self.body,"UIPanelScrollFrameTemplate");self.dashboardScroll:SetPoint("TOPLEFT")
 self.dashboardChild=CreateFrame("Frame",nil,self.dashboardScroll);self.dashboardChild:SetSize(700,800);self.dashboardScroll:SetScrollChild(self.dashboardChild);self.dashboardScroll:Hide()
 local dashboardBar=_G["GRM335WorkspaceDashboardScrollScrollBar"];if dashboardBar then S:Control(dashboardBar) end
 self.detailFrame=CreateFrame("Frame",nil,self.body);S:Raised(self.detailFrame);self.detailTitle=label(self.detailFrame,"",10,-10,260,"gold");self.detailTitle:SetHeight(40)
 self.detailScroll=CreateFrame("ScrollFrame","GRM335WorkspaceDetailScroll",self.detailFrame,"UIPanelScrollFrameTemplate");self.detailScroll:SetPoint("TOPLEFT",10,-55)
 self.detailChild=CreateFrame("Frame",nil,self.detailScroll);self.detailChild:SetSize(240,400);self.detailScroll:SetScrollChild(self.detailChild);self.detailText=label(self.detailChild,"",0,0,230);self.detailText:SetJustifyV("TOP")
 local scroll=_G["GRM335WorkspaceDetailScrollScrollBar"];if scroll then S:Control(scroll) end
 for i=1,12 do
  self.headers[i]=label(self.tableHeader,"",0,0,100,"gold")
  local b=CreateFrame("Button",nil,self.tableArea);b:SetScript("OnClick",function(a) self:Sort(a.column) end);self.sortButtons[i]=b
 end
 for i=1,40 do
  local row=CreateFrame("Button",nil,self.tableArea);row.cells={};row.cellButtons={};row.icon=row:CreateTexture(nil,"ARTWORK");row.bar=row:CreateTexture(nil,"BACKGROUND")
  row.shade=row:CreateTexture(nil,"BACKGROUND");row.shade:SetAllPoints();row.shade:SetTexture(1,1,1);row.selection=row:CreateTexture(nil,"BACKGROUND");row.selection:SetAllPoints();row.selection:SetTexture(unpack(S.blue));row.selection:SetAlpha(0)
  row.rule=S:Rule(row);row.rule:SetPoint("BOTTOMLEFT");row.rule:SetPoint("BOTTOMRIGHT");row.rule:SetHeight(1)
  local highlight=row:CreateTexture(nil,"HIGHLIGHT");highlight:SetAllPoints();highlight:SetTexture(unpack(S.blue));highlight:SetAlpha(.12)
  for j=1,12 do row.cells[j]=label(row,"",0,0,100) end

  row:SetScript("OnClick",function(a,which)
   if not a.data then return end;self.selected=a.data;self:Detail(a.data);self:MarkSelection(a.data)
   if which=="RightButton" then self:OpenRowActions();return end
   if self.page=="summary" then self:ActivateRow(a.data);return end
   local link=a.data.link
   if link and IsShiftKeyDown() then local chat=ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow();if chat and chat:IsShown() then chat:Insert(link) end
   elseif link and IsControlKeyDown() and link:find("item:",1,true) and DressUpItemLink then DressUpItemLink(link) end
  end)
  row:RegisterForClicks("LeftButtonUp","RightButtonUp");row:SetScript("OnDoubleClick",function(a) if a.data then self:ActivateRow(a.data) end end)
  row:SetScript("OnEnter",function(a) if a.data and a.data.link then GameTooltip:SetOwner(a,"ANCHOR_RIGHT");pcall(GameTooltip.SetHyperlink,GameTooltip,a.data.link);GameTooltip:Show() end end)
  row:SetScript("OnLeave",function() GameTooltip:Hide() end);row:Hide();self.rows[i]=row
 end
 self.gridTitle=label(self.tableArea,"",0,0,700,"gold")
 function self:EnsureLegacyGrid()
  if #self.grid>0 then return end
 for i=1,144 do
  local b=CreateFrame("Button",nil,self.tableArea);b:SetSize(43,43);S:Frame(b);b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetPoint("TOPLEFT",2,-2);b.icon:SetPoint("BOTTOMRIGHT",-2,2);b.icon:SetTexCoord(.08,.92,.08,.92)
  b.count=label(b,"",0,0,40);b.count:ClearAllPoints();b.count:SetPoint("BOTTOMRIGHT",-1,0);b.count:SetJustifyH("RIGHT")
  b.location=label(b,"",2,-1,40);S:Font(b.location,8)
  b:SetScript("OnClick",function(a)
   local r=a.data;if not r then return end
   local countFilters={};for k,v in pairs(self.filters) do countFilters[k]=v end;countFilters.sources={};for k,v in pairs(self.filters.sources or {}) do countFilters.sources[k]=v end;countFilters.sources.GuildBank=false
   local counts=r.id and I:Counts(r.id,countFilters)
   local row={character=r.character,guild=r.guild,itemID=r.id,link=r.link,detailId="container:"..tostring(r.character or r.guild)..":"..r.container..":"..r.slot,cells={r.id and (GetItemInfo(r.id) or ("item:"..r.id)) or T("Empty slot","Üres slot"),r.characterName,r.source,r.count or "",V.Stamp(r.at)},detail=r.characterName.." / "..r.source.."\n"..T("Stack: ","Stack: ")..tostring(r.count or 0).."\n"..T("Known personal total: ","Ismert személyes összeg: ")..tostring(counts and counts.total or "?").."\n"..V.Stamp(r.at)}
   self.selected=row;self:Detail(row)
   if r.link and IsControlKeyDown() and DressUpItemLink then DressUpItemLink(r.link)
   elseif r.link and IsShiftKeyDown() then local chat=ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow();if chat and chat:IsShown() then chat:Insert(r.link) end end
  end)
  b:SetScript("OnEnter",function(a) if a.data and a.data.link then GameTooltip:SetOwner(a,"ANCHOR_RIGHT");pcall(GameTooltip.SetHyperlink,GameTooltip,a.data.link);GameTooltip:Show() end end);b:SetScript("OnLeave",function() GameTooltip:Hide() end);b:Hide();self.grid[i]=b
 end
 end

 local function openDashboardRecord(button)
  local data=button.data;if not data or not data.jump then return end
  if data.storageSource then self.storageSource=data.storageSource;self.filters.containerKey=nil end
  if data.build then G.PersonalBoards.group=data.build end
  self.character=data.character;self.charExplicit=true;self:ShowPage(data.jump)
 end
 for i=1,3 do
  local b=CreateFrame("Button",nil,self.dashboardChild);b.caption=label(b,"",0,-3,200,"muted");S:Font(b.caption,9,"muted");b.value=label(b,"",0,-24,200,i==2 and "gold" or "blue");S:Font(b.value,17,i==2 and "gold" or "blue");b.value:SetHeight(26);b.description=label(b,"",0,-54,200,"muted");S:Font(b.description,9,"muted");b.description:SetHeight(28);b:SetScript("OnClick",openDashboardRecord);b:Hide();self.hero[i]=b
 end
 self.heroRule=S:Rule(self.dashboardChild)
 for i=1,5 do
  local panel=CreateFrame("Frame",nil,self.dashboardChild);S:Raised(panel);panel.title=label(panel,"",12,-10,200,"gold");S:Font(panel.title,13,"gold");panel.entries={}
  for n=1,6 do
   local link=CreateFrame("Button",nil,panel);link.title=label(link,"",2,-3,200,"blue");link.title:SetHeight(32);link.description=label(link,"",2,-25,200,"muted");S:Font(link.description,9,"muted");link.description:SetHeight(23)
   link.rule=S:Rule(link);link.rule:SetPoint("BOTTOMLEFT",2,0);link.rule:SetHeight(1)
   link:SetScript("OnClick",openDashboardRecord);link:Hide();panel.entries[n]=link
  end
  panel:Hide();self.cards[i]=panel
 end
 self.empty=CreateFrame("Frame",nil,self.tableArea);self.emptyText=label(self.empty,"",20,-40,600);self.emptyText:SetHeight(140);self.emptyText:SetJustifyH("CENTER")
 local reset=button(self.empty,T("Clear filters","Szűrők törlése"),function() self:ClearFilters() end);reset:SetPoint("TOPLEFT",20,-190);reset:SetWidth(145)
 local health=button(self.empty,T("Data freshness","Adatfrissesség"),function() self:ShowPage("health") end);health:SetPoint("TOPLEFT",180,-190);health:SetWidth(145)
 self.status=label(frame,"",184,0,900);self.status:ClearAllPoints();self.status:SetPoint("BOTTOMLEFT",184,3);self.status:SetPoint("BOTTOMRIGHT",-12,3);self.status:SetHeight(22)
 self.previous=button(frame,"<",function() if self.view and self.view.kind=="containers" then self.gridOffset=math.max(0,(self.gridOffset or 0)-(self.visible or 1)) else self.offset=math.max(0,(self.offset or 0)-(self.visible or 1)) end;self:Paint() end);self.previous:SetSize(30,23);self.previous:SetPoint("BOTTOMLEFT",184,26)
 self.next=button(frame,">",function() if self.view and self.view.kind=="containers" then self.gridOffset=(self.gridOffset or 0)+(self.visible or 1) else self.offset=(self.offset or 0)+(self.visible or 1) end;self:Paint() end);self.next:SetSize(30,23);self.next:SetPoint("BOTTOMLEFT",219,26)
 self.columnsPrevious=button(frame,T("< columns","< oszlopok"),function() self.columnOffset=math.max(0,(self.columnOffset or 0)-1);self:Paint() end);self.columnsPrevious:SetSize(94,23);self.columnsPrevious:SetPoint("BOTTOMRIGHT",-115,26)
 self.columnsNext=button(frame,T("columns >","oszlopok >"),function() self.columnOffset=math.min(math.max(0,#(self.view and self.view.columns or {})-2),(self.columnOffset or 0)+1);self:Paint() end);self.columnsNext:SetSize(94,23);self.columnsNext:SetPoint("BOTTOMRIGHT",-12,26)
 self.characterPrevious=button(frame,T("< characters","< karakterek"),function() self.filters.characterOffset=math.max(0,(self.filters.characterOffset or 0)-4);self:BuildView() end);self.characterPrevious:SetSize(120,23);self.characterPrevious:SetPoint("BOTTOMLEFT",270,26)
 self.characterNext=button(frame,T("characters >","karakterek >"),function() local count=self.view and self.view.characterCount or 0;self.filters.characterOffset=math.min(math.max(0,math.floor((count-1)/4)*4),(self.filters.characterOffset or 0)+4);self:BuildView() end);self.characterNext:SetSize(120,23);self.characterNext:SetPoint("BOTTOMLEFT",395,26)
 self.tableArea:EnableMouseWheel(true);self.tableArea:SetScript("OnMouseWheel",function(_,delta) if self.view and self.view.kind=="containers" then self.gridOffset=math.max(0,(self.gridOffset or 0)-delta*(self.gridColumns or 1)*2) else self.offset=math.max(0,(self.offset or 0)-delta*3) end;self:Paint() end)
 frame:SetScript("OnShow",function() self:UpdateCharacterLabel();self:ConfigureActions();self:BuildView() end)
 frame:SetScript("OnHide",function()
  self.job=nil;self.dirty=true;GameTooltip:Hide()
  for _,name in ipairs({"rowActions","viewSettings","detailFilters","archiveFrame","purgeFrame","filterFrame","compareFrame","actionsFrame","confirmFrame","deleteFrame","groupPicker","containerChooser"}) do if self[name] then self[name]:Hide() end end
  if G.PersonalBoards.dayFrame then G.PersonalBoards.dayFrame:Hide() end
 end)
 frame:SetScript("OnSizeChanged",function() self:Layout();self:Paint() end)
 frame:SetScript("OnUpdate",function()
  if self.pendingAt and GetTime()>=self.pendingAt then self:BuildView() end
  if self.job then
   local started=debugprofilestop and debugprofilestop() or 0;local steps=0
   repeat
    local ok,result=coroutine.resume(self.job);steps=steps+1
    if not ok then self.job=nil;self.lastViewError=tostring(result);self:Paint();self.status:SetText(self.lastViewError);break end
    if coroutine.status(self.job)=="dead" then self.job=nil;self.lastViewError=nil;self.view=result;self:RebindSelection(result);self:Paint();if self.itemRefreshPending or self.refreshAfterJob then self.itemRefreshPending=nil;self.refreshAfterJob=nil;self:RequestRefresh() end;break end
   until steps>=(debugprofilestop and 8 or 2) or debugprofilestop and debugprofilestop()-started>=2
  end
 end)
 for _,region in ipairs({self.side:GetRegions()}) do if region.GetObjectType and region:GetObjectType()=="FontString" then region:Hide() end end
 self.accountMenu:Hide();self.realmMenu:Hide();self.groupMenu:Hide();self.dashboardButton:Hide()
 self.workspaceReady=true;self.ready=true;self:Layout();self:PaintSidebar();self:ConfigureActions();frame:Hide()
end
G.On("PERSONAL_INDEX_STATE",function() if U.PersonalChanged then U:PersonalChanged(nil,false,"Index") else U:RequestRefresh() end end)
G.On("PERSONAL_PROVIDERS_READY",function() if U.PersonalChanged then U:PersonalChanged(nil,false,"Providers") else U:RequestRefresh() end end)
