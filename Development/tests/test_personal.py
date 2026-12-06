from pathlib import Path
from lupa.lua51 import LuaRuntime
import json
ROOT=Path(__file__).resolve().parents[2]
SRC=ROOT/'Source/ElvUI_GRM'
HERE=Path(__file__).parent
def game(name='Tester'):
    lua=LuaRuntime(unpack_returned_tuples=True)
    def load(path): return lua.execute(path.read_text(encoding='utf-8-sig'),name=str(path))
    load(ROOT.parent/'ElvUI_GearLens/Development/tests/wow335_mock.lua')
    load(HERE/'scores_mock.lua')
    for f in ['Util.lua','Json.lua','Modules/SpecModel.lua','Profile.lua','Modules/ObservationGate.lua','Modules/ProfileScores.lua','Modules/DataView.lua','Modules/Requests.lua','Sync.lua']:
        load(SRC/f)
    load(HERE/'personal_mock.lua')
    lua.globals().T.name=name
    load(ROOT.parent/'ElvUI_InspectData/Source/ElvUI_InspectData/Reports.lua')
    for f in ['Modules/PersonalData.lua','Modules/PersonalScope.lua','Modules/PersonalViews.lua','Modules/PersonalRecipeItems.lua','Modules/PersonalIndex.lua','Modules/PersonalCompare.lua','Modules/PersonalCalendar.lua','Modules/GuildProfiles.lua']:
        load(SRC/f)
    return lua,load

def finish_index(lua):
    lua.execute('''T.clock=T.clock+1;local i=GRM335.PersonalIndex;local n=0;while i.pendingAt or i.job do n=n+1;assert(n<10000,"index stalled");i.frame:Fire("OnUpdate",.1) end;assert(i.ready,i.lastError)''')

lua,load=game()
checks=lua.execute('''
local checks=0
function check(v,msg) checks=checks+1;assert(v,msg) end
local P,V,C=GRM335.Personal,GRM335.PersonalViews,GRM335.GuildProfiles
P:Login();P:ApplyLocalMode()
T.clock=T.clock+1;local index=GRM335.PersonalIndex;while index.pendingAt or index.job do index.frame:Fire("OnUpdate",.1) end;assert(index.ready,index.lastError)
check(#P:Refresh()==2,"all own characters")
check(DataStore.unregistered and DataStore_Inventory.unregistered,"legacy receivers disabled")
local global=SendAddonMessage
DataStore:SendCommMessage();DataStore_Inventory:SendCommMessage();DataStore:RegisterComm()
check(P.blockedLegacy==2 and not DataStore.registered and SendAddonMessage==global,"targeted local-only shield")
check(P:Call("GetCurrencyInfo","",1)==false,"nil/false API positions preserved")
for _,page in ipairs(V.Pages) do
 local view=V:Get(page[1]);check(type(view.rows)=="table",page[1])
 if page[1]~="craftplan" then check(#view.rows>0,"reader has data: "..page[1]) end
end
local rep=V:Get("reputation");check(rep.rows[1].cells[4]=="1250 / 6000","numeric reputation progress")
T.modules.DataStore_Reputations.Characters["Default.Icecrown.Alt"].Factions.Other="bad|12|30"
check(#V:Get("repcompare").rows==2,"unknown and malformed faction remain visible")
check(#T.sent==0,"local reads never transmit")
check(P:Delete("Default.Icecrown.Alt",false),"delete registry")
P:Invalidate();check(#P:Refresh()==1,"legacy source cannot resurrect deletion")
check(not P:Delete(P:SelfKey(),false),"current player protected")
T.name="Alt";P:Login();check(#P:Refresh()==2,"next real character login re-registers")
T.name="Tester";check(P:Delete("Default.Icecrown.Alt",true),"explicit DataStore deletion")
check(not T.modules.DataStore_Inventory.Characters["Default.Icecrown.Alt"],"delete across modules")
local profile=C:BuildProfile();check(#profile.p==2 and profile.p[1][1]==182,"gathering professions included")
profile.t=T.epoch
check(C:AcceptProfile("Peer",profile),"authenticated minimal profile")
local I=ElvUI[1].InspectData
check(T.lastInspectEvent=="REPORTED" and I:GetReportedProfile("icecrown:peer"),"separate InspectData report store")
check(not C:AcceptProfile("Peer",profile),"duplicate/replayed report rejected")
profile.r=2;profile.inventory={1};check(not C:AcceptProfile("Peer",profile),"full inventory rejected")
profile.inventory=nil;profile.p[1].recipes={1};check(not C:AcceptProfile("Peer",profile),"hidden nested recipe payload rejected")
check(not I:SetReportedProfile("icecrown:peer",profile,"Peer"),"storage API also rejects hidden data")
profile.p[1].recipes=nil;profile.s[1]="NotASpec";check(not C:AcceptProfile("Peer",profile),"unknown class spec rejected")
profile.s[1]="";profile.t=T.epoch+500;check(not C:AcceptProfile("Peer",profile),"future report rejected")
profile.t=T.epoch;profile.r=0/0;check(not I:SetReportedProfile("icecrown:peer",profile,"Peer"),"NaN revision rejected")
local report=I:GetReportedProfile("icecrown:peer");report.data.s[1]="mutated";check(I:GetReportedProfile("icecrown:peer").data.s[1]~="mutated","API returns defensive copy")
check(not C:AcceptProfile("Stranger",profile),"nonmember rejected")
check(C:Publish(),"own profile queues")
local tail=GRM335.Sync.queueTail;check(C:Publish() and GRM335.Sync.queueTail==tail,"same content deduplicated")
while GRM335.Sync.PumpOne() do end
check(#T.sent>0 and C.lastPayloadBytes<=512,"bounded report uses shared queue")
for _,p in ipairs(T.sent) do check(#p.message<=245 and p.prefix==C.prefix,"safe fragment") end
local saved=GRM335.Json.Encode(ElvUI_InspectDataReports)
check(not saved:find("item:",1,true) and not saved:find("reputation",1,true),"compact saved schema")
return checks
''')

