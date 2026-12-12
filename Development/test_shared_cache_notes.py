"""Persisted producer snapshots and explicit native Public Note save regressions."""
from functools import lru_cache
from pathlib import Path
import json,os,tempfile,unittest,zipfile
import publication
import release_integration as gate
from integration_contracts import cached_profile_vm

ROOT=Path(__file__).resolve().parents[1]

@lru_cache(maxsize=1)
def inputs():
    config=publication.load_config(ROOT)
    lock=json.loads((ROOT/'Development/integration-lock.json').read_text('utf-8'))
    candidate=publication.archive_bytes(publication.payloads(ROOT,config))
    cache=Path(os.environ.get('WOTLK_INTEGRATION_CACHE',str(Path(tempfile.gettempdir())/'wotlk-release-integration')))
    files,external,identities=gate.load_inputs(lock,cache,candidate=(config['addon'],candidate),offline=True,subject=config['addon'])
    archive=os.environ.get('GRM_SHARED_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:
            for name in z.namelist():
                if name.startswith('ElvUI_GRM/'):files[name]=z.read(name)
    peers=os.environ.get('GRM_SHARED_TEST_PEERS')
    if peers:
        for addon,path in json.loads(Path(peers).read_text('utf-8')).items():
            if addon not in ('ElvUI_GearLens','ElvUI_InspectData'):raise ValueError('Unexpected shared producer: '+addon)
            with zipfile.ZipFile(path)as z:
                for name in z.namelist():
                    if name.startswith(addon+'/'):files[name]=z.read(name)
    return files

def fixture(archive=True, files=None):
    files=files or inputs();v=cached_profile_vm(files)
    v.execute(files['ElvUI_GRM/Modules/SharedProfiles.lua'].decode('utf-8-sig'))
    v.execute("P=GRM335.Profile;S=GRM335.Store;K='icecrown:hunter';NativeGearReads=0;function FinishJobs()for i=1,20 do Advance(.2)end end")
    v.execute('''
      -- Identity/slot fixtures represent already accepted native observations.
      -- Unconfirmed native acquisition is tested separately by capture_cohort.
      function SaveShared()
        I:GuildStore().HunterGUID=I:Encode(Shared)
        if I.captureEvidenceVersion==1 then
          ElvUI_InspectDataDB.captureEvidence=ElvUI_InspectDataDB.captureEvidence or {}
          ElvUI_InspectDataDB.captureEvidence.HunterGUID=table.concat({1,I:CaptureKey(Shared),Shared.stamp,'native-api'},'\t')
        end
      end
    ''')
    if archive:
        v.execute('''
          I.last=nil;I.group={members={}};I.player=nil
          local guid=UnitGUID
          function UnitGUID(unit)if unit=='player'or unit=='Officer'then return guid('player')end end
          local inventory=GetInventoryItemLink
          function GetInventoryItemLink(unit,slot)if unit=='player'then return inventory(unit,slot)end;NativeGearReads=NativeGearReads+1;error('cached intake read live equipment')end
          function GetTalentInfo()error('cached intake read foreign native talents')end
          function Lens:CharacterScore()error('cached intake rescored GLS')end
        ''')
    return v

def settle(v):
    v.execute("assert(P.ConsumeSharedRecord(K));Advance(10.1);FinishJobs();Advance(2);FinishJobs()")

class SharedCacheNotesTests(unittest.TestCase):
    def test_persisted_offline_snapshot_rebuilds_profile_and_public_note_without_inspect(self):
        v=fixture();v.execute("assert(select(2,I:GetCharacter('Hunter'))=='C');assert(P.ConsumeSharedRecord(K));assert(not P.GetProfile(K))")
        settle(v)
        self.assertIsNotNone(v.eval('P.GetProfile(K)'))
        self.assertEqual('MM',v.eval('P.GetProfile(K).spec'))
        self.assertEqual(5800,v.eval('P.GetProfile(K).gearScore'))
        self.assertEqual(200,v.eval('P.GetProfile(K).averageItemLevel'))
        self.assertEqual(4900,v.eval('P.GetStoredGearLensScore(K,1).value'))
        self.assertEqual(0,v.eval('NativeInspectRequests'))
        self.assertEqual(0,v.eval('NativeGearReads'))
        self.assertEqual(1,v.eval('NoteWrites'))
        self.assertEqual('MM, 5.8k',v.eval('Notes.hunter'))

    def test_archived_observation_keeps_its_timestamp_and_inactive_build(self):
        v=fixture();v.execute("Advance(3600);originalStamp=I:GetCharacter('Hunter').stamp;P.SetSpecOverride(K,'SV');p=P.GetProfile(K);p.offSpec='BM';p.offGearScore=6100;p.offGearScoreDetectedAt=originalStamp-10")
        settle(v)
        self.assertEqual(v.eval('originalStamp'),v.eval('P.GetProfile(K).gearScoreDetectedAt'))
        self.assertEqual(v.eval('originalStamp'),v.eval('P.GetProfile(K).capturedAt'))
        self.assertEqual('SV',v.eval('(P.GetEffectiveSpec(K))'))
        self.assertEqual('BM',v.eval('P.GetProfile(K).offSpec'))
        self.assertEqual(6100,v.eval('P.GetProfile(K).offGearScore'))

    def test_snapshot_identity_class_future_and_newer_profile_guards_reject_bad_intake(self):
        for mutation in ["I:GuildStore().HunterGUID=I:GuildStore().HunterGUID:gsub('Hunter','Other',1)",
                         "S.GetGuild().roster[K].classFile='MAGE'",
                         "Shared.stamp=time()+100;SaveShared();local snapshot=I:Fingerprint(Shared);assert(I:SetMetric('HunterGUID','GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}));assert(I:SetMetric('HunterGUID','GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature='saved metric',snapshot=snapshot}))"]:
            with self.subTest(mutation=mutation):
                v=fixture();v.execute(mutation);self.assertTrue(v.eval('P.ConsumeSharedRecord(K)==false'))
                self.assertIsNone(v.eval('P.GetProfile(K)'));self.assertEqual(0,v.eval('NoteWrites'))
        v=fixture();v.execute("P.SetSpecOverride(K,'SV');p=P.GetProfile(K);p.spec='SV';p.specDetectedAt=time()+10;p.gearScore=6500;p.gearScoreDetectedAt=time()+10")
        self.assertTrue(v.eval('P.ConsumeSharedRecord(K)==true'))
        self.assertEqual(6500,v.eval('P.GetProfile(K).gearScore'))

    def test_cache_write_revalidates_current_snapshot_and_preserves_combat_optin_and_native_rights(self):
        v=fixture();v.execute("S.GetSettings().guildWritesEnabled=false")
        settle(v);self.assertEqual(0,v.eval('NoteWrites'))
        v=fixture();v.execute("NativeEditor=false")
        settle(v);self.assertEqual(0,v.eval('NoteWrites'))
        v=fixture();v.execute("InCombatLockdown=function()return true end")
        settle(v);self.assertEqual(0,v.eval('NoteWrites'))
        v=fixture();settle(v);v.execute("I:GuildStore().HunterGUID=nil")
        self.assertFalse(v.eval('GRM335.ObservationGate.ValidateForWrite(K)'))

    def test_startup_and_roster_reconcile_are_coalesced_and_cancel_on_guild_change(self):
        v=fixture();v.execute("P.Initialize();GRM335.Emit('ROSTER_UPDATED',3,true);first=P.sharedCacheJob;P.ScheduleSharedCacheReconcile();assert(P.sharedCacheJob==first);Advance(.2);Advance(10.2);FinishJobs();Advance(2);FinishJobs()")
        self.assertEqual(5800,v.eval('P.GetProfile(K).gearScore'))
        v=fixture();v.execute("P.ScheduleSharedCacheReconcile();GRM335.State.guildKey='other';Advance(.2)")
        self.assertIsNone(v.eval('P.GetProfile(K)'));self.assertIsNone(v.eval('P.sharedCacheJob'))

    def test_explicit_public_save_replaces_unmanaged_note_without_enabling_automatic_overwrite(self):
        v=fixture();v.execute("P.SetSpecOverride(K,'MM');P.SetGearScoreOverride(K,5800);r=S.GetGuild().roster[K];r.publicNote='old personal text';Notes.hunter=r.publicNote;assert(P.QueueExplicitPublicNote(K));FinishJobs();Advance(2);FinishJobs()")
        self.assertEqual(1,v.eval('NoteWrites'));self.assertEqual('MM, 5.8k',v.eval('Notes.hunter'))
        self.assertFalse(v.eval('S.GetSettings().profileOverwriteUnmanagedNotes'))

    def test_explicit_public_save_rejects_native_note_race_and_missing_rights(self):
        for mutation in ["Notes.hunter='changed after click'","NativeEditor=false"]:
            with self.subTest(mutation=mutation):
                v=fixture();v.execute("P.SetSpecOverride(K,'MM');P.SetGearScoreOverride(K,5800);S.GetGuild().roster[K].publicNote='before';Notes.hunter='before';assert(P.QueueExplicitPublicNote(K));"+mutation+";FinishJobs();Advance(2);FinishJobs()")
                self.assertEqual(0,v.eval('NoteWrites'))

    def test_automatic_save_still_protects_unrelated_freeform_notes(self):
        v=fixture();v.execute("S.GetGuild().roster[K].publicNote='do not replace my text';Notes.hunter='do not replace my text'")
        settle(v);self.assertEqual(0,v.eval('NoteWrites'))

    def test_automatic_write_updates_supported_partial_owned_note_without_score_guessing(self):
        v=fixture();v.execute("S.GetGuild().roster[K].publicNote='MM/SV, 5.0k';Notes.hunter='MM/SV, 5.0k'")
        settle(v)
        self.assertEqual(1,v.eval('NoteWrites'))
        self.assertEqual('MM/SV, 5.8k',v.eval('Notes.hunter'))
        self.assertEqual(0,v.eval('P.GetProfile(K).offGearScore'))

    def test_partial_and_legacy_profile_syntax_is_managed_without_guessing_ambiguous_scores(self):
        v=fixture();n=v.globals().GRM335.NoteSemantics
        for note,cls in [('BDK/UDK, 6.2k','DEATHKNIGHT'),('Prot/Holy, 5.0k','PALADIN'),('6.4 Ret','PALADIN'),('MM, 5.8k (Eng, JC)','HUNTER')]:
            with self.subTest(note=note):self.assertTrue(n.IsProfileText(note,cls))
        for note in ['my main MM 5.8k','Guild bank','Ret Preen','MM note','MM 5.8k extra']:
            with self.subTest(note=note):self.assertFalse(n.IsProfileText(note,'HUNTER'))
        self.assertEqual(0,n.ScoreForSpec('Prot/Holy, 5.0k','PALADIN','Prot'))
        self.assertEqual(0,n.ScoreForSpec('Prot/Holy, 5.0k','PALADIN','Holy'))

    def test_second_active_cached_build_and_partial_gls_keep_their_own_slots(self):
        v=fixture();v.execute('''
          Shared.activeGroup=2;SaveShared()
          local snapshot=I:Fingerprint(Shared)
          assert(I:SetMetric('HunterGUID','GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
          assert(I:SetMetric('HunterGUID','GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature='saved metric',snapshot=snapshot,partial=true}))
          P.SetSpecOverride(K,'SV');p=P.GetProfile(K);p.gearScore=6200;p.spec='SV';p.gearScoreDetectedAt=Shared.stamp-10;p.specDetectedAt=Shared.stamp-10
          p.activeTalentGroup=1;p.capturedAt=Shared.stamp+10;Advance(20)
        ''')
        settle(v)
        self.assertEqual(6200,v.eval('P.GetProfile(K).gearScore'))
        self.assertEqual('SV',v.eval('P.GetProfile(K).spec'))
        self.assertEqual(5800,v.eval('P.GetProfile(K).offGearScore'))
        self.assertEqual('MM',v.eval('P.GetProfile(K).offSpec'))
        self.assertEqual(1,v.eval('P.GetProfile(K).activeTalentGroup'))
        self.assertEqual(200,v.eval('P.GetProfile(K).offAverageItemLevel'))
        self.assertTrue(v.eval('P.GetStoredGearLensScore(K,2).partial'))
        self.assertIsNone(v.eval('P.GetStoredGearLensScore(K,1)'))

    def test_gls_without_gs_is_saved_without_fabricating_a_gearscore(self):
        v=fixture();v.execute('ElvUI_InspectDataDB.metrics.GearScore.HunterGUID=nil')
        settle(v)
        self.assertEqual(0,v.eval('P.GetProfile(K).gearScore'))
        self.assertEqual(4900,v.eval('P.GetStoredGearLensScore(K,1).value'))
        self.assertEqual('MM',v.eval('Notes.hunter'))

    def test_native_profession_ids_are_consumed_with_original_source_time(self):
        v=fixture()
        v.execute("GRM335.Store.IsSyncEnabled=function()return false end;function GetSpellInfo(id)return ({[4036]='Engineering',[25229]='Jewelcrafting'})[id]end")
        v.execute(inputs()['ElvUI_GRM/Modules/GuildProfiles.lua'].decode('utf-8-sig'))
        v.execute('''
          assert(I:SetProfessions('HunterGUID',{[202]=450,[755]=450},'native profession fixture',true))
          local snapshot=I:Fingerprint(I:GetCharacter('Hunter'))
          assert(I:SetMetric('HunterGUID','GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
          assert(I:SetMetric('HunterGUID','GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature='native metric',snapshot=snapshot,partial=false}))
          sourceStamp=time();Advance(3600)
        ''')
        settle(v)
        self.assertEqual('Engineering',v.eval('P.GetProfile(K).profession1'))
        self.assertEqual('Jewelcrafting',v.eval('P.GetProfile(K).profession2'))
        self.assertEqual(v.eval('sourceStamp'),v.eval('P.GetProfile(K).profession1DetectedAt'))
        self.assertEqual('MM, 5.8k, (Eng, JC)',v.eval('Notes.hunter'))

    def test_peer_reports_never_replace_missing_native_cache_and_pvp_is_not_published(self):
        v=fixture();v.execute("I:GuildStore().HunterGUID=nil;function I:GetReportedProfile()error('peer report promoted into native capture')end")
        self.assertTrue(v.eval('P.ConsumeSharedRecord(K)==false'));self.assertIsNone(v.eval('P.GetProfile(K)'))
        v=fixture();v.execute('function GetItemStats()return {ITEM_MOD_AGILITY_SHORT=100,ITEM_MOD_RESILIENCE_RATING_SHORT=200}end')
        settle(v);self.assertIsNone(v.eval('P.GetProfile(K)'));self.assertEqual(0,v.eval('NoteWrites'))

    def test_batch_provider_error_is_visible_and_a_later_roster_event_recovers(self):
        v=fixture();v.execute('''
          local read=I.GetCharacter;failed=false
          function I:GetCharacter(key)if key=='Hunter'and not failed then failed=true;error('native provider failure')end;return read(self,key)end
          P.ScheduleSharedCacheReconcile();Advance(.2)
          assert(P.sharedCacheJob==nil and not P.sharedCacheReconciledGuild and #InspectErrors==1)
          GRM335.Emit('ROSTER_UPDATED',3,false);Advance(.2);Advance(10.2);FinishJobs()
        ''')
        self.assertEqual(5800,v.eval('P.GetProfile(K).gearScore'))
        self.assertEqual(0,v.eval('NativeInspectRequests'))

    def test_visible_unit_guid_mismatch_cannot_fall_back_to_another_cached_identity(self):
        v=fixture(archive=False)
        v.execute("local guid=UnitGUID;function UnitGUID(unit)if unit=='target'then return 'another-native-guid'end;return guid(unit)end")
        self.assertTrue(v.eval("P.ConsumeSharedRecord(K,'target')==false"))
        self.assertIsNone(v.eval('P.GetProfile(K)'))
        v=fixture();settle(v)
        v.execute('P.GetProfile(K).gearScoreDetectedAt=time()+10')
        self.assertFalse(v.eval('GRM335.ObservationGate.ValidateForWrite(K)'))

    def test_character_menu_uses_explicit_save_without_a_shift_modifier(self):
        from lupa.lua51 import LuaRuntime
        v=LuaRuntime(unpack_returned_tuples=True)
        v.execute((ROOT/'Development/design_popup_fixture.lua').read_text('utf-8'))
        v.execute('''
          GRM335.Profile={};GameTooltip={Hide=function()end};StaticPopupDialogs={};GRM335CharDB={}
          function GetTime()return 100 end;function IsShiftKeyDown()return false end
          local G=GRM335;local P=G.Profile;local S=G.Store;local R=G.Roster
          R.ResolveCharacterKey=function(key)return key end
          R.GetRecord=function()return {key='hunter',name='Hunter',rankName='Member',status='member',online=false}end
          R.CanEdit=function()return false end
          S.GetPersonIdForCharacter=function()return 'person'end;S.GetMainKey=function()return 'hunter'end
          S.GetCharactersForPerson=function()return {'hunter'}end
          P.GetDetails=function()return {publicPreview='MM, 5.8k',officerPreview=''}end
          P.GetIntegrationStatus=function()return {canEditPublicNote=true}end
          P.QueuePublicNote=function()error('UI called conservative background save')end
          P.QueueExplicitPublicNote=function(key)ExplicitKey=key;return true end
        ''')
        v.execute(inputs()['ElvUI_GRM/Modules/UIStyle.lua'].decode('utf-8-sig'))
        open_menu=v.execute(inputs()['ElvUI_GRM/UI.lua'].decode('utf-8-sig')+'\nreturn openCharacterMenu')
        open_menu(None,'hunter')
        v.execute("local row=GRM335.UI.frames.characterMenu.rows[10];assert(row.enabled and type(row.help)=='string');row:Fire('OnClick')")
        self.assertEqual('hunter',v.eval('ExplicitKey'))

if __name__=='__main__':unittest.main(verbosity=2)
