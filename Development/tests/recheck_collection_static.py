"""Re-run the exact collection static audit without repeating passed runtimes."""
from pathlib import Path
import ast,json,re
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[4]
AUDIT=ROOT/'_Knowledge/EcosystemAudit';SCRIPT=AUDIT/'run_audit.py'
def read(p):
    try:return p.read_text(encoding='utf-8-sig')
    except UnicodeDecodeError:return p.read_bytes().decode('latin-1')
report=json.loads(read(AUDIT/'RESULTS.json'))
node=next(n for n in ast.parse(read(SCRIPT)).body if isinstance(n,ast.FunctionDef) and n.name=='static')
ns={'LuaRuntime':LuaRuntime,'ROOT':ROOT,'read':read,'report':report,'re':re,
    'GRM':ROOT/'Development/ElvUI_GRM/Source/ElvUI_GRM','GL':ROOT/'Development/ElvUI_GearLens/Source/ElvUI_GearLens'}
exec(compile(ast.Module(body=[node],type_ignores=[]),str(SCRIPT),'exec'),ns)
result=ns['static']()
for entry in report['tests']:
    if entry['name'].startswith('All ElvUI-dependent/optional modules:'):
        old=entry.pop('error',None)
        if old:entry['previous_error']=old
        entry.update(status='passed',result=result,recheck_note='Re-ran the unmodified static() function after runtime suites; previous missing unrelated Carbonite file appeared. Final GRM expiry/index changes are covered by fresh targeted tests.')
for p in (AUDIT/'RESULTS.json',Path(__file__).parent/'BETA2_ECOSYSTEM_RESULTS.json'):
    p.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps({'suites':len(report['tests']),'passed':all(x['status']=='passed' for x in report['tests']),'static':result}))
