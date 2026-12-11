"""Native/shared talent representation changes must not invent a build switch."""
import unittest
from player_chain_fixture import fixture,run

class PlayerTalentTransitionWorkTests(unittest.TestCase):
    def test_self_event_chain_reaches_native_profile_and_note_without_false_build_transition(self):
        v,_=fixture()
        run(v,"SelfEvent('PLAYER_EQUIPMENT_CHANGED');Advance(.11);assert(Gate.states[K].cached);Advance(.35)")
        run(v,"assert(not Gate.states[K].transition and Gate.states[K].candidate and Gate.Status(K)=='Waiting for stable talents and gear')")
        run(v,"Advance(10.1);FinishJobs();Advance(2);FinishJobs();local p=P.GetProfile(K)")
        run(v,"local p=P.GetProfile(K);assert(p and p.spec=='MM'and p.gearScore==5800 and P.GetStoredGearLensScore(K,1).value==4900)")
        run(v,"assert(P.GetProfile(K).talentFingerprint:sub(1,8)~='shared1:')")
        run(v,"assert(NoteWrites==1 and Notes.hunter=='MM, 5.8k'and #InspectErrors==0 and NativeInspectRequests==0)")
        run(v,"assert(WriteTimes[1]>=10 and WriteTimes[1]<15)")

    def test_two_native_builds_keep_inactive_specialization_when_active_shared_sample_matches(self):
        v,_=fixture(2);run(v,"SelfEvent('PLAYER_TALENT_UPDATE');SettleNative();local p=P.GetProfile(K)")
        run(v,"local p=P.GetProfile(K);assert(p and p.spec=='MM'and p.offSpec=='SV'and p.gearScore==5800 and p.offGearScore==0)")
        run(v,"assert(P.GetProfile(K).activeTalentGroup==1 and P.GetProfile(K).talentGroupCount==2)")
        run(v,"assert(NoteWrites==1 and #InspectErrors==0 and NativeInspectRequests==0)")

    def test_native_shared_native_reentry_does_not_invent_equipment_transition(self):
        v,_=fixture();run(v,"Gate.Reset();P.CaptureUnit('player',{refresh=true});I:Emit('METRIC','HunterGUID');P.CaptureUnit('player',{refresh=true})")
        run(v,"assert(not Gate.states[K].transition and Gate.states[K].candidate);Advance(10.1);FinishJobs();Advance(2);FinishJobs()")
        run(v,"assert(P.GetProfile(K).gearScore==5800 and NoteWrites==1 and #InspectErrors==0)")

    def test_real_rank_change_with_same_tree_and_points_still_requires_matching_gear(self):
        v,_=fixture();run(v,"SelfEvent('PLAYER_TALENT_UPDATE');SettleNative();assert(P.GetProfile(K))")
        run(v,"Before=GRM335.Json.Encode(P.GetProfile(K));BeforeWrites=NoteWrites;TalentShift=true;P.CaptureUnit('player',{refresh=true})")
        run(v,"assert(Gate.states[K].transition and not Gate.states[K].candidate and Gate.Status(K)=='Waiting for gear matching the new talent build')")
        run(v,"Advance(10.1);assert(GRM335.Json.Encode(P.GetProfile(K))==Before and NoteWrites==BeforeWrites and #InspectErrors==0)")

    def test_actual_active_slot_change_is_not_a_representation_only_upgrade(self):
        for twin in (False,True):
            with self.subTest(identical_builds=twin):
                v,_=fixture(2);v.globals().TwinBuilds=twin
                run(v,"ActiveGroup=2;P.CaptureUnit('player',{refresh=true})")
                run(v,"assert(Gate.states[K].transition and not P.GetProfile(K)and Gate.Status(K)=='Waiting for gear matching the new talent build')")
                run(v,"assert(NoteWrites==0 and #InspectErrors==0)")

    def test_changed_ranks_during_shared_to_native_handoff_do_not_inherit_acknowledgement(self):
        v,_=fixture();run(v,"TalentShift=true;P.CaptureUnit('player',{refresh=true})")
        run(v,"assert(Gate.states[K].transition and not Gate.states[K].candidate and Gate.Status(K)=='Waiting for gear matching the new talent build')")
        run(v,"Advance(10.1);assert(not P.GetProfile(K)and NoteWrites==0 and #InspectErrors==0)")

    def test_known_unusual_gear_remains_known_when_representation_changes(self):
        v,_=fixture();run(v,"CasterGear=true;assert(Gate.ConfirmPlayerGear());Advance(10.1);FinishJobs();Advance(2);FinishJobs();assert(NoteWrites==1)")
        run(v,"Gate.states[K].confirmedSignature=nil;Gate.states[K].confirmedGear=nil;I:QueueSelfRefresh('gear');Advance(.11)")
        run(v,"assert(Gate.states[K].candidate and Gate.states[K].handle and Gate.Status(K)=='Waiting for stable talents and gear')")
        run(v,"P.CaptureUnit('player',{refresh=true});Advance(10.1);FinishJobs();assert(Gate.ValidateForWrite(K)and NoteWrites==1 and #InspectErrors==0)")

    def test_known_other_build_shared_signature_preserves_native_active_slot_reuse(self):
        v,_=fixture(2)
        run(v,"""
          SelfEvent('PLAYER_TALENT_UPDATE');SettleNative();local p=P.GetProfile(K)
          ActiveGroup=2;local r=assert(I:Read('player',false));local gear=Gate.ReadGear('player')
          p.offSpec='SV';p.offGearScore=5800;p.offGearFingerprint=gear.fingerprint;p.offTalentFingerprint='shared1:'..r.ranks
          P.CaptureUnit('player',{refresh=true})
          assert(Gate.states[K].candidate and Gate.Status(K)=='Waiting for stable talents and gear')
          Advance(10.1);FinishJobs();assert(P.GetProfile(K).activeTalentGroup==2 and P.GetProfile(K).offSpec=='SV')
          assert(Gate.ValidateForWrite(K)and #InspectErrors==0)
        """)

    def test_saved_shared_profile_can_be_revalidated_natively_after_state_reset(self):
        v,_=fixture();run(v,"Advance(10.1);FinishJobs();Advance(2);FinishJobs();assert(P.GetProfile(K).talentFingerprint:sub(1,8)=='shared1:')")
        run(v,"Gate.Reset();P.CaptureUnit('player',{refresh=true});assert(not Gate.states[K].transition and Gate.states[K].candidate)")
        run(v,"Advance(10.1);FinishJobs();assert(P.GetProfile(K).talentFingerprint:sub(1,8)~='shared1:'and Gate.ValidateForWrite(K))")
        run(v,"assert(NoteWrites==1 and #InspectErrors==0)")

    def test_malformed_or_changed_saved_coordinate_signature_stays_conservative(self):
        cases=['shared1:garbage','shared1:;2:1:1:5;;2:1:1:5;','shared1:;4:1:1:5;', 'shared1:;2:1:1:6;', 'shared1:;2:1:1:4;','duplicate_valid','invalid_trailing_valid']
        for signature in cases:
            with self.subTest(signature=signature):
                v,_=fixture();run(v,"Advance(10.1);FinishJobs();Advance(2);FinishJobs();Gate.Reset()")
                v.globals().BadSignature=signature
                run(v,"local p=P.GetProfile(K);if BadSignature=='duplicate_valid'then p.talentFingerprint=p.talentFingerprint..p.talentFingerprint:match('shared1:;([^;]+)')..';'elseif BadSignature=='invalid_trailing_valid'then p.talentFingerprint=p.talentFingerprint..'garbage'else p.talentFingerprint=BadSignature end;P.CaptureUnit('player',{refresh=true})")
                run(v,"assert(Gate.states[K].transition and not Gate.states[K].candidate and Gate.Status(K)=='Waiting for gear matching the new talent build')")

    def test_reordered_saved_positive_coordinates_and_native_zero_ranks_are_equivalent(self):
        v,_=fixture();run(v,"Advance(10.1);FinishJobs();Advance(2);FinishJobs();local p=P.GetProfile(K);local parts={}")
        run(v,"local p=P.GetProfile(K);local parts={};for part in p.talentFingerprint:sub(9):gmatch('[^;]+')do parts[#parts+1]=part end;table.sort(parts,function(a,b)return a>b end);p.talentFingerprint='shared1:;'..table.concat(parts,';;')..';';Gate.Reset();P.CaptureUnit('player',{refresh=true})")
        run(v,"assert(not Gate.states[K].transition and Gate.states[K].candidate);Advance(10.1);FinishJobs();assert(Gate.ValidateForWrite(K)and NoteWrites==1)")

    def test_native_confirmation_survives_equivalent_shared_and_native_forms_only(self):
        v,_=fixture();run(v,"CasterGear=true;assert(Gate.ConfirmPlayerGear());local st=Gate.states[K];assert(st.confirmedSignature)")
        run(v,"I:Emit('METRIC','HunterGUID');local st=Gate.states[K];assert(st.confirmedSignature==st.lastSignature and st.candidate and st.handle)")
        run(v,"P.CaptureUnit('player',{manual=true,refresh=true});assert(Gate.states[K].confirmedSignature==Gate.states[K].lastSignature)")
        run(v,"Advance(10.1);FinishJobs();Advance(2);FinishJobs();assert(P.GetProfile(K).gearScore==5800 and NoteWrites==1)")
        run(v,"TalentShift=true;BeforeWrites=NoteWrites;P.CaptureUnit('player',{refresh=true});assert(not Gate.states[K].candidate and Gate.states[K].confirmedSignature~=Gate.states[K].lastSignature)")
        run(v,"Advance(10.1);assert(NoteWrites==BeforeWrites and #InspectErrors==0)")

    def test_incomplete_native_talents_retry_then_accept_same_shared_coordinates(self):
        v,_=fixture();run(v,"TalentMissing=true;P.CaptureUnit('player',{refresh=true});assert(Gate.Status(K)=='Waiting for reliable talents'and Gate.states[K].handle)")
        run(v,"TalentMissing=false;Advance(10.1);assert(not Gate.states[K].transition and Gate.states[K].candidate);Advance(10.1);FinishJobs();Advance(2);FinishJobs()")
        run(v,"assert(P.GetProfile(K).gearScore==5800 and NoteWrites==1 and #InspectErrors==0)")

    def test_native_stability_boundary_and_write_validation_remain_fresh(self):
        v,_=fixture();run(v,"SelfEvent('PLAYER_EQUIPMENT_CHANGED');Advance(.11);Advance(.35);local st=Gate.states[K];assert(st.candidate);Due=st.candidate.since+Gate.stableSeconds")
        run(v,"Advance(Due-GetTime()-.01);assert(not P.GetProfile(K)and NoteWrites==0);Advance(.01);FinishJobs();Advance(2);FinishJobs();assert(P.GetProfile(K)and NoteWrites==1)")
        run(v,"TalentShift=true;assert(not Gate.ValidateForWrite(K));assert(Gate.Status(K)=='Waiting for gear matching the new talent build'and NoteWrites==1)")

if __name__=='__main__':unittest.main(verbosity=2)
