"""Unmodified installed Merfin ItemDB and Wrath loot, including typed difficulty and content APIs."""
from pathlib import Path
import runpy,json,hashlib
HERE=Path(__file__).resolve().parent
cold=runpy.run_path(str(HERE/'test_cold_start.py'));v,errors,_=cold['boot']();assert not errors,errors
root=Path('E:/world of warcraft 3.3.5a hd/Interface/AddOns')
v.execute('''
local function names()return setmetatable({},{__index=function(_,k)return k end})end
MerfinAtlasLoot={WRATH_VERSION_NUM=3,Locales=names(),IngameLocales=names(),Data={ContentPhase={},AutoSelect={AddInstanceTable=function()end}},Loader={}}
MerfinAtlasLoot.Button={CreateFormatTable=function(_,tab)for _,name in ipairs({"Name","Description","Extra"})do tab[#tab+1]=name end;return tab end}
MerfinAtlasLootAPI=_G
function MerfinAtlasLoot:GameVersion_LT()return false end
function MerfinAtlasLoot:GetColoredClassNames()return names()end
function MerfinAtlasLoot:GetRetByFaction(h,a)return h end
MERFINATLASLOOT_IT_AMOUNT1=9
C_Map={GetAreaInfo=function(id)return ({[4812]="Icecrown Citadel",[4820]="Halls of Reflection"})[id]or ("Area "..id)end}
''')
core=(root/'MerfinAtlasLoot/MerfinAtlasLoot.lua').read_text(encoding='utf-8-sig')
v.execute('local AL=MerfinAtlasLoot.Locales;'+core.split('MerfinAtlasLoot.DIFFICULTY =',1)[1].split('\ndo',1)[0].join(['MerfinAtlasLoot.DIFFICULTY =','']))
# Use native AddDifficulty's original aliases, as assembled by the provider bootstrap.
v.execute('local aliases={};for _,d in pairs(MerfinAtlasLoot.DIFFICULTY)do aliases[d.key]=d end;for k,d in pairs(aliases)do MerfinAtlasLoot.DIFFICULTY[k]=d end')
itemdb=root/'MerfinAtlasLoot/ItemDB/ItemDB.lua';data=root/'MerfinAtlasLoot_DungeonsAndRaids/data-wrath.lua'
load=v.eval('function(s,n)return assert(loadstring(s,n))("MerfinAtlasLoot_DungeonsAndRaids",{})end')
for path in [itemdb,data]:load(path.read_text(encoding='utf-8-sig'),str(path))
checks=v.execute('''
local n=0;local function check(ok,msg)n=n+1;assert(ok,msg)end
local R=GRM335.PersonalProviders;R:Start(false)
while R.job do R.frame:Fire("OnUpdate",.1)end;check(R.ready,R.lastError or "Merfin scan")
local function find(id,size,boss)
 for _,r in ipairs(R:Sources(id))do if r.groupSize==size and r.bossName==boss then return r end end
end
local snow=find(50260,5,"Marwyn");check(snow and snow.instanceName:find("Halls of Reflection",1,true) and snow.difficultyName=="Heroic","Ephemeral Snowflake actual 5-player Heroic source")
local ice=find(50339,10,"Lord Marrowgar");check(ice and ice.instanceName=="Icecrown Citadel","Sliver of Pure Ice actual 10-player source")
local abacus=find(50359,25,"Icecrown Gunship Battle");check(abacus and abacus.instanceName=="Icecrown Citadel","Althor's Abacus actual 25-player source")
check(snow.module=="MerfinAtlasLoot_DungeonsAndRaids" and snow.bossIndex and snow.difficultyIndex and snow.instanceKey,"all native opening keys preserved")
check(not snow.source:find("HallsOfReflection",1,true),"display source never leaks internal instance key")
return n
''')
result={'passed':True,'checks':checks,'unmodified_merfin_itemdb':True,'fixture_sha256':{str(p):hashlib.sha256(p.read_bytes()).hexdigest()for p in [itemdb,data]},'live_client_tested':False}
(HERE/'MERFIN_SCREEN_SOURCES_RESULTS.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8');print(json.dumps(result))
