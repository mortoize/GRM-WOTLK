"""Actual player chain; optional ABI1 trace model for the locked legacy peer.

With an actual ABI1 provider (GRM_SHARED_TEST_PEERS), no adapter is installed.
The portable legacy-peer adapter traces calls already made by the real Read;
it models only the unpublished optional ABI, not queue/commit/metric behavior.
"""
from player_chain_fixture import fixture as player_fixture, run


def fixture(groups=1, capable=True):
    v, files = player_fixture(groups)
    v.globals().Capable = capable
    run(v, '''
      TraceCapabilityModel=false
      if Capable and I.selfNativeBuildVersion~=1 then
        TraceCapabilityModel=true;I.selfNativeBuildVersion=1
        local read=I.Read
        function I:Read(unit,inspect,...)
          local getter=GetTalentInfo;local parts,ranks={},{{},{},{}}
          GetTalentInfo=function(tab,index,...)
            local function pack(...)return {n=select('#',...),...}end
            local values=pack(getter(tab,index,...))
            if values[1] and values[3] and values[4] and values[5] then
              ranks[tab][values[3]..':'..values[4]]=values[5]
              parts[#parts+1]=tab..':'..index..':'..values[5]
            end
            return unpack(values,1,values.n)
          end
          local previous=self.player
          local ok,r=pcall(read,self,unit,inspect,...)
          GetTalentInfo=getter
          if not ok then error(r,0)end
          if r and not inspect and unit=='player' then
            if #parts>0 then
              r.selfNativeBuild={version=1,class=r.class,activeGroup=r.activeGroup,
                signature=table.concat(parts,';'),ranks=ranks}
            elseif previous then r.selfNativeBuild=previous.selfNativeBuild end
          end
          return r
        end
      elseif not Capable then I.selfNativeBuildVersion=nil end
      -- Finish initial actual producer refresh before the event being tested.
      I:QueueSelfRefresh('talents')
      Advance(.11)
      function ResealMetrics()
        local r=I.player;local signature,snapshot=Lens:CharacterScoreSignature(r)
        I.preparingMetrics=true
        assert(I:SetMetric('player','GearScore',{version=1,value=5800,profile='HUNTER',signature='GearScoreLite-3x04',snapshot=snapshot}))
        assert(I:SetMetric('player','GearLensScore',{version=Lens.characterFormulaVersion,value=4900,profile='MM',signature=signature,snapshot=snapshot}))
        I.preparingMetrics=nil
      end
      function Pulse(event)
        Before={talents=Calls.talents,inventory=Calls.inventory,capture=Calls.capture}
        SelfEvent(event or 'PLAYER_TALENT_UPDATE');Advance(.11);Advance(.35)
      end
    ''')
    return v, files


def load_main(v, files):
    """Real Main/Profile/Store/permissions/requests/view/membership lifecycle.

    Sync transport and presentation initialization are unrelated host boundaries;
    neither is replaced in the self producer, capture or note-write chain.
    """
    v.execute(files['ElvUI_GRM/Modules/Membership.lua'].decode('utf-8-sig'))
    run(v, '''
      MainBoundaries={sync=0,ui=0}
      GRM335.Sync={Initialize=function()MainBoundaries.sync=MainBoundaries.sync+1 end}
      GRM335.UI={InitializeLightweight=function()MainBoundaries.ui=MainBoundaries.ui+1 end,
        TryAttachGuildButton=function()end}
    ''')
    v.execute(files['ElvUI_GRM/Main.lua'].decode('utf-8-sig'))
    run(v, '''
      MainFrame=Frames[#Frames]
      function SelfEvent(event)
        MainFrame.scripts.OnEvent(MainFrame,event)
        I.worker.scripts.OnEvent(I.worker,event)
      end
      MainFrame.scripts.OnEvent(MainFrame,'PLAYER_LOGIN')
    ''')
