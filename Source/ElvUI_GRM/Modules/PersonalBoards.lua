local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end
local G,P,U,S=GRM335,GRM335.Personal,GRM335.PersonalUI,GRM335.Style
local B={nodes={},lines={},glyphs={},days={}};G.PersonalBoards=B
local function T(a,b) return G.Translate(a,b) end
G.PersonalViews.Pages[#G.PersonalViews.Pages+1]={"talentboard","Saved talent trees","Mentett talentfák"}
G.PersonalViews.Pages[#G.PersonalViews.Pages+1]={"calendarboard","Monthly calendar","Havi naptár"}
local function label(parent,text,x,y,width,size)
 local f=parent:CreateFontString(nil,"OVERLAY");f:SetPoint("TOPLEFT",x,y);f:SetWidth(width);f:SetJustifyH("LEFT");S:Font(f,size);f:SetText(text);return f
end
local function button(parent,text,x,y,w,fn)
 local f=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");f:SetPoint("TOPLEFT",x,y);f:SetSize(w,24);f:SetText(text);S:Control(f);f:SetScript("OnClick",fn);return f
end
local function insert(link)
 if not IsShiftKeyDown() or not link then return end
 local chat=ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow();if chat and chat:IsShown() then chat:Insert(link) end
end
local function tooltip(self)
 local r=self.data;if not r then return end
 GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
 if r.link then pcall(GameTooltip.SetHyperlink,GameTooltip,r.link) else GameTooltip:AddLine(r.title or "?",1,1,1,true) end
 if r.detail then GameTooltip:AddLine(r.detail,1,1,1,true) end;GameTooltip:Show()
end
function B:CreateTalent(parent)
 local f=CreateFrame("Frame",nil,parent);f:SetAllPoints(parent);f:Hide();self.talent=f;self.treeTitles={}
 self.talentStatus=label(f,"",0,0,780)
 button(f,__m("Build 1"),0,-24,100,function() B.group=1;U:Paint() end)
 button(f,__m("Build 2"),108,-24,100,function() B.group=2;U:Paint() end)
 button(f,T("GearLens editor (current character)","GearLens editor (aktuális karakter)"),224,-24,360,function() local a=ElvUI[1].GearLens;if a and a.Talents and a.Talents.Open then a.Talents:Open() end end)
 for tree=1,3 do self.treeTitles[tree]=label(f,"",0,-54,230) end
 for index=1,120 do
  local node=CreateFrame("Button",nil,f);S:Frame(node);node.icon=node:CreateTexture(nil,"ARTWORK");node.icon:SetAllPoints();node.rank=label(node,"",0,0,50,9)
  node.rank:ClearAllPoints();node.rank:SetPoint("BOTTOMRIGHT",node,"BOTTOMRIGHT",0,0)
  node:SetScript("OnEnter",tooltip);node:SetScript("OnLeave",function() GameTooltip:Hide() end);node:SetScript("OnClick",function(self) insert(self.data and self.data.link) end);node:Hide();self.nodes[index]=node
 end
 for index=1,90 do local line=f:CreateTexture(nil,"BACKGROUND");line:SetTexture(.46,.72,.9,.55);line:Hide();self.lines[index]=line end
 for index=1,6 do
  local b=CreateFrame("Button",nil,f);S:Frame(b);b.text=label(b,"",4,-3,110,10)
  b:SetScript("OnEnter",tooltip);b:SetScript("OnLeave",function() GameTooltip:Hide() end);b:SetScript("OnClick",function(self) insert(self.data and self.data.link) end);self.glyphs[index]=b
 end
end
function B:Talent()
 if not self.talent then self:CreateTalent(self.root) end;self.talent:Show()
 for _,n in ipairs(self.nodes) do n:Hide() end;for _,n in ipairs(self.lines) do n:Hide() end;for _,n in ipairs(self.glyphs) do n:Hide() end
 for _,title in ipairs(self.treeTitles) do title:SetText("") end
 local c=U.character and P:Get(U.character);local raw=c and P:Source("Talents",c)
 if not raw then self.talentStatus:SetText(T("Select one local character with saved DataStore_Talents data.","Válassz egy DataStore_Talents adattal rendelkező saját karaktert."));return end
 local class=tostring(raw.Class or c.class or "?"):upper();local group=self.group or raw.ActiveTalents or 1
 if not (G.SpecModel and G.SpecModel.Trees and G.SpecModel.Trees[class]) then self.talentStatus:SetText(T("Character class has not been observed.","A karakter class-adata még nem megfigyelt."));return end
 self.talentStatus:SetText(c.name.." / "..class.." · "..T("Viewing build ","Megtekintett build ")..group.." · "..T("Observed active: ","Megfigyelt aktív: ")..tostring(raw.ActiveTalents or "?").." · "..G.PersonalViews.Stamp(raw.lastUpdate))
 local width=self.root:GetWidth();local height=self.root:GetHeight();local treeWidth=width/3
 local stepY=math.max(18,(height-132)/11);local size=math.max(16,math.min(26,stepY-3))
 local nodeCount,lineCount=0,0
 for tree=1,3 do
  local name=P:Call("GetTreeNameByID",class,tree)
  if not name then
   local names={};for key in pairs(raw.TalentTrees or {}) do local treeName=key:match("^(.*)|"..group.."$");if treeName then names[#names+1]=treeName end end;table.sort(names);name=names[tree]
  end
  local heading=self.treeTitles[tree];heading:ClearAllPoints();heading:SetPoint("TOPLEFT",(tree-1)*treeWidth,-54);heading:SetWidth(treeWidth-8);heading:SetText(name or "?")
  if name then
   local ranks=raw.TalentTrees and raw.TalentTrees[name.."|"..group]
   local count=P:Call("GetNumTalents",class,name) or #(ranks or {})
   for index=1,math.min(40,count) do
    local id,talent,icon,tier,col,max=P:Call("GetTalentInfo",class,name,index)
    if id and tier and col then
     nodeCount=nodeCount+1;local node=self.nodes[nodeCount];local rank=ranks and tonumber(ranks[index]);local x=(tree-1)*treeWidth+(col-.5)*treeWidth/4-size/2;local y=-76-(tier-1)*stepY
     node:SetSize(size,size);node:ClearAllPoints();node:SetPoint("TOPLEFT",x,y);node.icon:SetTexture(icon);node:SetAlpha(rank and rank>0 and 1 or .45);node.rank:SetText(tostring(rank or "?").."/"..tostring(max or "?"))
     local link=P:Call("GetTalentLink",id,math.max(1,rank or 0),talent)
     node.data={title=talent,link=link,detail=tostring(rank or "?").." / "..tostring(max or "?").." · Build "..group.." · "..T("Saved; Shift-click inserts a link.","Mentett adat; Shift-kattintás linket illeszt be.")};node:Show()
     local pt,pc=P:Call("GetTalentPrereqs",class,name,index)
     if pt and pc and lineCount+2<=#self.lines then
      local px=(tree-1)*treeWidth+(pc-.5)*treeWidth/4;local py=-76-(pt-1)*stepY-size/2;local nx=x+size/2;local ny=y-size/2
      lineCount=lineCount+1;local line=self.lines[lineCount];line:ClearAllPoints();line:SetPoint("TOPLEFT",self.talent,"TOPLEFT",math.min(px,nx),py);line:SetSize(math.max(1,math.abs(nx-px)),2);line:Show()
      lineCount=lineCount+1;line=self.lines[lineCount];line:ClearAllPoints();line:SetPoint("TOPLEFT",self.talent,"TOPLEFT",nx,math.max(py,ny));line:SetSize(2,math.max(1,math.abs(py-ny)));line:Show()
     end
    end
   end
  end
 end
 for index,b in ipairs(self.glyphs) do
  local glyph=raw.Glyphs and raw.Glyphs[(group-1)*6+index];local enabled,kind,spell,_,glyphID=tostring(glyph or ""):match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)")
  local name=tonumber(spell) and tonumber(spell)>0 and GetSpellInfo(tonumber(spell)) or nil
  b:SetSize(width/6-5,30);b:ClearAllPoints();b:SetPoint("BOTTOMLEFT",(index-1)*width/6,0)
  b.text:SetWidth(width/6-13);b.text:SetText((kind=="1" and "Major" or kind=="2" and "Minor" or "?").." · "..(name or (enabled=="0" and T("Locked","Zárt") or glyph and T("Empty","Üres") or "?")))
  b.data={title=name or "Glyph",link=name and P:Call("GetGlyphLink",index,tonumber(spell),tonumber(glyphID)),detail=name or T("Unknown, empty or locked saved socket; no native index inference.","Ismeretlen, üres vagy zárt mentett foglalat; típusa nem indexből származik.")};b:Show()
 end
end
function B:CreateCalendar(parent)
 local f=CreateFrame("Frame",nil,parent);f:SetAllPoints(parent);f:Hide();self.calendar=f
 local C=G.PersonalCalendar
 self.monthTitle=label(f,"",100,-6,360)
 button(f,"<",0,0,42,function() B.year,B.month=C:Month(B.year,B.month,-1);U:Paint() end)
 button(f,">",48,0,42,function() B.year,B.month=C:Month(B.year,B.month,1);U:Paint() end)
 button(f,T("Week starts Mon/Sun","Hétkezdés H/V"),470,0,150,function() P:DB().settings.calendarMonday=not P:DB().settings.calendarMonday;U:Paint() end)
 button(f,T("Server / local time","Szerver- / helyi idő"),630,0,150,function() P:DB().settings.calendarServerTime=not (P:DB().settings.calendarServerTime~=false);U:Paint() end)
 button(f,T("Read native calendar","Natív naptár olvasása"),0,-29,200,function() local ok,err=C:LoadNative();if not ok then G.Error(err) end;U:RequestRefresh() end)
 self.weekdays={};for i=1,7 do self.weekdays[i]=label(f,"",0,-62,100) end
 for i=1,42 do
  local b=CreateFrame("Button",nil,f);S:Frame(b);b.text=label(b,"",5,-5,90,10);b.text:SetHeight(50)
  b:SetScript("OnEnter",tooltip);b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  b:SetScript("OnClick",function(self) if self.data then B:OpenDay(self.data) end end);self.days[i]=b
 end
end
function B:OpenDay(r)
 if not self.dayFrame then
  local f=CreateFrame("Frame","GRM335CalendarDay",UIParent);f:SetSize(600,430);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");S:Frame(f);self.dayFrame=f;table.insert(UISpecialFrames,f:GetName())
  local scroll=CreateFrame("ScrollFrame","GRM335CalendarDayScroll",f,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",15,-15);scroll:SetSize(548,350)
  local child=CreateFrame("Frame",nil,scroll);child:SetSize(530,350);scroll:SetScrollChild(child);self.dayChild=child;self.dayText=label(child,"",0,0,520)
  button(f,T("Close","Bezárás"),430,-388,145,function() f:Hide() end)
 end
 self.dayText:SetText(r.detail);self.dayChild:SetHeight(math.max(350,self.dayText:GetStringHeight()+20));self.dayFrame:Show()
end
function B:Calendar()
 if not self.calendar then self:CreateCalendar(self.root) end;self.calendar:Show()
 local C=G.PersonalCalendar;self.year=self.year or tonumber(date("%Y"));self.month=self.month or tonumber(date("%m"))
 local monday=P:DB().settings.calendarMonday;local _,known= C:ServerOffset();local server=P:DB().settings.calendarServerTime~=false and known
 self.monthTitle:SetText(string.format(__m("%04d-%02d · "),self.year,self.month)..(server and T("Server time","Szerveridő") or T("Local time","Helyi idő")))
 local width=self.root:GetWidth();local height=self.root:GetHeight();local w=width/7;local h=math.max(30,(height-88)/6)
 local events={}
 for _,r in ipairs(C:Events(U.character,U.group,U.filters)) do
  local day,hour=r.day,r.hour;if r.epoch then day,hour=C:Date(r.epoch,server) end
  if day then events[day]=events[day] or {};events[day][#events[day]+1]=(hour or "").." · "..r.characterName.." · "..r.kind.." · "..r.title..(r.detail and ("\n  "..r.detail) or "") end
 end
 local weekdays=monday and {"Mon","Tue","Wed","Thu","Fri","Sat","Sun"} or {"Sun","Mon","Tue","Wed","Thu","Fri","Sat"}
 for i,f in ipairs(self.weekdays) do f:ClearAllPoints();f:SetPoint("TOPLEFT",(i-1)*w,-62);f:SetWidth(w-5);f:SetText(weekdays[i]) end
 local offset=(C:Weekday(self.year,self.month,1)-(monday and 2 or 1)+7)%7
 for index,b in ipairs(self.days) do
  local day=index-offset;local x=(index-1)%7*w;local y=-82-math.floor((index-1)/7)*h
  b:ClearAllPoints();b:SetPoint("TOPLEFT",x,y);b:SetSize(w-4,h-4);b.text:SetWidth(w-13);b.text:SetHeight(h-12)
  if day>=1 and day<=C:Days(self.year,self.month) then
   local key=string.format("%04d-%02d-%02d",self.year,self.month,day);local list=events[key] or {};b.text:SetText(day..(#list>0 and ("\n"..#list..T(" event(s)"," esemény")) or ""));b.data={title=key,detail=key.."\n\n"..(#list>0 and table.concat(list,"\n\n") or T("No observed events.","Nincs megfigyelt esemény."))};b:Show()
  else b:Hide();b.data=nil end
 end
end
function B:Paint()
 if U.page~="talentboard" and U.page~="calendarboard" then if self.root then self.root:Hide() end;return false end
 if not self.root then
  local parent=U.frame
  if U.body then self.scroll=CreateFrame("ScrollFrame","GRM335WorkspaceBoardScroll",U.body,"UIPanelScrollFrameTemplate");self.scroll:SetPoint("TOPLEFT");parent=self.scroll end
  local f=CreateFrame("Frame",nil,parent);self.root=f
  if self.scroll then self.scroll:SetScrollChild(f) else f:SetPoint("TOPLEFT",196,-108);f:SetPoint("BOTTOMRIGHT",-14,40) end
 end
 if self.scroll then self.scroll:SetSize(U.body:GetWidth()-26,U.body:GetHeight());self.scroll:Show() end
 self.root:SetSize(U.body and U.body:GetWidth()-26 or math.max(300,U.frame:GetWidth()-210),U.body and math.max(440,U.body:GetHeight()) or math.max(180,U.frame:GetHeight()-148));self.root:Show()
 for _,list in ipairs({U.rows,U.headers,U.sortButtons}) do for _,f in ipairs(list) do f:Hide() end end
 U.previous:Hide();U.next:Hide()
 U.title:SetText(G.PersonalViews:PageName(U.page));U.status:SetText(T("Saved local data. No talent learning, guild transfer or native calendar edit.","Mentett helyi adatok. Nincs talenttanulás, guildküldés vagy natív naptárszerkesztés."))
 if self.talent then self.talent:Hide() end;if self.calendar then self.calendar:Hide() end
 if U.page=="talentboard" then self:Talent() else self:Calendar() end;return true
end
