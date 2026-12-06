"""Single launcher, released-factory reproduction and original Carbonite dock bodies."""
from pathlib import Path
import runpy,json,zipfile,hashlib
from PIL import Image
HERE=Path(__file__).resolve().parent;cold=runpy.run_path(str(HERE/'test_cold_start.py'));DEV=cold['DEV'];SRC=cold['SRC']
def prepare(v):
 v.execute('''
 local create=CreateFrame
 CreateFrame=function(...)
  local f=create(...)
  function f:GetFrameStrata() return self.strata or 'MEDIUM' end
  function f:GetEffectiveScale() return self:GetScale()*(self.parent and self.parent.GetEffectiveScale and self.parent:GetEffectiveScale() or 1) end
  function f:GetNumPoints() return self.point and 1 or 0 end
  function f:GetPoint() return unpack(self.point or {}) end
  function f:IsObjectType(kind) return self.kind==kind end
  function f:SetNormalTexture(path) self.normalPath=path end
  function f:SetPushedTexture(path) self.pushedPath=path end
  function f:SetHighlightTexture(path,blend) self.highlightPath=path;self.highlightBlend=blend end
  local font=f.CreateFontString;function f:CreateFontString(...) local r=font(self,...);function r:GetHeight()return self.height or 0 end;return r end
  return f
 end
 Minimap=CreateFrame('Frame','Minimap',UIParent);Minimap:SetSize(140,140);Minimap:Show()
 T.combat=false;function InCombatLockdown() return T.combat end
 function GetCursorPosition() return T.cursorX or 0,T.cursorY or 0 end
 function GameTooltip:SetText(text,...) self.title=text;self.titleColor={...} end
 ''')
v,errors,_=cold['boot'](prepare=prepare);assert not errors,errors
# Run the actual (unchanged) dock ownership/placement/release functions.
dock_path=DEV.parent/'ElvUI_CarboniteRevisited/Source/ElvUI_CarboniteRevisited/MinimapDock.lua'
dock=dock_path.read_text(encoding='utf-8-sig')
blocks=[]
for first,following in [('IsLauncher','Create'),('Place','RegisterButton'),('RegisterButton','Scan'),('Release','Layout')]:
 blocks.append(dock[dock.index('function D:'+first+'('):dock.index('function D:'+following+'(')])
v.execute('''MortoizeCarboniteRevisited={};local D={items={},ordered={}};MortoizeCarboniteRevisited.MinimapDock=D
 function D:UpdateMover() end
 local function combat()return InCombatLockdown()end;local native={}
 '''+dock[dock.index('local ownLaunchers='):dock.index('local function combat()')]+ '\n'+'\n'.join(blocks),name='original-Carbonite-dock-contract')
