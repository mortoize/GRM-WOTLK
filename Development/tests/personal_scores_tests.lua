local n=0;local function check(x,message) n=n+1;assert(x,message) end
local G,P,S,I=GRM335,GRM335.Personal,GRM335.PersonalScores,ElvUI[1].InspectData
T.realm='Icecrown';T.guildName=nil;T.class='MAGE'
GetRealmName=function() return T.realm end
GetGuildInfo=function() return T.guildName end
UnitClass=function() return T.class,T.class end
I.IsGuild=function() return false end
G.Store.Initialize();P:Login()
local function sample(name,class,group,gs,gls,profile,partial)
 T.name=name;T.class=class;T.epoch=T.epoch+10;P:Login()
 local r={guid=UnitGUID('player'),name=name,class=class,level=80,faction='Alliance',race='Human',activeGroup=group,stamp=T.epoch,
  pointsText='0/51/0',ranks=';',gear='13=990801:0:0:0:0:0:0:0:80',points={0,51,0},equipment={[13]='item:990801:0:0:0:0:0:0:0:80'},gems={},gearComplete=true,talentsComplete=true}
 I.player=r;local snapshot=I:Fingerprint(r)
 if gs then check(I:SetMetric('player','GearScore',{value=gs,version=1,profile=class,signature='GearScoreLite-3x04',snapshot=snapshot}),'GS provider publication') end
 if gls then check(I:SetMetric('player','GearLensScore',{value=gls,version=5,profile=profile,signature='native5:effects2:'..snapshot,snapshot=snapshot,partial=partial}),'GLS provider publication') end
 return P:Get(P:SelfKey()),r
end
local c,r=sample('Casylia','SHAMAN',1,6100,5900,'ENH',true)
local gs,gls,group=S:Get(c)
check(gs and gs.value==6100 and gls and gls.value==5900 and group==1,'Unguilded own scores unavailable')
check(gls.partial and gls.profile=='ENH' and gls.snapshot==I:Fingerprint(r),'Original partial/profile/snapshot lost')
check(G.State.guildKey==nil and next(GRM335DB.guilds)==nil,'Personal score created a guild')
local count=P.revision;I:Emit('UPDATE',r.guid);check(P.revision==count,'Identical update invalidates personal UI repeatedly')
I:Emit('METRIC','OtherPlayer');check(P.revision==count,'Foreign event changes personal scores')
I.player=nil;I:DropTemporary(r.guid);T.name='Tester';T.class='MAGE';T.guildName='Different Guild';G.Store.RefreshGuildContext();P:Login()
gs,gls=S:Get(c);check(gs.value==6100 and gls.value==5900,'Guild switch discards alt scores')
local native=G.Json.Encode(GRM335DB)
local outGS,outGLS,detail=G.PersonalWorkspaceModels:Score(c)
check(outGS==6100 and outGLS.value==5900 and detail:find('5900',1,true),'Actual personal overview still uses current guild')
check(G.Json.Encode(GRM335DB)==native,'Personal overview mutates guild data')
T.guildName=nil;G.Store.RefreshGuildContext();check(S:Get(c).value==6100,'Leaving guild hides owned alt')
T.realm='Lordaeron';check(S:Get(c).value==6100,'Changing viewing realm hides owned alt')
T.realm='Icecrown'
local second=sample('Casylia','SHAMAN',2,5600,5400,'RESTOSH',false)
gs,gls,group=S:Get(second);check(group==2 and gs.value==5600 and gls.profile=='RESTOSH','Dual build capture mislabeled')
gs,gls=S:Get(second,1);check(gs.value==6100 and gls.profile=='ENH','Second build overwrote first build')
-- A newer GS-only observation retains the last known GLS with its own time and snapshot.
local oldGLS=second.scores.builds[2].gls.stamp
sample('Casylia','SHAMAN',2,5700,nil,nil,false)
gs,gls=S:Get(second);check(gs.value==5700 and gls.value==5400 and gls.stamp==oldGLS,'Pending GLS erased known history')
check(gs.snapshot~=gls.snapshot,'Old GLS relabeled as the current raw snapshot')
local stored=G.Json.Encode(P:DB())
RELOADED_PERSONAL=stored
-- Sparse valid native records bypass the guild observation policy for personal use.
local d=sample('Sapica','DRUID',2,4292,4100,'BEAR',true)
gs,gls=S:Get(d);check(gs.value==4292 and gls.value==4100,'Sparse Druid outfit blocked by guild capture gate')
local changes=P.revision;local current=I.player;I.player.guid='Foreign';check(not S:Capture() and P.revision==changes,'Foreign GUID overwrote own record');I.player=current;I.player.guid=UnitGUID('player')
-- Historical local guild profiles are read across guilds/realms without mutation.
local alt={key='Default.Lordaeron.Archived',name='Archived',realm='Lordaeron',account='Default',class='MAGE',guid='Player-Archived',lastLogin=T.epoch,generation=1}
P:DB().characters[alt.key]=alt
GRM335DB.guilds['lordaeron:old']={realm='Lordaeron',profiles={['lordaeron:archived']={classFile='MAGE',activeTalentGroup=2,capturedAt=T.epoch,offCapturedAt=T.epoch,
 offGearScore=5200,offGearScoreDetectedAt=T.epoch,offGearLensScore=5000,offGearLensMeta='4;FIRE;'..T.epoch..';123;1'}},roster={}}
GRM335DB.guilds['icecrown:wrong']={realm='Icecrown',profiles={['icecrown:archived']={classFile='MAGE',capturedAt=T.epoch+999,activeTalentGroup=1,gearScore=9999}},roster={}}
native=G.Json.Encode(GRM335DB);local context=G.State.guildKey
gs,gls,group=S:Get(alt)
check(gs.value==5200 and gls.value==5000 and group==2 and gls.staleModel,'Archived other guild/realm data or old model marker lost')
check(G.Json.Encode(GRM335DB)==native and G.State.guildKey==context,'Historical score read switches or mutates guild')
local ghost={key='Default.Icecrown.Ghost',name='Ghost',realm='Icecrown',account='Default',class='MAGE'}
check(S:Get(ghost)==nil,'Unverified inspect character accepted')
local oldGuid=d.guid;d.guid='Recreated';check(S:Get(d)==nil,'Same name/new GUID reused previous character scores');d.guid=oldGuid
check(#T.sent==0,'Personal scores send network messages')
check(I.pending==nil and next(I.wanted or {})==nil,'Personal scores request inspect')
return n
