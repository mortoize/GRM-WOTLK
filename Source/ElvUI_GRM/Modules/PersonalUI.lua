if not GRM335 or not GRM335.Enabled then return end
local G,E=GRM335,ElvUI[1]
local P,V,S=G.Personal,G.PersonalViews,G.Style
local UI={page="summary",offset=0,rows={},headers={},query="",dirty=true,filters={},sortColumn=1,sortDescending=false}
G.PersonalUI=UI
local function T(en,hu) return G.Translate(en,hu) end
local function label(parent,value,x,y,width,role)
 local f=parent:CreateFontString(nil,"OVERLAY");f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);f:SetWidth(width);f:SetHeight(18);f:SetJustifyH("LEFT");S:Font(f,nil,role);f:SetText(value or "");return f
end
local function button(parent,value,x,y,width,func)
 local f=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");f:SetSize(width,25);f:SetPoint("TOPLEFT",x,y);f:SetText(value);S:Control(f);f:SetScript("OnClick",func);return f
end
local function edit(parent,x,y,width)
 local f=CreateFrame("EditBox",nil,parent,"InputBoxTemplate");f:SetSize(width,25);f:SetPoint("TOPLEFT",x,y);f:SetAutoFocus(false);f:SetMaxLetters(160);S:Control(f);f:SetScript("OnEscapePressed",function(self) self:ClearFocus() end);return f
end
function UI.PlaceDropdown(f,x,y,width)
 f:ClearAllPoints();f:SetPoint("TOPLEFT",x-20,y+3);f:SetSize(width+28,32)
 local text=_G[f:GetName().."Text"]
 text:ClearAllPoints();text:SetPoint("LEFT",f,"LEFT",28,3);text:SetWidth(width-34);text:SetHeight(18);text:SetJustifyH("LEFT")
 f.grmBounds={x=x,y=y,width=width,height=22}
end
local function dropdown(parent,x,y,width,values,choose)
 UI.dropdownSerial=(UI.dropdownSerial or 0)+1
 local f=CreateFrame("Frame","GRM335PersonalDropdown"..UI.dropdownSerial,parent,"UIDropDownMenuTemplate")
 UIDropDownMenu_SetWidth(f,width-20,0)
 local skins=E:GetModule("Skins",true);if skins and skins.HandleDropDownBox then skins:HandleDropDownBox(f,width+24) end
 S:Font(_G[f:GetName().."Text"])
 UI.PlaceDropdown(f,x,y,width)
 UIDropDownMenu_Initialize(f,function()
  for _,entry in ipairs(values()) do
   local info=UIDropDownMenu_CreateInfo();info.text=entry.label;info.value=entry.value
   info.func=function() UIDropDownMenu_SetSelectedValue(f,entry.value);UIDropDownMenu_SetText(f,entry.label);choose(entry.value) end
   info.checked=f.selectedValue==entry.value;UIDropDownMenu_AddButton(info)
  end
 end)
 return f
end
UI.Dropdown=dropdown
function UI:RequestRefresh()
 self.dirty=true
 if self.frame and self.frame:IsShown() then self.pendingAt=(GetTime and GetTime() or 0)+0.15 end
end
function UI:BuildView()
 self.dirty=false;self.offset=0;self.view=nil
 local page,key,query,group=self.page,self.character,self.query,self.group
 self.job=coroutine.create(function() return V:Get(page,key,query,group,self.filters) end)
 self.status:SetText(T("Reading local data...","Helyi adatok olvasása..."))