checks=v.execute('''
local n=0;local function check(ok,msg)n=n+1;assert(ok,msg)end
local G,L=GRM335,GRM335.Launcher
GRM335CharDB={rc11Minimap={angle=61,hidden=true}};G.Store.Initialize()
check(GRM335CharDB.minimapAngle==61,'legacy-only angle survives Store default initialization')
local old=GRM335CharDB.rc11Minimap;G.UI.InitializeLightweight();local b=L.button
check(b and b:GetName()=='GRM335MinimapButton' and b:GetWidth()==32 and b:GetHeight()==32,'native family size and existing name')
check(b.icon.texture[1]==L.texture and b.normalPath==L.texture and b.pushedPath==L.texture and b.highlightPath==L.texture and b.highlightBlend=='ADD','all states use full custom artwork')
check(not b:IsShown() and not L:IsEnabled(),'legacy hidden preference remains effective')
SlashCmdList.GRM335RC11MINI(' show ');check(b:IsShown() and old.hidden==false and G.Store.GetSettings().minimap,'legacy show and common setting agree')
for i=1,5 do G.UI.InitializeLightweight();GRM335RC11Events:Fire('OnEvent','PLAYER_LOGIN');L.events:Fire('OnEvent','PLAYER_ENTERING_WORLD') end
local instances=0;for _,f in ipairs(T.widgets)do if f:GetName()=='GRM335MinimapButton'then instances=instances+1 end end
check(instances==1 and G.UI.frames.minimap==b,'both startup paths use exactly one frame')
check(G.UI.frames.main==nil,'launcher startup does not build the main UI')
local toggles,shown,options,help,notes=0,0,0,0,0
G.UI.Toggle=function()toggles=toggles+1 end;G.UI.Show=function()shown=shown+1 end;G.UI.ShowTab=function(page)T.lastPage=page end
G.OpenOptions=function()options=options+1 end;G.OpenHelp=function()help=help+1 end
local permission=G.Permissions.Can;T.canNotes=false;G.Permissions.Can=function(cap)return cap=='EditGuildNote' and T.canNotes end
GRM335_Runtime.ToggleBulkFrame=function()notes=notes+1 end
b:Fire('OnClick','LeftButton');check(toggles==1,'left click toggles GRM')
b:Fire('OnClick','RightButton');check(L.menu:IsShown() and L.menu.dismiss:IsShown() and notes==0,'right click only opens explicit menu')
check(not L.menu.rows[6]:IsShown(),'note tools hidden without effective permission')
L.menu.rows[2]:Fire('OnClick');check(T.lastPage=='PERSONAL' and shown==1 and not L.menu:IsShown(),'own-character route is accessible and closes menu')
L:OpenMenu();L.menu.rows[3]:Fire('OnClick');check(T.lastPage=='SYNC','sync route remains available')
L:OpenMenu();L.menu.rows[4]:Fire('OnClick');L:OpenMenu();L.menu.rows[5]:Fire('OnClick');check(options==1 and help==1,'options/help use common EC routes')
T.canNotes=true;L:OpenMenu();check(L.menu.rows[6]:IsShown(),'permitted note tools remain explicit');L.menu.rows[6]:Fire('OnClick');check(notes==1,'note row opens tools only after its own click')
L:OpenMenu();T.canNotes=false;L.menu.rows[6]:Fire('OnClick');check(notes==1,'permission is checked again after an open menu becomes stale')
L:OpenMenu();L.menu.dismiss:Fire('OnClick');check(not L.menu:IsShown() and not L.menu.dismiss:IsShown(),'outside dismiss closes whole menu')
local widgets=#T.widgets;for i=1,20 do L:OpenMenu();L.menu:Hide()end;check(#T.widgets==widgets,'menu has bounded controls')
ElvUI[1].db.general.fontSize=24;L:OpenMenu();check(L.menu.rows[1]:GetHeight()>=33 and L.menu.title:GetHeight()>=33,'quick menu height follows larger profile fonts');L.menu:Hide();ElvUI[1].db.general.fontSize=12
local savedAtan=math.atan2;math.atan2=nil;Minimap:SetScale(2)
for _,point in ipairs({{10,0,0},{0,10,90},{-10,0,180},{0,-10,270}})do
 T.cursorX=(500+point[1])*2;T.cursorY=(500+point[2])*2;b:Fire('OnDragStart');b:Fire('OnUpdate',.1)
 check(math.abs(GRM335CharDB.minimapAngle-point[3])<.001 and old.angle==GRM335CharDB.minimapAngle,'scaled cursor fallback atan covers quadrant '..point[3])
 b:Fire('OnDragStop');b:Fire('OnClick','LeftButton');check(toggles==1,'drag completion cannot toggle window')
 T.clock=T.clock+1
end
math.atan2=savedAtan
T.combat=true;local before=GRM335CharDB.minimapAngle;b:Fire('OnDragStart');check(b:GetScript('OnUpdate')==nil,'combat drag starts no updater');b:Fire('OnDragStop');check(GRM335CharDB.minimapAngle==before,'combat keeps angle');T.combat=false;T.clock=T.clock+1
local D=MortoizeCarboniteRevisited.MinimapDock;check(D:IsLauncher(b),'original Carbonite recognises the stable name')
D:RegisterButton(b);local item=D.items[b];D.enabled=true
local tray=CreateFrame('Frame',nil,UIParent);tray:SetFrameLevel(100);tray:Show()
item.target={parent=tray,scale=.8,x=40,y=40};item.owned=true;D.busy=true;D:Place(item);D.busy=false
local anchor=b.point;local scale=b:GetScale();L:Ensure()
check(L:Docked() and b:GetParent()==tray and b.point==anchor and b:GetScale()==scale,'refresh leaves actual dock parent/anchor/scale untouched')
local foreignUpdate=function()end;b:SetScript('OnUpdate',foreignUpdate);L:Ensure();check(b:GetScript('OnUpdate')==foreignUpdate,'refresh does not clear an external owner updater');b:SetScript('OnUpdate',nil)
b:Fire('OnDragStart');check(b:GetScript('OnUpdate')==nil,'docked button starts no own drag updater');b:Fire('OnDragStop')
tray:Hide();L:Ensure();check(b:IsShown() and not b:IsVisible(),'own refresh does not open a collapsed tray');tray:Show()
D:Release();L:Ensure();check(not L:Docked() and b:GetParent()==Minimap and b:GetScale()==1 and b.point[2]==Minimap,'original dock release restores ownership')
SlashCmdList.GRM335RC11MINI('hide');check(not b:IsShown() and not G.Store.GetSettings().minimap and old.hidden,'legacy hide updates common visibility')
L:SetEnabled(true);check(b:IsShown() and not old.hidden,'EC enable clears legacy hidden state')
L:Command('');check(not b:IsShown(),'empty slash toggles effective visibility');L:Command('on')
GRM335CharDB.rc11Minimap=true;GRM335CharDB.minimapAngle=0/0;check(L:Angle()==220 and L:IsEnabled(),'malformed legacy preferences cannot break launcher')
GRM335CharDB.minimapAngle=170;GRM335CharDB.rc11Minimap={angle=44};check(L:Angle()==170,'canonical angle wins when both saved values exist')
L:OpenMenu();b:Hide();check(not L.menu:IsShown() and b:GetScript('OnUpdate')==nil,'hiding launcher cancels menu and drag')
check(#T.sent==0,'launcher actions send no addon traffic in the fixture')
return n
''')
adopt,errors,_=cold['boot'](prepare=prepare);assert not errors,errors
adopt.execute('''local existing=CreateFrame('Button','GRM335MinimapButton',Minimap);local oldArt=existing:CreateTexture(nil,'OVERLAY');oldArt:SetTexture('Interface\\\\Minimap\\\\MiniMap-TrackingBorder');oldArt:Show()
 GRM335.Store.Initialize();local b=GRM335.Launcher:Ensure();assert(b==existing and not oldArt:IsShown(),'existing named frame reused and obsolete art hidden')''')
