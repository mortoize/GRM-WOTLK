"""Own score persistence with real InspectData and complete GRM TOC loading."""
from pathlib import Path
import argparse
import hashlib
import json
import runpy
import zipfile
from tempfile import TemporaryDirectory

HERE=Path(__file__).parent
COLD=runpy.run_path(str(HERE/'test_cold_start.py'))
REPO=HERE.parents[1]
SOURCE=REPO/'Source/ElvUI_GRM'
INSPECT=REPO.parent/'ElvUI_InspectData/Source/ElvUI_InspectData/Core.lua'

def boot(source):
    vm=COLD['setup']()
    vm.execute(INSPECT.read_text(encoding='utf-8-sig'))
    # Compatibility is the unchanged GearLens consumer method, not a local formula.
    vm.execute("ElvUI[1].GearLens.byID={ENH={class='SHAMAN'},RESTOSH={class='SHAMAN'},BEAR={class='DRUID'},FIRE={class='MAGE'}};ElvUI[1].GearLens.characterFormulaVersion=5")
    code=(REPO.parent/'ElvUI_GearLens/Source/ElvUI_GearLens/CharacterScore.lua').read_text(encoding='utf-8-sig')
    vm.eval('function(s,a) return assert(loadstring(s))("GearLens",a) end')(code,vm.globals().ElvUI[1].GearLens)
    for name in (source/'ElvUI_GRM.toc').read_text(encoding='utf-8-sig').splitlines():
        if name.endswith('.lua'):vm.execute((source/name.replace('\\','/')).read_text(encoding='utf-8-sig'),name=name)
    return vm

def run(source):
    v=boot(source)
    count=v.execute((HERE/'personal_scores_tests.lua').read_text(encoding='utf-8-sig'))
    saved=v.globals().RELOADED_PERSONAL
    fresh=boot(source);fresh.globals().SAVED_PERSONAL=saved
    fresh.execute("GRM335PersonalDB=GRM335.Json.Decode(SAVED_PERSONAL); local c=GRM335.Personal:DB().characters['Default.Icecrown.Casylia']; local gs,gls,g=GRM335.PersonalScores:Get(c);assert(g==2 and gs.value==5700 and gls.value==5400 and gls.profile=='RESTOSH'); local one,two=GRM335.PersonalScores:Get(c,1);assert(one.value==6100 and two.value==5900 and two.partial)")
    return count+2

def main():
    p=argparse.ArgumentParser();p.add_argument('--package',type=Path);args=p.parse_args()
    baseline=REPO/'Package/ElvUI_GRM_v2.5.1_RC2.zip'
    with TemporaryDirectory() as temp:
        with zipfile.ZipFile(baseline) as z:z.extractall(temp)
        old=boot(Path(temp)/'ElvUI_GRM')
        old.execute("GRM335.Store.Initialize();GRM335.Personal:Login();local c={key='Default.Lordaeron.Archived',name='Archived',realm='Lordaeron',account='Default',class='MAGE',guid='Player-Archived',lastLogin=T.epoch,generation=1};GRM335PersonalDB.characters[c.key]=c;GRM335DB.guilds['lordaeron:old']={realm='Lordaeron',profiles={['lordaeron:archived']={classFile='MAGE',activeTalentGroup=1,capturedAt=T.epoch,gearScore=5200,gearScoreDetectedAt=T.epoch,gearLensScore=5000,gearLensMeta='4;FIRE;'..T.epoch..';123;1'}},roster={}};assert(GRM335.PersonalWorkspaceModels:Score(c)==nil)")
    result={'passed':True,'date':'2026-12-02','source_checks':run(SOURCE),'baseline_other_realm_missing_score_reproduced':True,
        'baseline_sha256':hashlib.sha256(baseline.read_bytes()).hexdigest(),'live_client_tested':False}
    if args.package:
        with TemporaryDirectory() as temp:
            with zipfile.ZipFile(args.package) as z:z.extractall(temp)
            result['package_checks']=run(Path(temp)/'ElvUI_GRM')
        result['package_sha256']=hashlib.sha256(args.package.read_bytes()).hexdigest()
    out=HERE.parent/'PersonalScores_20261202';out.mkdir(exist_ok=True)
    (out/'RESULTS.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print(json.dumps(result,indent=2))

if __name__=='__main__':main()
