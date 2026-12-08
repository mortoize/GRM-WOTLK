"""Actual Util/Roster scheduling; native guild state and Scan body are explicit fixtures."""
from pathlib import Path
import os,unittest,zipfile
from lupa.lua51 import LuaRuntime,LuaError

def source(leaf):
    archive=os.environ.get('GRM_NOTE_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read('ElvUI_GRM/'+leaf).decode('utf-8-sig')
    return (Path(__file__).resolve().parent.parent/'Source/ElvUI_GRM'/leaf).read_text(encoding='utf-8-sig')

class VM:
    def __init__(self):
        self.v=LuaRuntime(unpack_returned_tuples=True)
        self.v.execute('''Now=100;Frames={};Refreshes=0;ServerRequests=0;Errors={};NativeRank=1;NativeGuild='Fixture Guild'
          GRM335={Enabled=true,Modules={},State={},Store={RefreshGuildContext=function()
            Refreshes=Refreshes+1;CurrentGuild=NativeGuild;return NativeGuild and{}or nil end},Error=function(e)Errors[#Errors+1]=tostring(e)end}
          function GetTime()return Now end
          function GetGuildInfo()return NativeGuild end
          function GuildRoster()
            ServerRequests=ServerRequests+1
            if FailNextServerRequest then FailNextServerRequest=false;error('fixture-native-failure')end
            if OnServerRequest then local call=OnServerRequest;OnServerRequest=nil;call()end
          end
          function CreateFrame(_,name)
            local f={shown=false,scripts={}}
            function f:Show()self.shown=true end
            function f:Hide()self.shown=false end
            function f:SetScript(name,callback)self.scripts[name]=callback end
            Frames[name]=f;return f
          end
        ''')
        self.v.execute(source('Util.lua'),name='@actual_Util.lua')
        self.v.execute(source('Roster.lua'),name='@actual_Roster.lua')
        self.v.execute('''local roster=GRM335.Roster;roster.monitorEnabled=true
          SettledJobs=0;AfterCalls=0;ScanCalls={};RequestCalls={}
          local request=roster.RequestScan
          roster.RequestScan=function(delay,reason)
            RequestCalls[#RequestCalls+1]={at=Now,reason=reason}
            return request(delay,reason)
          end
          local after=GRM335.Util.After
          GRM335.Util.After=function(delay,callback)
            AfterCalls=AfterCalls+1
            if delay>0.08 and delay<2 then SettledJobs=SettledJobs+1 end
            return after(delay,callback)
          end
          roster.Scan=function(reason)
            ScanCalls[#ScanCalls+1]={at=Now,reason=reason,rank=NativeRank,guild=NativeGuild}
            if FailNextScan then FailNextScan=false;error('fixture-scan-failure')end
          end
          function AdvanceTo(target)
            assert(target>=Now)
            while Now<target do
              Now=math.min(target,Now+.05)
              local f=Frames.GRM335TimerFrame
              if f.shown then f.scripts.OnUpdate(f,.05)end
            end
          end
          function SettledScans()
            local out={}
            for _,row in ipairs(ScanCalls)do
              if row.reason:find('-settled',1,true)then out[#out+1]=row end
            end
            return out
          end
          function SettledRequests()
            local out={}
            for _,row in ipairs(RequestCalls)do
              if row.reason and row.reason:find('-settled',1,true)then out[#out+1]=row end
            end
            return out
          end
        ''')

    def run(self,s):
        try:return self.v.execute(s)
        except LuaError as e:
            if 'assertion failed!'in str(e):raise AssertionError(str(e))from e
            raise

class SettledCoalescingTests(unittest.TestCase):
    def test_164_same_time_notifications_keep_two_scans_with_one_settled_job(self):
        vm=VM();vm.run('''for i=1,164 do GRM335.Roster.NotifyGuildContextChanged('player-guild-update')end
          assert(Refreshes==164 and #ScanCalls==0 and ServerRequests==1)
          assert(SettledJobs==1 and AfterCalls==2)
          AdvanceTo(102)
          assert(#ScanCalls==2 and #Errors==0 and ServerRequests==2)
          assert(ScanCalls[1].reason=='player-guild-update')
          assert(ScanCalls[2].reason=='player-guild-update-settled')
          assert(ScanCalls[2].at>=101.68 and ScanCalls[2].at<=101.8)
          assert(not Frames.GRM335TimerFrame.shown)
        ''')

    def test_first_and_final_checks_observe_later_propagated_guild_rank(self):
        vm=VM();vm.run('''GRM335.Roster.NotifyGuildContextChanged('entering-world')
          AdvanceTo(101.3);GRM335.Roster.NotifyGuildContextChanged('later-guild-change')
          AdvanceTo(102.7);NativeRank=4;AdvanceTo(103.2)
          local rows=SettledScans()
          assert(#rows==2 and rows[1].at<=101.8 and rows[1].rank==1)
          assert(rows[2].at>=102.98 and rows[2].at<=103.1 and rows[2].rank==4)
          assert(rows[2].reason=='later-guild-change-settled' and #Errors==0)
          assert(SettledJobs==2 and Refreshes==2)
        ''')

    def test_continuous_notifications_cannot_starve_first_or_final_refresh(self):
        vm=VM();vm.run('''for i=0,60 do
            AdvanceTo(100+i*.1);GRM335.Roster.NotifyGuildContextChanged('continuous')
          end
          NativeRank=7;AdvanceTo(108)
          local rows=SettledRequests()
          assert(#rows>=4 and rows[1].at<=101.8)
          for i=2,#rows do assert(rows[i].at-rows[i-1].at<=1.85)end
          local scans=SettledScans()
          assert(scans[#scans].at>=107.68 and scans[#scans].at<=107.85)
          assert(scans[#scans].rank==7 and Refreshes==61 and #Errors==0)
          assert(#rows<=6)
        ''')

    def test_stop_then_restart_preserves_later_check_without_disabled_scan(self):
        vm=VM();vm.run('''GRM335.Roster.NotifyGuildContextChanged('first')
          AdvanceTo(100.9);GRM335.Roster.NotifyGuildContextChanged('later')
          GRM335.Roster.StopMonitoring();AdvanceTo(101.8)
          assert(#SettledScans()==0)
          GRM335.Roster.StartMonitoring();AdvanceTo(103)
          local rows=SettledScans();assert(#rows==1)
          assert(rows[1].at>=102.58 and rows[1].at<=102.75 and rows[1].reason=='later-settled')
          assert(#Errors==0)
        ''')

    def test_merged_request_failure_retains_the_original_next_request_fallback(self):
        for copies in [1,164]:
            with self.subTest(copies=copies):
                vm=VM();vm.v.globals().Copies=copies
                vm.run('''for i=1,Copies do GRM335.Roster.NotifyGuildContextChanged('failure')end
                  AdvanceTo(100.2);FailNextServerRequest=true;AdvanceTo(102)
                  assert(#Errors==1 and Errors[1]:find('fixture-native-failure',1,true))
                  assert(#ScanCalls==(Copies==1 and 1 or 2))
                  assert(not GRM335.Roster.scanPending)
                ''')

    def test_asynchronous_scan_error_does_not_stick_pending_state(self):
        vm=VM();vm.run('''GRM335.Roster.NotifyGuildContextChanged('first')
          AdvanceTo(101.5);FailNextScan=true;AdvanceTo(101.9)
          assert(#Errors==1 and not GRM335.Roster.scanPending)
          NativeRank=6;GRM335.Roster.NotifyGuildContextChanged('recovery');AdvanceTo(104)
          assert(#Errors==1 and ScanCalls[#ScanCalls].rank==6)
          assert(ScanCalls[#ScanCalls].reason=='recovery-settled' and not GRM335.Roster.scanPending)
        ''')

    def test_reentrant_server_notification_keeps_its_final_refresh(self):
        vm=VM();vm.run('''GRM335.Roster.NotifyGuildContextChanged('first');AdvanceTo(100.2)
          OnServerRequest=function()
            GRM335.Roster.NotifyGuildContextChanged('reentrant')
          end
          AdvanceTo(103);NativeRank=8;AdvanceTo(104)
          local rows=SettledScans()
          assert(#rows>=2 and rows[#rows].at>=103.28)
          assert(rows[#rows].rank==8 and rows[#rows].reason=='reentrant-settled')
          assert(#Errors==0 and not GRM335.Roster.scanPending and SettledJobs<=3)
        ''')

    def test_default_reason_missing_server_api_and_disabled_monitor_remain_safe(self):
        vm=VM();vm.run('''GuildRoster=nil;GRM335.Roster.NotifyGuildContextChanged()
          AdvanceTo(102)
          assert(#ScanCalls==2 and ScanCalls[2].reason=='guild-context-settled')
          assert(ServerRequests==0 and #Errors==0)
          GRM335.Roster.NotifyGuildContextChanged('disabled');GRM335.Roster.StopMonitoring()
          AdvanceTo(104)
          assert(#ScanCalls==3 and #Errors==0 and not Frames.GRM335TimerFrame.shown)
        ''')

    def test_optional_monitor_counts_actual_jobs_and_stays_idle_when_disabled(self):
        for mode in ['active','disabled','partial']:
            with self.subTest(mode=mode):
                vm=VM();vm.v.globals().Mode=mode
                vm.run('''Begins=0;Finishes=0;local token={}
                  MortoizeStabilityMonitor={running=Mode~='disabled'}
                  if Mode~='partial'then
                    function MortoizeStabilityMonitor:Begin(name)
                      assert(name=='GRM.context-settled');Begins=Begins+1;return token
                    end
                    function MortoizeStabilityMonitor:Finish(value)
                      assert(rawequal(value,token));Finishes=Finishes+1
                    end
                  end
                  for i=1,164 do GRM335.Roster.NotifyGuildContextChanged('monitor')end
                  AdvanceTo(102)
                  assert(#ScanCalls==2 and #Errors==0)
                  assert(Begins==(Mode=='active' and 1 or 0)and Finishes==Begins)
                ''')

    def test_leave_and_join_contexts_remain_immediate_with_final_fresh_rank(self):
        vm=VM();vm.run('''GRM335.Roster.NotifyGuildContextChanged('guild-a')
          assert(CurrentGuild=='Fixture Guild')
          AdvanceTo(100.4);NativeGuild=nil;GRM335.Roster.NotifyGuildContextChanged('left')
          assert(CurrentGuild==nil);AdvanceTo(100.6)
          assert(ScanCalls[#ScanCalls].guild==nil)
          AdvanceTo(100.9);NativeGuild='Guild B';GRM335.Roster.NotifyGuildContextChanged('joined')
          assert(CurrentGuild=='Guild B');AdvanceTo(101.1)
          assert(ScanCalls[#ScanCalls].guild=='Guild B')
          AdvanceTo(102.4);NativeRank=4;AdvanceTo(103)
          local last=ScanCalls[#ScanCalls]
          assert(last.guild=='Guild B' and last.rank==4 and last.reason=='joined-settled')
          assert(last.at>=102.58 and last.at<=102.75 and Refreshes==3 and #Errors==0)
        ''')

if __name__=='__main__':unittest.main()
