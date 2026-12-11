"""A duplicate active-only cache cannot erase a pending native self build."""
import unittest
from automatic_self_fixture import fixture,load_main,run


class NativeCandidateHandoffTests(unittest.TestCase):
    def native_with_cached_input(self):
        v,_=fixture(2)
        run(v,"""
          Pulse();NativeCandidate=Gate.states[K].candidate;NativeHandle=Gate.states[K].handle
          local observe=Gate.Observe
          Gate.Observe=function(...)
            if select(2,...)==nil then CachedInput={...}end
            return observe(...)
          end
          assert(P.ConsumeSharedRecord(K));Gate.Observe=observe
          function ReplayCached(change)
            local args=Copy(CachedInput);if change then change(args)end
            return observe(unpack(args,1,10))
          end
        """)
        return v

    def test_main_roster_reconcile_keeps_native_dual_build_until_first_commit(self):
        for groups in (1,2):
            with self.subTest(groups=groups):
                v,files=fixture(groups);load_main(v,files)
                run(v,"""
                  SelfEvent('PLAYER_EQUIPMENT_CHANGED')
                  for i=1,70 do Advance(.05)end
                  assert(Gate.states[K].unit=='player' and not Gate.states[K].cached)
                  assert(not P.GetProfile(K))
                  for i=1,230 do Advance(.05)end
                  local p=P.GetProfile(K);assert(p and p.gearScore==5800 and p.gearLensScore==4900)
                  assert(p.talentGroupCount==GroupCount and p.talentFingerprint:sub(1,8)~='shared1:')
                  assert((GroupCount==1 and p.offSpec=='')or(GroupCount==2 and p.offSpec=='SV'))
                  assert(NoteWrites==1 and WriteTimes[1]>=10 and WriteTimes[1]<12 and #InspectErrors==0)
                """)

    def test_duplicate_cache_retains_same_native_candidate_handle_and_since(self):
        v,_=fixture(2)
        run(v,"""
          Pulse();local state=Gate.states[K];local candidate,handle=state.candidate,state.handle
          assert(state.unit=='player'and not state.cached)
          for i=1,10 do assert(P.ConsumeSharedRecord(K))end
          assert(state.candidate==candidate and state.handle==handle and not handle.cancelled)
          assert(state.unit=='player'and not state.cached and not P.GetProfile(K))
          Advance(10.1);FinishJobs();Advance(2);FinishJobs()
          assert(P.GetProfile(K).offSpec=='SV'and NoteWrites==1 and #InspectErrors==0)
        """)

    def test_reconciled_pending_native_candidate_still_rechecks_real_talents_before_write(self):
        v,files=fixture(2);load_main(v,files)
        run(v,"""
          SelfEvent('PLAYER_EQUIPMENT_CHANGED');for i=1,70 do Advance(.05)end
          TalentShift=true;local before=Calls.talents
          for i=1,250 do Advance(.05)end
          assert(Calls.talents>before and NoteWrites==0)
          assert(Gate.states[K].transition and not Gate.states[K].candidate and #InspectErrors==0)
        """)

    def test_changed_cached_identity_scores_professions_and_snapshot_do_not_inherit_native_candidate(self):
        cases={
            'class': "a[3]='MAGE'", 'guid': "a[10].cached.guid='OtherGUID'",
            'active_slot': 'a[4].active=2;a[4].count=2;a[4].samples[2]=Copy(a[4].samples[1])',
            'same_tree_rank': "a[4].samples[1].ranks[2]['1:1']=4;a[4].samples[1].ranks[2]['4:3']=1;a[4].samples[1].signature='changed-rank'",
            'gear': "a[5].fingerprint=a[5].fingerprint..';changed'",
            'GS_exact': 'a[6]=a[6]+1', 'GS_absent':'a[6]=0', 'average': 'a[7]=a[7]+1',
            'GLS': 'a[8].gearLensScore=a[8].gearLensScore+1',
            'GLS_metadata': "a[8].gearLensMeta=a[8].gearLensMeta..'changed'",
            'snapshot': "a[10].cached.snapshot='different'",
            'profession1': "a[8].profession1='Eng'", 'profession2': "a[8].profession2='JC'",
        }
        for label,change in cases.items():
            with self.subTest(case=label):
                v=self.native_with_cached_input()
                run(v,'ReplayCached(function(a)'+change+' end)')
                run(v,"assert(Gate.states[K].cached and Gate.states[K].candidate~=NativeCandidate and NativeHandle.cancelled)")
                self.assertEqual(0,v.eval('NoteWrites'))

    def test_uncertain_or_rejected_cached_inputs_keep_original_native_gate_rejection(self):
        cases={
            'incomplete_gear':'a[5].complete=false', 'partial_stats':'a[5].statsComplete=false',
            'unknown_PvP':'a[5].pvpKnown=false', 'temporary':'a[5].temporary=true',
            'PvP':'a[5].pvp=true', 'unreliable':'a[4].samples[1].confidence="low"',
            'incomplete_sample':'a[4].samples[1].complete=false', 'incomplete_builds':'a[4].complete=false',
            'missing_points':'a[4].samples[1].points=nil', 'point_sum':'a[4].samples[1].points[2]=53',
        }
        for label,change in cases.items():
            with self.subTest(case=label):
                v=self.native_with_cached_input()
                run(v,'ReplayCached(function(a)'+change+' end)')
                run(v,'assert(Gate.states[K].cached and Gate.states[K].candidate~=NativeCandidate and NoteWrites==0)')

    def test_owner_getter_generation_timer_and_clock_boundaries_cannot_keep_native_proof(self):
        cases={
            'owner':'local other={};for k,v in pairs(I)do other[k]=v end;ElvUI[1].InspectData=other',
            'getter':'local get=I.GetCharacter;I.GetCharacter=function(...)return get(...)end',
            'generation':'GRM335.State.contextGeneration=(GRM335.State.contextGeneration or 0)+1',
            'cancelled_timer':'NativeHandle:Cancel()',
            'player_absent':'UnitExists=function()return false end',
            'player_replaced':"UnitGUID=function()return 'OtherGUID'end",
            'clock_reversed':'Now=Now-1',
            'clock_invalid':'Now=0/0',
        }
        for label,change in cases.items():
            with self.subTest(case=label):
                v=self.native_with_cached_input()
                run(v,change+';ReplayCached()')
                run(v,'assert(Gate.states[K].cached and Gate.states[K].candidate~=NativeCandidate and NativeHandle.cancelled)')

    def test_cached_path_still_works_without_a_pending_native_owner(self):
        v,_=fixture(2)
        run(v,"""
          Gate.Reset();assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].cached)
          Advance(10.1);FinishJobs();Advance(2);FinishJobs()
          local p=P.GetProfile(K);assert(p and p.spec=='MM'and p.talentGroupCount==1 and p.offSpec=='')
          assert(NoteWrites==1 and #InspectErrors==0)
        """)

    def test_committed_native_inactive_tuple_survives_later_new_cached_parent(self):
        v,_=fixture(2)
        run(v,"""
          Pulse();assert(P.ConsumeSharedRecord(K));Advance(10.1);FinishJobs();Advance(2);FinishJobs()
          assert(P.GetProfile(K).offSpec=='SV'and not Gate.states[K].candidate.nativeSelf)
          I:QueueSelfRefresh('gear');Advance(.11)
          assert(Gate.states[K].cached);Advance(10.1);FinishJobs();Advance(2);FinishJobs()
          local p=P.GetProfile(K);assert(p.talentGroupCount==2 and p.offSpec=='SV'and p.spec=='MM')
          assert(NoteWrites==1 and #InspectErrors==0)
        """)

    def test_equipment_change_after_duplicate_cache_is_rechecked_natively(self):
        v=self.native_with_cached_input()
        run(v,"""
          local get=GetInventoryItemLink;GetInventoryItemLink=function(unit,slot)
            if slot==1 then return nil end;return get(unit,slot)end
          Advance(10.1);FinishJobs();Advance(2);FinishJobs()
          assert(NoteWrites==0 and not Gate.states[K].candidate)
          assert(Gate.Status(K)=='Waiting for complete gear data'and #InspectErrors==0)
        """)

    def test_native_proof_released_on_commit_rejection_and_guild_reset(self):
        for boundary in ('commit','reject','reset','commit_failed','commit_error'):
            with self.subTest(boundary=boundary):
                v=self.native_with_cached_input()
                run(v,"WeakProof=setmetatable({Gate.states[K].candidate.nativeSelf},{__mode='v'});assert(WeakProof[1])")
                run(v,'local commit=P.CommitObservation;P.CommitObservation=function(...)CommitProjectionPresent=Gate.states[K].candidate.nativeSelf~=nil;return commit(...)end')
                if boundary=='commit':run(v,'Advance(10.1);FinishJobs();Advance(2);FinishJobs()')
                elif boundary=='reject':run(v,"ReplayCached(function(a)a[5].pvp=true end);NativeCandidate=nil")
                elif boundary=='reset':run(v,'Gate.Reset();NativeCandidate=nil')
                elif boundary=='commit_failed':run(v,'P.CommitObservation=function()CommitProjectionPresent=Gate.states[K].candidate.nativeSelf~=nil;return nil,false end;Advance(10.1);FinishJobs();assert(NoteWrites==0)')
                else:
                    run(v,"CommitError={};CommitErrors={};GRM335.Error=function(err)CommitErrors[#CommitErrors+1]=err end;P.CommitObservation=function()CommitProjectionPresent=Gate.states[K].candidate.nativeSelf~=nil;error(CommitError,0)end;Advance(10.1);FinishJobs();assert(#CommitErrors==1 and CommitErrors[1]==CommitError and NoteWrites==0)")
                if boundary.startswith('commit'):run(v,'assert(CommitProjectionPresent==false)')
                run(v,"collectgarbage('collect');collectgarbage('collect');assert(next(WeakProof)==nil)")

    def test_commit_callback_reset_cannot_resurrect_native_proof_or_schedule_a_note(self):
        v=self.native_with_cached_input()
        run(v,"""
          local commit=P.CommitObservation
          P.CommitObservation=function(...)
            local p,changed=commit(...);Gate.Reset();return p,changed
          end
          Advance(10.1);FinishJobs();Advance(2);FinishJobs()
          assert(not Gate.states[K]and not P.autoPublicHandles[K]and NoteWrites==0 and #InspectErrors==0)
          assert(P.GetProfile(K).offSpec=='SV')
        """)

    def test_reentrant_unit_identity_probe_cannot_restore_a_reset_candidate(self):
        v=self.native_with_cached_input()
        run(v,"""
          local guid=UnitGUID;local once=true
          UnitGUID=function(unit)if once then once=false;Gate.Reset()end;return guid(unit)end
          ReplayCached();assert(next(Gate.states)==nil and NativeHandle.cancelled and NoteWrites==0)
        """)

    def test_GS_only_main_chain_keeps_inactive_native_build_without_fabricating_GLS(self):
        v,files=fixture(2);load_main(v,files)
        run(v,"""
          local set=I.SetMetric;I.SetMetric=function(self,id,key,value)
            if key=='GearLensScore'then return true end;return set(self,id,key,value)end
          Lens.CharacterScore=function()return nil end
          I:ClearMetric('player','GearLensScore');Gate.Reset()
          SelfEvent('PLAYER_EQUIPMENT_CHANGED');for i=1,300 do Advance(.05)end
          local p=P.GetProfile(K)
          assert(p and p.talentGroupCount==2 and p.offSpec=='SV'and p.gearScore==5800)
          assert(p.gearLensScore==0 and not P.GetStoredGearLensScore(K,1) and NoteWrites==1 and #InspectErrors==0)
        """)

    def test_GS_only_optional_proof_errors_or_invalid_metric_do_not_break_native_capture(self):
        cases={
            'reader_error':"I.GetCharacter=function()error('optional input unavailable')end",
            'metric_error':"I.GetMetric=function()error('optional metric unavailable')end",
            'metric_missing':'I.GetMetric=function()return nil end',
            'metric_version':'GS.version=2;I.GetMetric=function()return GS end',
            'metric_signature':"GS.signature='other';I.GetMetric=function()return GS end",
            'metric_value':'GS.value=5900;I.GetMetric=function()return GS end',
            'metric_snapshot':"GS.snapshot='other';I.GetMetric=function()return GS end",
            'archived':"local get=I.GetCharacter;I.GetCharacter=function(self,...)local r=get(self,...);return r,'C'end",
            'wrong_class':"I.player.class='MAGE';I.GetMetric=function()GS.snapshot=I:Fingerprint(I.player);return GS end",
            'wrong_group':'I.player.activeGroup=2;I.GetMetric=function()GS.snapshot=I:Fingerprint(I.player);return GS end',
            'incomplete':'I.player.talentsComplete=false',
            'late_getter_swap':'local get=I.GetCharacter;I.GetMetric=function()I.GetCharacter=function(...)return get(...)end;return GS end',
            'reentrant_reset':'local get=I.GetCharacter;I.GetCharacter=function(...)Gate.Reset();return get(...)end',
            'reentrant_generation':'local get=I.GetCharacter;I.GetCharacter=function(...)GRM335.State.contextGeneration=1;return get(...)end',
        }
        for label,change in cases.items():
            with self.subTest(case=label):
                v,_=fixture(2)
                run(v,"""
                  Lens.CharacterScore=function()return nil end;I:ClearMetric('player','GearLensScore');Gate.Reset()
                  local observe=Gate.Observe
                  Gate.Observe=function(...)if select(2,...)=='player'then NativeInput={...}end;return observe(...)end
                  P.CaptureUnit('player',{refresh=true});Gate.Observe=observe
                  assert(Gate.states[K].candidate.nativeSelf);Gate.Reset()
                  GS=Copy(I:GetMetric('player','GearScore'))
                """)
                run(v,change)
                run(v,"""
                  local talents,inventory=Calls.talents,Calls.inventory
                  local ok=pcall(Gate.Observe,unpack(NativeInput,1,10));assert(ok)
                  assert(NoteWrites==0 and #InspectErrors==0)
                  assert(Calls.talents==talents and Calls.inventory==inventory and NativeInspectRequests==0)
                """)
                if label=='reentrant_reset':run(v,'assert(not Gate.states[K])')
                elif label=='reentrant_generation':run(v,"assert(not Gate.states[K].candidate and Gate.Status(K)=='Waiting for a fresh observation')")
                else:run(v,'assert(Gate.states[K].candidate and not Gate.states[K].candidate.nativeSelf and not Gate.states[K].cached)')


if __name__=='__main__':unittest.main(verbosity=2)
