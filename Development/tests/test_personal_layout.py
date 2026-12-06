"""Geometry with original dropdown code and the installed ElvUI HandleDropDownBox body."""
from pathlib import Path
import runpy,json,hashlib
HERE=Path(__file__).parent;cold=runpy.run_path(str(HERE/'test_cold_start.py'));DEV=cold['DEV'];SRC=cold['SRC']
native=DEV.parent/'ElvUI_CarboniteRevisited/Development/SocialStartup_20261127/UIDropDownMenu.lua'
skinpath=Path('E:/world of warcraft 3.3.5a hd/Interface/AddOns/ElvUI/Modules/Skins/Skins.lua')
skin=skinpath.read_text(encoding='utf-8-sig').split('function S:HandleDropDownBox',1)[1].split('\nlocal statusBarColor',1)[0]
skin='local S=ElvUI[1]:GetModule("Skins");function S:HandleDropDownBox'+skin
def prepare(v):
 for p in (native,HERE/'native_dropdown_setup.lua'):v.execute(p.read_text(encoding='utf-8-sig'),name=str(p))
 v.execute('''
 local function geometry(f)
  local set,clear=f.SetPoint,f.ClearAllPoints
  function f:SetPoint(...) self.layoutPoints=self.layoutPoints or {};self.layoutPoints[select(1,...)]={...};return set(self,...) end
  function f:ClearAllPoints() self.layoutPoints={};if clear then return clear(self) end end
  f.Point=f.SetPoint;f.Width=f.SetWidth;f.Size=f.SetSize
  return f
 end
 local create=CreateFrame
 CreateFrame=function(...)
  local f=geometry(create(...))
  function f:StripTextures() end
  function f:CreateBackdrop() self.backdrop=CreateFrame("Frame",nil,self) end
  local font=f.CreateFontString;function f:CreateFontString(...) local r=geometry(font(self,...));r.parent=self;return r end
  local child=f.SetScrollChild;function f:SetScrollChild(r) r:SetPoint("TOPLEFT",self,"TOPLEFT",0,0);return child(self,r) end
  local name=f:GetName();if name and _G[name.."Text"] then geometry(_G[name.."Text"]) end
  return f
 end
 local s=ElvUI[1]:GetModule("Skins");function s:HandleNextPrevButton() end
 ''')
 v.execute(skin,name=str(skinpath)+'#HandleDropDownBox')
