-- Native ElvUI character panels inside the existing personal workspace.
if not GRM335 or not GRM335.Enabled then return end
local G=GRM335;local U,S,V,R=G.PersonalUI,G.Style,G.PersonalViews,G.PersonalProviders
local C={sections={},texts={},buttons={},controls={},collapsed={}};G.PersonalCharacterUI=C
local function T(a,b) return G.Translate(a,b) end
local function bridge() local m=_G.MortoizeCarboniteRevisited;return m and m.CharacterBridge end
local function place(f,parent,x,y,w,h) f:ClearAllPoints();f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);f:SetSize(w,h);f:Show() end
local function font(parent)
 local f=parent:CreateFontString(nil,"OVERLAY");f:SetJustifyH("LEFT");f:SetJustifyV("TOP");S:Font(f);return f
end
function C:Text(text,x,y,w,h,role,size)
 self.nt=self.nt+1;local f=self.texts[self.nt];if not f then f=font(self.content);self.texts[self.nt]=f end
 place(f,self.child,x,y,w,h);S:Font(f,size,role);f:SetText(text or "");return f
end
function C:Section(title,x,y,w,h)
 self.ns=self.ns+1;local f=self.sections[self.ns]
 if not f then
  f=CreateFrame("Frame",nil,self.child);f:EnableMouse(false);S:Frame(f)
  -- This is a grouping outline, not another opaque surface over the scroll
  -- subtree. Keep ElvUI's edge but remove the fill even if native frame levels
  -- are reassigned when the main window is raised or the scroll child shown.
  local backdrop=f:GetBackdrop();if backdrop then backdrop.bgFile=nil;f:SetBackdrop(backdrop) end
  f.ignoreFrameTemplates=true;f.ignoreBackdropColors=true;f.ignoreBorderColors=true
  f.title=font(f);self.sections[self.ns]=f
 end
 f:SetFrameLevel(self.child:GetFrameLevel()+1)
 place(f,self.child,x,y,w,h);if f.SetBackdropBorderColor then f:SetBackdropBorderColor(unpack(S.gold)) end
 place(f.title,f,10,8,w-20,21);S:Font(f.title,12,"gold");f.title:SetText(title);return f
end
function C:Button(text,x,y,w,h,action,data,icon,selected)
 self.nb=self.nb+1;local b=self.buttons[self.nb]
 if not b then
  b=CreateFrame("Button",nil,self.content);b.label=font(b);b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetTexCoord(.08,.92,.08,.92)
  S:Frame(b);b:SetScript("OnClick",function(a) if a.action then a.action(a.data) end end)
  b:SetScript("OnEnter",function(a)
   if a.data and a.data.achievementID and a.data.character then a.data.link=G.Personal:Call("GetAchievementLink",a.data.character,a.data.achievementID) end
   if not a.data or not(a.data.link or a.data.detail)then return end;GameTooltip:SetOwner(a,"ANCHOR_RIGHT")
   if a.data.link then pcall(GameTooltip.SetHyperlink,GameTooltip,a.data.link) end
   if a.data.detail then GameTooltip:AddLine(a.data.detail,.8,.85,.9,true) end;GameTooltip:Show()
  end);b:SetScript("OnLeave",function() GameTooltip:Hide() end);self.buttons[self.nb]=b
 end
 b:SetParent(self.content);b:SetFrameLevel(self.content:GetFrameLevel()+1)
 place(b,self.child,x,y,w,h);b:SetAlpha(1);b.action=action;b.data=data;b:EnableMouse(true)
 local left=8
 if icon then place(b.icon,b,3,3,math.min(34,h-6),math.min(34,h-6));b.icon:SetTexture(icon);left=h else b.icon:Hide() end
 place(b.label,b,left,4,math.max(1,w-left-6),h-6);b.label:SetText(text or "");b.label:SetJustifyH("LEFT");S:Font(b.label);S:Select(b,selected==true,false);return b
end
function C:Control(text,x,y,w,action,enabled)
 self.nc=self.nc+1;local b=self.controls[self.nc]
 if not b then b=CreateFrame("Button",nil,self.content,"UIPanelButtonTemplate");b.grmTextButton=true;b:SetText("");S:Control(b);b:SetScript("OnClick",function(a) if a.action then a.action() end end);self.controls[self.nc]=b end
 b:SetFrameLevel(self.content:GetFrameLevel()+1)
 b.profession=nil;if b.grmSelected then S:Select(b,false,false) end
 place(b,self.child,x,y,w,24);b:SetText(text);b.action=action;if enabled==false then b:Disable() else b:Enable() end;return b
