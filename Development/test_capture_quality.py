"""Actual InspectData/GearLens/GRM capture and native-note quality boundary."""
from pathlib import Path
import os,unittest
from test_shared_cache_notes import inputs,fixture as base_fixture,settle

ROOT=Path(__file__).resolve().parents[1]

def fixture(archive=True):
    files=dict(inputs())
    v=base_fixture(archive,files)
    if not v.eval('I.captureEvidenceVersion==1'):
        # Consumer-only capability fixture for the reviewed older producer.
        # Actual new producer/consumer ZIPs are mandatory in test_capture_cohort.
        v.execute('''
          I.captureEvidenceVersion=1;ElvUI_InspectDataDB.captureEvidence={[Shared.guid]=true}
          function I:IsCaptureVerified(r)return r and r.captureVerified~=false and
            ElvUI_InspectDataDB.captureEvidence and ElvUI_InspectDataDB.captureEvidence[r.guid]~=nil end
        ''')
    v.execute('assert(I.captureEvidenceVersion==1);assert(I:IsCaptureVerified(Shared))')
    return v

class CaptureQualityTests(unittest.TestCase):
    def test_retained_foreign_observation_cannot_be_promoted_to_native_note(self):
        v=fixture(False);v.execute('Shared.transientForeign=true')
        self.assertEqual((0,0,'pending'),v.eval("P.ReadNativeGearScore('Hunter','target')"))
        self.assertFalse(v.eval('(P.ConsumeSharedRecord(K))'))
        self.assertEqual(0,v.eval('NoteWrites'))

    def test_unverified_archive_keeps_history_without_native_note_or_second_inspect(self):
        v=fixture();v.execute('ElvUI_InspectDataDB.captureEvidence=nil')
        self.assertFalse(v.eval('(P.ConsumeSharedRecord(K))'))
        self.assertIsNone(v.eval('P.GetProfile(K)'))
        self.assertEqual((0,0),v.eval('NoteWrites,NativeInspectRequests'))
        self.assertIsNotNone(v.eval('I:GuildStore().HunterGUID'))

    def test_fresh_verified_build_does_not_republish_inactive_transmog_score(self):
        v=fixture();v.execute('''
          P.SetSpecOverride(K,'MM');p=P.GetProfile(K)
          p.offSpec='MM';p.offGearScore=3583;p.offGearScoreDetectedAt=Shared.stamp-10
        ''')
        settle(v)
        self.assertEqual('MM, 5.8k',v.eval('Notes.hunter'))
        self.assertEqual(3583,v.eval('p.offGearScore'))
        self.assertEqual('MM/MM, 5.8k/3.6k',v.eval('(P.BuildPublicNote(K))'))
        self.assertEqual(0,v.eval('NativeInspectRequests'))

    def test_verified_lower_score_is_accepted_and_proof_cannot_survive_tuple_change(self):
        v=fixture();settle(v)
        v.execute("p=P.GetProfile(K);p.gearScore=6500;assert(not P.IsAutoScoreVerified(p,1))")
        self.assertNotIn('6.5',v.eval('(P.BuildPublicNote(K,true))'))
        v.execute("p.gearScore=5800;assert(P.IsAutoScoreVerified(p,1));p.gearScoreDetectedAt=p.gearScoreDetectedAt+1;assert(not P.IsAutoScoreVerified(p,1));p.gearScoreDetectedAt=p.gearScoreDetectedAt-1;p.gearScore=7000")
        settle(v)
        self.assertEqual(5800,v.eval('p.gearScore'))
        self.assertTrue(v.eval('P.IsAutoScoreVerified(p,1)'))

    def test_pending_native_capture_blocks_live_score_and_queued_automatic_write(self):
        v=fixture(False)
        v.execute('Shared.captureVerified=false')
        self.assertEqual((0,0,'pending'),v.eval("P.ReadNativeGearScore('Hunter','target')"))
        self.assertFalse(v.eval('(P.ConsumeSharedRecord(K))'))
        self.assertEqual(0,v.eval('NoteWrites'))

    def test_local_proof_is_not_in_peer_projection_and_manual_override_remains_explicit(self):
        v=fixture();settle(v)
        v.execute('p=P.GetProfile(K);assert(p.gearScoreEvidence);projection=GRM335.DataView.ProfileProjection(p)')
        self.assertEqual(5800,v.eval('projection.gearScore'))
        self.assertIsNone(v.eval('projection.gearScoreEvidence'))
        self.assertIsNone(v.eval('projection.offGearScoreEvidence'))
        v.execute("P.SetGearScoreOverride(K,6447);p=P.GetProfile(K);p.gearScoreEvidence=nil")
        self.assertIn('6.4',v.eval('(P.BuildPublicNote(K,true))'))

if __name__=='__main__':unittest.main()
