"""Authenticated reports feed actual roster grouping/search without becoming native profiles."""
from pathlib import Path
import runpy,json
HERE=Path(__file__).parent;cold=runpy.run_path(str(HERE/'test_cold_start.py'));v,errors,_=cold['boot']();assert not errors,errors
SRC=cold['SRC'];DEV=cold['DEV']
p=DEV.parent/'ElvUI_InspectData/Source/ElvUI_InspectData/Reports.lua';v.execute(p.read_text(encoding='utf-8-sig'))
checks=v.execute('''
local n=0;local function check(v,msg) n=n+1;assert(v,msg) end
local G,P,R,I=GRM335,GRM335.Profile,GRM335.RosterProfiles,ElvUI[1].InspectData
function GetNumPartyMembers() return 0 end;function GetNumRaidMembers() return 0 end
function GetGuildRosterInfo(index) return index==1 and "Tester" or "Peer","Member",2,80,"Mage","Dalaran","","",true,"","MAGE" end
G.Store.Initialize();local guild=G.Store.GetGuild();local key=G.Util.CharacterKey("Peer",GetRealmName())
for index,name in ipairs({"Tester","Peer"}) do local k=G.Util.CharacterKey(name,GetRealmName());guild.roster[k]={key=k,name=name,class="Mage",classFile="MAGE",level=80,status="member",online=true,rankIndex=2,rankName="Member",publicNote="",officerNote="",guid="Player-"..name};G.Store.EnsureBootstrapCharacter(k,name) end
G.Permissions.ready=true;G.Permissions.guildKey=G.State.guildKey;G.Permissions.native={tester={index=1},peer={index=2}}
guild.profiles[key]={classFile="MAGE",class="Mage",spec="Arc",gearScore=4000,specDetectedAt=T.epoch-100,gearScoreDetectedAt=T.epoch-100,capturedAt=T.epoch-100,source="Native inspect",gearLensScore=3900,gearLensMeta="3;ARCANE;"..(T.epoch-100)..";1234;0",scoreDataVersion=1}
P.GetProfile(key);local native=G.Json.Encode(guild.profiles[key])
local body={v=1,c="Player-Peer",r=1,a=2,s={"Arc","Fire"},g={6500,6200},l={6400,"3;ARCANE;"..T.epoch..";1111;0",6100,"3;FIRE;"..T.epoch..";2222;1"},o={T.epoch,T.epoch,T.epoch,T.epoch},p={{202,450,20219},{182,450,0}},t=T.epoch}
check(G.GuildProfiles:AcceptProfile("Peer",body),"actual authenticated comm receiver accepts report")
check(G.UI.dirtyTabs.ROSTER==true,"incoming report schedules existing roster")
local view=R.GetPresentation(key)
check(view.scores[1]==6500 and view.scores[2]==6200 and view.specs[2]=="Fire","both builds appear in roster projection")
check(view.metrics[2].value==6100 and view.metrics[2].partial and view.metrics[2].snapshot=="2222","GLS retains original metadata")
check(R.GetProfessionText(key):find("Engineering 450",1,true) and #view.professions==2,"profession/rank/specialization available")
check(G.Json.Encode(guild.profiles[key])==native,"reports never mutate native GRM profile")
check(P.GetRosterGearScore(key)==4000 and P.GetStoredGearLensScore(key).value==3900,"native metrics and note inputs remain native")
check(G.DataView.ProfileProjection(guild.profiles[key]).gearScore==4000,"reported projection is never relayed as native")
local rows=G.Store.GetPersonRows("",false,"gs",false)
local peer;for _,row in ipairs(rows) do for _,c in ipairs(row.characterRows) do if c.key==key then peer=c end end end
check(peer and peer.gearScore==6500 and peer.gearScoreSource:find("Adatközlő",1,true)==nil,"actual roster score and provenance")
check(rows[1].characterRows[1].key==key,"GS sorting uses synchronized value")
check(#G.Store.GetPersonRows("spec:Fire",false)==1,"existing roster spec search uses report")
check(#G.Store.GetPersonRows("profession:Engineering",false)==1,"existing profession search uses report")
check(view.professions[1].specialization and R.GetProfessionText(key):find("20219",1,true),"profession specialization is retained in presentation/search text")
check(#G.Store.GetPersonRows("gls:6000",false)==1,"GLS search uses original report values")
local details=R.GetDetails(key);check(details.gearScore==6500 and details.report.source=="Peer","selected roster detail has report source")
check(#R.TooltipLines(key)>=4,"row tooltip includes source, time, GLS and professions")
-- Later native observations supersede old reports field by field.
local raw=guild.profiles[key];raw.gearScore=6700;raw.gearScoreDetectedAt=T.epoch+10;G.Emit("PROFILE_UPDATED",key)
check(R.GetRosterGearScore(key)==6700,"newer native value wins")
raw.manualGearScore=6900;raw.manualGearScoreSetAt=T.epoch+20;G.Emit("PROFILE_UPDATED",key)
check(R.GetRosterGearScore(key)==6900,"newer explicit fallback wins")
local reportBefore=G.Json.Encode(I:GetReportedProfile(key));local recordBefore=G.Json.Encode(guild.roster[key])
R.GetDetails(key);R.GetProfileText(key)
check(G.Json.Encode(I:GetReportedProfile(key))==reportBefore and G.Json.Encode(guild.roster[key])==recordBefore,"display does not rewrite report or native roster")
body.r=2;body.t=T.epoch+1;body.o[1]=T.epoch+1;body.s[1]="Frost";body.g[1]=false;body.l[1]=false;body.l[2]=""
check(G.GuildProfiles:AcceptProfile("Peer",body),"new spec with unknown score accepted")
check(R.GetEffectiveSpec(key)=="Frost" and R.GetRosterGearScore(key)==0 and not R.GetStoredGearLensScore(key,1),"old-spec native/manual scores are not attached to a new reported spec")
-- Saved non-live guild contexts must not import the current guild's reports.
local identity=GetGuildInfo;GetGuildInfo=function() return "OtherGuild" end;R.Invalidate()
check(not R.GetPresentation(key).report,"no report bleed into archived guild")
GetGuildInfo=identity
return n
''')
report={'passed':True,'checks':checks,'actual_toc_order':True,'actual_store_search':True,'native_and_reported_separate':True,'live_client_tested':False}
(HERE/'ROSTER_REPORTS_RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8');print(json.dumps(report))
