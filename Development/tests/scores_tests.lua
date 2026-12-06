local G=GRM335
local P,V,Q=G.Profile,G.DataView,G.Requests
local n=0
local function check(value,message) n=n+1;assert(value,message) end
local function advance() T.clock=T.clock+11;T.epoch=T.epoch+11 end
G.SpecModel.ReadBuilds=function()
    local first={index=1,spec="Arc",signature="arc-talents",confidence="high",complete=true,
        points={71,0,0},ranks={["1"]={}}}
    first.ranks={{["1:1"]=71},{["1:1"]=0},{["1:1"]=0}}
    local second={index=2,spec="Fire",signature="fire-talents",confidence="high",complete=true,
        points={0,71,0},ranks={{["1:1"]=0},{["1:1"]=71},{["1:1"]=0}}}
    return {count=2,active=T.active,complete=true,groups={1,2},samples={first,second}}
end
local function capture()
    P.CaptureUnit("player",{manual=true,refresh=true})
end
capture()
check(not P.GetProfile(T.key) or not P.GetProfile(T.key).gearLensScore,"GLS waits for the normal stability gate")
advance();capture()
local profile=P.GetProfile(T.key)
check(profile.gearScore==6500 and profile.gearLensScore==6200,"one stable observation saves GS and GLS together")
local stored=P.GetStoredGearLensScore(T.key)
check(stored.version==3 and stored.profile=="ARCANE","saved GLS retains its formula and evaluated profile")
check(stored.snapshot=="1001" and stored.stamp>0,"saved GLS retains input identity and observed time")
check(not profile.offGearLensScore,"an unobserved second build receives no guessed GLS")
check(P.GetProfileText(T.key):find("GLS",1,true),"compact roster profile includes the saved GLS")
local saved=G.Json.Encode(T.guild.profiles)
T.guild.profiles=assert(G.Json.Decode(saved));T.metrics=false
check(P.GetStoredGearLensScore(T.key).value==6200,"GLS survives SavedVariables serialization without a live InspectData metric")

T.metrics=true;T.active=2;T.gls=5800;T.gs=6100;T.fingerprint=1002;T.Snapshot()
capture()
local state=G.ObservationGate.states[T.key]
state.confirmedGear=G.ObservationGate.ReadGear("player").fingerprint
state.confirmedSignature="fire-talents"
capture();advance();capture()
profile=P.GetProfile(T.key)
check(profile.gearScore==6500 and profile.offGearScore==6100,"neutral build slots retain independent GS")
check(profile.gearLensScore==6200 and profile.offGearLensScore==5800,"neutral build slots retain independent GLS")
check(P.GetStoredGearLensScore(T.key,2).profile=="FIRE","second-build GLS keeps its own profile")
local copy={}
P.CopyGearLensBuild(copy,{gearScore=5000},2,1)
check(copy.offGearLensScore==0 and copy.offGearLensMeta=="","swapping a build without GLS explicitly clears the destination metric")

-- Stale group snapshots are rejected even if their cache state says U.
T.snapshot.equipment[5]="item:99999:0:0:0:0:0:0:0:80"
local patch={}
P.AddGearLensObservation(patch,profile,"player","MAGE",G.SpecModel.ReadBuilds(),G.ObservationGate.ReadGear("player"))
check(patch.offGearLensScore==nil,"a U snapshot with different equipped gear cannot update the stored GLS")
T.Snapshot();T.snapshot.points={71,0,0};patch={}
P.AddGearLensObservation(patch,profile,"player","MAGE",G.SpecModel.ReadBuilds(),G.ObservationGate.ReadGear("player"))
check(patch.offGearLensScore==nil,"a snapshot of another talent allocation cannot update GLS")
T.Snapshot();T.metrics=false;T.fingerprint=1003;patch={}
P.AddGearLensObservation(patch,profile,"player","MAGE",G.SpecModel.ReadBuilds(),G.ObservationGate.ReadGear("player"))
check(patch.offGearLensScore==0,"changed inputs without a valid metric invalidate the former GLS")
T.state="C";T.metrics=true;patch={}
P.AddGearLensObservation(patch,{},"player","MAGE",G.SpecModel.ReadBuilds(),G.ObservationGate.ReadGear("player"))
check(patch.offGearLensScore==0 and patch.offGearLensMeta=="","cached InspectData alone records an explicit unknown current GLS")
T.state=nil
T.metrics=true;T.fingerprint=1002;T.version=2;patch={}
P.AddGearLensObservation(patch,profile,"player","MAGE",G.SpecModel.ReadBuilds(),G.ObservationGate.ReadGear("player"))
check(patch.offGearLensScore==nil,"an older metric formula cannot overwrite a known GLS")
T.version=3

