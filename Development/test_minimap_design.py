"""The registered native minimap callback must never create a context menu."""
import unittest
from test_design_popups import runtime,read

class MinimapDesignTests(unittest.TestCase):
    def test_registered_launcher_opens_settings_and_suppresses_drag_click(self):
        vm=runtime()
        vm.execute('''Minimap=CreateFrame('Frame','Minimap',UIParent)
        settings={};GRM335.Store.GetSettings=function()return settings end
        GRM335.UI.frames={};local G=GRM335;G.UI.Toggle=function()G.toggles=(G.toggles or 0)+1 end
        G.OpenOptions=function()G.opened=(G.opened or 0)+1 end
        function InCombatLockdown()return false end''')
        vm.execute(read('Modules/Launcher.lua'))
        vm.execute('''local G=GRM335;local L=G.Launcher;local b=L:Ensure()
        b:Fire('OnClick','RightButton');assert(G.opened==1 and not L.menu)
        b:Fire('OnClick','LeftButton');assert(G.toggles==1)
        L.dragGesture=true;b:Fire('OnClick','RightButton');assert(G.opened==1)
        L.dragGesture=nil;L.suppressUntil=101;b:Fire('OnClick','RightButton');assert(G.opened==1)
        L.suppressUntil=0;L:OpenMenu();assert(G.opened==2 and not L.menu)''')

if __name__=='__main__':unittest.main()
