"""Exercise the maintained archive writer without running release side effects."""
from pathlib import Path
from io import BytesIO
import ast
import hashlib
import json
import os
import uuid
import subprocess
import sys
import zipfile

REPO = Path(__file__).resolve().parents[2]
DEV = REPO / 'Development'
ROOT = REPO.parent.parent
OUT = Path(os.environ.get('WOTLK_TEST_OUTPUT', str(DEV/'TestOutput'))) / 'PackagePolicy' / uuid.uuid4().hex
OUT.mkdir(parents=True, exist_ok=True)
sys.path.insert(0, str(DEV))
from package_policy import validate_grm_payload

source = DEV / 'package_personal_workspace.py'
text = source.read_text('utf-8-sig')
function = next(n for n in ast.parse(text).body if isinstance(n, ast.FunctionDef) and n.name == 'makezip')
scope = {'BytesIO': BytesIO, 'zipfile': zipfile, 'validate_grm_payload': validate_grm_payload,
         'sha': lambda b: hashlib.sha256(b).hexdigest()}
exec(compile(ast.Module(body=[function], type_ignores=[]), str(source), 'exec'), scope)
files = {'ElvUI_GRM/' + p.relative_to(REPO / 'Source/ElvUI_GRM').as_posix(): p.read_bytes()
         for p in (REPO / 'Source/ElvUI_GRM').rglob('*') if p.is_file()}
service = ROOT / 'Development/ElvUI_InspectData/Source'
service_before = {p.relative_to(service).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
                  for p in service.rglob('*') if p.is_file()}
checks = 0
assert validate_grm_payload(files)
standalone = scope['makezip'](OUT / 'standalone.zip', files)
checks += 1
for name in ['ElvUI_InspectData/Core.lua', 'elvui_inspectdata/Core.lua',
             'ElvUI_GRM/ElvUI_InspectData/Core.lua', 'ElvUI_GRM/Service/ElvUI_InspectData/Core.lua',
             'ElvUI_GRM/../ElvUI_InspectData/Core.lua', 'Other/Other.toc']:
    payload = dict(files, **{name: b'-- invalid dependency copy'})
    target = OUT / ('rejected_' + str(checks) + '.zip')
    try:
        scope['makezip'](target, payload)
    except ValueError:
        pass
    else:
        raise AssertionError('Combined payload was accepted: ' + name)
    assert not target.exists(), 'Rejected payload must never be written'
    checks += 1

with zipfile.ZipFile(ROOT / 'ElvUI_GRM/Package/GRM_2.5.0_beta3_InspectData_bundle.zip') as z:
    old_files = {n: z.read(n) for n in z.namelist() if not n.endswith('/')}
try:
    validate_grm_payload(old_files)
except ValueError:
    old_bundle_rejected = True
else:
    raise AssertionError('The existing unwanted bundle was not rejected')
checks += 1
with zipfile.ZipFile(ROOT / 'ElvUI_GRM/Package/ElvUI_GRM_v2.5.0_beta3.zip') as z:
    assert validate_grm_payload({n: z.read(n) for n in z.namelist() if not n.endswith('/')})
checks += 1
assert 'InspectData_bundle' not in text and "inspect=ROOT/" not in text
checks += 1
for name in ['package_personal_beta.py', 'package_personal_beta2.py',
             'package_personal_complete.py', 'package_startup_roster_beta2.py']:
    tree = ast.parse((DEV / name).read_text('utf-8-sig'))
    nodes = tree.body
    if isinstance(nodes[0], ast.Expr) and isinstance(nodes[0].value, ast.Constant):
        nodes = nodes[1:]
    assert isinstance(nodes[0], ast.Raise), 'Historical builder can still mutate source'
    completed = subprocess.run([sys.executable, '-B', str(DEV / name)], capture_output=True, text=True)
    assert completed.returncode != 0 and 'ship separately' in completed.stderr
    checks += 1
toc = files['ElvUI_GRM/ElvUI_GRM.toc'].decode('utf-8-sig')
assert '## Dependencies: ElvUI, ElvUI_InspectData, ElvUI_GearLens' in toc
assert service_before == {p.relative_to(service).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
                          for p in service.rglob('*') if p.is_file()}
checks += 1
report = {'passed': True, 'checks': checks, 'original_bundle_rejected': old_bundle_rejected,
          'current_standalone_verified': True, 'actual_archive_writer_executed': True,
          'inspectdata_source_unchanged': True, 'historical_builders_stopped_before_side_effects': 4,
          'source_archive': standalone, 'runtime_changed': False, 'live_client': False}
(OUT / 'RESULTS.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
print(json.dumps(report))
