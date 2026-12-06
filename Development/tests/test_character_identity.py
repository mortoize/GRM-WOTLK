"""Actual public identity API must remain a small, fresh, read-only projection."""
from pathlib import Path
import runpy,sys
HERE=Path(__file__).resolve().parent
cold=runpy.run_path(str(HERE/'test_cold_start.py'))
if len(sys.argv)>1:cold['boot'].__globals__['SRC']=Path(sys.argv[1])
v,errors,_=cold['boot']();assert not errors,errors
count=v.execute('''
local n=0;local function check(v,m)n=n+1;assert(v,m)end
local G=GRM335;G.Store.Initialize();local guild=G.Store.GetGuild()
local key=G.Util.CharacterKey('IdentityFixture',GetRealmName())
G.Store.EnsureBootstrapCharacter(key,'IdentityFixture')
local before=G.Json.Encode(guild)
local oldCopy=G.Util.DeepCopy
G.Util.DeepCopy=function()error('identity must not deep-copy person details')end
local identity=GRM335_API.GetCharacterIdentity(key)
G.Util.DeepCopy=oldCopy
check(identity and identity.personId==G.Store.GetPersonIdForCharacter(key),'exact person identity')
check(identity.mainKey==key and identity.guildKey==guild.key,'exact main and guild scope')
check(identity.revision==guild.cacheRevision,'current revision')
local fields=0;for k,value in pairs(identity)do fields=fields+1;check(type(value)~='table','no nested private/person data')end
check(fields==4,'only four scalar fields')
check(G.Json.Encode(guild)==before,'reading identity does not change guild persistence')
identity.mainKey='mutated';check(GRM335_API.GetCharacterIdentity(key).mainKey==key,'result is a fresh projection')
local person=guild.persons[identity.personId]
person.fields.main.v='missing@realm'
check(GRM335_API.GetCharacterIdentity(key).mainKey==nil,'unlinked main is not trusted')
person.fields.main.v=key;person.deleted={v=true}
check(GRM335_API.GetCharacterIdentity(key)==nil,'deleted person is not trusted')
person.deleted=nil;guild.links[key].d=true
check(GRM335_API.GetCharacterIdentity(key)==nil,'deleted link is not trusted')
return n
''')
print('Public GRM character identity: '+str(count)+' checks passed')
