"""Display-cache invalidation and metadata work, using production TOC and synthetic data."""
from pathlib import Path
import contextlib, io, runpy, json
HERE=Path(__file__).resolve().parent
with contextlib.redirect_stdout(io.StringIO()):
    fixture=runpy.run_path(str(HERE/'test_roster_reports.py'))
v=fixture['v']
checks=v.execute('''
local checks=0;local function check(x,msg)checks=checks+1;assert(x,msg)end
local G=GRM335;local S,R,P=G.Store,G.RosterProfiles,G.Personal
local guild=S.GetGuild();local key=G.Util.CharacterKey("Peer",GetRealmName())
local builds=0;local original=R.GetPresentation
R.GetPresentation=function(...)builds=builds+1;return original(...)end
R.Invalidate();local n=builds
S.GetPersonRows("",true,"name",true,{deferProfileScores=true})
check(builds==n,"default viewport model defers all offscreen profile scores")
S.GetPersonRows("",true,"gs",true,{deferProfileScores=true})
check(builds>n,"score sorting always resolves complete score data")
R.Invalidate();local first=S.GetPersonRows("",true);local count=builds
local second=S.GetPersonRows("",true)
check(first==second and builds==count,"unchanged repaint reuses model without profile traversal")
G.Emit("PROFILE_UPDATED",key);local third=S.GetPersonRows("",true)
check(third~=second and builds>count,"profile event invalidates derived model")
check(S.GetPersonRows("name:peer",true)~=third,"query changes invalidate model")
local a=S.GetPersonRows("",true,"name",true,{partyKeys={[key]=true},presence="party"})
local b=S.GetPersonRows("",true,"name",true,{partyKeys={},presence="party"})
check(a~=b,"group membership participates in model identity")
local before=S.GetPersonRows("",true);G.Permissions.generation=(G.Permissions.generation or 0)+1
check(S.GetPersonRows("",true)~=before,"permission generation invalidates model")
local other=G.Util.CharacterKey("Tester",GetRealmName());R.GetPresentation(key);local keep=R.GetPresentation(other)
R.Invalidate(key);check(R.cache[key]==nil and R.cache[other]==keep,"targeted profile event preserves unrelated cached presentation")
R.GetPresentation=original
P:Login();local revisions=0;local invalidate=P.Invalidate
P.Invalidate=function(...)revisions=revisions+1;return invalidate(...)end
function GetNumFactions()return 2 end
function GetFactionInfo(n)if n==1 then return "Category",nil,nil,nil,nil,nil,nil,nil,true else return "Faction",nil,5,0,3000,10,nil,nil,false end end
for i=1,20 do P.eventFrame:Fire("OnEvent","UPDATE_FACTION")end
check(revisions==20,"one reputation invalidation per event")
local c=P:Get(P:SelfKey());check(c.extra.reputationCategories.factions.Faction=="Category","category collector still follows native visible headers")
local n=revisions;G.PersonalNative:CaptureBank("UNRELATED_EVENT");check(n==revisions,"unrelated native event cannot capture/invalidate guild bank")
P.Invalidate=invalidate
local providers=G.PersonalProviders;DataStore_Pets={MountToSpellID={}}
for i=1,240 do DataStore_Pets.MountToSpellID[700000+i]=i end
local reads=0;local item=GetItemInfo;GetItemInfo=function(...)reads=reads+1;return item(...)end
providers:ScheduleCollections();for i=1,240 do G.Emit("PERSONAL_INDEX_READY",i);if providers.collectionJob then providers.collectionFrame:Fire("OnUpdate",.016)end end
while providers.collectionJob do providers.collectionFrame:Fire("OnUpdate",.016)end
check(reads==240,"metadata readiness cannot restart unchanged collection catalog")
local old=reads;providers.frame:Fire("OnEvent","GET_ITEM_INFO_RECEIVED",700001,true)
check(reads==old+1,"metadata arrival updates only its indexed teaching item")
GetItemInfo=item
return checks
''')
print(json.dumps({'passed':True,'checks':checks,'fixture':'synthetic production TOC','live_client_tested':False}))
