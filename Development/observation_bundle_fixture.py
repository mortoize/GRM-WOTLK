"""Actual archive producer/consumer; explicit API1 model only for a legacy peer.

OBSERVATION_PROVIDER_TEST_SOURCE or GRM_SHARED_TEST_PEERS may select the actual
new provider. The portable legacy model calculates no scores: it binds real
stored metrics to one real GetCharacter/ReadMetric input.
"""
import os
from pathlib import Path
from integration_contracts import cached_profile_vm
from test_shared_cache_notes import inputs
from player_chain_fixture import run


def fixture(capable=True):
    files=dict(inputs())
    provider=os.environ.get('OBSERVATION_PROVIDER_TEST_SOURCE')
    if provider:files['ElvUI_InspectData/Core.lua']=(Path(provider)/'Core.lua').read_bytes()
    override=os.environ.get('GRM_SCORE_TEST_SOURCE')
    if override:files['ElvUI_GRM/Modules/SharedProfiles.lua']=(Path(override)/'SharedProfiles.lua').read_bytes()
    v=cached_profile_vm(files)
    v.globals().Capable=capable
    run(v,"""
      BundleCapabilityModel=false
      if Capable and I.observationBundleVersion~=1 then
        BundleCapabilityModel=true;I.observationBundleVersion=1
        local native=I.GetScores
        function I:GetObservation(key,accept,context)
          if accept~=nil and type(accept)~='function'then return nil,'M',nil end
          local r,state=self:GetCharacter(key)
          if type(r)~='table'or(state~='C'and state~='U')then return nil,state,nil end
          if accept and not accept(r,state,context)then return r,state,nil end
          if self.GetScores~=native and type(self.GetScores)=='function'then local b=self:GetScores(r.guid);return r,state,b end
          local fp=self:Fingerprint(r);local gs,gls
          if self.GetScores==native then
            gs=self:ReadMetric(r,state,'GearScore',fp);gls=self:ReadMetric(r,state,'GearLensScore',fp)
          elseif type(self.GetMetric)=='function'then gs=self:GetMetric(r.guid,'GearScore');gls=self:GetMetric(r.guid,'GearLensScore')
          else return r,state,nil end
          return r,state,{gs=gs and gs.value,gls=gls and gls.value,gearScore=gs,gearLensScore=gls,
            snapshot=fp,stamp=r.stamp,activeGroup=r.activeGroup}
        end
      elseif not Capable then I.observationBundleVersion=nil end
    """)
    v.execute(files['ElvUI_GRM/Modules/SharedProfiles.lua'].decode('utf-8-sig'))
    run(v,"""
      P=GRM335.Profile;Gate=GRM335.ObservationGate;S=GRM335.Store;K='icecrown:hunter'
      I.last=nil;I.player=nil;I.group={members={}}
      function UnitGUID(unit)if unit=='player'or unit=='Officer'then return 'OfficerGUID'end end
      function GetInventoryItemLink()error('archive intake read native gear')end
      function GetTalentInfo()error('archive intake read native talents')end
      function Lens:CharacterScore()error('archive intake calculated GLS')end
      Reads={character=0,decode=0,fingerprint=0,metric=0,bundle=0};Observations={}
      for method,counter in pairs({GetCharacter='character',Decode='decode',Fingerprint='fingerprint',GetMetric='metric',GetObservation='bundle'})do
        local original=I[method]
        if original then I[method]=function(self,...)Reads[counter]=Reads[counter]+1;return original(self,...)end end
      end
      local observe=Gate.Observe
      Gate.Observe=function(key,unit,class,builds,gear,gs,average,patch,source,options)
        Observations[#Observations+1]={key=key,class=class,builds=builds,gear=gear,gs=gs,average=average,
          patch=patch,source=source,options=options}
        return observe(key,unit,class,builds,gear,gs,average,patch,source,options)
      end
      function FinishJobs()for i=1,20 do Advance(.2)end end
    """)
    return v,files
