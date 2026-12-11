"""Automatic self capture consumes only a newer optional native witness."""
import unittest
from automatic_self_fixture import fixture, load_main, run


class AutomaticSelfReuseTests(unittest.TestCase):
    def test_newer_self_event_reuses_active_native_sample_and_gear(self):
        for groups in (1, 2):
            with self.subTest(groups=groups):
                v, _ = fixture(groups)
                run(v, "Pulse();assert(Calls.capture-Before.capture==1)")
                self.assertEqual(groups*45, v.eval('Calls.talents-Before.talents'))
                self.assertEqual(34, v.eval('Calls.inventory-Before.inventory'))
                run(v, "Advance(10.1);FinishJobs();Advance(2);FinishJobs()")
                self.assertEqual('MM', v.eval('P.GetProfile(K).spec'))
                if groups == 2:
                    self.assertEqual('SV', v.eval('P.GetProfile(K).offSpec'))
                self.assertEqual(1, v.eval('NoteWrites'))
                self.assertEqual('MM/SV, 5.8k' if groups == 2 else 'MM, 5.8k', v.eval('Notes.hunter'))

    def test_prepared_active_sample_has_exact_native_signature_and_owned_zero_ranks(self):
        v, _ = fixture(2)
        run(v, '''
          local read=GRM335.SpecModel.ReadBuilds
          GRM335.SpecModel.ReadBuilds=function(...)
            local builds,reused=read(...);LastBuilds=builds;return builds,reused
          end
          Pulse();local actual=GRM335.SpecModel.ReadGroup('HUNTER',false,1)
          assert(LastBuilds.samples[1].signature==actual.signature)
          assert(LastBuilds.samples[1].ranks[1]['5:3']==0)
          assert(LastBuilds.samples[1].ranks[1]~=I.player.selfNativeBuild.ranks[1])
          assert(LastBuilds.samples[2].spec=='SV' and LastBuilds.samples[2].complete)
        ''')

    def test_legacy_provider_and_manual_refresh_keep_full_native_reads(self):
        v, _ = fixture(capable=False)
        run(v, 'Pulse()')
        self.assertEqual(90, v.eval('Calls.talents-Before.talents'))
        self.assertEqual(51, v.eval('Calls.inventory-Before.inventory'))
        v, _ = fixture()
        for option in ('manual', 'refresh'):
            with self.subTest(option=option):
                run(v, f"local before=Calls.talents;P.CaptureUnit('player',{{{option}=true}});assert(Calls.talents-before==45)")

    def test_missing_stale_or_malformed_witness_falls_back_to_native(self):
        cases = {
            'absent': 'r.selfNativeBuild=nil',
            'version': 'w.version=2', 'class': "w.class='MAGE'", 'active': 'w.activeGroup=2',
            'map_absent': 'w.ranks=nil', 'tree_absent': 'w.ranks[2]=nil',
            'rank_fraction': "w.ranks[2]['1:1']=4.5", 'rank_bounds': "w.ranks[2]['1:1']=6",
            'rank_nan': "w.ranks[2]['1:1']=0/0", 'coordinate_bounds': "w.ranks[1]['12:1']=0",
            'coordinate_column': "w.ranks[1]['1:5']=0", 'missing_positive': "w.ranks[2]['1:1']=nil",
            'missing_zero': "w.ranks[1]['5:3']=nil", 'wrong_positive': "w.ranks[2]['1:1']=4",
            'point_sum': 'r.points[2]=53', 'positive_junk': "r.ranks=r.ranks..'junk'",
            'positive_duplicate': "r.ranks=r.ranks..r.ranks:match(';([^;]+);')..';'",
            'signature_junk': "w.signature=w.signature..';junk'",
            'signature_index': "w.signature=w.signature:gsub('1:1:5','1:2:5',1)",
            'signature_rank': "w.signature=w.signature:gsub('1:1:5','1:1:4',1)",
            'signature_zeroes': "w.signature=w.signature:gsub('1:1:5','01:1:5',1)",
            'signature_truncated': "w.signature=w.signature:match('^(.*);[^;]+$')",
        }
        for label, change in cases.items():
            with self.subTest(case=label):
                v, _ = fixture()
                run(v, "SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11)")
                run(v, 'local r=I.player;local w=r.selfNativeBuild;' + change)
                run(v, 'ResealMetrics()')
                run(v, 'local before=Calls.talents;Advance(.35);assert(Calls.talents-before==45)')
                self.assertEqual(0, v.eval('#InspectErrors'))

    def test_newest_event_requires_a_newer_successful_live_revision(self):
        for mode in ('no_commit', 'failed_newer_event', 'no_revision', 'archived', 'future', 'old_stamp', 'clock_reversal'):
            with self.subTest(mode=mode):
                v, _ = fixture()
                if mode == 'archived':
                    run(v, 'ReadState="U";local getter=I.GetCharacter;I.GetCharacter=function(self,...)local r=getter(self,...);return r,ReadState end')
                run(v, "SelfEvent('PLAYER_TALENT_UPDATE')")
                if mode == 'no_commit':
                    run(v, 'TalentMissing=true;Advance(.11)')
                else:
                    run(v, 'Advance(.11)')
                    changes = {
                        'failed_newer_event': "SelfEvent('PLAYER_TALENT_UPDATE');TalentMissing=true;Advance(.11)",
                        'no_revision': 'I.player.revision=0',
                        'archived': 'ReadState="C"',
                        'future': 'I.player.stamp=time()+1', 'old_stamp': 'I.player.stamp=time()-31',
                        'clock_reversal': '''local capture=P.CaptureUnit;P.CaptureUnit=function(...)
                          local clock=GetTime;local calls=0;GetTime=function()
                            calls=calls+1;return clock()-(calls==2 and 100 or 0)end
                          local a,b,c=capture(...);GetTime=clock;return a,b,c end''',
                    }
                    run(v, changes[mode])
                    run(v, 'ResealMetrics()')
                run(v, 'BeforeFallbackInventory=Calls.inventory;local before=Calls.talents;Advance(.46);assert(Calls.talents-before>=45)')
                if mode == 'archived':
                    # State C must reject before any speculative prepared work.
                    self.assertEqual(34, v.eval('Calls.inventory-BeforeFallbackInventory'))
                self.assertEqual(0, v.eval('NoteWrites'))

    def test_owner_getter_identity_and_guild_context_changes_disable_reuse(self):
        cases = {
            'owner': 'local other={};for k,v in pairs(I)do other[k]=v end;ElvUI[1].InspectData=other',
            'getter': 'local old=I.GetCharacter;I.GetCharacter=function(...)return old(...)end',
            'capability': 'I.selfNativeBuildVersion=nil',
            'generation': 'GRM335.State.contextGeneration=(GRM335.State.contextGeneration or 0)+1',
            'class': "local old=UnitClass;UnitClass=function(unit)if unit=='player'then return 'Mage','MAGE'end;return old(unit)end",
            'guid': "local old=UnitGUID;UnitGUID=function(unit)if unit=='player'then return 'Replacement'end;return old(unit)end",
        }
        for label, change in cases.items():
            with self.subTest(case=label):
                v, _ = fixture()
                run(v, "SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11);" + change)
                run(v, 'local before=Calls.talents;Advance(.35);assert(Calls.talents-before==45)')
                self.assertEqual(0, v.eval('#InspectErrors'))

    def test_skill_and_unknown_events_and_non_event_captures_are_native(self):
        for event in ('SKILL_LINES_CHANGED', 'UNKNOWN_EVENT'):
            with self.subTest(event=event):
                v, _ = fixture()
                v.globals().TestEvent = event
                run(v, 'P.OnPlayerProfileChanged(TestEvent);local before=Calls.talents;Advance(.46);assert(Calls.talents-before==45)')
        v, _ = fixture()
        run(v, "local before=Calls.talents;P.CaptureUnit('player',{manual=false});assert(Calls.talents-before==45)")

    def test_public_score_reader_keeps_three_returns_two_arguments_and_hook_fallback(self):
        v, _ = fixture()
        run(v, '''
          assert(select('#',P.ReadNativeGearScore('Hunter','player'))==3)
          assert(P.InstallNativeScoreInput==nil)
          local reader=P.ReadNativeGearScore;HookCalls=0
          P.ReadNativeGearScore=function(...)
            assert(select('#',...)==2);HookCalls=HookCalls+1
            local score,level,source=reader(...);return score,level,source,I.player
          end
          Pulse();assert(HookCalls==1 and Calls.talents-Before.talents==90)
        ''')

    def test_missing_metrics_model_or_observation_override_reverts_natively(self):
        cases = {
            'GS': "local get=I.GetMetric;I.GetMetric=function(self,id,key)if key~='GearScore'then return get(self,id,key)end end;Lens.LegacyCharacterScore=function()end",
            'GLS': "local get=I.GetMetric;I.GetMetric=function(self,id,key)if key~='GearLensScore'then return get(self,id,key)end end;Lens.CharacterScore=function()return nil end",
            'GLS_model': 'Lens.characterFormulaVersion=Lens.characterFormulaVersion+1;Lens.CharacterScore=function()return nil end',
            'observation_override': 'local old=P.AddGearLensObservation;P.AddGearLensObservation=function(...)return old(...)end',
            'native_equipment': "local old=GetInventoryItemLink;GetInventoryItemLink=function(unit,slot)if slot==1 then return nil end;return old(unit,slot)end",
        }
        for label, change in cases.items():
            with self.subTest(case=label):
                v, _ = fixture()
                run(v, "SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11);" + change)
                run(v, 'local before=Calls.talents;Advance(.35);assert(Calls.talents-before==45)')
                self.assertEqual(0, v.eval('NoteWrites'))

    def test_coalesced_burst_reuses_only_latest_commit_and_keeps_one_capture(self):
        v, _ = fixture(2)
        run(v, '''
          local before=Calls.capture
          for i=1,20 do SelfEvent('PLAYER_TALENT_UPDATE')end
          Advance(.11);local talents=Calls.talents;Advance(.35)
          assert(Calls.capture-before==1 and Calls.talents-talents==45)
          assert(Gate.states[K].candidate and not Gate.states[K].transition)
        ''')

    def test_scope_finally_restores_on_error_and_nested_capture_has_no_marker(self):
        v, _ = fixture()
        run(v, '''
          local capture=P.CaptureUnit;local token={};local once=true
          local report=GRM335.Error;local errors={};GRM335.Error=function(err)errors[#errors+1]=err end
          P.CaptureUnit=function(unit,options)
            if once then once=false;error(token,0)end
            return capture(unit,options)
          end
          SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11)
          Advance(.35);assert(#errors==1 and errors[1]==token);GRM335.Error=report
          local before=Calls.talents;P.CaptureUnit('player',{refresh=true});assert(Calls.talents-before==45)
          local reader=P.ReadNativeGearScore;local nested=false
          P.ReadNativeGearScore=function(...)
            if not nested then
              nested=true;local n=Calls.talents
              P.CaptureUnit('player',{manual=true});assert(Calls.talents-n==45)
            end
            return reader(...)
          end
          P.captureByKey[K]=nil;Pulse();assert(nested and #InspectErrors==0)
        ''')

    def test_mid_sample_generation_change_forces_bounded_full_native_fallback(self):
        v, _ = fixture(2)
        run(v, '''
          SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11)
          local read=GetTalentInfo;local changed=false
          GetTalentInfo=function(...)
            if not changed then changed=true;GRM335.State.contextGeneration=1 end
            return read(...)
          end
          local captures,talents=Calls.capture,Calls.talents;Advance(.35)
          assert(changed and Calls.capture-captures==2 and Calls.talents-talents==135)
          assert(Gate.states[K].candidate and #InspectErrors==0)
        ''')

    def test_prewrite_uses_native_changes_and_does_not_inherit_automatic_scope(self):
        v, _ = fixture()
        run(v, '''
          Pulse();TalentShift=true;local before=Calls.talents
          Advance(10.1);FinishJobs();Advance(2);FinishJobs()
          assert(Calls.talents>before and NoteWrites==0)
          assert(Gate.states[K].transition and not Gate.states[K].candidate)
          assert(#InspectErrors==0)
        ''')

    def test_main_login_dispatch_keeps_initial_capture_and_native_note_timing(self):
        for groups in (1, 2):
            with self.subTest(groups=groups):
                v, files = fixture(groups)
                load_main(v, files)
                run(v, '''
                  assert(MainBoundaries.sync==1 and MainBoundaries.ui==1 and P.initialized)
                  Pulse();assert(Calls.capture-Before.capture==1)
                  local captures=Calls.capture
                  for i=1,40 do Advance(.05)end
                  assert(Calls.capture==captures+1)
                  for i=1,220 do Advance(.05)end
                  assert(NoteWrites==1 and P.GetProfile(K).gearScore==5800)
                  assert(WriteTimes[1]>=10 and WriteTimes[1]<15 and #InspectErrors==0)
                  assert(MainBoundaries.sync==1 and MainBoundaries.ui==1)
                ''')

    def test_module_prepared_classification_matches_native_for_all_classes_and_feral_roles(self):
        v, _ = fixture()
        run(v, '''
          local M=GRM335.SpecModel
          for class in pairs(M.Trees)do
            local r=Copy(I.player);r.class=class;r.selfNativeBuild.class=class
            local builds,reused=M.ReadBuilds(class,false,r)
            local native=M.ReadGroup(class,false,1);local sample=builds.samples[1]
            assert(reused and sample.spec==native.spec and sample.index==native.index)
            assert(sample.confidence==native.confidence and sample.signature==native.signature)
            assert(GRM335.Json.Encode(sample.ranks)==GRM335.Json.Encode(native.ranks))
          end
          UnitClass=function()return 'Druid','DRUID'end
          GetNumTalents=function()return 33 end
          for _,role in ipairs({'Bear','Cat','Feral'})do
            local function nativeRank(tab,index)
              local row,column=math.floor((index-1)/3)+1,(index-1)%3+1
              local rank=tab==2 and index<=10 and 5 or 0
              if tab==2 and ((row==8 and column==1 and role~='Cat')or(row==6 and column==1 and role~='Cat')
                or(row==8 and column==3 and role~='Bear'))then rank=2 end
              return rank
            end
            GetTalentInfo=function(tab,index)
              return 'Talent',nil,math.floor((index-1)/3)+1,(index-1)%3+1,nativeRank(tab,index)
            end
            GetTalentTabInfo=function(tab)
              local points=0;for i=1,33 do points=points+nativeRank(tab,i)end
              return ({'Balance','Feral Combat','Restoration'})[tab],nil,points
            end
            local r=assert(I:Read('player',false))
            local builds,reused=M.ReadBuilds('DRUID',false,r);local native=M.ReadGroup('DRUID',false,1)
            assert(reused and builds.samples[1].spec==role and builds.samples[1].spec==native.spec)
            assert(builds.samples[1].confidence==native.confidence and builds.samples[1].signature==native.signature)
          end
        ''')

    def test_reentrant_event_probe_cannot_replace_the_newer_marker(self):
        v, _ = fixture()
        run(v, '''
          local getter=I.GetCharacter;local once=true
          I.GetCharacter=function(...)
            if once then once=false;P.OnPlayerProfileChanged('PLAYER_TALENT_UPDATE')end
            return getter(...)
          end
          Pulse();assert(Calls.capture-Before.capture==1 and Calls.talents-Before.talents==45)
          assert(Gate.states[K].candidate and #InspectErrors==0)
        ''')

    def test_old_provider_graph_is_collectible_after_event_scope_and_replacement(self):
        v, _ = fixture()
        run(v, '''
          SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11)
          Weak=setmetatable({I.player,I.player.selfNativeBuild},{__mode='v'})
          Advance(.35);SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11);Advance(.35)
          collectgarbage('collect');collectgarbage('collect')
          assert(next(Weak)==nil and #InspectErrors==0)
        ''')

    def test_native_group_discriminators_and_inspect_cannot_use_prepared_sample(self):
        cases = {
            'changed_active': 'ActiveGroup=2',
            'invalid_count': 'GetNumTalentGroups=function()return 3 end',
            'invalid_active': 'GetActiveTalentGroup=function()return 1.5 end',
            'incomplete': 'I.player.talentsComplete=false',
        }
        for label, change in cases.items():
            with self.subTest(case=label):
                v, _ = fixture(2)
                run(v, 'local r=I.player;' + change + ";local before=Calls.talents;local b,reused=GRM335.SpecModel.ReadBuilds('HUNTER',false,r);assert(not reused and Calls.talents-before==90)")
        v, _ = fixture()
        run(v, "local before=Calls.talents;local b,reused=GRM335.SpecModel.ReadBuilds('HUNTER',true,I.player);assert(not reused and Calls.talents-before==45)")

    def test_equipment_event_may_share_immutable_witness_but_requires_new_parent(self):
        v, _ = fixture()
        run(v, '''
          local previous=I.player;local witness=previous.selfNativeBuild
          Pulse('PLAYER_EQUIPMENT_CHANGED')
          assert(I.player~=previous and I.player.revision>previous.revision and I.player.selfNativeBuild==witness)
          assert(Calls.talents-Before.talents==0 and Calls.inventory-Before.inventory==51)
          assert(Gate.states[K].candidate and #InspectErrors==0)
        ''')

    def test_score_hook_replaced_during_preflight_is_called_and_uses_native_fallback(self):
        v, _ = fixture()
        run(v, '''
          SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11)
          local inventory=GetInventoryItemLink;local reader=P.ReadNativeGearScore;local once=true;local hooks=0
          GetInventoryItemLink=function(...)
            if once then once=false;P.ReadNativeGearScore=function(...)
              hooks=hooks+1;assert(select('#',...)==2);return reader(...)end end
            return inventory(...)
          end
          local before=Calls.talents;Advance(.35)
          assert(hooks==1 and Calls.talents-before==45 and #InspectErrors==0)
        ''')

    def test_native_guild_cancel_releases_pending_automatic_capture(self):
        v, files = fixture()
        run(v, 'StaticPopupDialogs={}')
        v.execute(files['ElvUI_GRM/Modules/GuildContext.lua'].decode('utf-8-sig'))
        run(v, '''
          SelfEvent('PLAYER_TALENT_UPDATE');Advance(.11)
          local before=Calls.capture;GRM335.GuildContext.CancelPending();Advance(.35)
          assert(Calls.capture==before and not P.playerCaptureHandle and next(Gate.states)==nil)
          assert(NoteWrites==0 and #InspectErrors==0)
        ''')

    def test_callback_options_are_collectible_after_success_and_error(self):
        for fail in (False, True):
            with self.subTest(error=fail):
                v, _ = fixture()
                v.globals().FailCapture = fail
                run(v, '''
                  local capture=P.CaptureUnit;local errors={}
                  GRM335.Error=function(err)errors[#errors+1]=err end
                  P.CaptureUnit=function(unit,options)
                    WeakOptions=setmetatable({options},{__mode='v'})
                    if FailCapture then error('expected error',0)end
                    return capture(unit,options)
                  end
                  Pulse();collectgarbage('collect');collectgarbage('collect')
                  assert(next(WeakOptions)==nil)
                  assert(#errors==(FailCapture and 1 or 0))
                ''')

    def test_login_initial_capture_without_self_event_keeps_full_native_body(self):
        v, files = fixture(2)
        load_main(v, files)
        run(v, '''
          local captures,talents=Calls.capture,Calls.talents
          for i=1,46 do Advance(.05)end
          assert(Calls.capture-captures==1 and Calls.talents-talents==90)
          assert(#InspectErrors==0)
        ''')


if __name__ == '__main__':
    unittest.main()