end
function UI:Paint()
 local view=self.view;if not view then return end
 self:Layout()
 if self.recipeColour then
  if self.page=="recipes" then self.recipeColour:SetText(({[0]=T("All skill-up colours","Minden skill-up szín"),"Orange","Yellow","Green","Grey"})[self.filters.skillColour or 0]);self.recipeColour:Show() else self.recipeColour:Hide() end
 end
 if G.PersonalBoards and G.PersonalBoards:Paint() then return end
 if self.previous then self.previous:Show();self.next:Show() end
 self:SortRows(view)
 self.title:SetText(view.title)
 local width=math.max(300,self.frame:GetWidth()-210);local count=#view.columns
 for i,h in ipairs(self.headers) do
  local b=self.sortButtons and self.sortButtons[i]
  if i<=count then h:SetWidth(width/count-8);h:ClearAllPoints();h:SetPoint("TOPLEFT",self.frame,"TOPLEFT",196+(i-1)*width/count,-113);h:SetText(view.columns[i]);h:Show();if b then b:ClearAllPoints();b:SetPoint("TOPLEFT",196+(i-1)*width/count,-106);b:SetSize(width/count,26);b:Show() end
  else h:Hide();if b then b:Hide() end end
 end
 local visible=math.min(#self.rows,math.max(1,math.floor((self.frame:GetHeight()-212)/26)))
 for index,row in ipairs(self.rows) do
  local data=index<=visible and view.rows[self.offset+index]
  row.data=data
  if data then
   row:Show();row:SetWidth(width)
   for col,font in ipairs(row.cells) do
    if col<=count then font:ClearAllPoints();font:SetPoint("LEFT",row,"LEFT",(col-1)*width/count+4,0);font:SetWidth(width/count-8);font:SetText(data.cells[col] or "");font:Show() else font:Hide() end
   end
  else row:Hide() end
 end
 self.visible=visible
 local missing=view.missing and (T("Missing module: ","Hiányzó modul: ")..view.missing..". ") or ""
 self.status:SetText(missing..#view.rows..T(" entries · local data · "," tétel · helyi adat · ")..(view.note or ""))
end
function UI:SortRows(view)
 if view.sortedColumn==self.sortColumn and view.sortedDescending==self.sortDescending then return end
 local col,descending=self.sortColumn,self.sortDescending
 table.sort(view.rows,function(a,b)
  if a.pinned~=b.pinned then return not a.pinned end
  local av,bv=(a.sortValues or a.cells)[col] or "",(b.sortValues or b.cells)[col] or ""
  local an,bn=tonumber(av),tonumber(bv);if an and bn then av,bv=an,bn else av,bv=tostring(av):lower(),tostring(bv):lower() end
  if av==bv then return table.concat(a.cells," ")<table.concat(b.cells," ") end
  if descending then return av>bv end;return av<bv
 end)
 view.sortedColumn=col;view.sortedDescending=descending
end
function UI:Sort(column)
 if self.sortColumn==column then self.sortDescending=not self.sortDescending else self.sortColumn=column;self.sortDescending=false end
 local d=P:DB();d.settings.viewSort=d.settings.viewSort or {};d.settings.viewSort[self.page]={column=self.sortColumn,descending=self.sortDescending}
 self:Paint()
end
function UI:ShowPage(page)
 self.page=page;self.query="";if self.search then self.search:SetText("") end
 local all=page=="summary" or page=="repcompare" or page=="search" or page=="health" or page=="stock" or page:find("compare",1,true)
 if not self.charExplicit then self.character=not all and P:SelfKey() or nil end
 local saved=P:DB().settings.viewSort and P:DB().settings.viewSort[page]
 self.sortColumn=saved and saved.column or 1;self.sortDescending=saved and saved.descending or false
 if self.pageMenu then UIDropDownMenu_SetText(self.pageMenu,V:PageName(page)) end
 self:UpdateCharacterLabel()
 self:BuildView()
end
function UI:UpdateCharacterLabel()
 if not self.characterMenu then return end
 local c=self.character and P:Get(self.character)
 UIDropDownMenu_SetText(self.characterMenu,c and (c.name.." / "..c.realm.." ("..c.account..")") or T("All local characters","Összes saját karakter"))
end
function UI:Layout()
 if not self.characterMenu or not self.searchLabel then return end
 local width=math.max(600,self.frame:GetWidth()-210)
 local characterWidth=math.min(380,math.max(240,math.floor(width*.48)))
 local searchX=196+characterWidth+16;local searchWidth=width-characterWidth-16
 self.title:ClearAllPoints();self.title:SetPoint("TOPLEFT",self.frame,"TOPLEFT",196,-12);self.title:SetWidth(math.max(180,width-190));self.title:SetHeight(22)
 self.characterLabel:ClearAllPoints();self.characterLabel:SetPoint("TOPLEFT",196,-47);self.characterLabel:SetWidth(characterWidth)
 self.PlaceDropdown(self.characterMenu,196,-70,characterWidth)
 self.searchLabel:ClearAllPoints();self.searchLabel:SetPoint("TOPLEFT",searchX,-47);self.searchLabel:SetWidth(searchWidth)
 self.search:ClearAllPoints();self.search:SetPoint("TOPLEFT",searchX,-70);self.search:SetSize(searchWidth,25)
 self.recipeColour:ClearAllPoints();self.recipeColour:SetPoint("TOPRIGHT",self.frame,"TOPRIGHT",-14,-10)
 self.PlaceDropdown(self.pageMenu,10,-36,168);self.PlaceDropdown(self.groupMenu,10,-98,168)
end
function UI:Create(content)
 if self.ready then return end
 if self.frame then self.frame:Hide() end
 local frame=CreateFrame("Frame",nil,content);frame:Hide();frame:SetAllPoints(content);self.frame=frame
 G.UI.frames.contentTabs.PERSONAL=frame
 self.title=label(frame,T("Own characters","Saját karakterek"),196,-12,550,"gold")
 label(frame,T("View","Nézet"),10,-10,170,"gold")
 self.pageMenu=dropdown(frame,10,-33,168,function()
  local values={};for _,page in ipairs(V.Pages) do values[#values+1]={value=page[1],label=T(page[2],page[3])} end;return values
 end,function(value) UI:ShowPage(value) end)
 UIDropDownMenu_SetText(self.pageMenu,V:PageName(self.page))
 self.characterLabel=label(frame,T("Character / source","Karakter / forrás"),196,-47,250)
 self.characterMenu=dropdown(frame,196,-60,340,function()
  local values={{value="all",label=T("All local characters","Összes saját karakter")}}
  for _,c in ipairs(P:Refresh()) do values[#values+1]={value=c.key,label=c.name.." / "..c.realm.." ("..c.account..")"} end;return values
 end,function(value) UI.character=value~="all" and value or nil;UI.charExplicit=true;UI:BuildView() end)
 UIDropDownMenu_SetText(self.characterMenu,T("All local characters","Összes saját karakter"))
 self.search=edit(frame,550,-60,245)
 self.search:SetScript("OnTextChanged",function(box) UI.query=box:GetText() or "";UI:RequestRefresh() end)
 self.searchLabel=label(frame,T("Search","Keresés"),550,-47,245)
 self.recipeColour=button(frame,T("All skill-up colours","Minden skill-up szín"),810,-60,170,function() local n=((UI.filters.skillColour or 0)+1)%5;UI.filters.skillColour=n>0 and n or nil;UI:BuildView() end);self.recipeColour:Hide()
 self.groupLabel=label(frame,T("Character group","Karaktercsoport"),10,-76,168)
 self.groupMenu=dropdown(frame,10,-98,168,function() return {{value="",label=T("All groups","Minden csoport")},{value="raid",label="Raid"},{value="craft",label="Craft"},{value="bank",label="Bank"}} end,function(value) UI.group=value;UI:BuildView() end)
 UIDropDownMenu_SetText(self.groupMenu,T("All groups","Minden csoport"))
 self.headers={};for i=1,5 do self.headers[i]=label(frame,"",196,-113,100,"gold") end
 self.sortButtons={}
 for i=1,5 do local column=i;local b=CreateFrame("Button",nil,frame);b:SetPoint("TOPLEFT",196,-106);b:SetSize(100,26);b:SetScript("OnClick",function() UI:Sort(column) end);self.sortButtons[i]=b end
 for i=1,24 do
  local row=CreateFrame("Button",nil,frame);row:SetSize(600,26);row:SetPoint("TOPLEFT",196,-137-(i-1)*26);row.cells={}
  local highlight=row:CreateTexture(nil,"HIGHLIGHT");highlight:SetAllPoints();highlight:SetTexture(unpack(S.blue));highlight:SetAlpha(0.12)
  for col=1,5 do local f=row:CreateFontString(nil,"OVERLAY");f:SetJustifyH("LEFT");S:Font(f);row.cells[col]=f end
  row:SetScript("OnEnter",function(self)
   if not self.data then return end
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   if self.data.link then pcall(GameTooltip.SetHyperlink,GameTooltip,self.data.link) end
   if not self.data.link then GameTooltip:AddLine(table.concat(self.data.cells,"\n"),1,1,1,true) end
   if self.data.detail then GameTooltip:AddLine(self.data.detail,1,1,1,true) end
   if self.data.achievementID and self.data.character and GetAchievementNumCriteria then
    local raw=P:Source("Achievements",P:Get(self.data.character));local complete=raw and raw.Achievements and raw.Achievements[self.data.achievementID]==true
    for index=1,GetAchievementNumCriteria(self.data.achievementID) do
     local name,_,_,_,required=GetAchievementCriteriaInfo(self.data.achievementID,index)
     local _,done,amount=P:Call("GetCriteriaInfo",self.data.character,self.data.achievementID,index)
     GameTooltip:AddLine(tostring(name or "Criterion")..": "..((complete or done) and "OK" or not (raw and raw.lastUpdate) and "?" or tostring(amount or 0).." / "..tostring(required or "?")),1,1,1,true)
    end
   end
   if self.data.stamp then GameTooltip:AddLine(V.Stamp(self.data.stamp),.7,.7,.7) end
   GameTooltip:Show()
  end)
  row:SetScript("OnLeave",function() GameTooltip:Hide() end)
  row:SetScript("OnClick",function(self)
   UI.selected=self.data
   local link=self.data and self.data.link
   if link and IsShiftKeyDown() then local chat=ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow();if chat and chat:IsShown() then chat:Insert(link) end
   elseif link and IsControlKeyDown() and DressUpItemLink and link:find("item:",1,true) then DressUpItemLink(link) end
  end)
  row:Hide();self.rows[i]=row
 end
 frame:EnableMouseWheel(true);frame:SetScript("OnMouseWheel",function(_,delta) UI.offset=math.max(0,math.min(math.max(0,#(UI.view and UI.view.rows or {})-(UI.visible or 1)),UI.offset-delta*3));UI:Paint() end)
 self.previous=button(frame,T("Previous","Előző"),196,-510,90,function() UI.offset=math.max(0,UI.offset-(UI.visible or 1));UI:Paint() end)
 self.next=button(frame,T("Next","Következő"),292,-510,90,function() UI.offset=math.min(math.max(0,#(UI.view and UI.view.rows or {})-(UI.visible or 1)),UI.offset+(UI.visible or 1));UI:Paint() end)
 self.previous:ClearAllPoints();self.previous:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",196,35)
 self.next:ClearAllPoints();self.next:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",292,35)
 button(frame,T("Refresh local view","Helyi nézet frissítése"),10,-146,168,function() P:Invalidate();UI:BuildView() end)
 button(frame,T("Set group","Csoport beállítása"),10,-177,168,function() if UI.character then P:SetGroup(UI.character,UI.group or "") end;UI:RequestRefresh() end)
 button(frame,T("Remove character...","Karakter eltávolítása..."),10,-208,168,function() UI:OpenDelete() end)
 button(frame,T("Online profession link","Online szakmalink"),10,-239,168,function() if G.GuildProfiles then G.GuildProfiles:OpenLinkWindow() end end)
 button(frame,T("Help","Súgó"),10,-270,168,function() G.OpenHelp("personal") end)
 button(frame,T("Filters...","Szűrők..."),10,-301,168,function() UI:OpenFilters() end)
 button(frame,T("Compare characters...","Összevetett karakterek..."),10,-332,168,function() UI:OpenCompare() end)
 button(frame,T("Craft inputs","Craft alapanyagok"),10,-363,168,function()
  local row=UI.selected;local spell=row and (row.spellID or row.link and tonumber(row.link:match("spell:(%d+)")))
  if spell then UI.filters.recipe=spell;UI.character=row.character or UI.character;UI.charExplicit=true;UI:ShowPage("craftplan") end
 end)
 button(frame,T("Local actions...","Helyi műveletek..."),10,-394,168,function() UI:OpenActions() end)
 self.status=label(frame,"",10,-550,900);self.status:ClearAllPoints();self.status:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",10,7);self.status:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-10,7);self.status:SetHeight(22)
 frame:SetScript("OnShow",function() if UI.dirty or not UI.view then UI:BuildView() else UI:Paint() end end)
 frame:SetScript("OnHide",function() UI.job=nil;UI.dirty=true;GameTooltip:Hide() end)
 frame:SetScript("OnSizeChanged",function() UI:Layout();UI:Paint() end)
 frame:SetScript("OnUpdate",function()
  if UI.pendingAt and GetTime()>=UI.pendingAt then UI.pendingAt=nil;UI:BuildView() end
  if UI.job then
   local ok,result=coroutine.resume(UI.job)
   if not ok then UI.job=nil;UI.status:SetText(tostring(result))
   elseif coroutine.status(UI.job)=="dead" then UI.job=nil;UI.view=result;UI:Paint() end
  end
 end)
 self:Layout();frame:Hide()
 self.ready=true
end
function UI:OpenDelete()
 local c=self.character and P:Get(self.character)
 if not c then G.Error(T("Choose one local character first.","Előbb válassz egy saját karaktert."));return end
 if c.key==P:SelfKey() then G.Error(T("Cannot remove the logged-in character.","A bejelentkezett karakter nem távolítható el."));return end
 if not self.deleteFrame then
  local f=CreateFrame("Frame","GRM335PersonalDelete",UIParent);self.deleteFrame=f;f:SetSize(480,245);f:SetPoint("CENTER");S:Frame(f);f:SetFrameStrata("DIALOG");f:EnableMouse(true)
  self.deleteText=label(f,"",15,-15,450,"gold");self.deleteText:SetHeight(54)
  local check=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate");check:SetSize(24,24);check:SetPoint("TOPLEFT",15,-75);S:Control(check);self.deleteSource=check
  label(f,T("Also remove from DataStore (affects Altoholic)","DataStore-ból is törlöm (az Altoholicra is hat)"),45,-78,410)
  local description=label(f,T("Old imports will stay excluded. The next real login recreates this character. Guild notes/history remain separate.","Régi importból nem kerül vissza. Következő valódi belépéskor újra felveszi. A guildnote és előzmény külön marad."),15,-115,450);description:SetHeight(65)
  button(f,T("Remove local record","Helyi bejegyzés törlése"),15,-195,230,function()
   local key=UI.deleteKey;local checked=UI.deleteSource:GetChecked()
   local ok,err=P:Delete(key,checked==true or checked==1)
   if not ok then G.Error(err);return end
   f:Hide();UI.character=nil;UI:UpdateCharacterLabel();UI:RequestRefresh()
  end)
  button(f,T("Cancel","Mégse"),255,-195,100,function() f:Hide() end)
  table.insert(UISpecialFrames,"GRM335PersonalDelete")
 end
 self.deleteKey=c.key;self.deleteSource:SetChecked(false);self.deleteText:SetText(c.name.." / "..c.realm.."\n"..T("Remove from the local character list?","Eltávolítás a saját karakterlistából?"));self.deleteFrame:Show()
end
G.On("PERSONAL_UPDATED",function(_,key,metadataOnly,domain) if UI.PersonalChanged then UI:PersonalChanged(key,metadataOnly,domain) else UI:RequestRefresh() end end)
