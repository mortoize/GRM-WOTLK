"""One acquisition for named and GUID archive intake with complete native gates."""
import unittest
from observation_bundle_fixture import fixture,run


class ObservationBundleConsumerTests(unittest.TestCase):
    def test_named_archive_intake_uses_one_record_and_preserves_complete_observation(self):
        v,_=fixture()
        run(v,"""
          assert(P.ConsumeSharedRecord(K))
          assert(Reads.character==1 and Reads.decode==1 and Reads.bundle==1 and Reads.fingerprint==2 and Reads.metric==0)
          local o=Observations[1]
          assert(o and o.gs==5800 and o.patch.gearLensScore==4900 and o.patch.spec=='MM'and o.average==200)
          assert(o.options.cached.guid=='HunterGUID'and NativeInspectRequests==0 and NoteWrites==0)
        """)

    def test_actual_guid_callback_uses_one_record_and_reaches_native_note(self):
        v,_=fixture()
        run(v,"""
          P.OnSharedObservation('HunterGUID')
          assert(Reads.character==1 and Reads.decode==1 and Reads.bundle==1)
          Advance(10.1);FinishJobs();Advance(2);FinishJobs()
          assert(P.GetProfile(K).gearScore==5800 and P.GetStoredGearLensScore(K,1).value==4900)
          assert(NoteWrites==1 and Notes.hunter=='MM, 5.8k'and NativeInspectRequests==0 and #InspectErrors==0)
        """)

    def test_legacy_or_unknown_capability_keeps_existing_record_and_score_path(self):
        for version in (None,2):
            with self.subTest(version=version):
                v,_=fixture(capable=False)
                if version is not None:v.globals().I.observationBundleVersion=version
                run(v,"assert(P.ConsumeSharedRecord(K));assert(Reads.character==2 and Reads.decode==2 and Reads.bundle==0)")

    def test_public_record_consumer_hook_is_called_and_cannot_reuse_private_input(self):
        v,_=fixture()
        run(v,"""
          local consume=P.ConsumeSharedRecord;local calls=0
          P.ConsumeSharedRecord=function(...)
            calls=calls+1;assert(select('#',...)==1 and (...)==K);return consume(...)
          end
          assert(P.ConsumeSharedGUID('HunterGUID'));assert(calls==1 and Reads.decode==2 and #Observations==1)
        """)

    def test_invalid_identity_is_rejected_before_provider_score_work(self):
        cases=["r.name='Other'","r.class='MAGE'","r.stamp=time()+1","r.stamp=0/0","r.stamp=0","r.guid=nil","r.gearComplete=false","state='R'"]
        for change in cases:
            with self.subTest(change=change):
                v,_=fixture()
                run(v,"local get=I.GetCharacter;I.GetCharacter=function(...)local r,state=get(...);"+change+";return r,state end")
                run(v,"assert(not P.ConsumeSharedRecord(K));assert(Reads.fingerprint==0 and Reads.metric==0 and #Observations==0)")

    def test_missing_partner_missing_method_and_returning_capability_recover(self):
        v,_=fixture()
        run(v,"""
          local owner=ElvUI[1].InspectData;ElvUI[1].InspectData=nil
          assert(not P.ConsumeSharedRecord(K));assert(#Observations==0)
          ElvUI[1].InspectData=owner;local getter=I.GetObservation;I.GetObservation=nil
          assert(P.ConsumeSharedRecord(K));assert(Reads.decode==2 and Reads.bundle==0)
          I.GetObservation=getter;Reads.decode=0;assert(P.ConsumeSharedRecord(K));assert(Reads.decode==1)
        """)

    def test_malformed_advertised_bundle_or_record_never_retries_legacy_scores(self):
        cases={
            'no_bundle':'return r,state,nil', 'wrong_bundle_type':"return r,state,'invalid'",
            'wrong_snapshot':"b.snapshot='other';return r,state,b", 'wrong_stamp':'b.stamp=b.stamp+1;return r,state,b',
            'wrong_group':'b.activeGroup=2;return r,state,b', 'wrong_record_type':"return 123,'U',b",
            'wrong_state':"return r,'R',b", 'wrong_name':"r.name='Other';return r,state,b",
        }
        for label,change in cases.items():
            with self.subTest(case=label):
                v,_=fixture()
                run(v,"local get=I.GetObservation;I.GetObservation=function(...)local r,state,b=get(...);"+change+' end')
                run(v,"assert(not P.ConsumeSharedRecord(K));assert(#Observations==0 and Reads.metric==0 and Reads.decode==1 and NoteWrites==0)")

    def test_invalid_metric_is_unknown_while_other_valid_metric_survives(self):
        cases={
            'GS_type':('b.gearScore=true',0,4900),
            'GS_fraction':('b.gearScore.value=5800.5',0,4900),
            'GS_signature':("b.gearScore.signature='other'",0,4900),
            'GS_stamp':('b.gearScore.stamp=b.gearScore.stamp-1',0,4900),
            'GLS_type':("b.gearLensScore='invalid'",5800,0),
            'GLS_nan':('b.gearLensScore.value=0/0',5800,0),
            'GLS_profile':('b.gearLensScore.profile=nil',5800,0),
            'GLS_version':('b.gearLensScore.version=0',5800,0),
            'GLS_stamp':('b.gearLensScore.stamp=nil',5800,0),
            'GLS_snapshot':("b.gearLensScore.snapshot='other'",5800,0),
        }
        for label,(change,gs,gls) in cases.items():
            with self.subTest(case=label):
                v,_=fixture()
                run(v,'local get=I.GetObservation;I.GetObservation=function(...)local r,state,b=get(...);'+change+';return r,state,b end')
                run(v,'assert(P.ConsumeSharedRecord(K));assert(#Observations==1 and NoteWrites==0)')
                self.assertEqual(gs,v.eval('Observations[1].gs'))
                self.assertEqual(gls,v.eval('Observations[1].patch.gearLensScore'))

    def test_owner_getter_guild_revision_and_profession_changes_abort_before_gate(self):
        cases={
            'owner':'ElvUI[1].InspectData={}',
            'getter':'I.GetObservation=function()return nil,"M",nil end',
            'generation':'GRM335.State.contextGeneration=(GRM335.State.contextGeneration or 0)+1',
            'revision':'I.revision=I.revision+1',
            'professions':'I.professionRevision=(I.professionRevision or 0)+1',
            'membership':"S.GetGuild().roster[K].status='former'",
        }
        for label,change in cases.items():
            with self.subTest(case=label):
                v,_=fixture()
                run(v,'local get=I.GetProfessions;I.GetProfessions=function(...)'+change+';return get(...)end')
                run(v,'assert(not P.ConsumeSharedRecord(K));assert(#Observations==0 and NoteWrites==0)')

    def test_nested_named_and_guid_reads_cannot_reuse_consumed_private_context(self):
        for nested in ('named','guid'):
            with self.subTest(nested=nested):
                v,_=fixture();v.globals().Nested=nested
                run(v,"""
                  local get=I.GetProfessions;local once=true
                  I.GetProfessions=function(...)
                    if once then once=false
                      if Nested=='named'then assert(P.ConsumeSharedRecord(K))else assert(P.ConsumeSharedGUID('HunterGUID'))end
                    end
                    return get(...)
                  end
                  assert(P.ConsumeSharedGUID('HunterGUID'));assert(Reads.decode==2 and #Observations==2)
                  Reads.decode=0;assert(P.ConsumeSharedRecord(K));assert(Reads.decode==1)
                  assert(NoteWrites==0 and NativeInspectRequests==0)
                """)

    def test_guid_scope_restores_error_token_and_releases_transient_record_graph(self):
        v,_=fixture()
        run(v,"""
          local get=I.GetObservation;I.GetObservation=function(...)
            local r,state,b=get(...);Weak=setmetatable({r,r.equipment,r.points,b},{__mode='v'});return r,state,b end
          local professions=I.GetProfessions;local token={}
          I.GetProfessions=function()error(token,0)end
          local ok,err=pcall(P.ConsumeSharedGUID,'HunterGUID');assert(not ok and err==token)
          collectgarbage('collect');collectgarbage('collect');assert(next(Weak)==nil)
          I.GetProfessions=professions;Reads.decode=0
          assert(P.ConsumeSharedRecord(K));assert(Reads.decode==1 and #Observations==1)
        """)

    def test_expected_unit_and_unrelated_guid_are_not_promoted(self):
        v,_=fixture()
        run(v,"assert(not P.ConsumeSharedRecord(K,'player'));assert(#Observations==0 and NoteWrites==0)")
        run(v,"local get=I.GetObservation;I.GetObservation=function(self,key,...)return get(self,'HunterGUID',...)end;P.ConsumeSharedGUID('WrongGUID');assert(#Observations==0 and NoteWrites==0)")

    def test_successful_guid_scope_releases_record_and_preserves_no_persistent_copy(self):
        v,_=fixture()
        run(v,"""
          local get=I.GetObservation;I.GetObservation=function(...)
            local r,state,b=get(...);Weak=setmetatable({r,r.equipment,r.points,b},{__mode='v'});return r,state,b end
          assert(P.ConsumeSharedGUID('HunterGUID'))
          collectgarbage('collect');collectgarbage('collect');assert(next(Weak)==nil)
          assert(I.last==nil and I.player==nil and next(I.group.members)==nil)
        """)

    def test_consumer_hook_replaced_during_lookup_keeps_return_arity_and_original_key(self):
        v,_=fixture()
        run(v,"""
          local get=I.GetObservation;local marker={};local hooks=0
          I.GetObservation=function(...)
            local r,state,b=get(...)
            P.ConsumeSharedRecord=function(...)
              hooks=hooks+1;assert(select('#',...)==1 and (...)==K);return false,'custom',marker
            end
            return r,state,b
          end
          local function check(...)assert(select('#',...)==3);local accepted,reason,value=...
            assert(accepted==false and reason=='custom'and value==marker)end
          check(P.ConsumeSharedGUID('HunterGUID'));assert(hooks==1 and #Observations==0 and Reads.decode==1)
        """)

    def test_both_missing_metrics_wait_and_real_new_metrics_recover(self):
        v,_=fixture()
        run(v,"""
          I.preparingMetrics=true;I:ClearMetric('HunterGUID','GearScore');I:ClearMetric('HunterGUID','GearLensScore');I.preparingMetrics=nil
          assert(not P.ConsumeSharedRecord(K));assert(#Observations==0 and NoteWrites==0)
          I.preparingMetrics=true;local r=I:GetCharacter('HunterGUID');local fp=I:Fingerprint(r)
          assert(I:SetMetric('HunterGUID','GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=fp}))
          I.preparingMetrics=nil
          assert(P.ConsumeSharedRecord(K));assert(#Observations==1 and Observations[1].gs==5800 and Observations[1].patch.gearLensScore==0)
        """)


if __name__=='__main__':unittest.main(verbosity=2)