-- Replication publishes scalar metrics and never the gear/talent cache.
local projection=V.ProfileProjection(profile)
check(projection.gearLensScore==6200 and projection.offGearLensScore==5800,"public profile projection includes both GLS values")
check(not projection.gearFingerprint and not projection.talentFingerprint,"full loadout fingerprints remain local")
check(#G.Json.Encode(projection)-#G.Json.Encode({gearScore=6500,offGearScore=6100})<2200,"score metadata stays bounded")
G.DataView.TouchProfile(T.key,profile)
G.Sync.peers.officer={name="Officer",profileScores=1}
local modern=V.Build("F","Officer")
check(modern["f:"..T.key].v.offGearLensScore==5800,"capable peer receives GLS in the normal profile view")
G.Sync.peers.legacy={name="Legacy"}
local legacy=V.Build("F","Legacy")
check(legacy["f:"..T.key].v.gearScore==6500 and legacy["f:"..T.key].v.gearLensScore==nil,
    "legacy peer receives its original GS-only wire shape")
check(legacy["f:"..T.key].v.scoreDataVersion==nil,"new schema marker is withheld from old validators")
T.guild.profiles={};T.guild.profilesV2={}
check(V.Merge("F",modern,"Officer"),"reader accepts synchronized GLS profile")
check(P.GetStoredGearLensScore(T.key,2).value==5800,"reader can use synced GLS without local inspect data")
local malformed=G.Util.DeepCopy(modern)
malformed["f:"..T.key].v.gearLensScore=-1
check(not V.Merge("F",malformed,"Officer"),"invalid GLS is rejected before changing synchronized state")
check(P.GetStoredGearLensScore(T.key).value==6200,"a rejected page leaves the previous profile intact")

-- A legacy update cannot silently pair its changed GS with the previous GLS.
local incoming=G.Util.DeepCopy(legacy)
incoming["f:"..T.key].r={c=100,n="older-client"}
check(V.Merge("F",incoming,"Legacy"),"legacy GS profile still merges")
check(P.GetStoredGearLensScore(T.key).value==6200,"unchanged legacy build preserves locally known GLS")
incoming["f:"..T.key].r.c=101;incoming["f:"..T.key].v.gearScore=6600
check(V.Merge("F",incoming,"Legacy"),"changed legacy GS is accepted")
check(not P.GetStoredGearLensScore(T.key),"changed legacy build invalidates its unrelated GLS")
check(P.GetStoredGearLensScore(T.key,2).value==5800,"legacy first-build change preserves the second build")
local merged={gearScore=6500,spec="Arc",gearLensScore=6200,gearLensMeta="3;ARCANE;1800000000;1001;0"}
P.MergeScoreFields(merged,{scoreDataVersion=1,gearScore=6500,spec="Arc"})
check(merged.gearLensScore==6200,"a modern sender with unknown GLS preserves a matching known observation")

-- Ordinary members report only their own complete, bounded scalar score tuple.
T.guild.profiles={};T.clock=T.clock+30;T.epoch=T.epoch+30
local report=G.Util.DeepCopy(projection)
local allowed={spec=true,offSpec=true,gearScore=true,offGearScore=true,profession1=true,profession2=true,activeTalentGroup=true}
for key in pairs(report) do if not allowed[key] and not P.GearLensFields[key] then report[key]=nil end end
check(Q.AcceptSelfProfile("Tester",{characterKey=T.key,profile=report}),"authorized publisher accepts own-character GS and GLS report")
check(P.GetStoredGearLensScore(T.key,2).value==5800,"self-report persists second-build GLS")
check(not Q.AcceptSelfProfile("Tester",{characterKey="other",profile=report}),"self-report cannot target another character")
T.epoch=T.epoch+30
local bad=G.Util.DeepCopy(report);bad.gearLensScore=0/0
check(not Q.AcceptSelfProfile("Tester",{characterKey=T.key,profile=bad}),"nonfinite reported score is refused")
T.editor=false
local sent
local originalSend=G.Sync.SendDocument
G.Sync.SendDocument=function(target,kind,body,scope) sent={target=target,kind=kind,body=body,scope=scope};return true end
G.Sync.GetPeers=function() return {{name="Officer"}} end
Q.ReportSelf(T.key,P.GetProfile(T.key))
check(sent and sent.body.profile.gearLensScore==6200,"reader self-report sends stored GLS to a capable publisher")
G.Sync.peers.officer.profileScores=nil;Q.lastSelfReport=0;sent=nil
Q.ReportSelf(T.key,P.GetProfile(T.key))
check(sent and sent.body.profile.gearLensScore==nil and sent.body.profile.scoreDataVersion==nil,
    "self-report remains acceptable to a legacy publisher")
G.Sync.SendDocument=originalSend;T.editor=true
check(P.GetProfile(T.key).gearScore==6500,"GS was preserved throughout own-profile sharing")
T.editor=false;G.Sync.peers.officer.profileScores=1;Q.lastSelfReport=0;sent=nil
G.Sync.SendDocument=function(target,kind,body,scope) sent={body=body};return true end
Q.ReportSelf(T.key,P.GetProfile(T.key));Q.lastSelfReport=0;sent=nil
Q.ReportSelf(T.key,P.GetProfile(T.key))
check(not sent,"an unchanged score self-report is deduplicated")
G.Sync.SendDocument=originalSend;T.editor=true

-- Capability negotiation runs through the real fragmented addon transport.
local hello=G.Json.Encode({protocol=2,guildKey="guild",body={version="2.1.0-RC1",
    reply=true,nodeId="remote-node",profileScores=1,policyRevision=1,digests={}}})
local checksum=G.Util.HashHex(hello)
local count=math.ceil(#hello/160)
for index=1,count do
    G.Sync.OnAddonMessage("GRM335V2","D|1234abcd|HELLO|C|"..index.."|"..count.."|"..checksum.."|"..
        hello:sub((index-1)*160+1,index*160),"WHISPER","WireOfficer")
end
check(G.Sync.SupportsProfileScores("WireOfficer"),"HELLO negotiates the score capability without a protocol change")
check(G.Sync.stats.documentsReceived==1,"the normal transport accepts and acknowledges score-capable discovery")
local lens=ElvUI[1].GearLens
ElvUI[1].GearLens=nil;T.metrics=false
check(P.GetStoredGearLensScore(T.key,2).value==5800,"a reader without GearLens can display stored synchronized GLS")
ElvUI[1].GearLens=lens;T.metrics=true

-- Source engine stays available when its public compatibility bridge is off.
GearScore_GetScore=nil
local gs,average=P.ReadNativeGearScore("Tester","player")
check(gs==6100 and average==264,"GRM can read original GS directly from GearLens")
return n
