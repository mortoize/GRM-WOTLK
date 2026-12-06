"""Load unmodified installed Merfin Wrath facts through its documented registration shape."""
from pathlib import Path
import runpy,json,hashlib
HERE=Path(__file__).parent
base=runpy.run_path(str(HERE/'test_personal.py'));SRC=base['SRC']
v,load=base['game']()
load(SRC/'Modules/PersonalProviders.lua')
v.execute('''
local function names() return setmetatable({},{__index=function(t,k) return k end}) end
MERFINATLASLOOT_IT_AMOUNT1=9
MerfinAtlasLoot={WRATH_VERSION_NUM=3,Locales=names(),IngameLocales=names(),ItemDB={Storage={}}}
-- Current installed data files select the provider's API namespace on line 1.
-- The fixture already supplies its API globals; expose that same namespace.
MerfinAtlasLootAPI=_G
function MerfinAtlasLoot:GameVersion_LT() return false end
function MerfinAtlasLoot:GetColoredClassNames() return names() end
function MerfinAtlasLoot:GetRetByFaction(h,a) return h end
function MerfinAtlasLoot.ItemDB:Add(name)
 local data={_types={},_diffs={}}
 function data:AddDifficulty(name) self._diffs[#self._diffs+1]={name=name};return #self._diffs end
 function data:GetDifficultyData(i) return self._diffs[i] end
 function data:AddItemTableType(...) self._types[#self._types+1]={...};return #self._types end
 function data:GetItemTableType(i) return self._types[i] end
 function data:AddExtraItemTableType() return 1 end
 function data:AddContentType() return 1 end
 self.Storage[name]=data;return data
end
''')
source=Path('E:/world of warcraft 3.3.5a hd/Interface/AddOns/MerfinAtlasLoot_DungeonsAndRaids/data-wrath.lua')
v.eval('function(s,n) return assert(loadstring(s,n))("MerfinAtlasLoot_DungeonsAndRaids") end')(source.read_text(encoding='utf-8-sig'),str(source))
result=v.execute('''
local G=GRM335;G.Personal:Login()
local R=G.PersonalProviders;R:Start(false);local steps=0
while R.job do steps=steps+1;assert(steps<5000,R.lastError or "provider stalled");R.frame:Fire("OnUpdate",.1) end
assert(R.ready,R.lastError)
assert(#R.sources>2800,"actual Wrath loot missing")
local lk=false;for _,r in ipairs(R:Sources(50730)) do if r.source:find("Lich King",1,true) then lk=true end end
assert(lk,"Glorenzelg has its actual Lich King source")
-- Achievement IDs in a typed achievement table are never indexed as item IDs.
local data=MerfinAtlasLoot.ItemDB.Storage.MerfinAtlasLoot_DungeonsAndRaids
data.Synthetic={name="typed",items={{name="achievement",TableType=3,[1]={{1,999991,999992}}}}}
R:Start(false);while R.job do R.frame:Fire("OnUpdate",.1) end
assert(#R:Sources(999991)==0 and #R:Sources(999992)==1,"typed primary/secondary item fields")
return {source_rows=#R.sources,frame_slices=steps,checks=4,passed=true,live_client_tested=false}
''')
report={k:value for k,value in result.items()};report['fixture_sha256']=hashlib.sha256(source.read_bytes()).hexdigest()
(HERE/'PERSONAL_PROVIDERS_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
print(json.dumps(report))
