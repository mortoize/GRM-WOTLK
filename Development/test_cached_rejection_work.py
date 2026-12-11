"""Cached rejection timers, actual producer/listener wake and transient recovery."""
import os,unittest
from pathlib import Path
from lupa.lua51 import LuaError
from test_shared_cache_notes import inputs
from integration_contracts import cached_profile_vm

def run(v,code):
    try:return v.execute(code)
    except LuaError as e:
        if 'assertion failed!' in str(e):raise AssertionError(str(e))from e
        raise

def fixture():
    files=dict(inputs());override=os.environ.get('GRM_GATE_TEST_SOURCE')
    if override:files['ElvUI_GRM/Modules/ObservationGate.lua']=(Path(override)/'ObservationGate.lua').read_bytes()
    v=cached_profile_vm(files)
    v.execute(files['ElvUI_GRM/Modules/SharedProfiles.lua'].decode('utf-8-sig'))
    v.execute('''
      P=GRM335.Profile;S=GRM335.Store;Gate=GRM335.ObservationGate;K='icecrown:hunter'
      I.last=nil;I.player=nil;I.group={members={}};Mode='good'
      local guid=UnitGUID
      function UnitGUID(unit)if unit=='player'or unit=='Officer'then return guid('player')end end
      function GetInventoryItemLink()error('archive intake read native equipment')end
      function GetTalentInfo()error('archive intake read native talents')end
      Calls={character=0,decode=0,fingerprint=0,info=0,stats=0}
      for method,counter in pairs({GetCharacter='character',Decode='decode',Fingerprint='fingerprint'})do
        local f=I[method];I[method]=function(self,...)Calls[counter]=Calls[counter]+1;return f(self,...)end
      end
      local info=GetItemInfo
      GetItemInfo=function(link)
        Calls.info=Calls.info+1
        if Mode=='info_nil'then return nil end
        return info(link)
      end
      GetItemStats=function(link)
        Calls.stats=Calls.stats+1
        local actual=Calls.stats%2==1
        if Mode:sub(1,8)=='partial_'then
          if Calls.stats==1 then
            if Mode=='partial_actual_throw'then error('one item stats pending')end
            if Mode=='partial_actual_nil'then return nil end
            return 'pending'
          end
          return {ITEM_MOD_INTELLECT_SHORT=100,ITEM_MOD_SPELL_POWER_SHORT=100}
        end
        if Mode=='actual_throw'and actual then error('item stats cache pending')end
        if Mode=='actual_nil'and actual then return nil end
        if Mode=='actual_invalid'and actual then return 'pending'end
        if Mode=='base_throw'and not actual then error('base stats pending')end
        if Mode=='base_nil'and not actual then return nil end
        if Mode=='empty'then return {}end
        if Mode=='pvp'then return {ITEM_MOD_RESILIENCE_RATING_SHORT=1,ITEM_MOD_AGILITY_SHORT=100}end
        if Mode=='mismatch'then return {ITEM_MOD_INTELLECT_SHORT=100,ITEM_MOD_SPELL_POWER_SHORT=100}end
        if Mode=='pvp_boundary'then
          local slot=tonumber(link:match('item:(%d+)'))-10000
          local index=slot-(slot>4 and 1 or 0)-(slot>17 and 1 or 0)
          return {ITEM_MOD_AGILITY_SHORT=100,ITEM_MOD_RESILIENCE_RATING_SHORT=index<=PvpItems and 1 or 0}
        end
        return {ITEM_MOD_AGILITY_SHORT=100,ITEM_MOD_STRENGTH_SHORT=10}
      end
      function FinishJobs()for i=1,20 do Advance(.2)end end
      function PublishNewNative()
        local originalGUID=UnitGUID
        UnitGUID=function(unit)if unit=='producer'then return 'HunterGUID'end;return originalGUID(unit)end
        local owner={};PipelineCalls=0
        I:RegisterMetricProvider(owner,function(_,event,id)
          assert(event=='UPDATE'and id=='HunterGUID'and I.preparingMetrics)
          PipelineCalls=PipelineCalls+1;I.last=nil
          local r=assert(I:GetCharacter(id));local snapshot=I:Fingerprint(r)
          assert(I:SetMetric(id,'GearScore',{version=1,value=5900,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
          assert(I:SetMetric(id,'GearLensScore',{version=Lens.characterFormulaVersion,value=5000,profile='MM',signature='native fixture',snapshot=snapshot,partial=false}))
        end)
        local fresh=Copy(Shared);fresh.stamp=time();fresh.activeGroup=NextGroup or fresh.activeGroup;FreshStamp=fresh.stamp
        I:Commit('producer',fresh);UnitGUID=originalGUID;I:UnregisterMetricProvider(owner)
      end
    ''')
    return v,files