# A real queue/chunker/JSON/storage exchange across two isolated Lua 5.1 VMs.
a,_=game('Tester');b,_=game('Peer')
a.execute('''T.guild.profiles[T.key]={spec="Arc",offSpec="Fire",activeTalentGroup=1,gearScore=6500,offGearScore=6400,
scoreDataVersion=1,gearLensScore=6200,offGearLensScore=6100,gearLensMeta="3;ARCANE;1800000000;1001;0",offGearLensMeta="3;FIRE;1800000000;1002;1"}''')
def drain(sender,receiver,sender_name):
    sender.execute('while GRM335.Sync.PumpOne() do end')
    packets=list(sender.globals().T.sent.values())
    # Reordering verifies index-based reassembly, duplicates verify replay handling.
    for p in reversed(packets):
        receiver.globals().GRM335.GuildProfiles.OnMessage(receiver.globals().GRM335.GuildProfiles,p.prefix,p.message,p.channel,sender_name)
    sender.execute('T.sent={}')
    return len(packets)
a.execute('assert(GRM335.GuildProfiles:Publish())')
fragments=drain(a,b,'Tester')
assert b.eval('ElvUI[1].InspectData:GetReportedProfile("icecrown:tester")~=nil')
assert b.eval('ElvUI[1].InspectData:GetReportedProfile("icecrown:tester").data.l[1]==6200')
# A late joining client can hydrate existing online peers with a tiny discovery
# query and targeted responses, even when it has opted out of sharing itself.
a.execute('GRM335.Personal:DB().settings.shareProfile=false;assert(GRM335.GuildProfiles:RequestProfiles())')
drain(a,b,'Tester');drain(b,a,'Peer')
assert a.eval('ElvUI[1].InspectData:GetReportedProfile("icecrown:peer")~=nil')
a.execute('GRM335.Personal:DB().settings.shareProfile=true')
a.execute('assert(GRM335.GuildProfiles:RequestLink("Peer",202))')
request_packets=drain(a,b,'Tester')
reply_packets=drain(b,a,'Peer')
assert a.eval('GRM335.GuildProfiles.link==T.trade')
assert a.eval('not GRM335.Json.Encode(ElvUI_InspectDataReports):find("Htrade:",1,true)')
assert b.eval('not GRM335.Json.Encode(GRM335PersonalDB or {}):find("Htrade:",1,true)')
a.execute('GRM335.GuildProfiles:ClearLink();T.clock=T.clock+6;assert(GRM335.GuildProfiles:RequestLink("Peer",202))')
drain(a,b,'Tester');b.execute('T.clock=T.clock+6')
# close while reply is still queued; unsolicited/late reply must be discarded
a.execute('GRM335.GuildProfiles:ClearLink()')
drain(b,a,'Peer')
assert a.eval('GRM335.GuildProfiles.link==nil')
a.execute('T.guild.roster["icecrown:peer"].online=false;assert(not GRM335.GuildProfiles:RequestLink("Peer",202))')
# Revoke scope after enqueue, before the first fragment.
a.execute('T.guild.roster["icecrown:peer"].online=true;T.clock=T.clock+6;assert(GRM335.GuildProfiles:RequestLink("Peer",202));GRM335.Permissions.guildKey="other"')
a.execute('while GRM335.Sync.PumpOne() do end')
assert a.eval('#T.sent==0')
# Expiration and the idle frame must actually stop background polling.
a.execute('T.clock=T.clock+100;GRM335.GuildProfiles.frame:Fire("OnUpdate",.25)')
assert a.eval('not GRM335.GuildProfiles.frame:IsShown()')
result={'assertions':checks,'two_vm_profile_fragments':fragments,'request_fragments':request_packets,'reply_fragments':reply_packets,'profile_payload_bytes':a.globals().GRM335.GuildProfiles.lastPayloadBytes,'live_client_tested':False}
(HERE/'PERSONAL_TEST_RESULTS.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result))
