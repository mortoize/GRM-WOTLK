"""B03: real workspace/native collector bodies with controlled native inputs."""
import os
from pathlib import Path
import unittest
import zipfile

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


def source(name):
    archive = os.environ.get("GRM_PERSONAL_TEST_ARCHIVE")
    if archive:
        with zipfile.ZipFile(archive) as z:
            return z.read("ElvUI_GRM/Modules/" + name).decode("utf-8-sig")
    return (ROOT / "Source/ElvUI_GRM/Modules" / name).read_text(encoding="utf-8-sig")


class PersonalWorkKeyTests(unittest.TestCase):
    def vm(self):
        vm = LuaRuntime(unpack_returned_tuples=True)
        vm.execute('''ElvUI={{}};Invalidations=0;InboxReads=0
          GRM335={Enabled=true,Personal={},PersonalUI={},PersonalWorkspaceModels={},Style={},
            PersonalViews={},PersonalIndex={},PersonalPanels={chapters={}},On=function()end}
          function CreateFrame()return{scripts={},RegisterEvent=function()end,Hide=function()end,
            SetScript=function(self,k,v)self.scripts[k]=v end}end
          function time()return 1000 end
          Character={key='Default.Realm.Self',extra={incoming={}}};Inbox={}
          local P=GRM335.Personal
          P.Get=function()return Character end;P.SelfKey=function()return 'Default.Realm.Self'end
          P.DB=function()return{settings={mailBody=false}}end
          P.Invalidate=function(_,key)assert(key=='Default.Realm.Self');Invalidations=Invalidations+1 end
          function GetInboxNumItems()InboxReads=InboxReads+1;return #Inbox,#Inbox end
          function GetInboxHeaderInfo(i)local m=Inbox[i]
            return nil,'mail_icon',m.sender,m.subject,m.money or 0,m.cod or 0,1,#m.attachments,true,false,false
          end
          function GetInboxItem(i,slot)local a=Inbox[i].attachments[slot]
            if a then return a.name or 'Item','item_icon',a.count end
          end
          function GetInboxItemLink(i,slot)local a=Inbox[i].attachments[slot];return a and a.link end
          function mail(subject,id,count,expires)
            return {sender='Sender',subject=subject,money=0,cod=0,expires=expires,
              attachments={{link='item:100:0',count=count or 1}},fixtureID=id}
          end''')
        vm.execute(source("PersonalNative.lua"))
        vm.execute(source("PersonalWorkspace.lua"))
        vm.execute('''U=GRM335.PersonalUI;N=GRM335.PersonalNative;N.mailOpen=true
          ConcatCalls=0;NumberCalls=0;local concat,number=table.concat,tonumber
          table.concat=function(...)ConcatCalls=ConcatCalls+1;return concat(...)end
          tonumber=function(...)NumberCalls=NumberCalls+1;return number(...)end''')
        return vm

    def test_sort_tie_keys_are_built_at_most_once_per_row(self):
        vm = self.vm()
        vm.execute('''view={rows={}};for i=64,1,-1 do
          view.rows[#view.rows+1]={id=i,cells={'same',string.format('row%03d',i)}}end
          U:SortRows(view);for i,row in ipairs(view.rows)do assert(row.id==i)end''')
        self.assertLessEqual(vm.globals().ConcatCalls, 64)
        self.assertLessEqual(vm.globals().NumberCalls, 64)

    def test_sort_preserves_numeric_text_ties_descending_and_pinned_partition(self):
        for descending, expected in [(False, "c,a,b,d,p"), (True, "d,b,c,a,p")]:
            with self.subTest(case="descending" if descending else "ascending"):
                vm = self.vm()
                vm.globals().Descending = descending
                vm.execute('''U.sortDescending=Descending
                  view={rows={{id='a',cells={'2','beta'}},{id='p',pinned=true,cells={'0','pinned'}},
                    {id='d',cells={'alpha','letter'}},{id='b',cells={'10','ten'}},{id='c',cells={'2','Alpha'}}}}
                  U:SortRows(view);local ids={};for i,row in ipairs(view.rows)do ids[i]=row.id end
                  SortedIDs=table.concat(ids,',')''')
                self.assertEqual(expected, vm.globals().SortedIDs)

    def test_sort_values_column_changes_and_row_changes_are_fresh(self):
        vm = self.vm()
        vm.execute('''local a={id='a',cells={'display A','z'},sortValues={10,'z'}}
          local b={id='b',cells={'display B','a'},sortValues={2,'a'}}
          view={rows={a,b}};local rows=view.rows;U:SortRows(view)
          assert(rawequal(rows,view.rows)and view.rows[1]==b and view.rows[2]==a)
          a.sortValues[1]=1;U:SortRows(view);assert(view.rows[1]==a)
          U.sortColumn=2;U:SortRows(view);assert(view.rows[1]==b and view.rows[2]==a)''')

    def test_fixed_order_views_do_no_sort_key_work(self):
        for flag in ("fixedOrder", "preserveOrder"):
            with self.subTest(case=flag):
                vm = self.vm()
                vm.globals().Flag = flag
                vm.execute('''view={rows={{id=2,cells={'b'}},{id=1,cells={'a'}}}};view[Flag]=true
                  U:SortRows(view);assert(view.rows[1].id==2 and view.rows[2].id==1)''')
                self.assertEqual((0, 0), (vm.globals().ConcatCalls, vm.globals().NumberCalls))

    def test_mail_signatures_are_built_at_most_once_per_record(self):
        vm = self.vm()
        vm.execute('''for i=1,32 do Inbox[i]=mail('observed',i)end
          for i=1,64 do Character.extra.incoming[i]=mail('incoming',i)end
          N:ReadMail();assert(#Character.extra.incoming==64)
          for i,row in ipairs(Character.extra.incoming)do assert(row.fixtureID==i)end
          assert(#Character.extra.mailSnapshot.mails==32 and Invalidations==1)''')
        self.assertLessEqual(vm.globals().ConcatCalls, 96)

    def test_mail_duplicate_multiplicity_and_expiry_keep_original_order(self):
        vm = self.vm()
        vm.execute('''Inbox={mail('same',1),mail('same',2)}
          local a=mail('same',1,1,999);local b=mail('same',2,1,1100)
          local c=mail('same',3,1,1100);local d=mail('different',4,1,999)
          local e=mail('different',5,1,1100)
          Character.extra.incoming={a,b,c,d,e};N:ReadMail()
          assert(#Character.extra.incoming==2 and Character.extra.incoming[1]==c and Character.extra.incoming[2]==e)
          local snapshot=Character.extra.mailSnapshot
          assert(snapshot.at==1000 and snapshot.total==2 and snapshot.loaded==2)
          assert(snapshot.mails[1].subject=='same'and snapshot.mails[2].subject=='same')
          assert(snapshot.mails[1].attachments[1].count==1 and snapshot.mails[1].expires==87400)''')

    def test_mail_cache_is_local_and_attachment_count_stays_part_of_identity(self):
        vm = self.vm()
        vm.execute('''Inbox={mail('same',1)};local a=mail('same',1,2)
          Character.extra.incoming={a};N:ReadMail();assert(Character.extra.incoming[1]==a)
          Inbox={mail('updated',1,2)};a.subject='updated';a.attachments[1].link='item:100:99'
          N:ReadMail();assert(#Character.extra.incoming==0 and Invalidations==2)''')

    def test_empty_inbox_and_closed_or_missing_character_keep_guard_behavior(self):
        vm = self.vm()
        vm.execute('''local a=mail('same',1,1,1100);local b=mail('expired',2,1,999)
          Character.extra.incoming={a,b};N:ReadMail()
          assert(#Character.extra.incoming==1 and Character.extra.incoming[1]==a and Invalidations==1)
          assert(ConcatCalls==0);N.mailOpen=false;N:ReadMail();assert(InboxReads==1)
          N.mailOpen=true;Character=nil;N:ReadMail();assert(InboxReads==1 and Invalidations==1)''')


if __name__ == "__main__":
    unittest.main(verbosity=2)
