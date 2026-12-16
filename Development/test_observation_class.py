"""A first retained unit observation must persist the class bound into its proof."""
import importlib,unittest
import integration_contracts as contracts
from test_shared_cache_notes import inputs
def fixture(engine):
    contracts.lua51=lambda:importlib.import_module('lupa.'+engine).LuaRuntime(unpack_returned_tuples=True)
    v=contracts.cached_profile_vm(inputs())
    v.execute("G=GRM335;P=G.Profile;K='icecrown:hunter';assert(not P.GetProfile(K))")
    return v
class ObservationClassTests(unittest.TestCase):
    def test_first_native_unit_profile_preserves_class_and_score_evidence(self):
        for engine in ('lua51','luajit21'):
            v=fixture(engine)
            v.execute("I:Emit('UPDATE','HunterGUID');Advance(11);I:Emit('UPDATE','HunterGUID');for i=1,20 do Advance(.1)end")
            self.assertEqual('HUNTER',v.eval('P.GetProfile(K).classFile'))
            self.assertTrue(v.eval('P.IsAutoScoreVerified(P.GetProfile(K),1)'))
            self.assertTrue(v.eval('''(function()local p=P.GetProfile(K);return p.gearScoreEvidence==P.MakeScoreEvidence(p.classFile,p.spec,p.gearFingerprint,p.talentFingerprint,p.gearScore,p.gearScoreDetectedAt)end)()'''))
            self.assertEqual((1,0),(v.eval('NoteWrites'),v.eval('NativeInspectRequests')))
            self.assertEqual('MM, 5.8k',v.globals().NoteRows[1].note)

    def test_class_assignment_does_not_override_optin_combat_or_permission(self):
        for engine in ('lua51','luajit21'):
            for block in ("G.Store.GetSettings().profileAutoUpdatePublicNote=false","G.Store.GetSettings().guildWritesEnabled=false","NativeEditor=false","function InCombatLockdown()return true end"):
                with self.subTest(engine=engine,block=block):
                    v=fixture(engine);v.execute(block)
                    v.execute("I:Emit('UPDATE','HunterGUID');Advance(11);I:Emit('UPDATE','HunterGUID');for i=1,20 do Advance(.1)end")
                    self.assertEqual((0,0),(v.eval('NoteWrites'),v.eval('NativeInspectRequests')))

    def test_still_rejects_revoked_native_capture_before_note_write(self):
        for engine in ('lua51','luajit21'):
            v=fixture(engine)
            # Capability model for legacy locked peers; current producer ZIPs
            # additionally run the complete cohort and native capture suite.
            v.execute("I.captureEvidenceVersion=1;function I:IsCaptureVerified(r)return r.captureVerified~=false end;I:Emit('UPDATE','HunterGUID');Shared.captureVerified=false;Advance(11);I:Emit('UPDATE','HunterGUID');for i=1,20 do Advance(.1)end")
            self.assertEqual(0,v.eval('NoteWrites'))

if __name__=='__main__':unittest.main(verbosity=2)
