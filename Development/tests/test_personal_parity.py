"""Full production personal module composition, native menus and added local behavior."""
from pathlib import Path
import runpy,json
HERE=Path(__file__).parent
base=runpy.run_path(str(HERE/'test_personal.py'));SRC=base['SRC']
MODELS=['PersonalArchive','PersonalNative','PersonalReference','PersonalProviders','PersonalParity','PersonalGuides','PersonalWarnings']
def game():
 v,load=base['game']()
 for name in MODELS:load(SRC/'Modules'/f'{name}.lua')
 return v,load
v,load=game()
checks=v.execute(r'''
local n=0;local function check(v,msg) n=n+1;assert(v,msg) end
local G,P,V,I,N,R,W=GRM335,GRM335.Personal,GRM335.PersonalViews,GRM335.PersonalIndex,GRM335.PersonalNative,GRM335.PersonalProviders,GRM335.PersonalWarnings
P:Login();local key=P:SelfKey();local alt="Default.Icecrown.Alt"
local function finish() T.clock=T.clock+1;local count=0;while I.pendingAt or I.job do count=count+1;assert(count<10000,I.lastError);I.frame:Fire("OnUpdate",.1) end end
finish()
check(G.PersonalReference.achievementPairs[2536]==2537,"G10 faction equivalence facts")
check(G.PersonalReference.nodes["Saronite Deposit"]==36912,"J06 original node facts")
check(G.PersonalReference.skills[2259][1]=="Alchemy","D09 original client skill facts")
local sum=V:Get("summary",nil,"",nil,{grouped=true});check(sum.preserveOrder and sum.rows[1].groupHeader,"A01/A07 scoped group subtotal")
local current;for _,r in ipairs(sum.rows) do if r.current then current=r end end
check(current and current.cells[1]:sub(1,1)=="*" and current.detail:find("ilvl",1,true),"A06/A10 current marker and distinct ilvl")
N.frame:Fire("OnEvent","TIME_PLAYED_MSG",12000,123)
local summary=V:Get("summary",key);local detail;for _,r in ipairs(summary.rows) do if r.character==key then detail=r.detail end end;check(detail and detail:find("12000 / 123",1,true),"A05 total and level played")
function GetInboxNumItems() return 1,1 end
function GetInboxHeaderInfo() return nil,nil,"Sender","Subject",10000,500,2,12,false,true,true end
function GetInboxItem(i,s) return "Item "..(100+s),"icon",s end
function GetInboxItemLink(i,s) return "item:"..(100+s) end
local bodies=0;function GetInboxText() bodies=bodies+1;return "saved text" end
N:SetMailBody(false);N.mailOpen=true;N:ReadMail();finish()
local m=P:Get(key).extra.mailSnapshot.mails[1]
check(#m.attachments==12 and m.attachments[12].count==12,"E02 all twelve attachments in one letter")
check(bodies==0 and not m.bodyRead,"E04 body collection explicit")
local letters=V:Get("mail",key);check(#letters.rows==1 and letters.rows[1].letter.cod==500 and letters.rows[1].letter.returned,"E02/E03 one letter, COD, returned")
check(#V:Get("mail",key,"",nil,{mailAttachments=true}).rows==13,"E02 expansion retains letter identity")
N:SetMailBody(true);N:ReadMail();finish();check(bodies==1 and P:Get(key).extra.mailSnapshot.mails[1].body=="saved text","E04 body option reads only native mailbox")
check(I:Counts(112,{character=key}).total==12,"E02/J01 indexed native attachment counts once")
P:Get(alt).faction=UnitFactionGroup("player")
check(#N:Recipients("A")==1 and N:Recipients("A")[1]=="Alt","E07 same realm faction own-name completion")
function GetSendMailMoney() return 123 end
function GetSendMailCOD() return 0 end
function GetSendMailItem(s) if s==1 then return "Item 100","icon",4 end end
function GetSendMailItemLink(s) if s==1 then return "item:100" end end
N:Compose("Alt","To alt","body");N:MailSent(false);check(not (P:Get(alt).extra and P:Get(alt).extra.incoming),"E06 failed send never retained")
N:Compose("Alt","To alt","body");N:MailSent(true);finish()
check(#P:Get(alt).extra.incoming==1 and P:Get(alt).extra.incoming[1].unconfirmed,"E06 successful send is local and unconfirmed")
local stock=I:Counts(100,{character=alt});check(stock.incoming>=4,"E01/E06 incoming not owned stock")
check(#T.sent==0,"all local collectors / readers send no addon messages")
local preview=P:PurgePreview("Default","Icecrown")
check(#preview.protected==1 and #preview.characters==1 and #preview.guilds==1,"B08/M06 purge preview includes protected player and bank")
check(not P:PurgePreview(nil,"Icecrown"),"M06 refuse ambiguous scope")
local archive=P:ExportLocal({realm="Icecrown"});local imported,err=P:PreviewImport(archive)
check(imported and imported.characters==1 and imported.excluded==1,err or "M08 local export import preview")
check(not P:PreviewImport('{"format":"wrong"}'),"M08 invalid local archive refused")
check(P:ImportLocal(imported),"M08 explicit local merge");finish()
check(P:Source("Inventory",P:Get(alt)).Inventory[1]~=nil,"M08 equal-time native snapshot is retained")
local newer=GRM335.Json.Decode(archive);newer.modules[alt].Inventory.lastUpdate=T.epoch+1
imported=assert(P:PreviewImport(GRM335.Json.Encode(newer)))
check(P:ImportLocal(imported),"M08 newer snapshot merge");finish()
local imports=P:DB().imports[alt];check(imports.Inventory.Inventory[1]~=nil,"M08 JSON restores numeric slot keys")
local older=assert(P:PreviewImport(archive));check(P:ImportLocal(older),"M08 older archive may be reviewed without replacing newer data");finish()
check(P:DB().imports[alt].Inventory.lastUpdate==T.epoch+1,"M08 older import cannot replace newer imported snapshot")
R:Register("Fixture",{Scan=function(self,emit) emit(100,"Icecrown Citadel / Test boss");emit(100,"Icecrown Citadel / Test boss") end})
R:Start(false);while R.job do R.frame:Fire("OnUpdate",.1) end
check(R.ready and #R:Sources(100)==1,"I05/J03 provider dedup and provenance")
check(#V:Get("loot",nil,"Test boss").rows==1,"I05 source substring search")
local gl={byID={FROST={id="FROST"}},context={activeProfile="FROST",equipped=T.modules.DataStore_Inventory.Characters[key].Inventory},Item=function(self,link) return {link=link} end,Compare=function() return {delta=5,partial=true} end}
ElvUI[1].GearLens=gl
local result,profile=R:Compare(P:Get(key),1,"item:100")
check(result and result.delta==5 and result.partial and profile=="FROST","C06 delegates exact comparison to GearLens")
gl.context=nil;check(not R:Compare(P:Get(key),1,"item:100"),"C06 missing native context stays unknown")
check(#V:Get("upgrades",key,"",nil,{equipmentSlot=5,positiveOnly=true}).rows==0,"I06 positive-only excludes unknown comparisons")
function DataStore:GetMountList() return {12345,54321} end
function DataStore:GetCompanionList() return {77777} end
function DataStore:GetMountSpellID(id) if id==500 then return 54321 end end
check(R:CollectionCatalog()[54321] and R:TeachingSpell(500)==54321,"G11/G12 complete provider catalogue and teaching lookup")
check(#V:Get("pets",key).rows>=3,"G11 unknown collection catalogue visible")
local raw=T.modules.DataStore_Spells;T.modules.DataStore_Skills=nil
check(#V:Get("spells",key).rows>0,"D03 spellbook independent of missing skills")
T.modules.DataStore_Skills={Characters={}}
local before=I:Counts(100,{}).total
check(I:Counts(100,{sources={GuildBank=false}}).total<before,"I03 independent source switch")
P:Get(key).extra.ConnectMMO={"2026-11-27|18:00|Legacy raid|RAID|Historical detail|Names"}
local found=false;for _,r in ipairs(G.PersonalCalendar:Events(key)) do if r.kind=="Imported" then found=r.title=="Legacy raid" end end
check(found,"H08 historical ConnectMMO input remains readable")
local realEvents=G.PersonalCalendar.Events
local deadline=T.epoch+1800
G.PersonalCalendar.Events=function() return {{character=key,characterName="Tester",title="Reminder",kind="Cooldown",epoch=deadline,token="test-reset"}} end
W:Settings().enabled=true;W:SetThresholds("Cooldown","1, 0.25, 0, 1, -2")
local prints=0;G.Print=function() prints=prints+1 end
W:Check();W:Check();check(prints==1,"H06 first threshold deduplicates repeated checks")
T.epoch=T.epoch+1000;W:Check();check(prints==2,"H06 next threshold has separate notice")
local combat=true;function InCombatLockdown() return combat end
T.epoch=deadline;W:Check();check(prints==2 and #W.queue==1,"H07 notices queued during combat")
combat=false;W:Flush();check(prints==3 and #W.queue==0,"H07 combat end flushes once")
W:Settings().enabled=false;W:Schedule();T.clock=T.clock+2;W.frame:Fire("OnUpdate",1);check(not W.frame:IsShown(),"M07 reminder job sleeps when disabled")
G.PersonalCalendar.Events=realEvents
local grouped=V:Get("recipes",key,"",nil,{grouped=true});check(grouped.preserveOrder and grouped.rows[1].groupHeader,"D04 recipe categories collapse model")
T.modules.DataStore_Pets.Characters[key].lastUpdate=T.epoch
DataStore_Pets={MountToSpellID={[500]=54321}}
function IsUsableItem() return true end
R:RefreshCollections();local state,known,learning=R:CollectionState(P:Get(key),54321,"MOUNT")
check(learning=="learnable" and not known,"G11 current native usable teaching item is distinct from known")
check(#V:Get("pets",key,"",nil,{collectionState="learnable"}).rows==1,"G11 learnable collection filter")
check(#V:Get("pets",alt,"",nil,{collectionState="learnable"}).rows==0,"G11 current player's usability never assigned to an offline alt")
check(#V:Get("loot",nil,"100").rows==1,"J03 numeric item source jump works with known item name")
T.modules.DataStore_Achievements.Characters[key].Achievements[2537]=true
local paired=V:Get("achievements",key);local correct=false
for _,r in ipairs(paired.rows) do if r.achievementID==2537 then correct=r.cells[3]=="Complete" end end
check(correct,"G10 individual faction-specific achievement state")
check(#V:Get("levelguide",key).rows==1,"D09 leveling activity reference available")
check(P:PurgeRealm(preview,false),"M06 apply only previewed local scope")
check(not P:Get(alt) and P:Get(key) and #P:Guilds()==0,"M05/M06 tombstones and current protection")
check(#T.sent==0,"archive / purge / providers / reminders never communicate")
return n
''')
# Exercise composition against the actual original FrameXML, not stub dropdown bodies.
native=runpy.run_path(str(HERE/'test_native_dropdown.py'))
u=native['setup']();
def read(path):u.execute(path.read_text(encoding='utf-8-sig'),name=str(path))
for name in MODELS:read(SRC/'Modules'/f'{name}.lua')
for name in ['PersonalBoards','PersonalParityUI','PersonalContainerUI','PersonalIntegrations','Help','HelpOptions','PersonalOptions']:read(SRC/'Modules'/f'{name}.lua')
ui_checks=u.execute(r'''
local n=0;local function check(v,msg) n=n+1;assert(v,msg) end
local G,P,U=GRM335,GRM335.Personal,GRM335.PersonalUI
local old=CreateFrame
CreateFrame=function(...) local f=old(...);function f:SetResizable(v) self.resizable=v end;function f:SetMinResize(w,h) self.minimum={w,h} end;function f:StartSizing() end;return f end
P:Login();G.UI.Initialize();G.UI.Show();G.UI.ShowTab("PERSONAL")
local function finish() local n=0;while U.job do n=n+1;assert(n<10000,"reader stalled");U.frame:Fire("OnUpdate",.2) end end
finish()
for _,entry in ipairs(G.PersonalViews.Pages) do U.filters={};U:ShowPage(entry[1]);finish();check(U.view and type(U.view.rows)=="table","complete page composition: "..entry[1]) end
check(G.UI.frames.main.resizable and G.UI.frames.main.minimum[1]==1040 and G.UI.frames.main.minimum[2]==680,"M03 main resizing uses native frame methods and supported minimum bounds")
U:OpenViewSettings();check(U.viewSettings:IsShown() and U.bankMenu:GetName()~=nil,"M01 full native source/bank dialog")
for _,f in ipairs({U.bankMenu,U.bankTabMenu,U.slotMenu}) do ToggleDropDownMenu(1,nil,f);CloseDropDownMenus() end
check(true,"all extended dropdowns open through original FrameXML")
U:OpenRowActions();ToggleDropDownMenu(1,nil,U.jumpMenu);CloseDropDownMenus();check(U.rowActions:IsShown(),"A08 contextual view menu")
U:Jump("mail","Default.Icecrown.Alt");finish();check(U.character=="Default.Icecrown.Alt" and U.page=="mail","A08 context retained on direct jump")
U.filters.account="Default";U.filters.realm="Icecrown";U:OpenRealmPurge();check(U.purgeFrame:IsShown() and U.purgePreview.moduleRecords>0,"B08/M06 reviewable realm preview")
U:OpenLocalArchive();check(U.archiveFrame:IsShown() and U.archiveEdit:GetText()==nil,"M08 copy paste archive dialog")
U.filters.containerGrid=true;U:Jump("bags",P:SelfKey());finish();U:Paint()
check(G.PersonalContainers.frame:IsShown() and #G.PersonalContainers.buttons==96,"B02 container grid bounded pool")
local count=#T.widgets;U:Paint();check(#T.widgets==count,"M07 repeated grid paint allocates no widgets")
T.clock=T.clock+1;while G.PersonalIndex.pendingAt or G.PersonalIndex.job do G.PersonalIndex.frame:Fire("OnUpdate",.1) end
local slots=G.PersonalContainers:BuildSlots(nil,nil,{},"100");local model=G.PersonalViews:Get("bags",nil,"100");local a,b=0,0
for _,r in ipairs(slots) do if r.id then a=a+(r.count or 1) end end;for _,r in ipairs(model.rows) do b=b+tonumber(r.cells[4]) end
check(a==b and a>0,"B02 combined and container views use the same query and scope")
local nodes=G.PersonalIntegrations;nodes:RebuildReferences()
local nativeGetItemInfo=GetItemInfo;local reads=0;GetItemInfo=function(...) reads=reads+1;return nativeGetItemInfo(...) end
local tip=GameTooltip;tip:ClearLines();tip:AddLine("Saronite Deposit");nodes:NodeTooltip(tip);check(reads==0,"J06 node tooltip performs no item scan")
GetItemInfo=nativeGetItemInfo
local source=P.Source;local scans=0;P.Source=function(self,name,...) if name=="Quests" then scans=scans+1 end;return source(self,name,...) end
P:CaptureExtra("PLAYER_XP_UPDATE");nodes:Schedule();T.clock=T.clock+1;while nodes.job or nodes.pending do nodes.frame:Fire("OnUpdate",.1) end
check(scans==0,"M07 metadata / index refresh never rescans unchanged quest history");P.Source=source
U:OpenDetailFilters();for _,menu in ipairs({U.mailDaysMenu,U.eventKindMenu,U.collectionMenu}) do ToggleDropDownMenu(1,nil,menu);CloseDropDownMenus() end;check(true,"G11/E05/H05 typed filters use original dropdown code")
U:Jump("summary",P:SelfKey());finish();check(not G.PersonalContainers.frame:IsShown(),"B02 leaving grid hides pool")
local options=G.BuildPersonalOptions();check(options.args.reminders.args.type6 and options.args.opacity,"H06/M03 all reminder types and opacity native config")
G.UI.ShowTab("RULES");check(G.UI.frames.contentTabs.RULES:IsShown() and G.RulesUI.fields.name,"rules survive fully loaded personal implementation")
return n
''')
result={'checks':checks,'native_ui_checks':ui_checks,'passed':True,'live_client_tested':False,'required_scope':98}
client=Path('E:/world of warcraft 3.3.5a hd/Interface/AddOns/ElvUI/Libraries/Ace3')
u.execute('strmatch=string.match;strfind=string.find;strsub=string.sub;tinsert=table.insert;wipe=function(t) for k in pairs(t) do t[k]=nil end return t end;LibStub=nil;function GetLocale() return "enUS" end;function geterrorhandler() return error end')
read(client/'LibStub/LibStub.lua');read(client/'CallbackHandler-1.0/CallbackHandler-1.0.lua')
registry=next((client.parents[2]/'ElvUI_OptionsUI').rglob('*Registry*.lua'));read(registry)
u.execute('''local R=LibStub("AceConfigRegistry-3.0-ElvUI");R:RegisterOptionsTable("GRM-parity",{type="group",name="Root",args={personal=GRM335.BuildPersonalOptions(),help=GRM335.BuildHelpOptions()}});assert(R:GetOptionsTable("GRM-parity")("dialog","GRM-parity-1"))''')
result['native_elvui_extended_schema']=True
(HERE/'PERSONAL_PARITY_RESULTS.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result))
