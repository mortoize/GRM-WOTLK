"""Actual InspectData-to-GRM intake, optional bundle work and fail-closed guards."""
from pathlib import Path
import os,unittest
from test_shared_cache_notes import inputs
from integration_contracts import cached_profile_vm

def fixture():
    files=dict(inputs())
    source=os.environ.get('GRM_SCORE_TEST_SOURCE')
    if source:files['ElvUI_GRM/Modules/SharedProfiles.lua']=(Path(source)/'SharedProfiles.lua').read_bytes()
    v=cached_profile_vm(files)
    v.execute(files['ElvUI_GRM/Modules/SharedProfiles.lua'].decode('utf-8-sig'))
    v.execute('''P=GRM335.Profile;S=GRM335.Store;K='icecrown:hunter'
      I.last=nil;I.player=nil;I.group={members={}}
      function UnitGUID(unit)if unit=='player'or unit=='Officer'then return 'OfficerGUID'end end
      function GetInventoryItemLink()error('intake must not read native equipment')end
      function GetTalentInfo()error('intake must not inspect foreign talents')end
      Calls={character=0,decode=0,fingerprint=0,metric=0,scores=0,observe=0}
      for method,counter in pairs({GetCharacter='character',Decode='decode',Fingerprint='fingerprint',GetMetric='metric',GetScores='scores'})do
        local original=I[method];I[method]=function(self,...)Calls[counter]=Calls[counter]+1;return original(self,...)end
      end
      GRM335.ObservationGate.Observe=function(key,unit,class,builds,gear,gs,average,patch,source,context)
        Calls.observe=Calls.observe+1;Captured={key=key,unit=unit,class=class,builds=builds,gear=gear,gs=gs,average=average,patch=patch,source=source,context=context}
        return patch,'observed'
      end
    ''')
    return v

def assert_observation(v):
    v.execute('''assert(Calls.observe==1 and Captured.key==K and Captured.unit==nil and Captured.class=='HUNTER')
      assert(Captured.gs==5800 and Captured.average==200 and Captured.patch.gearScore==5800)
      assert(Captured.patch.spec=='MM'and Captured.patch.gearLensScore==4900 and Captured.patch.capturedAt==Shared.stamp)
      assert(Captured.context.cached.guid=='HunterGUID'and Captured.context.cached.snapshot==I:Fingerprint(Shared))
      assert(Captured.source=='InspectData cache'and NativeInspectRequests==0 and NoteWrites==0)''')

class SharedScoreWorkTests(unittest.TestCase):
    def test_bundle_intake_decodes_twice_and_preserves_complete_observation(self):
        v=fixture();v.execute('''assert(P.ConsumeSharedRecord(K))
          assert(Calls.character==2 and Calls.decode==2 and Calls.fingerprint==2,'intake repeated record or fingerprint work')
          assert(Calls.scores==1 and Calls.metric==0)''');assert_observation(v)

    def test_legacy_provider_without_getscores_preserves_two_metric_fallback(self):
        v=fixture();v.execute('''I.GetScores=nil;assert(P.ConsumeSharedRecord(K))
          assert(Calls.scores==0 and Calls.metric==2 and Calls.character==3 and Calls.decode==3 and Calls.fingerprint==3)''');assert_observation(v)

    def test_missing_partner_and_missing_bundle_wait_then_recover_without_inspect(self):
        v=fixture();v.execute('''local provider=ElvUI[1].InspectData;ElvUI[1].InspectData=nil
          assert(not P.ConsumeSharedRecord(K));assert(Calls.observe==0 and NativeInspectRequests==0)
          ElvUI[1].InspectData=provider;local scores=I.GetScores;I.GetScores=function()return nil,'M'end
          assert(not P.ConsumeSharedRecord(K));assert(Calls.observe==0 and Calls.metric==0)
          I.GetScores=scores;assert(P.ConsumeSharedRecord(K))''');assert_observation(v)

    def test_malformed_or_changed_snapshot_bundle_is_rejected_without_legacy_retry(self):
        cases=[('invalid_type',"return 'invalid'"),('wrong_snapshot',"b.snapshot='other';return b"),
               ('wrong_stamp',"b.stamp=b.stamp+1;return b"),('wrong_build',"b.activeGroup=2;return b")]
        for case,body in cases:
            with self.subTest(case=case):
                v=fixture();v.execute("local scores=I.GetScores;I.GetScores=function(self,key)local b=scores(self,key);"+body+" end;assert(not P.ConsumeSharedRecord(K));assert(Calls.observe==0 and Calls.metric==0 and NoteWrites==0)")

    def test_each_metric_still_requires_matching_snapshot_and_valid_native_gs_signature(self):
        cases=[('gs_signature',"b.gearScore.signature='untrusted'",0,4900),
               ('gs_version',"b.gearScore.version=2",0,4900),
               ('gs_snapshot',"b.gearScore.snapshot='other'",0,4900),
               ('gs_zero',"b.gearScore.value=0",0,4900),
               ('gls_snapshot',"b.gearLensScore.snapshot='other'",5800,0),
               ('gls_zero',"b.gearLensScore.value=0",5800,0)]
        for case,mutation,gs,gls in cases:
            with self.subTest(case=case):
                v=fixture();v.execute("local scores=I.GetScores;I.GetScores=function(self,key)local b=scores(self,key);"+mutation+";return b end;assert(P.ConsumeSharedRecord(K))")
                self.assertEqual(1,v.eval('Calls.observe'));self.assertEqual(gs,v.eval('Captured.gs'))
                self.assertEqual(gls,v.eval('Captured.patch.gearLensScore'));self.assertEqual(0,v.eval('NoteWrites'))

    def test_absent_metrics_wait_but_each_single_valid_metric_can_reach_gate(self):
        for case,mutation,expected in [('no_metrics',"b.gearScore=nil;b.gearLensScore=nil",0),
                                       ('only_gs',"b.gearLensScore=nil",1),('only_gls',"b.gearScore=nil",1)]:
            with self.subTest(case=case):
                v=fixture();v.execute("local scores=I.GetScores;I.GetScores=function(self,key)local b=scores(self,key);"+mutation+";return b end;P.ConsumeSharedRecord(K)")
                self.assertEqual(expected,v.eval('Calls.observe'));self.assertEqual(0,v.eval('Calls.metric'))

    def test_invalid_identity_future_incomplete_and_reported_records_never_read_scores(self):
        cases=[('wrong_name',"r.name='Other'"),('wrong_class',"r.class='MAGE'"),('future',"r.stamp=time()+1"),
               ('zero_stamp',"r.stamp=0"),('missing_gear',"r.gearComplete=false"),('peer_report',"state='R'")]
        for case,mutation in cases:
            with self.subTest(case=case):
                v=fixture();v.execute("local character=I.GetCharacter;I.GetCharacter=function(self,key)local r,state=character(self,key);"+mutation+";return r,state end;assert(not P.ConsumeSharedRecord(K));assert(Calls.scores==0 and Calls.metric==0 and Calls.observe==0 and NoteWrites==0)")

    def test_expected_live_unit_guid_mismatch_never_reaches_observation_gate(self):
        v=fixture();v.execute("assert(not P.ConsumeSharedRecord(K,'player'));assert(Calls.observe==0 and NativeInspectRequests==0 and NoteWrites==0)")

if __name__=='__main__':unittest.main(verbosity=2)