class CachedRejectionWorkTests(unittest.TestCase):
    def test_cached_pvp_and_build_mismatch_do_not_repeat_archive_work(self):
        for mode,delay in [('pvp',30.1),('mismatch',10.1)]:
            with self.subTest(rejection=mode):
                v,_=fixture();v.globals().Mode=mode
                run(v,"assert(P.ConsumeSharedRecord(K));Reason=Gate.Status(K);assert(Reason~=''and Gate.states[K].handle==nil)")
                before=dict(v.globals().Calls.items())
                for _ in range(6):run(v,'Advance('+str(delay)+')')
                self.assertEqual(before,dict(v.globals().Calls.items()))
                one_read=v.eval("I.observationBundleVersion==1 and type(I.GetObservation)=='function'and type(I.GetScores)=='function'")
                self.assertEqual((1 if one_read else 2,1 if one_read else 2,2,16,32),tuple(before[k]for k in ['character','decode','fingerprint','info','stats']))
                run(v,"assert(Gate.Status(K)==Reason and P.GetProfile(K)==nil and NoteWrites==0 and NativeInspectRequests==0)")

    def test_rejected_cached_snapshot_preserves_existing_pve_profile_and_native_note(self):
        v,_=fixture();run(v,"assert(P.ConsumeSharedRecord(K));Advance(10.1);FinishJobs();Advance(2);FinishJobs();assert(NoteWrites==1)")
        run(v,"Before=GRM335.Json.Encode(P.GetProfile(K));BeforeNote=Notes.hunter;Mode='pvp';assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].handle==nil)")
        for _ in range(6):run(v,'Advance(30.1)')
        run(v,"assert(GRM335.Json.Encode(P.GetProfile(K))==Before and Notes.hunter==BeforeNote and NoteWrites==1)")

    def test_new_native_commit_metric_pipeline_wakes_parked_snapshot_and_retains_stamp(self):
        for mode in ('pvp','mismatch'):
            with self.subTest(rejection=mode):
                v,_=fixture();v.globals().Mode=mode
                run(v,"assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].handle==nil);Advance(31);Mode='good';PublishNewNative()")
                run(v,"assert(PipelineCalls==1 and Gate.states[K].candidate and Gate.states[K].handle and not P.GetProfile(K))")
                run(v,"Advance(10.1);FinishJobs();Advance(2);FinishJobs();assert(P.GetProfile(K).gearScore==5900)")
                run(v,"assert(P.GetProfile(K).gearScoreDetectedAt==FreshStamp and P.GetProfile(K).capturedAt==FreshStamp)")
                run(v,"assert(NoteWrites==1 and Notes.hunter=='MM, 5.9k'and NativeInspectRequests==0 and #InspectErrors==0)")

    def test_new_active_build_wakes_parked_snapshot_and_preserves_inactive_profile(self):
        v,_=fixture()
        run(v,"""
          S.GetSettings().profileAutoUpdatePublicNote=false
          P.SetSpecOverride(K,'SV');local p=P.GetProfile(K)
          p.spec='SV';p.gearScore=6200;p.activeTalentGroup=1
          p.specDetectedAt=Shared.stamp-10;p.gearScoreDetectedAt=Shared.stamp-10;p.capturedAt=Shared.stamp-10
          Mode='mismatch';assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].handle==nil)
          Mode='good';NextGroup=2;Advance(31);PublishNewNative()
          assert(Gate.states[K].candidate and Gate.states[K].handle and P.GetProfile(K).offGearScore==0)
          Advance(10.1);FinishJobs();p=P.GetProfile(K)
          assert(p.gearScore==6200 and p.spec=='SV'and p.offGearScore==5900 and p.offSpec=='MM')
          assert(p.activeTalentGroup==2 and p.offGearScoreDetectedAt==FreshStamp and p.gearScoreDetectedAt==Shared.stamp-10)
          assert(NoteWrites==0 and NativeInspectRequests==0 and #InspectErrors==0)
        """)

    def test_metric_and_profession_events_wake_same_snapshot_without_bypassing_two_samples(self):
        for event in ('metric','profession'):
            with self.subTest(event=event):
                v,_=fixture();run(v,"Mode='mismatch';assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].handle==nil);Mode='good'")
                if event=='metric':run(v,"assert(I:SetMetric('HunterGUID','GearScore',{version=1,value=5801,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=I:Fingerprint(Shared)}))")
                else:run(v,"""
                  local owner={}
                  I:RegisterMetricProvider(owner,function(_,kind,id)
                    assert(kind=='PROFESSIONS'and I.preparingMetrics)
                    local r=I:GetCharacter(id);local snapshot=I:Fingerprint(r)
                    assert(I:SetMetric(id,'GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
                    assert(I:SetMetric(id,'GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature='native fixture',snapshot=snapshot}))
                  end)
                  assert(I:SetProfessions('HunterGUID',{[202]=450},'native-fixture'));I:UnregisterMetricProvider(owner)
                """)
                run(v,"assert(Gate.states[K].candidate and Gate.states[K].handle and not P.GetProfile(K));Advance(9.9);assert(not P.GetProfile(K));Advance(.2);FinishJobs()")
                run(v,"assert(P.GetProfile(K).gearScoreDetectedAt==Shared.stamp and NativeInspectRequests==0 and #InspectErrors==0)")

    def test_pending_cached_and_native_timers_are_cancelled_when_cached_input_is_rejected(self):
        for origin in ('cached','native'):
            for mode in ('pvp','mismatch'):
                with self.subTest(origin=origin,rejection=mode):
                    v,_=fixture()
                    if origin=='cached':run(v,'assert(P.ConsumeSharedRecord(K))')
                    else:run(v,"local r=I:GetCharacter('Hunter');local b=GRM335.SpecModel.ReadSharedBuilds(r);local g=Gate.ReadGear(nil,r);Gate.Observe(K,'player',r.class,b,g,5800,200,{},'native',{})")
                    run(v,'OldHandle=assert(Gate.states[K].handle)');v.globals().Mode=mode
                    run(v,"assert(P.ConsumeSharedRecord(K));assert(OldHandle.cancelled and Gate.states[K].handle==nil)")
                    before=dict(v.globals().Calls.items());run(v,'Advance(100)')
                    self.assertEqual(before,dict(v.globals().Calls.items()))
                    run(v,'assert(not P.GetProfile(K)and NoteWrites==0)')

    def test_transient_item_cache_and_stat_failures_retry_and_recover_without_a_producer_event(self):
        for mode in ('info_nil','actual_throw','actual_nil','actual_invalid','base_throw','base_nil','empty','partial_actual_throw','partial_actual_nil','partial_actual_invalid'):
            with self.subTest(transient=mode):
                v,_=fixture();v.globals().Mode=mode
                run(v,"assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].handle and not P.GetProfile(K));Mode='good'")
                run(v,"Advance(10.1);assert(Gate.states[K].candidate and not P.GetProfile(K));Advance(10.1);FinishJobs()")
                run(v,"assert(P.GetProfile(K).gearScore==5800 and P.GetProfile(K).gearScoreDetectedAt==Shared.stamp)")
                run(v,"assert(NativeInspectRequests==0 and #InspectErrors==0)")

    def test_actual_stat_failure_is_distinguished_when_base_stats_are_valid(self):
        for mode in ('actual_throw','actual_nil','actual_invalid'):
            with self.subTest(actual_stats=mode):
                v,_=fixture();v.globals().Mode=mode
                run(v,"local r=I:GetCharacter('Hunter');local g=Gate.ReadGear(nil,r);assert(g.complete and g.pvpKnown and not g.statsComplete and next(g.stats)==nil)")
                run(v,"assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].handle and Gate.Status(K)=='Waiting for gear matching the new talent build')")

    def test_empty_stats_and_temporary_gear_stay_retryable(self):
        for temporary in (False,True):
            with self.subTest(temporary=temporary):
                v,_=fixture();v.globals().Temporary=temporary
                run(v,"""
                  Mode=Temporary and 'good'or'empty'
                  local r=I:GetCharacter('Hunter');local b=GRM335.SpecModel.ReadSharedBuilds(r);local g=Gate.ReadGear(nil,r)
                  g.temporary=Temporary
                  Gate.Observe(K,nil,r.class,b,g,5800,200,{},'InspectData cache',{cached={guid=r.guid,snapshot=I:Fingerprint(r)}})
                  assert(Gate.states[K].handle and not P.GetProfile(K))
                  Mode='good';Advance(10.1);assert(Gate.states[K].candidate and not P.GetProfile(K));Advance(10.1);FinishJobs()
                  assert(P.GetProfile(K).gearScore==5800 and #InspectErrors==0)
                """)

    def test_live_native_pvp_and_mismatch_keep_actual_sample_retry(self):
        for mode,delay in [('pvp',30.1),('mismatch',10.1)]:
            with self.subTest(rejection=mode):
                v,_=fixture();v.globals().Mode=mode;v.globals().Delay=delay
                run(v,"""
                  local r=I:GetCharacter('Hunter');local b=GRM335.SpecModel.ReadSharedBuilds(r);local g=Gate.ReadGear(nil,r)
                  Gate.Observe(K,'player',r.class,b,g,5800,200,{},'native',{manual=true})
                  assert(Gate.states[K].handle and not Gate.states[K].cached)
                  NativeSamples=0;P.CaptureUnit=function(unit,options)
                    assert(unit=='player'and options.refresh and options.manual);NativeSamples=NativeSamples+1
                  end
                  Advance(Delay);assert(NativeSamples==1 and not P.GetProfile(K)and NoteWrites==0)
                """)

    def test_pvp_threshold_before_at_and_after_half_preserves_acceptance(self):
        for count in (7,8,9):
            with self.subTest(pvp_items=count):
                v,_=fixture();v.globals().PvpItems=count
                run(v,"Mode='pvp_boundary';assert(P.ConsumeSharedRecord(K));local st=Gate.states[K];assert((st.handle==nil)==(PvpItems==9))")
                if count<9:
                    run(v,"Advance(10.1);FinishJobs();assert(P.GetProfile(K).gearScore==5800)")
                else:run(v,"Advance(60);assert(not P.GetProfile(K)and NoteWrites==0)")

    def test_write_revalidation_reads_current_input_and_stops_previously_stable_note(self):
        v,_=fixture();run(v,"assert(P.ConsumeSharedRecord(K));Advance(10.1);FinishJobs();Advance(2);FinishJobs();assert(Gate.ValidateForWrite(K))")
        run(v,"Mode='pvp';assert(not Gate.ValidateForWrite(K));assert(Gate.states[K].handle==nil and Gate.states[K].stableDigest==nil)")
        run(v,"Mode='good';assert(not Gate.ValidateForWrite(K));assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].handle and not Gate.ValidateForWrite(K))")
        run(v,"Advance(10.1);FinishJobs();assert(Gate.ValidateForWrite(K)and NoteWrites==1)")

    def test_reset_and_actual_guild_cancellation_release_pending_and_parked_state(self):
        for mode in ('good','pvp','mismatch'):
            with self.subTest(state=mode):
                v,files=fixture();v.globals().Mode=mode
                run(v,"assert(P.ConsumeSharedRecord(K));Prior=Gate.states[K];PriorHandle=Prior.handle")
                run(v,'StaticPopupDialogs={};CANCEL="Cancel"')
                run(v,files['ElvUI_GRM/Modules/GuildContext.lua'].decode('utf-8-sig'))
                run(v,"GRM335.GuildContext.CancelPending();assert(next(Gate.states)==nil and(not PriorHandle or PriorHandle.cancelled));Advance(100)")
                run(v,"assert(not P.GetProfile(K)and NoteWrites==0);Mode='good';assert(P.ConsumeSharedRecord(K));Advance(10.1);FinishJobs();assert(P.GetProfile(K).gearScore==5800)")

    def test_missing_partner_and_disabled_capture_wait_then_native_event_recovers(self):
        for missing in ('partner','capture'):
            with self.subTest(unavailable=missing):
                v,_=fixture();run(v,"Mode='pvp';assert(P.ConsumeSharedRecord(K));assert(Gate.states[K].handle==nil);Mode='good'")
                if missing=='partner':run(v,"local p=ElvUI[1].InspectData;ElvUI[1].InspectData=nil;assert(not P.ConsumeSharedRecord(K));ElvUI[1].InspectData=p")
                else:run(v,"S.GetSettings().profileCaptureEnabled=false;assert(not P.ConsumeSharedRecord(K));S.GetSettings().profileCaptureEnabled=true")
                run(v,"I:Emit('UPDATE','HunterGUID');assert(Gate.states[K].candidate and Gate.states[K].handle);Advance(10.1);FinishJobs();assert(P.GetProfile(K).gearScore==5800 and #InspectErrors==0)")

if __name__=='__main__':unittest.main(verbosity=2)