end
function C:SyncLayers()
 if not self.content then return end
 -- Native scroll/parent levels can change after the initial Create call.
 local level=self.child:GetFrameLevel()+3
 if self.content:GetFrameLevel()~=level then self.content:SetFrameLevel(level) end
end
function C:Create()
 self.root=CreateFrame("Frame",nil,U.body);self.root:SetAllPoints(U.body)
 self.scroll=CreateFrame("ScrollFrame","GRM335CharacterScroll",self.root,"UIPanelScrollFrameTemplate");self.scroll:SetPoint("TOPLEFT",0,0)
 self.child=CreateFrame("Frame",nil,self.scroll);self.child:SetSize(700,600);self.scroll:SetScrollChild(self.child)
 local bar=_G.GRM335CharacterScrollScrollBar;if bar then S:Control(bar) end
 self.scroll:EnableMouseWheel(true);self.scroll:SetScript("OnMouseWheel",function(a,d)
  local current=a.GetVerticalScroll and a:GetVerticalScroll() or 0;local maximum=math.max(0,C.child:GetHeight()-a:GetHeight());a:SetVerticalScroll(math.max(0,math.min(maximum,current-d*45)))
 end)
 -- Section backgrounds are siblings below all interactive content. FontStrings
 -- on the scroll child itself would be covered by the opaque section frames.
 self.content=CreateFrame("Frame",nil,self.child);self.content:SetAllPoints(self.child);self:SyncLayers()
 self.root:HookScript("OnShow",function() C:SyncLayers() end)
 self.menu=U.Dropdown(self.content,12,-40,250,function()return C.menuChoices or {}end,function(value)
  if C.menuFilter then U.filters[C.menuFilter]=value;U.offset=0;C.selectedRecipe=nil;U:BuildView() end
 end)
end
function C:Begin(v)
 if not self.root then self:Create() end
 self.root:Show();self:SyncLayers();self.width=math.max(260,U.body:GetWidth()-28);self.scroll:SetSize(self.width,U.body:GetHeight());self.child:SetWidth(self.width)
 if self.classIcon then self.classIcon:Hide() end
 for _,pool in ipairs({self.sections,self.texts,self.buttons,self.controls}) do for _,f in ipairs(pool) do f:Hide();if f.progress then f.progress:Hide() end end end;self.menu:Hide();self.nt=0;self.nb=0;self.ns=0;self.nc=0
 local context=v.page..":"..tostring(v.character and v.character.key)..":"..tostring(U.query)
 if self.context~=context then self.context=context;U.offset=0;self.scroll:SetVerticalScroll(0);self.selectedRecipe=nil;self.recipeOffset=0 end
 local note=v.note
 if v.characterScreen=="gear" then note=v.targetItem and (T("Upgrade target: ","Upgrade célpont: ")..v.targetItem.cells[1].." · "..v.targetItem.cells[2].." · "..tostring(U.filters.instanceSize or 5)..T(" players"," fő")) or T("Click the equipped item you want to replace, then choose 5 / 10 / 25 players.","Kattints a lecserélendő felszerelt itemre, majd válassz 5 / 10 / 25 főt.") end
 if v.characterScreen~="quests" then self:Text(note,6,2,self.width-12,32,"muted") end
