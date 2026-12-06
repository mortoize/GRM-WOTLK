"""Profession selection, compact quests and complete per-character achievement coverage."""
from pathlib import Path
import argparse, contextlib, io, json, runpy, tempfile, zipfile

HERE = Path(__file__).resolve().parent
p = argparse.ArgumentParser(); p.add_argument('--archive', type=Path); args = p.parse_args()
with contextlib.redirect_stdout(io.StringIO()):
    cold = runpy.run_path(str(HERE / 'test_cold_start.py'))
scope = {'__file__': str(HERE / 'test_personal_layout.py')}
setup = (HERE / 'test_personal_layout.py').read_text('utf-8-sig').split("v,errors,_=cold['boot']", 1)[0]
with contextlib.redirect_stdout(io.StringIO()): exec(compile(setup, scope['__file__'], 'exec'), scope)
tmp = None
if args.archive:
    tmp = tempfile.TemporaryDirectory(prefix='grm-followup-')
    with zipfile.ZipFile(args.archive) as z:
        for name in z.namelist():
            assert (Path(tmp.name) / name).resolve().is_relative_to(Path(tmp.name).resolve())
        z.extractall(tmp.name)
    cold['boot'].__globals__['SRC'] = Path(tmp.name) / 'ElvUI_GRM'
