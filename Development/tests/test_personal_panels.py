"""Task navigation, retained readers, compact records and contextual native controls."""
from pathlib import Path
import runpy,json,zipfile,re
HERE=Path(__file__).resolve().parent
cold=runpy.run_path(str(HERE/'test_cold_start.py'))
v,errors,_=cold['boot']();assert not errors,errors
checks=v.execute('''
local n=0;local function check(ok,message) n=n+1;assert(ok,message) end
local G=GRM335;local U,P,N,M,I=G.PersonalUI,G.Personal,G.PersonalPanels,G.PersonalWorkspaceModels,G.PersonalIndex
G.UI.frames.contentTabs={};P:Login();local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800);U:Create(content);U.frame:Show()
local function finish()
 local count=0;while I.pendingAt or I.job or U.job or U.pendingAt do count=count+1;assert(count<10000,"unsettled panel");T.clock=T.clock+.2;if I.pendingAt or I.job then I.frame:Fire("OnUpdate",.1) end;U.frame:Fire("OnUpdate",.1) end
 check(not U.lastViewError,U.lastViewError or "model succeeded")
end
finish()
local destinations={};for _,d in ipairs(N:Destinations()) do check(not destinations[d.value],"single destination "..d.value);destinations[d.value]=true end
check(#N:Destinations()==23,"23 public destinations after character-sheet and profession consolidation")
local retired={stats=true,loot=true,upgrades=true,craftplan=true,skillguide=true,levelguide=true,questcompare=true};for _,entry in ipairs(G.PersonalViews.Pages) do check(destinations[N:Family(entry[1])] or retired[entry[1]],"retained reader has a public task or deliberately retired standalone entry "..entry[1]) end
check(#G.PersonalViews.Pages==41,"all 41 data readers retained")
for _,chapter in ipairs(N.chapters) do for _,surface in ipairs(chapter[3]) do
 if surface~="archive" then U:ShowSurface(surface);finish();check(U.surface==surface,"task opens "..surface);check(U.view.title==N:Title(surface) or surface=="dashboard" or surface=="talentboard" or surface=="calendarboard","canonical title "..surface) end
end end
for family,definition in pairs(N.families) do
 for _,choice in ipairs(definition.modes) do
  U:SelectCharacter(P:SelfKey());U:ShowSurface(family);finish();U.query="123";U.filters.testSentinel=9
  U:SetDisplayMode(choice[1]);finish()
  check(U.surface==family and U.character==P:SelfKey(),"mode preserves task and owner "..family.."/"..choice[1])
  check(U.query=="123" and U.filters.testSentinel==9,"mode preserves query and filters")
  check(U.page==N:Reader(U,family),"mode selects real reader")
 end
end
U.filters={};U.query="";U.search:SetText("");U.displayModes={}
for _,family in ipairs({"gear","recipes","reputation","currency","achievements","pets"}) do
 U:SelectCharacter(nil);U:ShowSurface(family);finish();check(U.page:find("compare",1,true),"all characters automatically compare "..family)
 U:SelectCharacter(P:SelfKey());finish();check(U.page==(family=="gear" and "charactersheet" or family) and U.surface==family,"sidebar narrows same task to its list "..family)
 U:SelectCharacter(nil);finish();check(U.page:find("compare",1,true),"all returns to comparison without leaving task")
end
U:ShowPage("gearcompare");finish();U:SelectCharacter(P:SelfKey());finish();check(U.page=="gearcompare","explicit legacy comparison remains explicit")
U:ShowSurface("gear");U:SetDisplayMode("list");finish()
local view=U.view;check(#view.columns==5 and view.columns[1]=="Slot" and view.columns[3]=="ilvl","equipment has domain columns without repeated owner/time")
check(#view.rows==19 and view.rows[1].slot==1 and view.rows[4].slot==15 and view.rows[19].slot==19,"equipment follows anatomical order and exposes empty slots")
U.sortColumn=3;U.sortDescending=true;U:SortRows(view);check(view.rows[1].slot==1,"slot order cannot be scrambled by old sorting")
local enchant,gems,detail=M:Enhancements("item:100");check(enchant=="Unknown" and gems=="Unknown","short links leave enhancements unknown")
local lens=ElvUI[1].GearLens;local oldNames,oldGems=lens.gemEnchantIDs,lens.gemInfo;local oldEnchant=lens.PlanEnchantName
lens.gemEnchantIDs={[3333]=44444};lens.gemInfo={[44444]={name="Fixture gem"}};lens.PlanEnchantName=function(_,id,item,context) assert(item==nil and context==nil,"no recommendation context");return "Fixture enchant" end
enchant,gems,detail=M:Enhancements("|Hitem:100:1234:3333:0:0:0:0:0:80|h[Item]|h")
check(enchant=="Fixture enchant" and gems=="1" and detail=="Fixture gem","effect ID maps to gem item instead of being treated as item ID")
enchant,gems,detail=M:Enhancements("item:100:0:0:0:0:0:0:0:80");check(enchant=="None recorded" and gems=="0","recorded zero differs from unknown")
enchant,gems,detail=M:Enhancements("item:100:0:9999:0:0:0:0:0:80");check(detail=="Gem effect #9999","unknown effects are never invented item IDs")
lens.gemEnchantIDs=oldNames;lens.gemInfo=oldGems;lens.PlanEnchantName=oldEnchant
U:Detail(view.rows[1]);check(not U.detailTitle:GetText():find("Tester · Tester",1,true),"detail title does not duplicate owner")
local at=G.PersonalViews.Stamp(view.rows[1].stamp);local body=U.detailText:GetText();local first,last=body:find(at,1,true);check(first and not body:find(at,last+1,true),"rich detail shows observation once")
U:ShowSurface("currency");U:SetDisplayMode("list");finish();check(#U.view.columns==2 and U.view.columns[1]=="Currency" and U.view.columns[2]=="Amount","single-character currencies are two meaningful columns")
check(U.status:GetText():find(" / ",1,true) and U.status:GetText():find("Observed",1,true),"footer keeps count and shared timestamp")
U:ShowSurface("gear");U:OpenFilters();check(U.filterMenus.equipmentSlot:IsShown() and not U.filterMenus.category:IsShown() and not U.filterInputs.casts:IsShown(),"gear filters show slot, hide achievement/craft options")
U:ShowSurface("achievements");U:OpenFilters();check(U.filterMenus.category:IsShown() and not U.filterMenus.equipmentSlot:IsShown(),"achievement filters are contextual")
U:ShowSurface("mail");U:OpenViewSettings();local options=U.panelOptions
local visible=0;for _,b in ipairs(options.checks) do if b:IsShown() then visible=visible+1 end end
check(visible==1 and options.checks[1].label:GetText():find("attachments",1,true),"mail options do not expose stock/craft/upgrade choices")
U:ShowSurface("stock");U:OpenViewSettings();visible=0;for _,b in ipairs(options.checks) do if b:IsShown() then visible=visible+1 end end;check(visible==9,"stock has independent source toggles")
U:ShowSurface("guildbank");U:OpenViewSettings();check(options.menus[1].menu:IsShown() and options.menus[2].menu:IsShown(),"guild bank has dedicated bank/tab controls")
U:OpenActions();check(U.localBankRemove:IsShown() and not U.localFactionAction:IsShown(),"bank maintenance hides auction deletions")
U:ShowSurface("auctions");U:OpenActions();check(U.localFactionAction:IsShown() and not U.localBankRemove:IsShown(),"auction maintenance hides bank deletions")
U:ShowSurface("mail");U:OpenDetailFilters();check(U.mailDaysMenu:IsShown() and not U.collectionMenu:IsShown() and not U.eventKindMenu:IsShown(),"deadline dialog shows only mail deadline")
U:ShowSurface("stats");finish();U.selected=U.view.rows[1];U:OpenRowActions();check(not U.rowRecipeAction:IsShown() and not U.rowUpgradeAction:IsShown() and not U.rowQuestAction:IsShown(),"plain stat has no unrelated recipe/upgrade/quest action")
U:ActivateRow(U.selected);check(U.page=="stats","plain stat does not navigate to dashboard")
local surface,page=U.surface,U.page;U:ShowSurface("archive");check(U.surface==surface and U.page==page,"archive utility preserves underlying task selection")
U:ShowSurface("achievements");U:OpenViewSettings();local widgets=#T.widgets
for i=1,6 do U:OpenViewSettings();U:OpenFilters() end
check(#T.widgets==widgets,"repeated contextual options reuse their pools")
U:ShowSurface("stock");U:SetDisplayMode("locations");finish();local oldState,oldReady=I.state,I.ready;I.state="error";I.ready=false;I.lastError="fixture";U:BuildView();finish()
check(#U.view.rows>0 and U.view.stale and U.view.error,"locations retain last good index on failure like totals")
I.state=oldState;I.ready=oldReady;I.lastError=nil
check(#T.sent==0,"all routes, modes and local controls send no addon communication")
return n
''')
# The immutable baseline proves these were independent visible entries before consolidation.
with zipfile.ZipFile(cold['DEV']/'Package/ElvUI_GRM_v2.4.0_beta4.zip') as z:
 old=z.read('ElvUI_GRM/Modules/PersonalWorkspace.lua').decode('utf-8-sig')
 chapters=old.split('local chapters={',1)[1].split('\n}',1)[0]
 old_ids=[]
 for line in chapters.splitlines():
  match=re.search(r',\{([^{}]+)\}',line)
  if match:old_ids+=re.findall(r'"([a-z]+)"',match[1])
 assert len(old_ids)>29 and old_ids.count('capacity')==2 and old_ids.count('agenda')==2
result={'passed':True,'checks':checks,'public_destinations_before':len(old_ids),'public_destinations_after':23,'retained_reader_routes':41,'native_context_controls':True,'live_client_tested':False}
(HERE/'PERSONAL_PANELS_RESULTS.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result))
