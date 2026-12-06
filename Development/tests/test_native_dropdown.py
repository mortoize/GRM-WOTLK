"""Reproduce released beta1 errors in real original 3.3.5 FrameXML bodies."""
from pathlib import Path
import json,runpy,zipfile,hashlib
HERE=Path(__file__).parent
base=runpy.run_path(str(HERE/'test_personal.py'))
SRC=base['SRC'];ROOT=base['ROOT']
NATIVE=ROOT.parent/'ElvUI_CarboniteRevisited/Development/SocialStartup_20261127/UIDropDownMenu.lua'
ARCHIVE=ROOT/'Package/ElvUI_GRM_v2.2.0_beta1.zip'
def setup(old=False):
    v,load=base['game']();load(HERE/'personal_widget_mock.lua')
    load(NATIVE);load(HERE/'native_dropdown_setup.lua')
    for f in ['Modules/UIStyle.lua','UI.lua','Modules/PersonalUI.lua','Modules/GuildProfileUI.lua','HelpLocale.lua']:
        if old:
            with zipfile.ZipFile(ARCHIVE) as z:v.execute(z.read('ElvUI_GRM/'+f).decode('utf-8-sig'),name=f)
        elif f!="Modules/GuildProfileUI.lua":
            load(SRC/f)
            if f=='Modules/UIStyle.lua':
                load(SRC/'Modules/InputStyle.lua');load(SRC/'Modules/Launcher.lua')
    if not old:load(SRC/'Modules/PersonalControls.lua')
    v.execute('''GRM335.DisplayName="GRM";GRM335.Version="fixture";GRM335CharDB={}
    GRM335.UI.RefreshRoster=function() end;GRM335.UI.RefreshStatus=function() end
    GRM335.UI.RefreshAudit=function() end;GRM335.UI.RefreshSync=function() end;GRM335.UI.RefreshExport=function() end
    GRM335.Roster.RequestScan=function() end;GRM335.Personal:Login()
    GRM335.Roster.GetRankChoices=function() return {{index=0,name="Guild Master"},{index=1,name="Officer"},{index=2,name="Member"}} end
    GRM335.Roster.GetRankName=function(i) return "Rank "..i end
    GRM335.Permissions.IsEditor=function() return true end
    GRM335.GuildStructure={};GRM335.Membership={Get=function() return {} end}
    GRM335.Rules={List=function() return {{name="Test disabled rule",enabled=false}} end,GetStatus=function() return {status="Idle"} end}''')
    if old:
        with zipfile.ZipFile(ARCHIVE) as z:v.execute(z.read('ElvUI_GRM/Modules/RulesUI.lua').decode('utf-8-sig'))
    else:load(SRC/'Modules/RulesUI.lua')
    v.execute('GRM335.UI.CreateExtensions=function(parent) GRM335.RulesUI.Create(parent) end')
    return v
old=setup(True)
ok,error=old.execute('return pcall(GRM335.UI.Initialize)')
assert not ok and 'concatenate a nil value' in error,error
assert old.eval('GRM335.UI.frames.main~=nil and GRM335.UI.frames.contentTabs.RULES==nil')
old.execute('Broken=CreateFrame("Frame",nil,UIParent,"UIDropDownMenuTemplate")')
ok,toggle_error=old.execute('return pcall(function() ToggleDropDownMenu(1,nil,Broken) end)')
assert not ok and 'concatenate a nil value' in toggle_error,toggle_error
new=setup()
checks=new.execute('''
local n=0;local function check(v,msg) n=n+1;assert(v,msg) end
local G,U=GRM335,GRM335.UI
U.Initialize();U.Show();U.ShowTab("RULES")
check(U.frames.contentTabs.RULES:IsShown(),"rules exist before personal allocation")
check(G.RulesUI.new and G.RulesUI.fields.name and G.RulesUI.rows[1].rule.name=="Test disabled rule","production rules controls and data populated")
check(not G.PersonalUI.frame,"personal page is truly lazy")
local originalWidth=UIDropDownMenu_SetWidth
UIDropDownMenu_SetWidth=function() error("injected optional-panel construction failure") end
local ok=pcall(function() U.ShowTab("PERSONAL") end)
check(not ok and U.currentTab=="RULES" and not G.PersonalUI.frame:IsShown(),"failed optional page cannot cover existing rules")
U.ShowTab("RULES");check(G.RulesUI.tab:IsShown() and G.RulesUI.new:IsShown(),"rules survive interrupted optional construction")
UIDropDownMenu_SetWidth=originalWidth
U.tabs.PERSONAL:Fire("OnClick")
local P=G.PersonalUI
check(P.ready and P.frame:IsShown(),"personal first open completed")
for _,menu in ipairs({P.pageMenu,P.characterMenu,P.groupMenu}) do
 check(menu:GetName() and _G[menu:GetName().."Middle"] and _G[menu:GetName().."Text"],"native named children exist")
 _G[menu:GetName().."Button"]:Fire("OnClick")
 check(DropDownList1:IsShown() and UIDROPDOWNMENU_OPEN_MENU==menu,"real native toggle opened")
 DropDownList1Button1:Fire("OnClick")
 check(not DropDownList1:IsShown(),"native option click closed menu")
 check(UIDropDownMenu_GetText(menu)~=nil,"native text update works")
end
U.ShowTab("RULES");check(U.frames.contentTabs.RULES:IsShown(),"rules after dropdown selection")
P:OpenFilters()
for _,menu in pairs(P.filterMenus) do _G[menu:GetName().."Button"]:Fire("OnClick");check(UIDROPDOWNMENU_OPEN_MENU==menu,"native filter menu toggle");DropDownList1Button1:Fire("OnClick") end
P.filterFrame:Hide();P:OpenCompare()
for _,menu in ipairs(P.compareMenus) do _G[menu:GetName().."Button"]:Fire("OnClick");check(UIDROPDOWNMENU_OPEN_MENU==menu,"native compare menu toggle");DropDownList1Button1:Fire("OnClick") end
P.compareFrame:Hide()
local count=#T.widgets
for i=1,10 do U.ShowTab("PERSONAL");U.ShowTab("RULES") end
check(#T.widgets==count,"reopening does not allocate new controls")
return n
''')
report={'released_beta1_setwidth_failure':error,'released_beta1_toggle_failure':toggle_error,
        'released_beta1_rules_not_created':True,'checks':checks,'passed':True,
        'native_fixture_sha256':hashlib.sha256(NATIVE.read_bytes()).hexdigest(),'live_client_tested':False}
(HERE/'NATIVE_DROPDOWN_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
print(json.dumps(report))
