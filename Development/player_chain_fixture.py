"""Complete self read/metric/listener/automatic capture chain with native hosts."""
import os
from pathlib import Path
from lupa.lua51 import LuaError
from test_shared_cache_notes import inputs
from integration_contracts import cached_profile_vm

def run(v,code):
    try:return v.execute(code)
    except LuaError as e:
        if 'assertion failed!' in str(e):raise AssertionError(str(e))from e
        raise

def fixture(groups=1):
    files=dict(inputs());override=os.environ.get('GRM_PLAYER_TEST_SOURCE')
    if override:
        for name in ['Modules/ObservationGate.lua','Modules/SpecModel.lua','Modules/ProfileScores.lua','Profile.lua']:
            p=Path(override)/Path(name).name
            if p.is_file():files['ElvUI_GRM/'+name]=p.read_bytes()
    v=cached_profile_vm(files)
    v.execute(files['ElvUI_GRM/Modules/SharedProfiles.lua'].decode('utf-8-sig'))
    v.globals().GroupCount=groups
    v.execute('''
      P=GRM335.Profile;Gate=GRM335.ObservationGate;K='icecrown:hunter'
      UnitGUID=function(unit)if unit=='player'or unit=='Hunter'then return 'HunterGUID' elseif unit=='Officer'then return 'OfficerGUID'end end
      Me='Hunter';I.last=nil;I.player=nil;I.group=nil;ActiveGroup=1
      function hooksecurefunc()end
      Calls={read=0,capture=0,inventory=0,talents=0,provider=0};WriteTimes={};ClockStart=GetTime()
      local write=GuildRosterSetPublicNote
      GuildRosterSetPublicNote=function(...)WriteTimes[#WriteTimes+1]=GetTime()-ClockStart;return write(...)end
      local inventory=GetInventoryItemLink
      GetInventoryItemLink=function(...)Calls.inventory=Calls.inventory+1;return inventory(...)end
      function GetNumTalentGroups()return GroupCount end
      function GetActiveTalentGroup()return ActiveGroup end
      function GetTalentTabInfo(tab,inspect,pet,group)
        local points=(group or ActiveGroup)==2 and not TwinBuilds and {7,10,54}or{7,54,10}
        return ({'Beast Mastery','Marksmanship','Survival'})[tab],nil,points[tab]
      end
      function GetTalentInfo(tab,index,inspect,pet,group)
        Calls.talents=Calls.talents+1
        if TalentMissing and tab==2 and index==1 then return nil end
        local points=(group or ActiveGroup)==2 and not TwinBuilds and {7,10,54}or{7,54,10}
        local rank=math.min(5,math.max(0,points[tab]-(index-1)*5))
        if TalentShift and (group or ActiveGroup)==1 and tab==2 then
          if index==1 then rank=rank-1 elseif index==12 then rank=rank+1 end
        end
        return 'Talent'..tab..':'..index,nil,math.floor((index-1)/3)+1,(index-1)%3+1,rank
      end
      local stats=GetItemStats
      GetItemStats=function(...)if CasterGear then return {ITEM_MOD_INTELLECT_SHORT=100,ITEM_MOD_SPELL_POWER_SHORT=100}end;return stats(...)end
      local read=I.Read;I.Read=function(self,...)Calls.read=Calls.read+1;return read(self,...)end
      local capture=P.CaptureUnit
      P.CaptureUnit=function(...)Calls.capture=Calls.capture+1;return capture(...)end
      local owner={}
      I:RegisterMetricProvider(owner,function(_,event,id)
        Calls.provider=Calls.provider+1
        local r=I:GetCharacter(id);local signature,snapshot=Lens:CharacterScoreSignature(r)
        assert(I:SetMetric(id,'GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
        assert(I:SetMetric(id,'GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature=signature,snapshot=snapshot}))
      end)
      I:Initialize()
      function SelfEvent(event)
        P.OnPlayerProfileChanged(event)
        I.worker.scripts.OnEvent(I.worker,event)
      end
      function FinishJobs()for i=1,20 do Advance(.2)end end
      function SettleNative()
        Advance(.11);Advance(.35);Advance(10.1);FinishJobs();Advance(2);FinishJobs()
      end
    ''')
    return v,files