v,errors,_=cold['boot'](prepare=prepare);assert not errors,errors
checks=v.execute('''
local n=0;local function check(v,msg) n=n+1;assert(v,msg) end
local U=GRM335.PersonalUI;GRM335.UI.frames.contentTabs={};GRM335.Personal:Login()
local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1006,538);U:Create(content)
local function anchors(point,w,h)
 local x=point:find("LEFT",1,true) and 0 or point:find("RIGHT",1,true) and w or w/2
 local y=point:find("TOP",1,true) and 0 or point:find("BOTTOM",1,true) and h or h/2
 return x,y
end
local rect
rect=function(f)
 if f==UIParent or f==content or f==U.frame then return {x=0,y=0,w=content:GetWidth(),h=content:GetHeight()} end
 local points=f.layoutPoints or {};local constraints={}
 for anchor,p in pairs(points) do
  local relative,relativePoint,x,y
  if type(p[2])=="number" then relative=f.parent;relativePoint=anchor;x=p[2];y=p[3]
  else relative=p[2] or f.parent;relativePoint=p[3] or anchor;x=p[4] or 0;y=p[5] or 0 end
  local r=rect(relative);local ax,ay=anchors(relativePoint,r.w,r.h)
  constraints[anchor]={x=r.x+ax+x,y=r.y+ay-y}
 end
 if constraints.TOPLEFT and constraints.BOTTOMRIGHT then local a,b=constraints.TOPLEFT,constraints.BOTTOMRIGHT;return {x=a.x,y=a.y,w=b.x-a.x,h=b.y-a.y} end
 local w=f.width or f.GetWidth and f:GetWidth() or 0;local h=f.height or f.GetHeight and f:GetHeight() or 0
 for anchor,p in pairs(constraints) do local ax,ay=anchors(anchor,w,h);return {x=p.x-ax,y=p.y-ay,w=w,h=h} end
 error("Unanchored fixture region")
end
for _,size in ipairs({{1006,538},{1206,598},{1500,800}}) do
 content:SetSize(size[1],size[2]);U.frame:SetSize(size[1],size[2]);U:Layout()
 local title,scope,search=rect(U.title),rect(U.scope),rect(U.search)
 check(title.x==194 and title.y==59 and title.h==24,"heading follows the approved sidebar/gutter contract")
 check(scope.y+scope.h<=title.y,"scope and heading have separate rows")
 check(title.x+title.w+8<=search.x,"heading does not overlap search")
 check(search.x+search.w<=size[1]-12,"search remains inside the content")
 for _,menu in ipairs({U.accountMenu,U.realmMenu,U.groupMenu}) do
  local box,text=rect(menu.backdrop),rect(_G[menu:GetName().."Text"])
  check(box.x>=0 and box.x+box.w<=180,"actual ElvUI dropdown stays inside sidebar")
  check(text.x>=box.x and text.x+text.w<=box.x+box.w-18,"native dropdown text stays clear of arrow")
 end
 for _,button in ipairs(U.chapterButtons) do local r=rect(button);check(r.x>=0 and r.y==0 and r.x+r.w<=size[1]+.01,"chapter stays inside content") end
 for family in pairs(GRM335.PersonalPanels.families) do
  U:ShowSurface(family);while U.job do U.frame:Fire("OnUpdate",.1) end;U:Layout()
  local mode=rect(U.modeMenu.backdrop);check(mode.x>=194 and mode.x+mode.w<=size[1]-11,"native view selector stays inside content")
  for _,button in ipairs(U.subButtons) do if button:IsShown() then local tab=rect(button);check(tab.x+tab.w<=mode.x,"view selector never overlaps task tabs") end end
 end
 U:ShowPage("summary");while U.job do U.frame:Fire("OnUpdate",.1) end;U:Layout()
 local body,area,detail=rect(U.body),rect(U.tableArea),rect(U.detailFrame)
 check(body.y+body.h<=size[2]-45,"body stops above pager and footer")
 check(area.x+area.w<=detail.x or not U.detailFrame:IsShown(),"table and detail panel do not overlap")
 U.view={title="Fixture",columns={"A","B","C","D","E"},rows={}};for i=1,24 do U.view.rows[i]={cells={"row "..i,"b","c","d","e"}} end;U:Paint()
 local last=rect(U.rows[U.visible]);check(last.y+last.h<=body.y+body.h,"visible rows stay inside body")
 U:SelectCharacter(GRM335.Personal:SelfKey());U:OpenCharacterDashboard();while U.job do U.frame:Fire("OnUpdate",.1) end
 local lastCard=U.cards[#U.view.cards];local r=rect(lastCard)
 check(r.y+r.h<=body.y+U.dashboardChild:GetHeight(),"dashboard cards fit their scroll child")
 check(U.dashboardScroll:GetHeight()==U.body:GetHeight(),"dashboard clips at body and scrolls instead of overlapping footer")
 local hero=rect(U.hero[1]);local firstCard=rect(U.cards[1]);check(hero.y+hero.h<firstCard.y,"dashboard identity strip precedes grouped panels")
 local reset=rect(U.resetButton)
 for _,button in ipairs(U.characterButtons) do if button:IsShown() then local r=rect(button);check(r.y+r.h<reset.y,"character rows stop above footer actions") end end
 U:ShowPage("summary");while U.job do U.frame:Fire("OnUpdate",.1) end
end
check(not GRM335.UI.tabs.REPORTS,"no redundant guild profiles navigation")
return n
''')
report={'passed':True,'checks':checks,'original_dropdown':True,'original_elvui_dropdown_skin':True,'skin_sha256':hashlib.sha256(skinpath.read_bytes()).hexdigest(),'live_client_rendered':False}
(HERE/'PERSONAL_LAYOUT_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8');print(json.dumps(report))
