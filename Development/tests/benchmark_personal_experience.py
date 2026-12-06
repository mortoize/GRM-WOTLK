"""Deterministic work-count comparison with the released RC2 baseline, in isolated Lua51 VMs."""
from pathlib import Path
import contextlib, io, json, runpy, tempfile, time, zipfile

HERE=Path(__file__).resolve().parent
with contextlib.redirect_stdout(io.StringIO()):
    cold=runpy.run_path(str(HERE/'test_cold_start.py'))
original=cold['boot'].__globals__['SRC']
baseline=HERE.parent/'PersonalUI270_20261204/baseline.zip'
if not baseline.exists():baseline=HERE.parents[1]/'Package/ElvUI_GRM_v2.6.0_RC2.zip'

def measure(source):
    cold['boot'].__globals__['SRC']=source
    v,errors,_=cold['boot']()
    assert not errors,errors
    start=time.perf_counter()
    out=v.execute(r'''
    local G=GRM335;local P,U,I,R=G.Personal,G.PersonalUI,G.PersonalIndex,G.PersonalProviders
    G.UI.frames.contentTabs={};P:Login();local key=P:SelfKey()
    local crafts={"0|Known recipes"};for n=1,1000 do crafts[#crafts+1]="1|"..(50000+n)end
    T.modules.DataStore_Crafts.Characters[key].Professions.Engineering.Crafts=crafts
    local spells={};for n=1,1200 do spells[n]=(70000+n).."|Rank 1"end
    T.modules.DataStore_Spells.Characters[key].Spells={General=spells}
    local recipeReads,spellReads=0,0;local craft=DataStore.GetCraftInfo;local spell=GetSpellInfo
    DataStore.GetCraftInfo=function(...)recipeReads=recipeReads+1;return craft(...)end
    GetSpellInfo=function(...)spellReads=spellReads+1;return spell(...)end
    local content=CreateFrame("Frame",nil,UIParent);content:SetSize(1500,800);U:Create(content);U.frame:Show()
    local function settle()
     local frames=0
     while I.pendingAt or I.job or U.job or U.pendingAt do
      frames=frames+1;assert(frames<20000,"work did not settle");T.clock=T.clock+.2
      if I.pendingAt or I.job then I.frame:Fire("OnUpdate",.016)end
      U.frame:Fire("OnUpdate",.016)
     end
     assert(not U.lastViewError,U.lastViewError);return frames
    end
    settle();local initialWidgets=#T.widgets
    U:SelectCharacter(key);U:ShowPage("recipes");settle();local recipeOpenReads=recipeReads
    U:ShowPage("spells");settle();local before=spellReads
    for n=1,20 do P.eventFrame:Fire("OnEvent","BAG_UPDATE",0)end;settle()
    local bagSpellReads=spellReads-before
    local rows={};for n=1,10000 do rows[n]={n,100000+n}end
    MerfinAtlasLoot={Locales={Dungeons="Dungeons"},ItemDB={Storage={TestModule={
     GetDifficultyData=function()return {uniqueName="h",name="Heroic"}end,
     GetContentTypes=function()return {[1]={"Dungeons"}}end,
     GetItemTableType=function()return {"Item"}end,
     Instance={name="Synthetic Dungeon",ContentType=1,items={{name="Synthetic Boss",[1]=rows}}},
    }}}}
    R:Start(false);local providerFrames=0
    while R.job do providerFrames=providerFrames+1;assert(providerFrames<20000);R.frame:Fire("OnUpdate",.016)end
    assert(R.ready and #R.sources==10000,R.lastError or "incomplete provider scan")
    return {recipes=1000,spells=1200,initialWidgets=initialWidgets,recipeDetailReads=recipeOpenReads,spellMetadataReadsAfter20BagEvents=bagSpellReads,merfinRows=#R.sources,merfinUpdateFrames=providerFrames,cacheCapacity=G.PersonalExperience and #G.PersonalExperience.order or 0}
    ''')
    result=dict(out);result['offline_elapsed_ms']=round((time.perf_counter()-start)*1000,2)
    return result

with tempfile.TemporaryDirectory(prefix='grm-perf-baseline-') as tmp:
    with zipfile.ZipFile(baseline)as z:z.extractall(tmp)
    old=measure(Path(tmp)/'ElvUI_GRM')
new=measure(original)
assert new['recipeDetailReads']==0 and old['recipeDetailReads']>=1000
assert new['spellMetadataReadsAfter20BagEvents']==0 and old['spellMetadataReadsAfter20BagEvents']>=1200
assert new['merfinUpdateFrames']<old['merfinUpdateFrames']/10
assert new['initialWidgets']<old['initialWidgets']
print(json.dumps({'passed':True,'baseline':old,'current':new,'measurement':'synthetic Lua51 work counts; elapsed time is offline VM time, not native FPS','live_client_tested':False},indent=2))