late,errors,_=cold['boot'](prepare=prepare);assert not errors,errors
late.execute('''Minimap=nil;GRM335.UI.InitializeLightweight();assert(not GRM335.Launcher.button,'no button without Minimap')
 Minimap=CreateFrame('Frame','LateMinimap',UIParent);GRM335.Launcher.events:Fire('OnEvent','PLAYER_ENTERING_WORLD')
 assert(GRM335.Launcher.button and GRM335.UI.frames.minimap==GRM335.Launcher.button,'late Minimap availability creates and binds the sole button')''')
# Full released beta2: runtime-first login then native lightweight UI created two frames.
old=cold['setup']();prepare(old)
with zipfile.ZipFile(DEV/'Package/ElvUI_GRM_v2.5.0_beta2.zip') as z:
 for name in z.read('ElvUI_GRM/ElvUI_GRM.toc').decode('utf-8-sig').splitlines():
  if name.endswith('.lua'):old.execute(z.read('ElvUI_GRM/'+name.replace('\\','/')).decode('utf-8-sig'))
negative=dict(old.execute('''
GRM335CharDB={rc11Minimap={angle=61,hidden=false}};GRM335.Store.Initialize()
GRM335RC11Events:Fire('OnEvent','PLAYER_LOGIN');local first=GRM335MinimapButton;GRM335.UI.InitializeLightweight()
local n=0;for _,f in ipairs(T.widgets)do if f:GetName()=='GRM335MinimapButton'then n=n+1 end end
SlashCmdList.GRM335RC11MINI('hide')
return {frames=n,legacy_angle_lost=GRM335CharDB.minimapAngle~=61,visible_despite_legacy_hide=GRM335.UI.frames.minimap:IsShown()}
'''))
assert negative['frames']==2 and negative['legacy_angle_lost'] and negative['visible_despite_legacy_hide'],negative
asset=SRC/'Textures/launcher.tga';expected=DEV/'Planning/Minimap_20261129/Revision2/launcher.tga'
im=Image.open(asset);assert im.size==(32,32) and im.mode=='RGBA' and asset.read_bytes()==expected.read_bytes()
assert not any('MiniMap-TrackingBorder' in (SRC/name).read_text(encoding='utf-8-sig') for name in ('UI.lua','Runtime.lua','Modules/Launcher.lua'))
result={'passed':True,'checks':checks,'released_beta2_reproduction':negative,'original_dock_functions':['IsLauncher','Place','RegisterButton','Release'],'dock_source_sha256':hashlib.sha256(dock_path.read_bytes()).hexdigest(),'asset_size':[32,32],'approved_design_bytes_preserved':True,'asset_sha256':hashlib.sha256(asset.read_bytes()).hexdigest(),'live_client_tested':False}
(HERE/'LAUNCHER_RESULTS.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8');print(json.dumps(result))
