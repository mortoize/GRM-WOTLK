"""Exercise the production TOC, real local records, and the new workspace routes."""
from pathlib import Path
import runpy,json
HERE=Path(__file__).parent
cold=runpy.run_path(str(HERE/'test_cold_start.py'))
v,errors,_=cold['boot']();assert not errors,errors
checks=v.execute('''
local n=0;local function check(ok,message) n=n+1;assert(ok,message) end
local G=GRM335;local P,U,I=G.Personal,G.PersonalUI,G.PersonalIndex
G.UI.frames.contentTabs={}
P:Login();local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800)
U:Create(content);U.frame:Show()
local function finish()
 local tries=0
 while I.pendingAt or I.job or U.job or U.pendingAt do
  tries=tries+1;assert(tries<10000,"workspace did not settle");T.clock=T.clock+.2
  if I.pendingAt or I.job then I.frame:Fire("OnUpdate",.1) end
  U.frame:Fire("OnUpdate",.1)
 end
end
finish()
assert(U.view,U.lastViewError or "missing first view")
check(U.workspaceReady and #U.chapters==9,"native workspace has nine chapters")
check(U.pageMenu==nil,"no nested list of 41 unrelated pages")
check(#U.view.rows==2 and #U.view.columns>=9,"overview exposes useful alt information")
check(U.view.rows[1].cells[1]:find("Tester",1,true) or U.view.rows[2].cells[1]:find("Tester",1,true),"overview displays actual character names")
check(U.view.summary:find("known",1,true),"money summary distinguishes unknown coverage")
U:SelectCharacter(P:SelfKey());finish()
U:OpenCharacterDashboard();finish()
check(U.view.kind=="dashboard" and #U.view.hero==3 and #U.view.cards==5,"character dashboard follows the approved identity strip and five grouped panels")
check(#U.view.cards[1].lines==2 and #U.view.cards[5].lines==5,"talent groups and per-domain freshness remain directly visible")
U.cards[3].entries[2]:Fire("OnClick");finish();check(U.page=="bags" and U.storageSource=="Bank","dashboard bank link opens the bank mode")
U:SelectCharacter(P:SelfKey());finish()
U.storageSource="Bag"
U:ShowPage("bags");finish()
check(U.view.kind=="containers" and #(U.view.containerSlots or {})>0,"bag view reads actual observed slots independently of index readiness")
local first=U.grid[1];first:Fire("OnClick");check(U.selected and U.selected.character,"container selection has an owner and location")
U:SetDisplayMode("bank");finish()
for _,slot in ipairs(U.view.containerSlots) do check(slot.container~="Bag0","bank mode does not include backpack") end
check(U.filters.source==nil,"bag source selection is local to the bag screen")
U.filters.source=nil
for _,entry in ipairs(G.PersonalViews.Pages) do
 U:ShowPage(entry[1]);finish();check(U.view~=nil,"route renders "..entry[1])
 check(not U.lastViewError,"production model error for "..entry[1]..": "..tostring(U.lastViewError))
end
U:SelectCharacter(nil);U:ShowPage("summary");finish();U.group="craft";U:BuildView();finish()
check(#U.view.rows==0 and U.empty:IsShown(),"empty scope is an explained state")
U:ClearFilters();finish();check(#U.view.rows==2,"reset restores local characters")
U.search:SetText("100");U.search:Fire("OnEnterPressed");finish()
check(U.page=="stock" and U.query=="100","global itemID search keeps its query")
check(#U.view.rows>0,"itemID search has a real owner result")
check(#T.sent==0,"opening every own screen sends no addon messages")
G.SetLanguage("hu");finish();check(U.chapterButtons[1]:GetText()=="Áttekintés","existing native chapter labels follow language changes")
G.SetLanguage("en");finish();check(U.chapterButtons[1]:GetText()=="Overview","language changes do not restore the old page dropdown")
-- A view failure must not remove the previously completed view.
local models=G.PersonalWorkspaceModels;local oldGet=models.Get;local snapshot=U.view
models.Get=function() error("synthetic view failure") end;U:BuildView();finish()
check(U.lastViewError and U.view==snapshot and U.noticeVisible,"view failure retains results with an explicit error state")
models.Get=oldGet;U:BuildView();finish();check(not U.lastViewError,"view retry clears its error state")
G.PersonalNative:ObserveProfessionSpecs();finish()
check(type(P:Get(P:SelfKey()).extra.professionSpecializations.skills)=="table","own profession specialization observation is retained locally")
check(#T.sent==0,"local specialization observation sends no addon messages")
local originalName=T.name
for i=1,5 do T.name="WorkspaceAlt"..i;P:Login() end
T.name=originalName;P:Login()
P:Invalidate();U:SelectCharacter(nil);U:ShowPage("gearcompare");finish()
check(U.view.characterCount==7 and #U.view.columns==5,"equipment matrix starts with a bounded four-character cohort")
local record=U.view.rows[1];U:SelectCell(record,2)
check(U.selected.character==record.cellCharacters[2] and U.selected.detail:find(P:Get(record.cellCharacters[2]).name,1,true),"matrix selection uses the clicked character and detail")
U:ActivateRow(U.selected);finish();check(U.page=="gear" and U.character==record.cellCharacters[2],"matrix opens the selected character slot")
U:SelectCharacter(nil);U:ShowPage("gearcompare");finish();U.characterNext:Fire("OnClick");finish()
check(U.view.characterOffset==4 and #U.view.columns==4,"later cohorts expose all remaining own characters")
-- Fail a real index job, then confirm its last successful snapshot survives.
local old=I.ReadCharacter;local owned=#I.rows
I.ReadCharacter=function() error("synthetic collector failure") end;I:Invalidate(P:SelfKey());finish()
check(I.state=="error" and I.hasSnapshot and #I.rows==owned,"index failure retains the last successful snapshot")
check(I:Find("",{})~=nil,"previous indexed results remain readable on error")
I.ReadCharacter=old;I:Invalidate(P:SelfKey());finish();check(I.state=="ready" and not I.lastError,"explicit retry recovers")
local revision=I.revision;I:Invalidate();T.clock=T.clock+1;I.frame:Fire("OnUpdate",.1)
local work=I.job;check(work~=nil,"index fixture spans multiple frames")
for i=1,80 do I:Invalidate(P:SelfKey());I.frame:Fire("OnUpdate",.1) end
check(I.revision>revision,"continuous dirty events do not starve completed snapshots")
finish()
local widgets=#T.widgets
for i=1,8 do U.frame:Hide();U.frame:Show();finish() end
check(#T.widgets==widgets,"workspace reopens without allocating new controls")
for _,size in ipairs({{1006,538},{1206,598},{1500,800}}) do
 content:SetSize(size[1],size[2]);U.frame:SetSize(size[1],size[2]);U:Layout();U:Paint()
 check(U.body:GetWidth()>0 and U.body:GetHeight()>0,"content remains bounded")
 check(U.tableArea:GetWidth()+U.detailWidth<=U.body:GetWidth(),"table and detail pane do not overlap")
end
return n
''')
result={'passed':True,'checks':checks,'production_toc':True,'live_client_tested':False}
(HERE/'PERSONAL_WORKSPACE_RESULTS.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
print(json.dumps(result))
