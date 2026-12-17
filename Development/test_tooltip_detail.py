"""Actual stock index -> tooltip consumer, both engines, no native rendering claim."""
from pathlib import Path
import unittest
from lupa.lua51 import LuaRuntime as Lua51
from lupa.luajit21 import LuaRuntime as LuaJIT
import test_registry_invalidation as registry
from test_item_index_work import machine
ROOT=Path(__file__).resolve().parents[1]
class TooltipDetail(unittest.TestCase):
 def test_existing_preferences_compact_summary_and_stale_index_are_preserved(self):
  original=registry.LuaRuntime
  try:
   for engine in [Lua51,LuaJIT]:
    registry.LuaRuntime=engine;v=machine()
    v.execute(r'''
     GameTooltip={lines={}};local tip=GameTooltip
     function tip:GetName()return 'GameTooltip'end
     function tip:GetItem()return 'Cached native item','item:100'end
     function tip:NumLines()return #self.lines end
     function tip:HookScript()end
     function tip:AddLine(text)
      self.lines[#self.lines+1]=text
      _G['GameTooltipTextLeft'..#self.lines]={GetText=function()return text end}
     end
     function tip:Reset()self.lines={}end
     GRM335.PersonalRecipeItems={};GRM335.Translate=function(en,hu)return huMode and hu or en end
    ''')
    v.execute((ROOT/'Source/ElvUI_GRM/Modules/PersonalTooltips.lua').read_text('utf-8-sig'))
    v.execute(r'''
     local settings=P:DB().settings;local count=I:Counts(100).total
     settings.itemTooltipDetail='verbose';I:Tooltip(GameTooltip)
     local verbose=table.concat(GameTooltip.lines,'\n');assert(verbose:find('Self / Realm',1,true)and verbose:find('Alt / Realm',1,true))
     local lines=#GameTooltip.lines;I:Tooltip(GameTooltip);assert(#GameTooltip.lines==lines)
     settings.itemTooltipDetail='compact';GameTooltip:Reset();I:Tooltip(GameTooltip)
     local compact=table.concat(GameTooltip.lines,'\n');assert(#GameTooltip.lines<lines and compact:find('5',1,true))
     assert(not compact:find('Self / Realm',1,true)and I:Counts(100).total==count)
     settings.itemTooltips=false;GameTooltip:Reset();I:Tooltip(GameTooltip);assert(#GameTooltip.lines==0)
     settings.itemTooltips=true;I.state='updating';huMode=true;GameTooltip:Reset();I:Tooltip(GameTooltip)
     assert(table.concat(GameTooltip.lines,'\n'):find('Korábbi sikeres helyi mentés',1,true))
     assert(I:Counts(100).total==count)
     GRM335PersonalDB={version=2,settings={itemTooltips=false},characters={kept={name='Saved'}}}
     assert(P:DB().settings.itemTooltipDetail=='verbose'and not P:DB().settings.itemTooltips)
     assert(P:DB().characters.kept.name=='Saved')
     GRM335PersonalDB=nil;assert(P:DB().settings.itemTooltipDetail=='compact')
    ''')
  finally:registry.LuaRuntime=original
if __name__=='__main__':unittest.main()
