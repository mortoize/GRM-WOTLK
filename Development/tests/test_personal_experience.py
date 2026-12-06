"""Approved personal workflows, bounded UI, and event-scoped performance through the real TOC."""
from pathlib import Path
import argparse, contextlib, io, json, runpy, tempfile, zipfile

HERE = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument('--archive', type=Path)
args = parser.parse_args()
with contextlib.redirect_stdout(io.StringIO()):
    cold = runpy.run_path(str(HERE / 'test_cold_start.py'))
# Reuse the native dropdown and original installed ElvUI skin setup, without
# executing geometry assertions for the retired nine-chapter interface.
setup = (HERE / 'test_personal_layout.py').read_text(encoding='utf-8-sig').split("v,errors,_=cold['boot']", 1)[0]
scope = {'__file__': str(HERE / 'test_personal_layout.py')}
with contextlib.redirect_stdout(io.StringIO()):
    exec(compile(setup, str(HERE / 'test_personal_layout.py'), 'exec'), scope)
temporary = None
if args.archive:
    temporary = tempfile.TemporaryDirectory(prefix='grm-experience-')
    with zipfile.ZipFile(args.archive) as z:
        for name in z.namelist():
            assert (Path(temporary.name) / name).resolve().is_relative_to(Path(temporary.name).resolve())
        z.extractall(temporary.name)
    cold['boot'].__globals__['SRC'] = Path(temporary.name) / 'ElvUI_GRM'
