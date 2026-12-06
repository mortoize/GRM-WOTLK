"""Local provider commits invalidate only the refreshed personal-data domain."""
from pathlib import Path
import os,unittest,zipfile
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[2]/'Source/ElvUI_GRM'
class ProviderUpdateTests(unittest.TestCase):
    def test_deferred_provider_commit_refreshes_own_domain_once_without_network_work(self):
        l=LuaRuntime(unpack_returned_tuples=True)
        l.execute('''GRM335={Enabled=true,Util={},Emit=function(...)Events[#Events+1]={...}end};Events={}
          function UnitName()return 'Owner'end;function GetRealmName()return 'Realm'end
          function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
          function provider()return {registrations=0,RegisterMessage=function(s,n,f)
            s.registrations=s.registrations+1;s.callback=f;assert(n=='MORTOIZE_DATASTORE_UPDATED')end}end
          DataStore_Inventory=provider();DataStore_Stats=provider();DataStore_Achievements=provider()
        ''')
        archive=os.environ.get('GRM_TEST_ARCHIVE')
        if archive:
            with zipfile.ZipFile(archive)as z:s=z.read('ElvUI_GRM/Modules/PersonalData.lua').decode('utf-8-sig')
        else:s=(ROOT/'Modules/PersonalData.lua').read_text('utf-8-sig')
        l.execute(s);l.execute('''P=GRM335.Personal
          for n=1,20 do P:WatchProviderUpdates()end
          assert(DataStore_Inventory.registrations==1 and DataStore_Stats.registrations==1 and #Events==0)
          DataStore_Inventory.callback('MORTOIZE_DATASTORE_UPDATED','Inventory')
          assert(#Events==1 and Events[1][1]=='PERSONAL_UPDATED' and Events[1][3]=='Default.Realm.Owner')
          assert(Events[1][4]==false and Events[1][5]=='Inventory')
          DataStore_Stats.callback('MORTOIZE_DATASTORE_UPDATED','Stats')
          DataStore_Achievements.callback('MORTOIZE_DATASTORE_UPDATED','Achievements')
          assert(#Events==3 and Events[2][5]=='Stats' and Events[3][5]=='Achievements')''')
if __name__=='__main__':unittest.main()
