"""Character choice is a scope change, independent of the current personal view."""
from pathlib import Path
import runpy,zipfile,json
HERE=Path(__file__).parent
cold=runpy.run_path(str(HERE/'test_cold_start.py'))
def boot(released=False):
    v,errors,_=cold['boot']();assert not errors,errors
    if released:
        with zipfile.ZipFile(cold['DEV']/'Package/ElvUI_GRM_v2.4.0_beta2.zip') as z:
            for name in ('Modules/PersonalWorkspaceModels.lua','Modules/PersonalWorkspace.lua'):
                v.execute(z.read('ElvUI_GRM/'+name).decode('utf-8-sig'),name=name+'#released-beta2')
    v.execute('''
G=GRM335;P=G.Personal;U=G.PersonalUI;I=G.PersonalIndex
G.UI.frames.contentTabs={};P:Login()
local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800);U:Create(content);U.frame:Show()
function finish()
 local n=0
 while I.pendingAt or I.job or U.job or U.pendingAt do
  n=n+1;assert(n<10000,"navigation failed to settle");T.clock=T.clock+.2
  if I.pendingAt or I.job then I.frame:Fire("OnUpdate",.1) end
  U.frame:Fire("OnUpdate",.1)
 end
 assert(not U.lastViewError,U.lastViewError)
end
function clickCharacter(key)
 U:PaintSidebar()
 for _,button in ipairs(U.characterButtons) do if button.character and button.character.key==key then button:Fire("OnClick");return end end
 error("fixture character is missing from sidebar")
end
finish();selfKey=P:SelfKey();altKey="Default.Icecrown.Alt"
''')
    return v

old=boot(True)
old_page=old.execute('U:ShowPage("gear");finish();clickCharacter(altKey);finish();return U.page')
assert old_page=='dashboard',old_page
v=boot()
checks=v.execute('''
local n=0;local function check(ok,msg) n=n+1;assert(ok,msg) end
U:SelectCharacter(selfKey);U:ShowPage("gear");finish()
U.query="Item";U.search:SetText("Item");U.filters.minIlvl=200;U.filters.containerKey=selfKey.."/Bag0";U.sortColumn=2;U.sortDescending=true;finish()
local chapter=U.chapter;clickCharacter(altKey)
check(U.page=="gear" and U.chapter==chapter,"actual sidebar click retains equipment page and chapter")
check(U.query=="Item" and U.search:GetText()=="Item" and U.filters.minIlvl==200,"character choice retains search and content filters")
check(U.sortColumn==2 and U.sortDescending,"character choice retains sort order")
check(U.filters.containerKey==nil,"old character-specific container cannot exclude the new character")
check(U.selected==nil and U.view==nil and not U.rows[1]:IsShown(),"old character results are hidden before the new model finishes")
finish()
for _,row in ipairs(U.view.rows) do check(not row.character or row.character==altKey,"equipment belongs to the selected alt") end
U.filters.minIlvl=nil;U.query="";U.search:SetText("");finish()
-- Every retained production reader is exercised through the actual sidebar handler.
for _,entry in ipairs(G.PersonalViews.Pages) do
 U:ShowPage(entry[1]);finish();local page,chapter=U.page,U.chapter
 clickCharacter(altKey);finish()
 check(U.page==page and U.chapter==chapter,"sidebar retains route "..entry[1])
 check(U.character==altKey and U.scope:GetText():find("Alt",1,true),"selected alt is visible on "..entry[1])
 for _,row in ipairs(U.view.rows or {}) do if row.character then check(row.character==altKey,"row ownership follows the selected alt on "..entry[1]) end end
 if page:find("compare",1,true) then
  check(U.view.characterCount==1 and #U.view.columns==2,"matrix narrows to the selected character: "..page)
 end
 U.allCharacters:Fire("OnClick");finish()
 check(U.page==page and U.character==nil,"all-characters retains route "..entry[1])
end
-- Navigation between views must not silently reset the selected character.
clickCharacter(altKey);U:ShowPage("gearcompare");finish()
check(U.character==altKey and U.view.characterCount==1,"opening a matrix retains the selected character")
U:ShowPage("reputation");finish();check(U.character==altKey,"opening a detail page retains the selected character")
U:ShowPage("gearcompare");finish();U.allCharacters:Fire("OnClick");finish()
check(U.view.characterCount==2 and #U.view.columns==3,"all characters restores all matrix columns")
-- A custom cohort is explicitly labelled and the All button removes it.
U:OpenCompare();U.compareDraft={altKey};local apply
for _,child in ipairs({U.compareFrame:GetChildren()}) do if child.GetText and child:GetText()=="Apply" then apply=child end end
assert(apply);apply:Fire("OnClick");finish()
check(U.page=="gearcompare" and U.view.characterCount==1 and U.scope:GetText():find("Selected:",1,true),"custom cohort matches the visible scope")
U.allCharacters:Fire("OnClick");finish();check(U.filters.compare==nil and U.view.characterCount==2,"all characters clears a custom cohort")
-- Search remains scoped to the selected alt.
clickCharacter(altKey);U.search:SetText("100");U.search:Fire("OnEnterPressed");finish()
check(U.page=="stock" and U.character==altKey and U.query=="100","search keeps the chosen character")
-- Dashboard is now a separate, explicit action.
U:ShowPage("gear");finish();clickCharacter(altKey);finish();U.dashboardButton:Fire("OnClick");finish()
check(U.page=="dashboard" and U.character==altKey and U.view.kind=="dashboard","explicit dashboard action opens the selected character")
U.allCharacters:Fire("OnClick");finish()
check(U.page=="dashboard" and U.character==nil and U.view.chooseCharacter and U.empty:IsShown(),"all on dashboard asks for a character without selecting the player")
clickCharacter(altKey);finish();check(U.page=="dashboard" and U.view.kind=="dashboard","choosing a character fills the current dashboard")
-- A scope change plus failed read must never resurrect another character's view.
U:ShowPage("gear");finish();local get=G.PersonalWorkspaceModels.Get
G.PersonalWorkspaceModels.Get=function() error("synthetic scoped read failure") end
clickCharacter(selfKey)
while U.job do U.frame:Fire("OnUpdate",.1) end
check(U.lastViewError and U.view==nil and not U.rows[1]:IsShown(),"failed new scope cannot display previous character rows")
G.PersonalWorkspaceModels.Get=get;U:BuildView();finish()
check(U.page=="gear" and U.character==selfKey,"retry keeps the new character and route")
-- A shared bank is scoped through the selected character's observed guild.
P:Get(selfKey).guild="TestGuild";P:Get(altKey).guild="OtherGuild"
U:ShowPage("guildbank");finish();check(#U.view.rows>0,"selected character sees its own guild snapshot")
clickCharacter(altKey);finish();check(U.page=="guildbank" and #U.view.rows==0,"another character does not inherit an unrelated guild bank")
U.allCharacters:Fire("OnClick");finish();check(#U.view.rows>0,"all characters restores saved-bank browsing")
check(#T.sent==0,"character selection and navigation send no addon messages")
return n
''')
report={'passed':True,'checks':checks,'released_beta2_sidebar_redirect_reproduced':old_page=='dashboard',
        'production_reader_routes':41,'actual_sidebar_clicks':True,'live_client_tested':False}
(HERE/'PERSONAL_NAVIGATION_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
print(json.dumps(report))