end
function C:Finish(height,v,count)
 self.child:SetHeight(math.max(height,U.body:GetHeight()));if self.scroll.UpdateScrollChildRect then self.scroll:UpdateScrollChildRect() end
 U.status:SetText((count or #v.rows)..T(" entries · "," bejegyzés · ")..(v.summary or v.stamp and V.Stamp(v.stamp) or v.note or ""))
end
function C:Pages(count,y,size)
 size=math.max(1,size or 40)
 local offset=math.min(math.floor((U.offset or 0)/size)*size,math.max(0,math.floor(math.max(0,count-1)/size)*size));U.offset=offset
 self:Control("<",8,y,35,function() U.offset=math.max(0,U.offset-size);self.scroll:SetVerticalScroll(0);U:Paint() end,offset>0)
 self:Text((count>0 and offset+1 or 0).."-"..math.min(count,offset+size).." / "..count,50,y+4,170,20,"muted")
 self:Control(">",225,y,35,function() U.offset=math.min(math.max(0,count-1),U.offset+size);self.scroll:SetVerticalScroll(0);U:Paint() end,offset+size<count)
 return offset+1,math.min(count,offset+size)
end
function C:Menu(choices,key,selected,x,y,w)
 self.menuChoices=choices;self.menuFilter=key;U.PlaceDropdown(self.menu,x,-y,w);local title=selected or ""
 for _,r in ipairs(choices) do if r.value==selected then title=r.label end end
 self.menu:SetFrameLevel(self.content:GetFrameLevel()+2)
 if self.menu.backdrop then self.menu.backdrop:SetFrameLevel(self.menu:GetFrameLevel()-1) end
 local arrow=_G[self.menu:GetName().."Button"];if arrow then arrow:SetFrameLevel(self.menu:GetFrameLevel()+1) end
 UIDropDownMenu_SetText(self.menu,title);self.menu:Show()
end
local leftSlots={1,2,3,15,5,9,4,19};local rightSlots={10,6,7,8,11,12,13,14}
function C:Gear(v)
 local width=self.width;local wide=width>=900;local gearWidth=wide and math.floor(width*.58) or width
 local fontSize=tonumber(ElvUI[1].db.general.fontSize) or 11;local step=math.max(49,fontSize*3+12);local sheetHeight=math.max(640,step*8+173)
 self:Section(T("Equipment","Felszerelés"),0,40,gearWidth,sheetHeight)
 local middle=gearWidth>=540 and 132 or 0;local half=(gearWidth-28-middle)/2;local x=18+half
 if middle>0 then
  if not self.classIcon then self.classIcon=self.content:CreateTexture(nil,"ARTWORK") end
  place(self.classIcon,self.child,x+24,130,72,72);self.classIcon:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
  local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[v.character.class];if coords then self.classIcon:SetTexCoord(unpack(coords)) else self.classIcon:Hide() end
  self:Text(v.character.name,x,218,middle-8,42,"gold",14)
  self:Text(G.PersonalWorkspaceModels:Class(v.character).."\n"..(v.spec or "?").."\n"..(v.distribution or "?"),x,268,middle-8,100,nil,12)
  self:Text(T("Saved equipment","Mentett felszerelés"),x,380,middle-8,52,"muted",10)
 end
 local bySlot={};for _,r in ipairs(v.rows) do bySlot[r.slot]=r end
 local function item(r,bx,by,bw)
  if not r then return end
  local icon=r.link and select(10,GetItemInfo(r.link)) or "Interface\\Icons\\INV_Misc_QuestionMark"
  local label=r.cells[1].."  |cffd7b56d"..(r.cells[3]~="" and ("ilvl "..r.cells[3])or "").."|r\n"..r.cells[2]
  self:Button(label,bx,by,bw,step-4,function(row)
   U.selected=row
   if not IsControlKeyDown() and not IsShiftKeyDown() then
    U.filters.upgradeSlot=row.slot;U.filters.upgradeSearch=nil;U.filters.upgradeCharacter=nil;U:BuildView()
   end
   if row.link and IsControlKeyDown() and DressUpItemLink then DressUpItemLink(row.link)
   elseif row.link and IsShiftKeyDown() then local chat=ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow();if chat and chat:IsShown() then chat:Insert(row.link) end end
  end,r,icon,r.slot==v.upgradeSlot)
 end
 for i,slot in ipairs(leftSlots) do item(bySlot[slot],10,76+(i-1)*step,half) end
 for i,slot in ipairs(rightSlots) do item(bySlot[slot],18+half+middle,76+(i-1)*step,half) end
 local weaponWidth=(gearWidth-40)/3;local weaponY=84+8*step
 for i,slot in ipairs({16,17,18}) do item(bySlot[slot],10+(i-1)*(weaponWidth+10),weaponY,weaponWidth) end
 self:Text(v.score or "",12,weaponY+step,gearWidth-24,65,"muted",10)
 local sx,sy,sw=wide and gearWidth+10 or 0,wide and 40 or sheetHeight+52,wide and width-gearWidth-10 or width
 local statHeight=sheetHeight
 self:Section(T("Character stats","Karakterstatok"),sx,sy,sw,statHeight)
 local statY=sy+34
 for _,r in ipairs(v.stats or {}) do self:Text(r.title,sx+12,statY,sw-24,19,"gold");self:Text(r.text,sx+12,statY+20,sw-24,43,nil,10);statY=statY+66 end
 self:Text(T("Saved: ","Mentve: ")..V.Stamp(v.statsAt),sx+12,sy+statHeight-30,sw-24,24,"muted",10)
 local y=wide and sheetHeight+52 or sheetHeight*2+64
 self:Section((v.targetItem and (v.targetItem.cells[1].." · "..v.targetItem.cells[2].." · "..tostring(U.filters.instanceSize or 5)..T(" players"," fő")) or T("Upgrades / loot sources","Upgrade-ek / lootforrások")),0,y,width,math.max(140,126+math.min(40,#(v.upgrades or {}))*96))
 self:Text(v.upgradeNote,12,y+32,width-24,55,"muted",10)
 local first,last=self:Pages(#(v.upgrades or {}),y+90);local ry=y+124
 for n=first,last do local r=v.upgrades[n];local result=r.result;local partial=result.partial or result.reason or result.uncertain
  local names={};for _,source in ipairs(r.sources) do names[#names+1]=(source.groupSize or "?")..T(" players · "," fő · ")..source.source end
  local text=r.name.."  |cff65cf84+"..string.format("%.2f",r.delta).." GLS|r · "..(v.targetItem and v.targetItem.cells[1] or tostring(r.slot)).." · "..tostring(r.profile)..(partial and T(" · PARTIAL"," · RÉSZLEGES") or "").."\n"..table.concat(names,"\n",1,math.min(3,#names))
  self:Button(text,12,ry,width-160,90,nil,{link=r.link,detail=table.concat(names,"\n")},select(10,GetItemInfo(r.link)))
  self:Control("Merfin AtlasLoot",width-142,ry+8,130,function() if not R:OpenSource(r.sources[1]) then G.Error(T("Merfin AtlasLoot cannot be opened here.","A Merfin AtlasLoot itt nem nyitható meg.")) end end)
  ry=ry+96
 end
 self:Finish(math.max(y+145,ry+8),v,#(v.upgrades or {}))
 -- Search outcome remains visible even when the loot section is below the fold.
 if v.upgradeSearched then U.status:SetText(v.upgradeNote or "") end
 if self.showUpgradeResults and v.upgradeSearched and not R.job then self.showUpgradeResults=nil;self.scroll:SetVerticalScroll(y) end
end
local recipeColors={[1]="ffff8040",[2]="ffffff00",[3]="ff40bf40",[4]="ff909090"}
function C:Recipes(v)
 local professions=v.professions or {};local cols=math.max(1,math.min(#professions,math.floor((self.width-24)/160)));local rows=math.max(1,math.ceil(#professions/cols));local header=38+rows*28
 self:Section(tostring(v.profession or T("Profession recipes","Szakmareceptek")).." · "..tostring(v.professionRank or "?"),0,36,self.width,header)
 local buttonWidth=(self.width-24-(cols-1)*6)/cols
 for index,name in ipairs(professions) do
  local profession=name;local b=self:Control(name,12+((index-1)%cols)*(buttonWidth+6),70+math.floor((index-1)/cols)*28,buttonWidth,function()
   U.professionSelections=U.professionSelections or {};if v.character then U.professionSelections[v.character.key]=profession end
   U.filters.profession=profession;U.offset=0;C.selectedRecipe=nil;C.recipeOffset=0;U:BuildView()
  end)
  b.profession=profession;S:Select(b,profession==v.profession,false)
 end
 local step=math.max(36,(tonumber(ElvUI[1].db.general.fontSize) or 11)*2+12)
 local top=44+header;local left=math.floor(self.width*.45);local height=math.max(210,U.body:GetHeight()-top-8);local visible=math.max(3,math.floor((height-74)/step))
 self:Section(T("Known recipes","Ismert receptek"),0,top,left,height);self:Section(T("Recipe details","Recept adatai"),left+10,top,self.width-left-10,height)
 self.recipeOffset=math.min(self.recipeOffset or 0,math.max(0,#v.rows-visible));local first=self.recipeOffset+1;local last=math.min(#v.rows,self.recipeOffset+visible)
 if not self.recipeWheel then
  self.recipeWheel=CreateFrame("Frame",nil,self.content);self.recipeWheel:EnableMouseWheel(true)
  self.recipeWheel:SetScript("OnMouseWheel",function(_,d) C.recipeOffset=math.max(0,math.min(math.max(0,#(U.view and U.view.rows or {})-(C.recipeVisible or 1)),(C.recipeOffset or 0)-d*3));U:Paint() end)
 end
 self.recipeVisible=visible;place(self.recipeWheel,self.child,10,top+34,left-20,visible*step);self.recipeWheel:SetFrameLevel(self.content:GetFrameLevel()+1)
 local selected
 for _,r in ipairs(v.rows) do if r.spellID==self.selectedRecipe then selected=r;break end end
 -- Opening/changing a profession must not initialise DataStore's large recipe
 -- provider. Details are read only after the user selects an actual recipe.
 for n=first,last do local r=v.rows[n]
  local b=self:Button("|c"..(recipeColors[r.color] or "ffffffff")..r.name.."|r\n"..r.category,0,0,left-20,step-2,function(row) C.selectedRecipe=row.spellID;U:Paint() end,r,r.icon,r==selected)
  b:SetParent(self.recipeWheel);b:SetFrameLevel(self.recipeWheel:GetFrameLevel()+1);place(b,self.recipeWheel,0,(n-first)*step,left-20,step-2)
 end
 self:Control("<",10,top+height-32,30,function() C.recipeOffset=math.max(0,C.recipeOffset-visible);U:Paint() end,first>1)
 self:Text((#v.rows>0 and first or 0).."-"..last.." / "..#v.rows,48,top+height-28,left-96,24,"muted",10)
 self:Control(">",left-42,top+height-32,30,function() C.recipeOffset=math.min(math.max(0,#v.rows-visible),C.recipeOffset+visible);U:Paint() end,last<#v.rows)
 if not self.recipeDetailScroll then
  self.recipeDetailScroll=CreateFrame("ScrollFrame","GRM335RecipeDetailScroll",self.content,"UIPanelScrollFrameTemplate")
  self.recipeDetailChild=CreateFrame("Frame",nil,self.recipeDetailScroll);self.recipeDetailScroll:SetScrollChild(self.recipeDetailChild)
  self.recipeDetailText=font(self.recipeDetailChild);self.recipeDetailText:SetPoint("TOPLEFT",0,0)
  local bar=_G.GRM335RecipeDetailScrollScrollBar;if bar then S:Control(bar) end
  self.recipeDetailScroll:EnableMouseWheel(true);self.recipeDetailScroll:SetScript("OnMouseWheel",function(a,d)a:SetVerticalScroll(math.max(0,math.min(math.max(0,C.recipeDetailChild:GetHeight()-a:GetHeight()),(a:GetVerticalScroll()or 0)-d*35)))end)
 end
 local detail=selected and selected.name or (#v.rows>0 and T("Select a recipe to view its output and reagents.","Válassz receptet a késztermék és az alapanyagok megtekintéséhez.") or T("No saved recipe matches this search. Open the profession on this character to refresh its snapshot.","Nincs megfelelő mentett recept. A mentés frissítéséhez nyisd meg a szakmát ezzel a karakterrel."))
 if selected then
  local stamp=tostring(G.PersonalIndex.revision)..":"..G.PersonalExperience:Token("recipes",selected.character)..":"..tostring(ElvUI_GRMLanguage)
  if selected.detailRevision~=stamp then selected.detail=selected.name.."\n"..selected.category;G.PersonalWorkspaceModels:RecipeDetail(selected);selected.detailRevision=stamp end
  detail=selected.detail
 end
 if v.cooldowns and #v.cooldowns>0 then detail=detail.."\n\nCooldowns\n"..table.concat(v.cooldowns,"\n") end
 local detailWidth=math.max(100,self.width-left-44)
 place(self.recipeDetailScroll,self.child,left+22,top+34,detailWidth,math.max(140,height-48));self.recipeDetailScroll:SetFrameLevel(self.content:GetFrameLevel()+1);self.recipeDetailChild:SetFrameLevel(self.recipeDetailScroll:GetFrameLevel()+1);self.recipeDetailChild:SetWidth(detailWidth-8);self.recipeDetailText:SetWidth(detailWidth-8);self.recipeDetailText:SetText(detail)
 local textHeight=math.max(height-48,(self.recipeDetailText.GetStringHeight and self.recipeDetailText:GetStringHeight() or 300)+12)
 self.recipeDetailText:SetHeight(textHeight);self.recipeDetailChild:SetHeight(textHeight)
 if self.recipeDetailID~=(selected and selected.spellID) then self.recipeDetailID=selected and selected.spellID;self.recipeDetailScroll:SetVerticalScroll(0) end
 self:Finish(top+height+8,v)
end
local standingColors={{.8,.15,.15},{.85,.25,.15},{.9,.45,.1},{.85,.7,.25},{.25,.75,.3},{.2,.7,.65},{.25,.55,.9},{.6,.4,.9}}
function C:Reputations(v)
 local rows={};for _,r in ipairs(v.rows) do if r.header or not self.collapsed[r.category] then rows[#rows+1]=r end end
 local first,last=self:Pages(#rows,40);local y=80
 self:Section(T("Faction reputations","Faction reputációk"),0,y,self.width,math.max(120,(last-first+1)*45+40));y=y+33
 for n=first,last do local r=rows[n]
  if r.header then self:Button((self.collapsed[r.name] and "[+] " or "[-] ")..r.name,10,y,self.width-20,40,function(row) C.collapsed[row.name]=not C.collapsed[row.name];U:Paint() end,r)
  else
   local color=standingColors[r.standing] or standingColors[4];local hex=string.format("%02x%02x%02x",color[1]*255,color[2]*255,color[3]*255)
   local b=self:Button(r.name.."\n|cff"..hex..tostring(r.rank or "?").."|r    "..tostring(r.current or "?").." / "..tostring(r.total or "?"),18,y,self.width-36,40,nil,r)
   if not b.progress then b.progress=b:CreateTexture(nil,"BACKGROUND");b.progress:SetPoint("BOTTOMLEFT",0,0);b.progress:SetHeight(3) end
   b.progress:SetWidth(math.max(1,(self.width-36)*r.percent));b.progress:SetTexture(unpack(color));b.progress:Show()
  end;y=y+45
 end
 self:Finish(y+12,v,#rows)
end
function C:Quests(v)
 local step=math.max(40,(tonumber(ElvUI[1].db.general.fontSize) or 11)*2+16)
 local pageSize=math.max(1,math.min(40,math.floor((U.body:GetHeight()-76)/step)))
 local first,last=self:Pages(#v.rows,2,pageSize);local y=36
 local b=bridge();local logIndex=v.selfCharacter and b and b.QuestLogIndex and b:QuestLogIndex()
 self:Section(v.available and T("Available quests","Elérhető Questek") or "Quest log",0,y,self.width,math.max(96,(last-first+1)*step+38));y=y+32
 for n=first,last do local r=v.rows[n]
  if v.selfCharacter and b and r.id then r.target,r.navigationReason=b:QuestTarget(r.id,logIndex) end
  local target=r.target;local state=target and (target.zone or ("Map "..target.mapID)) or (v.selfCharacter and T("No verified Carbonite target","Nincs ellenőrzött Carbonite-célpont") or T("Navigation requires this character to be logged in","Navigációhoz ezzel a karakterrel kell belépni"))
  self:Button(r.name.."\n"..r.status.." · "..state,12,y,self.width-133,step-4,nil,r)
  self:Control(T("Navigate","Navigáció"),self.width-111,y+math.floor((step-24)/2),99,function() local b=bridge();local ok,why;if b then ok,why=b:NavigateQuest(r.id) end;if not ok then G.Error(T("Navigation unavailable: ","A navigáció nem érhető el: ")..tostring(why or "Carbonite")) end end,target~=nil)
  y=y+step
 end
 if #v.rows==0 then self:Text(v.note.."\n"..T("No saved active quests match this search.","Nincs a keresésnek megfelelő mentett aktív Quest."),12,y,self.width-24,94,"muted");y=y+110 end
 self:Finish(y+8,v)
end
function C:Spells(v)
 self:Section("Spellbook",0,40,self.width,100)
 local choices={{value="",label=T("All categories","Minden kategória")}};for _,name in ipairs(v.categories or {}) do choices[#choices+1]={value=name,label=name} end
 self:Menu(choices,"spellCategory",U.filters.spellCategory or "",10,74,math.min(320,self.width-24))
 self:Text(T("Saved spells · read only","Mentett spellek · csak olvasható"),12,112,self.width-24,20,"muted")
 local cols=self.width>=1000 and 3 or self.width>=540 and 2 or 1
 local first,last=self:Pages(#v.rows,150,math.max(cols*2,cols*math.floor((U.body:GetHeight()-230)/65)));local half=(self.width-10*(cols+1))/cols;local y=190;local rows=math.ceil((last-first+1)/cols)
 self:Section(T("Known spells","Ismert spellek"),0,y,self.width,math.max(130,rows*65+38))
 for n=first,last do local r=v.rows[n];local i=n-first
  self:Button(r.name.."\n"..(r.rank~="" and r.rank.." · " or "")..r.category,10+(i%cols)*(half+10),y+34+math.floor(i/cols)*65,half,60,nil,r,r.icon)
 end
 local bottom=y+math.max(130,rows*65+44)
 for _,group in ipairs(v.skillGroups or {}) do self:Section(group.title,0,bottom+10,self.width,142);self:Text(group.text,12,bottom+44,self.width-24,98,nil,10);bottom=bottom+154 end
 self:Finish(bottom,v)
end

function C:Storage(v)
 local slots=v.containerSlots or {};local cols=math.max(3,math.floor((self.width-24)/46));local first,last=self:Pages(#slots,40,math.min(144,math.max(cols*2,cols*math.floor((U.body:GetHeight()-150)/46))));local y=80;local start=first
 while start<=last do
  local owner=slots[start].ownerLabel or slots[start].characterName;local ownerKey=slots[start].character or slots[start].guild;local source=slots[start].source;local stop=start
  while stop<last and (slots[stop+1].character or slots[stop+1].guild)==ownerKey and slots[stop+1].source==source do stop=stop+1 end
  local height=40+math.ceil((stop-start+1)/cols)*46
  local sourceName=({Bag=T("Bags","Táskák"),Bank="Bank",GuildBank="Guildbank",Mail=T("Mail","Levelek"),AH=T("Auctions","Aukciók")})[source] or source
  local title=owner.." / "..sourceName
  self:Section(title,0,y,self.width,height)
  for n=start,stop do local r=slots[n];local index=n-start
   local detail=owner.." / "..sourceName.."\n"..T("Stack: ","Darab: ")..tostring(r.count or 0).."\n"..V.Stamp(r.at)
   if r.incoming then detail=detail.."\n"..T("Incoming; delivery unconfirmed","Érkező; a kézbesítés nem igazolt") elseif r.expires and r.expires<=time() then detail=detail.."\n"..T("Expired observation","Lejárt megfigyelés") end
   self:Button(r.count and r.count>1 and tostring(r.count) or "",12+(index%cols)*46,y+32+math.floor(index/cols)*46,42,42,function(row)
    if row.link and IsControlKeyDown() and DressUpItemLink then DressUpItemLink(row.link)
    elseif row.link and IsShiftKeyDown() then local chat=ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow();if chat and chat:IsShown() then chat:Insert(row.link) end
   elseif not IsShiftKeyDown() and not IsControlKeyDown() then C.selectedStorage=r;U:Paint() end
   end,{link=r.link,detail=detail},r.icon or (r.id and "Interface\\Icons\\INV_Misc_QuestionMark" or "Interface\\PaperDoll\\UI-Backpack-EmptySlot"))
   local b=self.buttons[self.nb];if r.expires and r.expires<=time() then b:SetAlpha(.45) end;place(b.label,b,1,25,38,15);b.label:SetJustifyH("RIGHT")
   local quality=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[r.quality];if quality and b.SetBackdropBorderColor then b:SetBackdropBorderColor(quality.r,quality.g,quality.b) end
  end
  y=y+height+12;start=stop+1
 end
 if #slots==0 then self:Section(T("Storage","Tárolók"),0,80,self.width,130);self:Text(v.emptyReason or T("No matching saved items.","Nincs megfelelő mentett item."),12,122,self.width-24,70,"muted");y=224 end
 if v.banks then
  for _,bank in ipairs(v.banks) do local raw=bank.data;local visit=(G.Personal:DB().bankVisits or {})[bank.key];local money=visit and visit.money or raw and raw.money
   self:Text(bank.name.." · "..T("Money: ","Pénz: ")..(money and string.format("%.2fg",money/10000) or "?"),12,y,self.width-24,24,"gold");y=y+30
  end
 end
 local selected=self.selectedStorage;local present=false
 for _,r in ipairs(slots) do if selected and r.character==selected.character and r.guild==selected.guild and r.container==selected.container and r.slot==selected.slot and r.id==selected.id then selected=r;present=true;break end end
 if present and selected.id then
  local name=GetItemInfo(selected.id) or ("item:"..selected.id);local lines={(selected.ownerLabel or selected.characterName).." / "..selected.source.." · "..tostring(selected.count or 1)..T(" items"," db"),V.Stamp(selected.at)}
  for owner,count in pairs(v.totals and v.totals[selected.id] or {}) do lines[#lines+1]=owner..": "..count end
  self:Section(name,0,y,self.width,math.max(100,50+#lines*20));self:Text(table.concat(lines,"\n"),12,y+34,self.width-24,math.max(60,#lines*20));y=y+math.max(112,62+#lines*20)
 end
 self:Finish(y+8,v,#slots)
end
function C:Pets(v)
 local cols=math.max(1,math.floor(self.width/280));local first,last=self:Pages(#v.rows,40,math.min(60,math.max(cols*2,cols*math.floor((U.body:GetHeight()-120)/76))));local w=(self.width-12*(cols-1))/cols;local y=80
 self:Section(v.collectionKind=="MOUNT" and "Mounts" or "Companions",0,y,self.width,math.max(126,40+math.ceil((last-first+1)/cols)*76))
 for n=first,last do local r=v.rows[n];local index=n-first;self:Button(r.name.."\n|cff65cf84"..T("Known","Ismert").."|r",10+(index%cols)*(w+12),y+34+math.floor(index/cols)*76,w-20,68,nil,r,r.icon or "Interface\\Icons\\Ability_Mount_RidingHorse") end
 if #v.rows==0 then self:Text(T("No known entries in this saved snapshot. Log in on this character to refresh it.","Ebben a mentésben nincs ismert bejegyzés. Frissítéshez lépj be ezzel a karakterrel."),12,y+45,self.width-24,64,"muted") end
 self:Finish(y+math.max(140,44+math.ceil((last-first+1)/cols)*76),v)
end
function C:Achievements(v)
 self:Section("Achievements",0,36,self.width,76)
 self:Text(tostring(v.points or "?")..T(" points"," pont").."   ·   "..tostring(v.completed or "?").." / "..tostring(v.total or v.catalogueCount or "?")..T(" completed"," teljesítve"),12,68,self.width-24,24,"gold",12)
 self:Text(T("Saved: ","Mentve: ")..V.Stamp(v.stamp),12,92,self.width-24,18,"muted",10)
 local cols=self.width>=900 and 2 or 1;local gap=10;local cardWidth=(self.width-(cols-1)*gap)/cols
 local cardHeight=math.max(100,(tonumber(ElvUI[1].db.general.fontSize) or 11)*4+42)
 local pageSize=math.max(cols,math.min(60,cols*math.floor((U.body:GetHeight()-164)/(cardHeight+10))))
 local first,last=self:Pages(#v.rows,122,pageSize);local y=160
 for rowStart=first,last,cols do
  local rowHeight=0
  for n=rowStart,math.min(last,rowStart+cols-1) do
   local r=v.rows[n];local expanded=self.selectedAchievement==r.achievementID
   local criteria=expanded and G.PersonalWorkspaceModels:AchievementCriteria(r) or {};local height=cardHeight+#criteria*25
   local x=(n-rowStart)*(cardWidth+gap);rowHeight=math.max(rowHeight,height)
   self:Section(r.category,x,y,cardWidth,height)
   local color=r.complete and "65cf84" or r.progress and "76b8e7" or "b5bac2"
   local state="|cff"..color..(r.status or T("Not observed","Nincs megfigyelés")).."|r"
   local date=r.date and (" · "..tostring(r.date):gsub(":","/")) or ""
   local b=self:Button(r.name.."  |cffd7b56d"..tostring(r.points or "?")..T(" points"," pont").."|r\n"..state..date.."\n"..r.description,x+10,y+28,cardWidth-20,cardHeight-34,function(a) C.selectedAchievement=C.selectedAchievement~=a.achievementID and a.achievementID or nil;U:Paint() end,r,r.icon or "Interface\\Icons\\Achievement_General",expanded)
   if not b.progress then b.progress=b:CreateTexture(nil,"BACKGROUND") end
   if r.criterionCount==nil then r.criterionCount=GetAchievementNumCriteria and GetAchievementNumCriteria(r.achievementID) or 0 end
   local completed=0;local total=r.criterionCount
   if r.complete then completed=total else for token in tostring(r.savedState or ""):gmatch("[^,]+") do if not token:find(":",1,true) then completed=completed+1 end end end
   local percent=r.complete and 1 or total>0 and completed/total or 0
   place(b.progress,b,0,cardHeight-37,math.max(1,(cardWidth-20)*percent),3);b.progress:SetTexture(unpack(r.complete and S.gold or S.blue))
   for i,criterion in ipairs(criteria) do self:Text((criterion.done and "|cff65cf84" or "|cffb5bac2")..criterion.name.."    "..tostring(criterion.quantity or "?").." / "..tostring(criterion.required or "?").."|r",x+20,y+cardHeight-1+(i-1)*25,cardWidth-40,24,nil,11) end
  end
  y=y+rowHeight+10
 end
 if #v.rows==0 then self:Text(T("No achievements match this search.","Nincs a keresésnek megfelelő Achievement."),12,y,self.width-24,64,"muted");y=y+80 end
 self:Finish(y+8,v)
end

function C:Paint(v)
 self:Begin(v)
 if not v.character and not v.allowAll then self:Section(T("Character","Karakter"),0,40,self.width,130);self:Text(v.note,12,80,self.width-24,64,"muted");self:Finish(180,v);return end
 if v.characterScreen=="gear" then self:Gear(v)
 elseif v.characterScreen=="recipes" then self:Recipes(v)
 elseif v.characterScreen=="reputation" then self:Reputations(v)
 elseif v.characterScreen=="quests" then self:Quests(v)
 elseif v.characterScreen=="spells" then self:Spells(v)
 elseif v.characterScreen=="storage" then self:Storage(v)
 elseif v.characterScreen=="pets" then self:Pets(v)
 elseif v.characterScreen=="achievements" then self:Achievements(v) end
end