v, errors, _ = cold['boot'](prepare=scope['prepare'])
assert not errors, errors
result = v.execute(r'''
local checks=0
local function check(ok,msg) checks=checks+1;assert(ok,msg) end
local G=GRM335;local P,U,M,C,I,X,R=G.Personal,G.PersonalUI,G.PersonalWorkspaceModels,G.PersonalCharacterUI,G.PersonalIndex,G.PersonalExperience,G.PersonalProviders
G.UI.frames.contentTabs={};P:Login()
local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800);U:Create(content);U.frame:Show()
local function finish()
 local frames=0
 while I.pendingAt or I.job or U.job or U.pendingAt or R.job do
  frames=frames+1;assert(frames<10000,"view never settled");T.clock=T.clock+.2
  if I.pendingAt or I.job then I.frame:Fire("OnUpdate",.016) end
  if R.job then R.frame:Fire("OnUpdate",.016) end
  U.frame:Fire("OnUpdate",.016)
 end
 check(not U.lastViewError,U.lastViewError or "view read succeeded")
 return frames
end
finish();local key=P:SelfKey();local alt="Default.Icecrown.Alt"
check(#G.PersonalPanels.chapters==6,"six approved top-level sections")
local destinations={};for _,r in ipairs(G.PersonalPanels:Destinations()) do destinations[r.value]=true end
check(not destinations.stock and not destinations.capacity and not destinations.reputation and not destinations.currency and not destinations.agenda,"retired categories are not public destinations")
check(not U.accountMenu:IsShown() and not U.realmMenu:IsShown() and not U.groupMenu:IsShown(),"sidebar contains characters rather than modal scope controls")
U:SelectCharacter(alt);finish();local owners={};for _,r in ipairs(U.view.rows)do if r.character then owners[r.character]=true end end
check(owners[key] and owners[alt],"overview always includes every owned character after sidebar selection")
check(#U.view.columns==7 and not U.columnOverflow,"overview exposes the approved compact columns without horizontal paging at normal width")
U.filters.account="nonexistent";U:BuildView();finish();owners={};for _,r in ipairs(U.view.rows)do if r.character then owners[r.character]=true end end
check(owners[key] and owners[alt],"overview ignores sidebar account scope");U.filters.account=nil
U:SelectCharacter(key);U:ShowPage("dashboard");finish()
check(U.view.characterScreen=="general" and C.repSearch:IsShown(),"character overview contains compact reputation panel")
C.repSearch:SetFocus();C.repSearch:SetText("Wyrm");check(C.repSearch:HasFocus(),"repainting reputation results preserves the native input focus")
C.repSearch:SetText("Wyrmrest");check(C.repSearch:HasFocus(),"multiple characters can be entered without losing focus")
U:ShowSurface("gear");finish();check(U.view.characterScreen=="gear" and #U.view.rows==19,"anatomical character equipment view")
check(C.content:GetFrameLevel()>C.sections[1]:GetFrameLevel(),"opaque section backgrounds are below texts and controls")
local targetButton;for _,b in ipairs(C.buttons)do if b:IsShown() and b.data and b.data.slot==1 then targetButton=b end end
check(targetButton~=nil,"equipment slots are actual clickable targets");targetButton:Fire("OnClick");finish();check(U.filters.upgradeSlot==1 and not U.filters.upgradeSearch,"slot selection defines the target without scanning all equipment")
-- Large recipe list: only the selected detail is materialised and rereads are cached.
local crafts=T.modules.DataStore_Crafts.Characters[key];local lines={"0|Known recipes"}
for n=1,600 do lines[#lines+1]="1|"..(50000+n) end
crafts.Professions.Engineering.Crafts=lines;P:Invalidate(key,false,"Crafts")
local calls=0;local oldCraft=DataStore.GetCraftInfo
DataStore.GetCraftInfo=function(...)calls=calls+1;return oldCraft(...)end
U:ShowPage("recipes");finish()
check(#U.view.rows==600 and calls==0,"600 known recipes do not load a reagent provider while opening")
local recipeButton;for _,b in ipairs(C.buttons)do if b:IsShown() and b.data and b.data.spellID then recipeButton=b;break end end
check(recipeButton~=nil,"visible known recipe can be selected");recipeButton:Fire("OnClick")
check(calls==1,"only the explicitly selected recipe reads reagent detail")
check(C.recipeVisible<30,"recipe list creates only viewport rows")
local before=calls;for n=1,10 do U:Paint() end
check(calls==before,"unchanged paints reuse selected recipe detail")
local selected=C.selectedRecipe;C.recipeWheel:Fire("OnMouseWheel",-1)
check(C.recipeOffset>0 and C.selectedRecipe==selected,"recipe list scroll is independent of the selected detail")
check(C.recipeDetailScroll:IsShown(),"recipe detail owns a separate native scroll viewport")
local models=X.stats.builds
P.eventFrame:Fire("OnEvent","CURRENCY_DISPLAY_UPDATE");finish()
check(X.stats.builds==models,"currency update does not rebuild known recipes")
local widgets=#T.widgets;for n=1,10 do U:Paint() end;check(#T.widgets==widgets,"pooled recipe controls remain bounded across paints")
DataStore.GetCraftInfo=oldCraft
-- A saved Spellbook remains local, collapses known ranks and ignores bag churn.
T.modules.DataStore_Spells.Characters[key].Spells={Discipline={"123|Rank 1","124|Rank 2"},General={"125|"}}
local oldSpell=GetSpellInfo;local spellCalls=0
GetSpellInfo=function(id)spellCalls=spellCalls+1;if id==123 or id==124 then return "Same known spell",nil,"icon"end;return oldSpell(id)end
P:Invalidate(key,true,"Spells");U:ShowPage("spells");finish()
check(#U.view.rows==2,"Spellbook collapses known lower ranks")
local high;for _,r in ipairs(U.view.rows)do if r.name=="Same known spell"then high=r end end
check(high and high.spellID==124 and #high.ranks==2,"highest saved rank retains all known ranks in details")
models=X.stats.builds;local metadata=spellCalls
for n=1,20 do P.eventFrame:Fire("OnEvent","BAG_UPDATE",0) end;finish()
check(X.stats.builds==models and spellCalls==metadata,"20 bag events do not rebuild or reread Spellbook metadata")
U.search:SetText("Same known");U.search:Fire("OnEnterPressed");finish();check(U.page=="spells" and #U.view.rows==1,"Enter searches the current panel")
U:ShowPage("recipes");finish();U:ShowPage("spells");finish();check(U.query=="Same known","panel query is restored on return")
GetSpellInfo=oldSpell
-- Known mounts never enumerate the global collection catalogue.
local catalogue=R.CollectionCatalog;R.CollectionCatalog=function()error("personal gallery must not read global catalogue")end
T.modules.DataStore_Pets.Characters[key].MOUNT={"1|Known mount|123|icon","2|Other known mount|124|icon"}
P:Invalidate(key,true,"Pets");U:ShowPage("pets");finish()
check(#U.view.rows==2 and U.view.rows[1].category=="Mount","mount gallery contains learned records only")
U:SelectCharacter(nil);finish();check(not U.view.character and #U.view.rows==0,"gallery requires an explicit own character rather than substituting the current player")
U:SelectCharacter(key);finish();R.CollectionCatalog=catalogue
-- Saved achievement state is authoritative even when native player state differs.
local achievement=T.modules.DataStore_Achievements.Characters[key]
achievement.Achievements={[1]=true,[2]="1,2:4"};achievement.CompletionDates={[1]="12:3:26"};achievement.numAchievementPoints=1234
P:Invalidate(key,true,"Achievements");U:ShowPage("achievements");finish()
check(U.view.characterScreen=="achievements" and #U.view.rows==2 and U.view.points==1234,"graphical achievements use the selected saved snapshot")
local progress;for _,r in ipairs(U.view.rows)do if r.achievementID==2 then progress=r end end
local oldNum,oldCriterion=GetAchievementNumCriteria,GetAchievementCriteriaInfo
GetAchievementNumCriteria=function()return 2 end;GetAchievementCriteriaInfo=function(_,n)return "Criterion "..n,nil,true,999,10 end
local criteria=M:AchievementCriteria(progress)
check(criteria[1].done and not criteria[2].done and criteria[2].quantity==4,"alt progress is decoded from saved criteria, never native current-player completion")
GetAchievementNumCriteria,GetAchievementCriteriaInfo=oldNum,oldCriterion
-- Old guild banks are archived, and an explicit native guild exit clears sticky DataStore names.
local containers=T.modules.DataStore_Containers
containers.Guilds["Default.Icecrown.OldGuild"]={Tabs={[1]={ClientTime=T.epoch,ids={[1]=100}}}}
local getGuilds=DataStore.GetGuilds;DataStore.GetGuilds=function()return {TestGuild="Default.Icecrown.TestGuild",OldGuild="Default.Icecrown.OldGuild"}end
P:Invalidate(nil,false,"Membership");check(#P:Guilds()==1 and #P:Guilds(nil,true)==2,"unrepresented guild bank is hidden but its archive is retained")
U:ShowPage("storage");finish();U:SelectCharacter(nil);finish();U.search:SetText("Item 100");U.search:Fire("OnEnterPressed");finish()
check(U.page=="storage" and #U.view.containerSlots>0,"one storage search finds saved items across owners and locations")
for _,r in ipairs(U.view.containerSlots)do check(r.guild~="Default.Icecrown.OldGuild" and r.source~=nil,"storage excludes ghost guild and uses semantic location")end
containers.Guilds["Default.Icecrown.TestGuild"].Tabs[2]={name="Unvisited",ClientTime=0,ids={}}
P:Invalidate("guilds",false,"Guilds");local bankView=M:StorageBank(P:Get(key),"",nil,{})
for _,slot in ipairs(bankView.containerSlots)do check(slot.container~="2","zero default timestamp cannot fabricate an empty observed guild-bank tab")end
local original=containers.Characters[key].Containers.Bag0;local at=containers.Characters[key].lastUpdate
containers.Characters[key].lastUpdate=nil;containers.Characters[key].Containers.Bag0={size=16,ids={[1]=100},counts={[1]=2}}
local unknown=G.PersonalContainers:BuildSlots(key,nil,{source="Bag"},"")
check(#unknown==1 and unknown[1].id==100,"undated bag preserves known items without inventing empty slots")
containers.Characters[key].Containers.Bag0=original;containers.Characters[key].lastUpdate=at
local other="Default.OtherRealm.Alt"
P:DB().characters[other]={key=other,name="Alt",realm="OtherRealm",account="Default",ownership={kind="local-archive",at=1},class="MAGE",level=80}
containers.Characters[other]={lastUpdate=T.epoch,Containers={Bag0={size=1,ids={[1]=100},counts={[1]=9}}}}
P:Invalidate(nil,false,"Containers");local multi=M:Get("storage",nil,"",nil,{storageSource="Bag"});local distinct={}
for _,slot in ipairs(multi.containerSlots)do if slot.characterName=="Alt" and slot.id then distinct[slot.ownerLabel]=true end end
local count=0;for _ in pairs(distinct)do count=count+1 end;check(count==2,"same-named own characters across realms retain distinct owner labels and totals")
P:DB().characters[other]=nil;containers.Characters[other]=nil;P:Invalidate(nil,false,"Containers")
local nativeGuild=GetGuildInfo;local inGuild=IsInGuild;GetGuildInfo=function()return nil end;IsInGuild=function()return false end
T.modules.DataStore_Characters.Characters[key].guildName="TestGuild";P.eventFrame:Fire("OnEvent","PLAYER_GUILD_UPDATE","player");finish()
check(P:GuildName(P:Get(key))==nil and #P:Guilds()==0,"confirmed no-guild state overrides sticky provider guildName")
U:OpenPersonalDataMenu();check(U.personalDataMenu:IsShown(),"data/settings menu remains available without exposing old categories")
local context=G.State.guildKey;U:ShowPage("guildhistory");finish()
check(#U.view.banks==2 and #P:Guilds()==0 and G.State.guildKey==context,"archived guild banks are explicitly browseable without changing live membership or context")
U.personalDataMenu:Hide()
GetGuildInfo=nativeGuild;IsInGuild=inGuild;DataStore.GetGuilds=getGuilds
-- Single-slot upgrade search: only the selected slot is evaluated; size changes affect sources.
local itemInfo,begin,compare,current=GetItemInfo,R.BeginComparison,R.Compare,R.ComparisonCurrent
R.BeginComparison=function()return {key="test-context"}end;R.ComparisonCurrent=function()return true end
GetItemInfo=function(id)local n=tonumber(id)or tonumber(tostring(id):match("item:(%d+)"));return "Candidate "..n,"item:"..n,4,264,80,"Armor","Cloth",1,"INVTYPE_TRINKET","icon"end
R.sources={{id=501,provider="MerfinAtlasLoot",groupSize=5,source="5-player source"},{id=502,provider="MerfinAtlasLoot",groupSize=10,source="10-player source"},{id=503,provider="MerfinAtlasLoot",groupSize=25,source="25-player source"}};R.ready=true
local compared={};R.Compare=function(_,c,slot,link)compared[#compared+1]={slot=slot,link=link};return {delta=2.5,status="upgrade"},"HOLY"end
local rows=M:CharacterUpgrades(P:Get(key),"",{upgradeSlot=13,upgradeSearch=true,instanceSize=5})
check(#rows==1 and #compared==1 and compared[1].slot==13 and rows[1].id==501,"5-player search evaluates only selected trinket slot")
rows=M:CharacterUpgrades(P:Get(key),"",{upgradeSlot=14,upgradeSearch=true,instanceSize=25})
check(#rows==1 and rows[1].slot==14 and rows[1].id==503,"other trinket and group size have independent input identity")
local none,note=M:CharacterUpgrades(P:Get(key),"",{upgradeSearch=true});check(#none==0 and note:find("Select",1,true),"missing target has visible actionable state")
GetItemInfo,R.BeginComparison,R.Compare,R.ComparisonCurrent=itemInfo,begin,compare,current
check(#X.order<=16 and X.cachedRows<=8000,"display result cache has a hard view and row capacity")
check(#T.sent==0,"personal browsing sends no addon messages")
return {checks=checks,modelBuilds=X.stats.builds,cacheHits=X.stats.hits,recipeDetailReads=calls,widgetCount=#T.widgets}
''')
report={k: result[k] for k in ['checks','modelBuilds','cacheHits','recipeDetailReads','widgetCount']}
report.update(passed=True,archive=str(args.archive) if args.archive else None,live_client_tested=False)
print(json.dumps(report))
if temporary:
    temporary.cleanup()
