from pathlib import Path
import runpy,json
HERE=Path(__file__).parent
base=runpy.run_path(str(HERE/'test_personal.py'))
lua,load=base['game']();SRC=base['SRC']
load(HERE/'personal_widget_mock.lua')
for file in ['Modules/UIStyle.lua','Modules/InputStyle.lua','Modules/Launcher.lua','Modules/PersonalUI.lua','Modules/PersonalControls.lua','Modules/PersonalBoards.lua','HelpLocale.lua','Modules/Help.lua','Modules/HelpOptions.lua']:
    load(SRC/file)
count=lua.execute('''
local count=0
local function check(v,msg) count=count+1;assert(v,msg) end
local G=GRM335;local P,U=G.Personal,G.PersonalUI
P:Login()
T.clock=T.clock+1;local index=G.PersonalIndex;while index.pendingAt or index.job do index.frame:Fire("OnUpdate",.1) end
local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1006,538)
U:Create(content)
check(#U.pageMenu.entries==#G.PersonalViews.Pages,"cold dropdown builds all pages immediately")
check(#U.characterMenu.entries==3,"cold character chooser has all sources")
local function finish()
 local tries=0;while U.job do tries=tries+1;assert(tries<500,"reader stalled");U.frame:Fire("OnUpdate",.25) end
end
U.frame:Show();finish()
for _,entry in ipairs(U.pageMenu.entries) do entry.func();finish();check(U.view and (entry.value=="craftplan" or entry.value=="talentboard" or entry.value=="calendarboard" or #U.view.rows>0),"page mouse route "..entry.value) end
check(#U.rows==24,"bounded own row pool")
U:ShowPage("reputation");finish()
check(U.characterMenu.text:find("Tester",1,true) and U.pageMenu.text=="Reputations","programmatic route keeps selectors in sync")
local font=U.title
check(font.font[2]==12,"profile body font size")
ElvUI[1].db.general.fontSize=15;ElvUI[1]:UpdateFontTemplates();ElvUI[1]:UpdateFontTemplates()
check(font.font[2]==15,"font update does not accumulate offsets")
G.GuildProfiles:OpenLinkWindow("Peer")
check(G.GuildProfiles.target:GetText()=="Peer","profession target route")
check(G.GuildProfiles:RequestLink("Peer",202),"request starts")
G.GuildProfiles.target:SetText("Tester")
check(not G.GuildProfiles.pending and not G.GuildProfiles.link,"target change clears request")
T.clock=T.clock+6;G.GuildProfiles:RequestLink("Peer",202)
G.GuildProfiles.window:Hide();check(not G.GuildProfiles.pending,"close clears request")
check(not G.GuildProfileUI,"no redundant guild profile module")
check(not G.UI.frames.contentTabs.REPORTS,"no redundant guild profile frame")
local allocated=#T.widgets
for i=1,10 do U.frame:Hide();U.frame:Show();finish() end
check(#T.widgets==allocated,"reopening does not leak frames")
local options=G.BuildHelpOptions()
check(options.type=="group" and options.childGroups=="tree","native help tree")
check(#options.args.content.name()>1000,"help parent is readable")
check(options.args.personal.args.search and options.args.personal.args.language,"reader controls on chapter page")
options.args.personal.args.search.set(nil,"reputation")
check(options.args.personal.args.content.name():lower():find("reputation",1,true),"chapter search returns matching paragraphs")
G.SetLanguage("hu")
check(options.args.personal.name()=="Saját karakterek","HU chapter titles")
check(options.args.personal.args.content.name():find("Nincs találat",1,true),"HU query evaluated on current language")
G.SetLanguage("en")
return count
''')
# Validate against ElvUI's actual AceConfig schema if its installed fork is present.
client=Path('E:/world of warcraft 3.3.5a hd/Interface/AddOns/ElvUI')
registries=list((client.parent/'ElvUI_OptionsUI').rglob('*Registry*.lua'))
native_checked=False
for path in registries:
    if 'AceConfigRegistry' in path.name:
        # Separate VM preserves the plugin fixture's minimal LibStub.
        from lupa.lua51 import LuaRuntime
        v=LuaRuntime(unpack_returned_tuples=True)
        v.execute('strmatch=string.match;strfind=string.find;strsub=string.sub;tinsert=table.insert;wipe=function(t) for k in pairs(t) do t[k]=nil end return t end')
        v.execute((client/'Libraries/Ace3/LibStub/LibStub.lua').read_text())
        v.execute('function GetLocale() return "enUS" end; function GetTime() return 0 end;function geterrorhandler() return error end')
        callback=client/'Libraries/Ace3/CallbackHandler-1.0/CallbackHandler-1.0.lua'
        v.execute(callback.read_text())
        v.execute(path.read_text())
        # Options are plain data with callbacks. Register the same table structure
        # by executing the production help module with its public dependencies.
        v.execute('ElvUI={{}};GRM335={Enabled=true,Help={Pages={{id="start",title="Start",text="Intro"}},Hungarian={{id="start",title="Kezdés",text="Bevezető"}}}};GRM335.Translate=function(a,b) return a end;GRM335.GetLanguage=function() return "en" end;GRM335.HelpPages=function() return GRM335.Help.Pages end')
        v.execute((SRC/'Modules/HelpOptions.lua').read_text(encoding='utf-8-sig'))
        v.execute('''local R=LibStub("AceConfigRegistry-3.0-ElvUI");R:RegisterOptionsTable("GRM-test",{type="group",name="Root",args={help=GRM335.BuildHelpOptions()}});assert(R:GetOptionsTable("GRM-test")("dialog","GRM-test-1"))''')
        native_checked=True
        break
# Exercise the production main-window constructor and both actual tab handlers.
full,read=base['game']();read(HERE/'personal_widget_mock.lua')
for file in ['Modules/UIStyle.lua','Modules/InputStyle.lua','Modules/Launcher.lua','UI.lua','Modules/PersonalUI.lua','Modules/PersonalControls.lua','HelpLocale.lua']:
    read(SRC/file)
full.execute('''
GRM335.DisplayName="GuildRosterManager";GRM335.Version="2.2.0-beta1";GRM335CharDB={}
-- Business refreshes have their separate suites; this check builds real controls.
GRM335.UI.RefreshRoster=function() end;GRM335.UI.RefreshStatus=function() end
GRM335.UI.RefreshAudit=function() end;GRM335.UI.RefreshSync=function() end
GRM335.UI.RefreshExport=function() end
GRM335.Roster.RequestScan=function() end
GRM335.Personal:Login();GRM335.UI.Initialize();GRM335.UI.Show()
GRM335.UI.tabs.PERSONAL:Fire("OnClick")
assert(GRM335.UI.currentTab=="PERSONAL" and GRM335.PersonalUI.frame:IsShown())
assert(not GRM335.UI.tabs.REPORTS)
GRM335.UI.ShowTab("REPORTS")
assert(GRM335.UI.currentTab=="ROSTER" and GRM335.UI.frames.contentTabs.ROSTER:IsShown())
''')
result={'widget_and_help_assertions':count,'main_window_tab_routes':True,'native_aceconfig_schema':native_checked,'live_client_tested':False}
(HERE/'PERSONAL_UI_RESULTS.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result))
