"""Approved character screens through production TOC, native dropdown/skin and real UI callbacks."""
from pathlib import Path
import runpy,json,argparse,tempfile,zipfile
HERE=Path(__file__).resolve().parent
parser=argparse.ArgumentParser();parser.add_argument('--archive',type=Path);args=parser.parse_args()
layout=runpy.run_path(str(HERE/'test_personal_layout.py'))
cold=layout['cold'];temporary=None
if args.archive:
 temporary=tempfile.TemporaryDirectory(prefix='grm-screen-')
 with zipfile.ZipFile(args.archive) as z:
  for name in z.namelist():
   dest=Path(temporary.name)/name
   assert dest.resolve().is_relative_to(Path(temporary.name).resolve())
  z.extractall(temporary.name)
 cold['boot'].__globals__['SRC']=Path(temporary.name)/'ElvUI_GRM'
v,errors,_=cold['boot'](prepare=layout['prepare']);assert not errors,errors
checks=v.execute('''
local count=0;local function check(ok,msg) count=count+1;assert(ok,msg) end
local G=GRM335;local P,U,M,R,I,C=G.Personal,G.PersonalUI,G.PersonalWorkspaceModels,G.PersonalProviders,G.PersonalIndex,G.PersonalCharacterUI
G.UI.frames.contentTabs={};P:Login();local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800);U:Create(content);U.frame:Show()
local function finish()
 local n=0;while I.pendingAt or I.job or U.job or U.pendingAt do n=n+1;assert(n<20000,"screen did not settle");T.clock=T.clock+.2;if I.pendingAt or I.job then I.frame:Fire("OnUpdate",.1) end;U.frame:Fire("OnUpdate",.1) end
 check(not U.lastViewError,U.lastViewError or "model succeeded")
end
finish();local key=P:SelfKey();U:SelectCharacter(key);U:ShowSurface("gear");finish()
check(U.page=="charactersheet" and U.view.characterScreen=="gear","single character defaults to character sheet")
check(#U.view.rows==19 and C.root:IsShown() and not U.tableHeader:IsShown() and not U.detailFrame:IsShown(),"paper doll owns the body without overlapping legacy grid")
check(C.sections[1].title:GetText()=="Equipment" and C.sections[2].title:GetText()=="Character stats","adjacent native named sections")
local stats=P:Source("Stats",P:Get(key));stats.Stats={Base="101|102|103|104|105|106",Spell="201|202|203|204|205|206"};stats.lastUpdate=123
U:BuildView();finish();check(U.view.stats[3].text:find("Strength: 101",1,true) and U.view.stats[6].text:find("Mana Regen / 5s: 206",1,true) and U.view.statsAt==123,"DataStore pipe fields decoded with their real meanings and timestamp")
content:SetSize(1006,538);U.frame:SetSize(1006,538);U:Paint();check(C.sections[2]:GetHeight()==574 and C.child:GetHeight()>1200,"narrow native window stacks stats and keeps loot reachable by scrolling")
content:SetSize(1500,800);U.frame:SetSize(1500,800);U:Paint();local widgets=#T.widgets;for n=1,5 do U:Paint() end;check(#T.widgets==widgets,"same view reuses bounded native frame pools")
-- Bank buttons are visible, and an unrelated old source exclusion cannot hide Bank.
U.filters.sources={Bank=false};U:ShowSurface("bags");finish();local bank
for _,b in ipairs(U.actionButtons) do if b:IsShown() and b:GetText()=="Bank" then bank=b end end
check(bank~=nil,"Bank has a visible action tab");bank:Fire("OnClick");finish();check(U.storageSource=="Bank","bank callback selects the bank source")
for _,slot in ipairs(U.view.containerSlots) do check(slot.container~="Bag0","bank mode excludes backpack") end
U.filters={};U:ShowSurface("recipes");finish();check(U.view.characterScreen=="recipes" and U.view.profession,"profession selector uses saved profession names")
check(C.menu:IsShown() and not U.tableHeader:IsShown(),"native profession list replaces generic data table")
check(U.view.rows[1] and U.view.rows[1].reagents and U.view.rows[1].reagents[1].count==2,"recipe details use provider reagent quantities")
U.search:SetText("not a recipe");U.search:Fire("OnEnterPressed");finish();check(U.page=="recipes" and #U.view.rows==0,"recipe search stays inside profession")
U.search:SetText("");U.query="";U:BuildView();finish()
-- Read-only saved Spellbook does not invoke casting or substitute another character.
T.modules.DataStore_Spells.Characters[key].Spells={Restoration={"123|Rank 2","124|Rank 3"},General={"125|"}}
function CastSpellByName() error("saved Spellbook must never cast") end
U:ShowPage("spells");finish();check(U.view.characterScreen=="spells" and #U.view.rows==3,"Spellbook contains actual saved spell IDs")
check(U.view.rows[2].rank=="Rank 2" and U.view.rows[2].category=="Restoration","saved rank and category remain visible")
U.filters.spellCategory="Restoration";U:BuildView();finish();check(#U.view.rows==2,"Spellbook category selector filters saved spells")
-- Quest history is excluded; turn-in-ready active quests remain. Carbonite supplies missing titles.
local source=P:Source("Quests",P:Get(key));source.Quests={"one"};source.History={[999]=true}
local oldQuest=DataStore.GetQuestLogInfo
DataStore.GetQuestLogInfo=function()return false,"quest:777:80",nil,1,0,1 end
local nav=0;MortoizeCarboniteRevisited={CharacterBridge={QuestName=function(_,id)return id==777 and "The Last Line Of Defense" or "A New Beginning" end,QuestTarget=function(_,id)return {id=id,mapID=1001,zone="Dragonblight"}end,NavigateQuest=function(_,id)nav=nav+1;return id==777 end,AvailableQuests=function()return {{id=778,name="A New Beginning",level=80}}end}}
U:ShowSurface("quests");finish();check(#U.view.rows==1 and U.view.rows[1].id==777 and U.view.rows[1].status=="Ready to turn in","only saved active Quest log, including turn-in-ready quests")
check(U.view.rows[1].name=="The Last Line Of Defense" and U.view.rows[1].target.zone=="Dragonblight","Quest ID resolves to real name and Carbonite destination")
local button;for _,b in ipairs(C.controls)do if b:IsShown()and b:GetText()=="Navigate"then button=b end end;check(button~=nil,"Quest navigation has its own native action");button:Fire("OnClick");check(nav==1,"native callback invokes the explicit Carbonite bridge")
U:SetDisplayMode("available");finish();check(#U.view.rows==1 and U.view.rows[1].id==778,"available quests come from Carbonite prerequisites")
U:SelectCharacter("Default.Icecrown.Alt");finish();check(#U.view.rows==0,"alt availability is never inferred from current player prerequisites")
U:SetDisplayMode("list");finish();check(U.view.rows[1] and not U.view.rows[1].target,"alt Quest log cannot navigate the logged-in player")
DataStore.GetQuestLogInfo=oldQuest;U:SelectCharacter(key);U.filters={}
-- Persist only observed reputation hierarchy; capture must not expand the player's headers.
function GetNumFactions()return 2 end
function GetFactionInfo(index)if index==1 then return "Wrath of the Lich King",nil,nil,nil,nil,nil,nil,nil,true else return "The Wyrmrest Accord",nil,5,3000,9000,4250,nil,nil,false end end
function ExpandFactionHeader()error("must not alter native headers")end
G.PersonalNative:ReadReputationCategories();U:ShowSurface("reputation");finish()
check(U.view.rows[1].header and U.view.rows[1].name=="Wrath of the Lich King","observed faction hierarchy retained")
check(U.view.rows[2].standing==5 and U.view.rows[2].percent>0,"standing gets a native coloured progress bar")
local header;for _,b in ipairs(C.buttons)do if b:IsShown()and b.data and b.data.header then header=b end end;header:Fire("OnClick");check(C.collapsed["Wrath of the Lich King"],"reputation groups collapse without changing native reputation UI")
-- Merfin is the source; GearLens is the only scorer. Synthetic values exercise integration decisions.
local oldInfo,oldCompare,oldBegin,oldCurrent=GetItemInfo,R.Compare,R.BeginComparison,R.ComparisonCurrent
-- This block tests source/slot routing with a synthetic scorer. Context
-- validation and cooperative scoring are exercised by the separate real batch suite.
R.BeginComparison=function()return {}end;R.ComparisonCurrent=function()return true end
GetItemInfo=function(id)local n=tonumber(id)or tonumber(tostring(id):match("item:(%d+)"));return "Candidate "..n,"item:"..n,4,264,80,"Armor","Cloth",1,"INVTYPE_TRINKET", "icon"end
R.sources={{id=501,provider="MerfinAtlasLoot",groupSize=5,source="Halls of Reflection / Marwyn / Heroic"},{id=501,provider="MerfinAtlasLoot",groupSize=10,source="Icecrown Citadel / Lord Marrowgar / 10 Raid"},{id=502,provider="MerfinAtlasLoot",groupSize=25,source="Icecrown Citadel / Gunship / 25 Raid"},{id=503,provider="MerfinAtlasLoot",groupSize=40,source="Excluded 40"},{id=504,provider="AtlasLoot",groupSize=5,source="Excluded provider"}};R.ready=true
local compared=0;R.Compare=function(_,c,slot,link)compared=compared+1;if link=="item:502"then return nil,"Fixture context unavailable"end;return {delta=2.5,status="upgrade",partial=true},"HOLY"end
local upgrades,note=M:CharacterUpgrades(P:Get(key),"",{upgradeSearch=true,instanceSize=5})
check(#upgrades==2 and #upgrades[1].sources==1 and upgrades[1].sources[1].groupSize==5,"5-player filter preserves both legal trinket slots, excludes all other sizes and providers")
check(upgrades[1].result.partial and upgrades[1].profile=="HOLY","GearLens partial/profile metadata retained")
upgrades,note=M:CharacterUpgrades(P:Get(key),"",{upgradeSearch=true,instanceSize=25});check(#upgrades==0 and note:find("Fixture context unavailable",1,true),"missing context is explained, never a fabricated upgrade")
R.Compare=function()return {delta=0/0,status="upgrade"},"HOLY"end;upgrades=M:CharacterUpgrades(P:Get(key),"",{upgradeSearch=true});check(#upgrades==0,"non-finite scores cannot become upgrades")
R.Compare=oldCompare;R.BeginComparison=oldBegin;R.ComparisonCurrent=oldCurrent;GetItemInfo=oldInfo
-- Native Merfin navigation keeps the exact structured keys.
local selection={};local frame=CreateFrame("Frame",nil,UIParent);for _,name in ipairs({"moduleSelect","subCatSelect","boss","difficulty"})do local key=name;frame[name]={SetSelected=function(_,value)selection[key]=value end}end
MerfinAtlasLoot={GUI={frame=frame}}
check(R:OpenSource({provider="MerfinAtlasLoot",module="Module",instanceKey="IcecrownCitadel",bossIndex=2,difficultyIndex=4}),"native Merfin source opens")
check(selection.moduleSelect=="Module" and selection.subCatSelect=="IcecrownCitadel" and selection.boss==2 and selection.difficulty==4,"exact module, instance, boss and difficulty selected")
check(#T.sent==0,"all character screens remain local and send no addon messages")
return count
''')
result={'passed':True,'checks':checks,'production_toc':True,'original_native_dropdown_and_skin':True,'archive':str(args.archive) if args.archive else None,'live_client_tested':False}
(HERE/'CHARACTER_SCREENS_RESULTS.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8');print(json.dumps(result))
if temporary:temporary.cleanup()
