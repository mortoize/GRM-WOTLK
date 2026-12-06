from pathlib import Path
import runpy,json
HERE=Path(__file__).parent;base=runpy.run_path(str(HERE/'test_personal.py'))
v,load=base['game']();SRC=base['SRC']
load(HERE/'personal_widget_mock.lua')
for file in ['Modules/UIStyle.lua','Modules/InputStyle.lua','Modules/Launcher.lua','Modules/PersonalTooltips.lua','Modules/PersonalUI.lua','Modules/PersonalControls.lua','Modules/PersonalBoards.lua','HelpLocale.lua']:
    load(SRC/file)
checks=v.execute('''
local n=0;local function check(v,msg) n=n+1;assert(v,msg) end
local G,P,I,V=GRM335,GRM335.Personal,GRM335.PersonalIndex,GRM335.PersonalViews
P:Login()
function finishIndex()
 T.clock=T.clock+1;local steps=0;while I.pendingAt or I.job do steps=steps+1;assert(steps<10000,I.lastError or "index stuck");I.frame:Fire("OnUpdate",.1) end
 check(I.ready,I.lastError or "index not ready")
end
local nativeInfo=GetItemInfo;local reads=0
GetItemInfo=function(id)
 reads=reads+1;id=tonumber(id) or tonumber(tostring(id):match("item:(%d+)"))
 if id==999999 and not T.resolved then return end
 return "Item "..id,"item:"..id,id==100 and 4 or 1,264,id==100 and 80 or 0,"Armor","Cloth",20,"INVTYPE_CHEST"
end
local function rec(module,key) return T.modules["DataStore_"..module].Characters[key] end
local selfKey,alt="Default.Icecrown.Tester","Default.Icecrown.Alt"
function DataStore:GetRealms() return {Icecrown=true,Lordaeron=true} end
function DataStore:GetGuilds(realm) if realm=="Lordaeron" then return {OtherGuild="Default.Lordaeron.OtherGuild"} end;return {TestGuild="Default.Icecrown.TestGuild"} end
T.modules.DataStore_Containers.Guilds["Default.Lordaeron.OtherGuild"]={money=50000,lastUpdate=T.epoch,Tabs={[1]={name="Other tab",ids={[1]=100},counts={[1]=20},ClientTime=T.epoch}}}
P:Invalidate();finishIndex()
check(#P:Guilds()==2,"guild banks across all local realms")
check(I:Counts(100,{realm="Icecrown"}).total==16,"per-source owned stock")
check(I:Counts(100,{}).total==36,"explicit all-realm scope")
check(#V:Get("guildbank",nil,"",nil,{realm="Lordaeron"}).rows==2,"bank money and slot outside current realm")
P:ExcludeGuild("Default.Icecrown.TestGuild",true);finishIndex()
check(I:Counts(100,{realm="Icecrown"}).total==14,"excluded bank not counted")
check(#V:Get("guildbank").rows>=2,"excluded bank archive remains readable")
P:ExcludeGuild("Default.Icecrown.TestGuild",false);finishIndex()
rec("Mails",selfKey).MailCache={{link="item:100",count=4,lastCheck=T.epoch,daysLeft=1}}
rec("Containers",selfKey).Containers.Bag0.ids[2]=123;rec("Containers",selfKey).Containers.Bag0.counts[2]=5
rec("Containers",selfKey).Containers.Bag0.ids[3]=999999;rec("Containers",selfKey).Containers.Bag0.counts[3]=1
local rebuilds={};local read=I.ReadCharacter
I.ReadCharacter=function(self,c) rebuilds[#rebuilds+1]=c.key;return read(self,c) end
P:Invalidate(selfKey);finishIndex()
check(#rebuilds==1 and rebuilds[1]==selfKey,"ordinary change rebuilds one character only")
local count=I:Counts(100,{realm="Icecrown"});check(count.total==16 and count.incoming==4,"incoming cache does not become owned stock")
local epochBeforeExpiry=T.epoch;T.epoch=T.epoch+172801
local expired=I:Counts(100,{realm="Icecrown"})
check(expired.total==10 and expired.expired==10 and expired.incoming==0,"expired mail and AH excluded even without a new event")
local sum=0;for _,amount in pairs(expired.byCharacter) do sum=sum+amount end
check(sum==expired.total,"per-owner totals match owned total without incoming or expired records")
T.epoch=epochBeforeExpiry
check(#I:Find("",{realm="Icecrown",source="Bag",quality="4",minIlvl=264,minLevel=80})==2,"combined item filters")
check(#I:Find("",{quality="-1"})==1,"unknown item stays visible")
T.resolved=true;I.frame:Fire("OnEvent","GET_ITEM_INFO_RECEIVED",999999,true)
check(I:Metadata(999999).known,"native item info event resolves indexed unknown only")
local plan=V:Get("craftplan",selfKey,"",nil,{recipe=123,casts=3})
check(#plan.rows==1 and plan.rows[1].cells[2]=="6" and plan.rows[1].cells[3]=="5" and plan.rows[1].cells[5]=="1","craft inputs distinguish available bags")
check(#V:Get("recipecompare").rows==1,"local recipe matrix")
check(#V:Get("gearcompare").rows==19,"ranged, shirt and tabard slots retained")
rec("Quests",alt).HistoryLastUpdate=nil
local quest=V:Get("questcompare");check(#quest.rows>=1,"quest identity is ID based")
rec("Characters",alt).money=nil;P:Invalidate(alt);finishIndex()
local summary=V:Get("summary",nil,"",nil,{realm="Icecrown"})
local subtotal;for _,r in ipairs(summary.rows) do if r.pinned then subtotal=r end end
check(subtotal.cells[3]=="10.00g" and subtotal.cells[2]:find("1 unknown",1,true),"scope subtotal excludes unknown balances")
G.PersonalRecipeItems[9000]={123}
-- Native tooltip:GetItem returns its cached fields; the older shared tooltip
-- fixture implemented that getter by calling GetItemInfo.
GameTooltip.GetItem=function(self) return "Native cached item",self.link end
ItemRefTooltip.GetItem=GameTooltip.GetItem
local before=reads
GameTooltip:ClearLines();GameTooltip.link="item:100";GameTooltip:AddLine("Native item")
I:Tooltip(GameTooltip);local lines=GameTooltip:NumLines();I:Tooltip(GameTooltip)
check(GameTooltip:NumLines()==lines,"tooltip does not duplicate own rows")
check(reads==before,"tooltip performs no item scan or cache query")
ItemRefTooltip:ClearLines();ItemRefTooltip.link="item:9000";ItemRefTooltip:AddLine("Native recipe");I:Tooltip(ItemRefTooltip)
check(TooltipText(ItemRefTooltip):find("Tester",1,true) and TooltipText(ItemRefTooltip):find("Alt",1,true),"recipe tooltip uses local owner index")
check(not I.frame:IsShown(),"index sleeps when complete")
local indexedRevision=I.revision
P:CaptureExtra("PLAYER_XP_UPDATE")
check(I.ready and not I.pendingAt and I.revision==indexedRevision,"XP-only changes do not rescan inventory")
check(P:DeleteGuild("Default.Lordaeron.OtherGuild",false),"local bank snapshot removal")
finishIndex();check(#P:Guilds()==1 and T.modules.DataStore_Containers.Guilds["Default.Lordaeron.OtherGuild"],"bank deletion keeps DataStore and suppresses reimport")
local C=G.PersonalCalendar
check(C:Days(2028,2)==29 and C:Days(1900,2)==28 and C:Days(2000,2)==29,"Gregorian leap days")
local year,month=C:Month(2026,12,1);check(year==2027 and month==1,"calendar year rollover")
check(C:Weekday(2026,11,27)==6,"calendar weekday independent of native selected month")
local x=P:Get(selfKey).extra;x.lockouts={{id=1,name="ICC",expires=T.epoch+100,difficulty=4,size=25,extended=true}}
rec("Crafts",selfKey).Professions.Alchemy={Cooldowns={"Transmute: A|100|"..T.epoch,"Transmute: B|100|"..T.epoch}}
local events=C:Events(selfKey);local cooldowns=0;for _,r in ipairs(events) do if r.kind=="Cooldown" and r.title:find("Transmute",1,true) then cooldowns=cooldowns+1;check(r.title:find(" / ",1,true),"shared cooldown names retained") end end
check(cooldowns==1,"one shared transmute event")
local clockTime=time
time=function(t) if t then return os.time(t) end;return T.epoch end
local oldEpoch=T.epoch;T.epoch=os.time({year=2026,month=11,day=27,hour=23,min=30,sec=25})
CalendarGetDate=function() return 7,11,28,2026 end;GetGameTime=function() return 0,30 end
local offset,known=C:ServerOffset();check(known and offset==3600,"server/local clock offset uses date rollover")
local day,hour=C:Date(T.epoch,true);check(day=="2026-11-28" and hour=="00:30","server date crosses midnight correctly")
T.epoch=oldEpoch;time=clockTime;CalendarGetDate=nil;GetGameTime=nil
LOOT_ITEM_SELF="You receive loot: %s.";LOOT_ITEM_SELF_MULTIPLE="You receive loot: %sx%d."
C.lootFrame:Fire("OnEvent","CHAT_MSG_LOOT","Other receives loot: item:39878.")
check(not x.itemTimers,"another player's loot does not create own timer")
C.lootFrame:Fire("OnEvent","CHAT_MSG_LOOT","You receive loot: item:39878.")
check(x.itemTimers and x.itemTimers[39878].expires==T.epoch+590400,"native self-loot creates observed egg timer")
finishIndex()
local U=G.PersonalUI;local frame=CreateFrame("Frame",nil,UIParent);frame:SetSize(1006,538);U:Create(frame);U.frame:Show()
local function finishUI() local i=0;while U.job do i=i+1;assert(i<10000);U.frame:Fire("OnUpdate",.1) end end
U:ShowPage("talentboard");finishUI();local boards=G.PersonalBoards
check(boards.talent and boards.nodes[1]:IsShown(),"saved talent graph renders actual ranks")
check(boards.glyphs[1].text:GetText():find("Major",1,true),"saved glyph type used")
boards.group=2;U:Paint();check(boards.glyphs[1].text:GetText():find("?",1,true),"unknown second build glyph not fabricated")
U:ShowPage("calendarboard");finishUI();check(boards.calendar and #boards.days==42,"monthly calendar has bounded 42-cell pool")
local allocated=#T.widgets
for i=1,4 do U:ShowPage("talentboard");finishUI();U:ShowPage("calendarboard");finishUI() end
check(#T.widgets==allocated,"board reopening reuses all controls")
U:ShowPage("search");finishUI();U.view={columns={"Item","Count"},rows={{cells={"a","10"}},{cells={"b","2"}}}};U.sortColumn=2;U.sortDescending=false;U:Paint()
check(U.view.rows[1].cells[2]=="2","numeric column sorting")
local stats=V:Get("stats",selfKey);check(stats.rows[1].cells[2]=="Agility" or stats.rows[1].cells[2]=="Strength","saved stat fields have names")
check(#V:Get("recipes",selfKey,"",nil,{skillColour=4}).rows==0 and #V:Get("recipes",selfKey,"",nil,{skillColour=1}).rows==1,"recipe skill-up colour distinct from rarity")
U:OpenFilters();check(U.filterFrame:IsShown() and U.filterMenus.realm:GetName(),"filter dialog owns named native dropdowns")
U.filterFrame:Hide();U:OpenCompare();check(#U.compareMenus==4,"explicit four-character selector")
check(not G.UI.frames.contentTabs.REPORTS,"guild report data shares roster instead of another frame")
check(#T.sent==0,"all personal extensions remain local")
return n
''')
result={'checks':checks,'passed':True,'live_client_tested':False}
(HERE/'PERSONAL_EXPANSION_RESULTS.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8');print(json.dumps(result))
