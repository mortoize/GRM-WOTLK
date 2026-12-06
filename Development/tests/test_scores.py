from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "ui_work" / "test_deps"))
from lupa.lua51 import LuaRuntime

lua = LuaRuntime(unpack_returned_tuples=True)
load = lua.eval("function(s,n) return assert(loadstring(s,'@'..n))() end")
load((ROOT.parent / "ElvUI_GearLens/Development/tests/wow335_mock.lua").read_text(encoding="utf-8"), "mock")
load((Path(__file__).parent / "scores_mock.lua").read_text(encoding="utf-8"), "scores-mock")
for name in ["Util.lua", "Json.lua", "Modules/SpecModel.lua", "Profile.lua",
             "Modules/ObservationGate.lua", "Modules/ProfileScores.lua", "Modules/DataView.lua",
             "Modules/Requests.lua", "Sync.lua"]:
    load((ROOT / "Source/ElvUI_GRM" / name).read_text(encoding="utf-8-sig"), name)
count = load((Path(__file__).parent / "scores_tests.lua").read_text(encoding="utf-8"), "score-tests")
for line in (ROOT / "Source/ElvUI_GRM/ElvUI_GRM.toc").read_text(encoding="utf-8").splitlines():
    if line.endswith(".lua"):
        lua.eval("function(s,n) assert(loadstring(s,'@'..n)) end")(
            (ROOT / "Source/ElvUI_GRM" / line.replace(chr(92), "/")).read_text(encoding="utf-8-sig"), line)
print(f"GRM scores, persistence, self-reports and protocol-2 compatibility: {count} assertions passed")
extra_kib = lua.eval("""function()
    local P,V=GRM335.Profile,GRM335.DataView
    local template=GRM335.Util.DeepCopy(P.GetProfile(T.key))
    for field in pairs(P.GearLensFields) do template[field]=nil end
    template.gearFingerprint="local gear one";template.offGearFingerprint="local gear two"
    template.talentFingerprint="local build one";template.offTalentFingerprint="local build two"
    local profiles,public={},{}
    for index=1,1000 do
        profiles[index]=GRM335.Util.DeepCopy(template)
        public[index]=V.ProfileProjection(profiles[index])
    end
    collectgarbage("collect")
    local baseline=collectgarbage("count")
    for index,profile in ipairs(profiles) do
        profile.gearLensScore=6000+index;profile.gearLensMeta="3;ARCANE;1800000000;"..index..";0"
        profile.offGearLensScore=5000+index;profile.offGearLensMeta="3;FIRE;1800000000;"..(index+1000)..";0"
        profile.scoreDataVersion=1
        public[index]=V.ProfileProjection(profile)
    end
    collectgarbage("collect")
    return collectgarbage("count")-baseline
end""")()
assert extra_kib < 512, f"GLS metadata memory grew unexpectedly: {extra_kib:.1f} KiB"
print(f"Additional Lua memory for 1000 two-build profiles and synchronized views: {extra_kib:.1f} KiB")
