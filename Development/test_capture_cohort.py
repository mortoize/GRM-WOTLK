"""Deployment acceptance: actual candidate producer and consumer installers."""
import os,unittest
from test_capture_quality import fixture
from test_shared_cache_notes import settle,inputs

class CaptureCohortTests(unittest.TestCase):
    def test_foreign_inspect_close_reuses_scores_without_request_or_native_note_promotion(self):
        v=fixture(False)
        v.execute('''
          assert(I.recentForeignVersion==1)
          I.last=nil;I.group=nil;I:GuildStore().HunterGUID=nil
          ElvUI_InspectDataDB.metrics=nil;ElvUI_InspectDataDB.captureEvidence=nil
          GetNumRaidMembers=function()return 0 end;GetNumPartyMembers=function()return 0 end
          local guild=GetGuildInfo
          GetGuildInfo=function(u)if u=='player'then return guild(u)end end
          InspectFrame={unit='target',shown=true,IsShown=function(s)return s.shown end,
            HookScript=function(s,k,f)s[k]=f end}
          function hooksecurefunc(name,hook)local native=_G[name];_G[name]=function(...)native(...);hook(...)end end
          I:Initialize();NotifyInspect('target')
          I.worker.scripts.OnEvent(I.worker,'UNIT_INVENTORY_CHANGED','target')
          I:Ready('HunterGUID');Advance(1);I:TryReply()
          local r=I:GetCharacter('target');assert(r and r.transientForeign and I:IsCaptureVerified(r))
          local signature,snapshot=Lens:CharacterScoreSignature(r)
          assert(I:SetMetric('target','GearScore',{version=1,value=6447,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
          assert(I:SetMetric('target','GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature=signature,snapshot=snapshot}))
          InspectFrame.shown=false;InspectFrame.OnHide();assert(not I.last)
          Lens.statusText={C='C',U='U',M='M'};Lens.L=function(s)return s end
          Advance(5);I:WatchUnit('visible','target');I:Tick()
          local text=Lens:CharacterScoreText('target',false)
          assert(text:find('GS 6447',1,true)and text:find('4900',1,true))
          assert(NativeInspectRequests==1,'A retained foreign tooltip started another native inspect')
          GetGuildInfo=guild
          assert(P.ConsumeSharedRecord(K)==false,'A later guild join promoted an old outsider observation')
          assert(NoteWrites==0 and not I:GuildStore().HunterGUID)
        ''')
        v.execute('''
          Lens.invLocations={};Lens.context={};Lens.Settings=function()return {gsCompatibility=false}end
          local info=GetItemInfo
          GetItemInfo=function(link)if not link or link==''then return end;return info(link)end
        ''')
        v.eval('function(s,l)assert(loadstring(s))("ElvUI_GearLens",l)end')(
            inputs()['ElvUI_GearLens/Compatibility.lua'].decode('utf-8-sig'),v.globals().Lens)
        v.execute("assert(Lens.gsBridge.GearScore_GetScore('Hunter','target')>0);assert(NativeInspectRequests==1)")

    def test_missing_or_malformed_native_owner_recovers_without_second_inspect(self):
        v=fixture()
        v.execute('owner=ElvUI[1].InspectData;ElvUI[1].InspectData=nil')
        self.assertFalse(v.eval('(P.ConsumeSharedRecord(K))'))
        v.execute('ElvUI[1].InspectData=owner;checker=owner.IsCaptureVerified;owner.IsCaptureVerified=nil')
        self.assertFalse(v.eval('(P.ConsumeSharedRecord(K))'))
        self.assertEqual(0,v.eval('NoteWrites'))
        v.execute('owner.IsCaptureVerified=checker')
        settle(v)
        self.assertEqual((1,0),v.eval('NoteWrites,NativeInspectRequests'))

    def test_queued_native_write_rejects_revoked_proof_and_recovers_on_owner_return(self):
        v=fixture();v.execute('S.GetSettings().guildWritesEnabled=false');settle(v)
        v.execute('''
          S.GetSettings().guildWritesEnabled=true;proof=ElvUI_InspectDataDB.captureEvidence
          P.ScheduleAutomaticNote(K);ElvUI_InspectDataDB.captureEvidence=nil
          FinishJobs();Advance(2);FinishJobs()
        ''')
        self.assertEqual(0,v.eval('NoteWrites'))
        v.execute('ElvUI_InspectDataDB.captureEvidence=proof')
        settle(v)
        self.assertEqual((1,0),v.eval('NoteWrites,NativeInspectRequests'))

    def test_native_appearance_then_real_inventory_commits_scores_without_another_request(self):
        if not os.environ.get('GRM_SHARED_TEST_PEERS'):
            self.fail('Actual producer ZIPs required through GRM_SHARED_TEST_PEERS')
        v=fixture(False)
        v.execute('''
          assert(I.CaptureKey and I.TryReply)
          I:GuildStore().HunterGUID=nil;ElvUI_InspectDataDB.captureEvidence=nil;I.last=nil;I.group={members={}}
          local info=GetItemInfo
          function GetItemInfo(link)if not link or link==''then return end;return info(link)end
          I:RegisterMetricProvider('actualGS',function(_,event,id)Lens:LegacyCharacterScore(id)end)
          I:ObserveRequest('target');I:Ready('HunterGUID');Advance(1);I:TryReply()
          assert(not I.last and not I:GuildStore().HunterGUID)
          local inventory=GetInventoryItemLink
          function GetInventoryItemLink(u,s)local link=inventory(u,s);return link and link:gsub(':0:0:0:0:0:0:0:80',':0:40111:0:0:0:0:0:80')end
          I:TryReply();Advance(.8);I:TryReply()
          assert(I.last and I:IsCaptureVerified(I.last));assert(I:GetMetric('target','GearScore'))
          assert(P.ConsumeSharedRecord(K));Advance(10.1);FinishJobs();Advance(2);FinishJobs()
        ''')
        self.assertGreater(v.eval('P.GetProfile(K).gearScore'),0)
        self.assertEqual(1,v.eval('NoteWrites'))
        self.assertEqual(0,v.eval('NativeInspectRequests'))

if __name__=='__main__':unittest.main()