v, errors, _ = cold['boot'](prepare=scope['prepare']); assert not errors, errors
result = v.execute(r'''
local checks,failures=0,{}
local function check(x,msg)checks=checks+1;if not x then failures[#failures+1]=msg end end
local G=GRM335;local P,U,C,M,I=G.Personal,G.PersonalUI,G.PersonalCharacterUI,G.PersonalWorkspaceModels,G.PersonalIndex
G.UI.frames.contentTabs={};P:Login();local key=P:SelfKey();local alt="Default.Icecrown.Alt"
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(1500,800);U:Create(host);U.frame:Show();U:SelectCharacter(key)
local function settle()
 for n=1,4000 do
  T.clock=T.clock+.2
  if I.pendingAt or I.job then I.frame:Fire("OnUpdate",.016)end
  U.frame:Fire("OnUpdate",.016)
  if not (I.pendingAt or I.job or U.job or U.pendingAt) then break end
 end
 assert(not U.lastViewError,U.lastViewError)
end
settle()
local crafts=T.modules.DataStore_Crafts.Characters[key];local lines={"0|Known engineering"}
for n=1,1000 do lines[#lines+1]="1|"..(50000+n)end
crafts.Professions={Cooking={Crafts={}},Engineering={Crafts=lines},Alchemy={Crafts={"0|Potions","1|60001"}}}
T.modules.DataStore_Skills.Characters[key].Skills.Professions={Engineering="450|450",Alchemy="300|450"}
P:Invalidate(key,false,"Crafts");settle()
local reads,parses=0,0;local craft=DataStore.GetCraftInfo;local stringify=tostring
DataStore.GetCraftInfo=function(...)reads=reads+1;return craft(...)end
tostring=function(value)if type(value)=="string" and value:find("^[0-4]|")then parses=parses+1 end;return stringify(value)end
U:ShowPage("recipes");settle()
check(U.view.profession=="Alchemy" or U.view.profession=="Engineering","default profession prefers a primary over empty Cooking")
check(reads==0,"opening the profession does not cold-load the reagent provider")
local function profession(name)
 for _,b in ipairs(C.controls)do if b:IsShown() and b.profession==name then return b end end
end
local alchemy=profession("Alchemy");check(alchemy~=nil,"Alchemy has a direct native text button")
if alchemy then alchemy:Fire("OnClick")else U.filters.profession="Alchemy";U:BuildView()end;settle()
check(U.view.profession=="Alchemy" and #U.view.rows==1,"clicking Alchemy switches to its own saved recipes")
local engineering=profession("Engineering");check(engineering~=nil,"Engineering remains selectable from another profession")
if engineering then engineering:Fire("OnClick")else U.filters.profession="Engineering";U:BuildView()end;settle()
check(U.view.profession=="Engineering" and #U.view.rows==1000,"Engineering restores its full saved list")
local before=parses
for n=1,8 do U.query="Spell 50"..n;U:BuildView();settle()end
local searchParses=parses-before
check(searchParses==0,"typing eight queries reuses parsed profession rows")
check(reads==0,"typing recipe searches never requests reagent detail")
U.query="";U:BuildView();settle()
local recipe;for _,b in ipairs(C.buttons)do if b:IsShown() and b.data and b.data.spellID then recipe=b;break end end
check(recipe~=nil,"known recipe is clickable")
local beforeRead=reads;if recipe then recipe:Fire("OnClick")end
check(reads==beforeRead+1,"explicit recipe selection fetches one detail")
beforeRead=reads;local widgets=#T.widgets
for n=1,100 do U:Paint()end
check(reads==beforeRead and #T.widgets==widgets,"100 recipe repaints do not reload details or allocate widgets")
check(C.recipeVisible>=8,"recipe list uses compact visible rows")
local selected=C.selectedRecipe;C.recipeWheel:Fire("OnMouseWheel",-1)
check(C.selectedRecipe==selected and C.recipeOffset>0,"recipe list scrolling keeps the selected detail")
local cooking=profession("Cooking");if cooking then cooking:Fire("OnClick");settle()end
check(cooking~=nil and U.view.profession=="Cooking" and #U.view.rows==0,"even an empty saved profession can be selected")
alchemy=profession("Alchemy");if alchemy then alchemy:Fire("OnClick");settle()end
U:SelectCharacter(alt);settle();U:SelectCharacter(key);settle()
check(U.view.profession=="Alchemy","explicit profession selection is remembered per character")
tostring=stringify;DataStore.GetCraftInfo=craft
-- Compact quest rows preserve navigation and its logged-in-character guard.
U:ShowPage("quests");settle();U.view.rows={}
for n=1,20 do U.view.rows[n]={id=10000+n,name="Quest "..n,status="Active"}end
U.view.selfCharacter=false;U:Paint()
local questRows=0;local maxQuestHeight=0
for _,b in ipairs(C.buttons)do if b:IsShown() and b.data and b.data.id then questRows=questRows+1;maxQuestHeight=math.max(maxQuestHeight,b:GetHeight())end end
check(maxQuestHeight<=44 and questRows>=8,"quest rows are compact and at least eight fit the wide viewport")
for _,b in ipairs(C.controls)do if b:IsShown() and b:GetText()=="Navigate" then check(b.enabled==false,"alt quest navigation remains disabled")end end
-- Native metadata deliberately says every achievement is completed on the
-- current player. Only the selected character's saved state may mark it done.
local nativeReads,catalogueReads=0,0
function GetCategoryList()catalogueReads=catalogueReads+1;return {101,102}end
function GetCategoryNumAchievements()return 600 end
function GetCategoryInfo(id)return id==101 and "General" or "Exploration"end
function GetAchievementCategory(id)return id<910601 and 101 or 102 end
function GetAchievementInfo(id,index)
 nativeReads=nativeReads+1;if index then id=910000+(id==101 and 0 or 600)+index end
 return id,"Achievement "..id,10,true,1,1,26,"Find the hidden landmark "..id,0,"achievement-icon"
end
function GetPreviousAchievement(id)if id==910002 then return 909999 end end
function GetNextAchievement(id)if id==909999 then return 910002,false end end
local raw=T.modules.DataStore_Achievements.Characters[key]
raw.Achievements={[910001]=true,[910002]="1,2:4"};raw.lastUpdate=time();raw.numAchievements=1201;raw.numCompletedAchievements=1;raw.numAchievementPoints=10
G.PersonalReference.achievementPairs[910010]=910011;G.PersonalReference.achievementPairs[910011]=910010
G.PersonalReference.achievementFaction[910010]="Alliance";G.PersonalReference.achievementFaction[910011]="Horde"
P:Get(key).faction="Alliance";P:Get(alt).faction="Horde"
P:Invalidate(key,true,"Achievements");U.query="";U:ShowPage("achievements");settle()
check(#U.view.rows==1200,"full native catalogue includes unstarted achievements and previous steps, with faction pair deduplication")
local byID={};for _,r in ipairs(U.view.rows)do byID[r.achievementID]=r end
check(byID[910001] and byID[910001].complete,"saved completed achievement remains completed")
check(byID[910002] and not byID[910002].complete and byID[910002].progress,"saved partial progress remains partial")
check(byID[910003] and not byID[910003].complete and byID[910003].observed and not byID[910003].progress,"unstarted saved-character achievement is shown without copying native completion")
check(byID[909999]~=nil,"previous step is included")
check(byID[910010] and not byID[910011],"selected Alliance character sees its own faction variant")
local beforeNative=nativeReads;local beforeCatalogue=catalogueReads
U.query="hidden landmark 910777";U:BuildView();settle()
check(#U.view.rows==1 and U.view.rows[1].achievementID==910777,"unstarted achievement is searchable by description")
check(nativeReads==beforeNative and catalogueReads==beforeCatalogue,"search reuses metadata and does not enumerate native categories again")
U.query="";U:BuildView();settle()
local criteria=byID[910002] and M:AchievementCriteria(byID[910002]) or {}
check(criteria[1] and criteria[1].done,"expanded criteria use saved completion flags")
local achCards=0;for _,b in ipairs(C.buttons)do if b:IsShown() and b.data and b.data.achievementID then achCards=achCards+1 end end
check(achCards>=4 and achCards<=60,"wide Achievement view shows a bounded two-column card page")
local altRaw=T.modules.DataStore_Achievements.Characters[alt];altRaw.Achievements={};altRaw.lastUpdate=time()
P:Invalidate(alt,true,"Achievements");U:SelectCharacter(alt);settle();byID={};for _,r in ipairs(U.view.rows)do byID[r.achievementID]=r end
check(byID[910011] and not byID[910010],"selected Horde alt sees its own faction variant")
check(byID[910001] and not byID[910001].complete,"other character does not inherit first character's completion")
altRaw.lastUpdate=0;P:Invalidate(alt,true,"Achievements");U:BuildView();settle()
check(U.view.rows[1] and not U.view.rows[1].observed,"missing snapshot is unknown rather than fabricated zero progress")
local profile=debugprofilestop;local modelClock,resumes=0,0
debugprofilestop=function()return modelClock end
U.pendingAt=nil;U.job=coroutine.create(function()for n=1,20 do resumes=resumes+1;modelClock=modelClock+.3;coroutine.yield()end end)
U.frame:Fire("OnUpdate",.016)
check(resumes>=3 and resumes<=7,"model scheduler uses spare budget but stops at the two-millisecond limit")
U.job=nil;debugprofilestop=profile
check(#T.sent==0,"browsing these panels sends no addon messages")
return {checks=checks,failures=failures,searchCraftLineParses=searchParses,questRows=questRows,maxQuestHeight=maxQuestHeight,achievementCards=achCards,catalogueEnumerations=catalogueReads,schedulerResumesWithinBudget=resumes}
''')
report = {k: result[k] for k in ['checks', 'searchCraftLineParses', 'questRows', 'maxQuestHeight', 'achievementCards', 'catalogueEnumerations', 'schedulerResumesWithinBudget']}
report['failures'] = list(result['failures'].values())
report.update(passed=not report['failures'], archive=str(args.archive) if args.archive else None, native_client_rendered=False)
print(json.dumps(report))
if tmp: tmp.cleanup()
raise SystemExit(0 if report['passed'] else 1)
