-- Original 3.3.5 shape fixtures, no private player SavedVariables.
T.name="Tester";T.sent={};T.online={Tester=true,Peer=true}
GRM335.Translate=function(a,b) return ElvUI_GRMLanguage=="hu" and b or a end
function UnitName(unit) if unit=="player" then return T.name end end
function UnitGUID() return "Player-"..T.name end
function date(fmt,n) return os.date(fmt,n) end
function GetItemInfo(value) local id=tonumber(value) or tonumber(tostring(value):match("item:(%d+)"));return id and ("Item "..id),id and ("item:"..id),4,264 end
function GetSpellInfo(id) if id==4036 or id==51306 then return "Engineering" elseif id==2366 then return "Herbalism" else return "Spell "..id end end
function GetNumSkillLines() return 2 end
function GetSkillLineInfo(i) if i==1 then return "Engineering",false,nil,450 else return "Herbalism",false,nil,450 end end
function GetSpellLink() return "|Hspell:4036|h[Engineering]|h",T.trade end
function SendAddonMessage(prefix,message,channel,target) T.sent[#T.sent+1]={prefix=prefix,message=message,channel=channel,target=target} end
function IsControlKeyDown() return false end
function GetAchievementInfo(id) return id,"Test achievement "..id end
function GetAchievementNumCriteria() return 1 end
function GetAchievementCriteriaInfo() return "Test criterion",nil,false,0,10 end
T.trade="|cffffd000|Htrade:51306:450:450:AABBCC:"..string.rep("A",300).."|h[Engineering]|h|r"
T.record.online=true
T.guild.roster["icecrown:peer"]={name="Peer",classFile="MAGE",status="member",online=true}
GRM335.Roster.ResolveCharacterKey=function(value)
 if not value then return end
 local key=value:find(":",1,true) and value or ("icecrown:"..value:lower())
 return T.guild.roster[key] and key
end
GRM335.Roster.GetRecord=function(key) return T.guild.roster[key] end
GRM335.Permissions.Member=function(value) local key=GRM335.Roster.ResolveCharacterKey(value);return key and T.guild.roster[key] end
ElvUI[1].InspectData.Emit=function(self,event,key) T.lastInspectEvent=event end
T.modules={};T.dsCharacters={Default={Icecrown={Tester="Default.Icecrown.Tester",Alt="Default.Icecrown.Alt"}}}
DataStore={}
function DataStore:GetModules() return T.modules end
function DataStore:GetAccounts() return {Default=true} end
function DataStore:GetRealms() return {Icecrown=true} end
function DataStore:GetCharacters(realm,account) return T.dsCharacters[account][realm] end
function DataStore:DeleteCharacter(name,realm,account)
 local key=T.dsCharacters[account][realm][name];for _,m in pairs(T.modules) do m.Characters[key]=nil end;T.dsCharacters[account][realm][name]=nil
end
function DataStore:GetReputationInfo(key,faction) if faction=="The Wyrmrest Accord" then return "Friendly",1250,6000,20.8 end end
function DataStore:GetCurrencyInfo(key,i) return false,"Emblem of Frost",12,49426 end
function DataStore:GetQuestLogInfo(key,i) return false,"quest:1:80","Group",5,10000,1 end
function DataStore:GetCriteriaInfo() return "criterion",false,4 end
function DataStore:GetAchievementLink() return "achievement:1" end
function DataStore:GetTalentInfo() return 123,"Test talent",nil,1,1,5 end
function DataStore:GetCraftInfo() return 100,"123x2" end
function DataStore:GetCraftLevels() return 1,50,75,100 end
for _,name in ipairs({"Characters","Containers","Inventory","Talents","Stats","Crafts","Skills","Spells","Mails","Auctions","Currencies","Quests","Reputations","Achievements","Pets"}) do
 T.modules["DataStore_"..name]={Characters={}}
 for _,key in pairs(T.dsCharacters.Default.Icecrown) do T.modules["DataStore_"..name].Characters[key]={lastUpdate=T.epoch} end
end
for _,key in pairs(T.dsCharacters.Default.Icecrown) do
 local function record(name,fields) local r=T.modules["DataStore_"..name].Characters[key];for k,v in pairs(fields) do r[k]=v end end
 record("Characters",{level=80,englishClass="MAGE",money=100000,XP=1,XPMax=10,RestXP=2})
 record("Containers",{Containers={Bag0={ids={[1]=100},counts={[1]=3},size=16,freeslots=15}}})
 record("Inventory",{Inventory={[1]="item:100"}})
 record("Reputations",{Factions={["The Wyrmrest Accord"]="3000|9000|4250"}})
 record("Talents",{Class="MAGE",ActiveTalents=1,TalentTrees={["Arcane|1"]={[1]=5}},Glyphs={[1]="1|1|123|icon|1"}})
 record("Stats",{Stats={Base="1|2|3"}})
 record("Skills",{Skills={Professions={Engineering="450|450"}}})
 record("Spells",{Spells={Arcane={"123|Rank 1"}}})
 record("Crafts",{Professions={Engineering={Crafts={"0|Header","1|123"},Cooldowns={"Titansteel|60|1800000000"}}}})
 record("Currencies",{Currencies={1}})
 record("Quests",{Quests={1},History={[1]=true},HistoryLastUpdate=T.epoch,HistoryBuild=12340})
 record("Achievements",{Achievements={[1]="1|4"},CompletionDates={}})
 record("Pets",{MOUNT={"1|Mount|123|icon"},CRITTER={"1|Pet|124|icon"}})
 record("Mails",{Mails={{link="item:100",count=1,subject="Mail",sender="Alt",lastCheck=T.epoch,daysLeft=1}},MailCache={}})
 record("Auctions",{Auctions={"0|100|2|Alt|100|200|3"},Bids={"0|101|1|Alt|100|200|3"}})
end
T.modules.DataStore_Containers.Guilds={["Default.Icecrown.TestGuild"]={Tabs={[1]={name="Materials",ids={[1]=100},counts={[1]=2},ClientTime=T.epoch}}}}
function DataStore:GetGuilds() return {TestGuild="Default.Icecrown.TestGuild"} end
AltoholicDB={global={Characters={["Default.Icecrown.Tester"]={Friends={"Friend"},Calendar={"2026-11-28|12:00|Raid|RAID|1"}}}}}
function DataStore:SendCommMessage() error("legacy traffic escaped") end
function DataStore:UnregisterAllComm() self.unregistered=true end
function DataStore:RegisterComm() self.registered=true end
DataStore_Inventory={SendCommMessage=DataStore.SendCommMessage,UnregisterAllComm=DataStore.UnregisterAllComm,RegisterComm=DataStore.RegisterComm}
