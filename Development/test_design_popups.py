"""Actual popup factories over anchor-preserving geometry primitives, Lua 5.1."""
from pathlib import Path
import os, unittest, zipfile
from lupa.lua51 import LuaRuntime

HERE=Path(__file__).parent
SOURCE=HERE.parent/'Source/ElvUI_GRM'
def read(name):
    archive=os.environ.get('WOTLK_DESIGN_BASELINE_ZIP')
    if archive:
        with zipfile.ZipFile(archive) as z:return z.read('ElvUI_GRM/Source/ElvUI_GRM/'+name).decode('utf-8-sig')
    return (SOURCE/name).read_text('utf-8-sig')
def runtime():
    vm=LuaRuntime(unpack_returned_tuples=True)
    vm.execute((HERE/'design_popup_fixture.lua').read_text('utf-8'))
    vm.execute('GameTooltip={Hide=function()end};StaticPopupDialogs={};GRM335CharDB={};function GetTime()return 100 end')
    vm.execute(read('Modules/UIStyle.lua'))
    ensure,layout,configure=vm.execute(read('UI.lua')+'\nreturn ensureCharacterMenu,layoutCharacterMenu,configureCharacterMenuRow')
    vm.globals().ensure=ensure;vm.globals().layout=layout;vm.globals().configure=configure
    return vm

class PopupDesignTests(unittest.TestCase):
    def test_character_popup_uses_native_opaque_surface_above_workspace(self):
        runtime().execute('''local m=ensure();m:Show()
        assert(m.template=='Default' and m.backdrop.native and m.background[4]==1)
        assert(m.background[1]==ElvUI[1].media.backdropcolor[1])
        assert(m:GetFrameStrata()=='FULLSCREEN_DIALOG' and m.dismissFrame:GetFrameStrata()==m:GetFrameStrata())
        assert(m:GetFrameLevel()>m.dismissFrame:GetFrameLevel())
        assert(m.rows[1]:GetFrameStrata()==m:GetFrameStrata() and m.rows[1]:GetParent()==m.content)
        local hover=m.rows[1].highlight;assert(hover.texture[1]==118/255 and hover.texture[2]==184/255 and hover.texture[3]==231/255 and hover.blend=='BLEND')
        m:Hide();assert(not m.dismissFrame:IsShown());assert(ensure()==m)''')

    def test_character_rows_fit_profile_font_and_screen_without_shrinking(self):
        runtime().execute('''local m=ensure()
        for _,size in ipairs({11,18,24})do for _,screen in ipairs({{1920,1080},{800,600}})do
          UIParent:SetSize(unpack(screen));ElvUI[1].db.general.fontSize=size
          for _,r in ipairs(m.rows)do configure(r,'Szakmalink kérése és a kijelölt karakter adatainak megnyitása',true,function()end)end
          layout(m);assert(m:GetWidth()<=screen[1]-24 and m:GetHeight()<=screen[2]-24)
          for _,label in ipairs({m.title,m.subtitle})do
            local left,parent,relative,x,y=label:GetPoint(1)
            local right,rightParent,rightRelative,rightX,rightY=label:GetPoint(2)
            assert(left=='TOPLEFT' and right=='TOPRIGHT' and parent==m and rightParent==m)
            assert(y==rightY and x==14 and rightX==-14)
          end
          for i,r in ipairs(m.rows)do
            assert(r:GetHeight()>=size+12 and r.label.fontSize==size and r.label:GetNumPoints()==2)
            assert(r.label.wrap==false and r:GetNumPoints()==2)
            local _,_,_,_,y=r:GetPoint();assert(y==-(i-1)*m.rowHeight)
          end
          assert(m.content:GetHeight()==#m.rows*m.rowHeight)
        end end''')

    def test_character_scroll_reaches_last_row_and_actions_dismiss_first(self):
        runtime().execute('''UIParent:SetSize(800,600);ElvUI[1].db.general.fontSize=24
        local m=ensure();local calls=0
        configure(m.rows[1],'Disabled',false,function()calls=calls+100 end)
        configure(m.rows[14],'Enabled',true,function()assert(not m:IsShown());calls=calls+1 end)
        layout(m);m:Show();assert(m.scrollBar:IsShown() and m.scrollBar.maximum>0)
        m.rows[1]:Fire('OnClick');assert(calls==0 and m:IsShown())
        m.scrollBar:SetValue(m.scrollBar.maximum);assert(m.scroll.vertical==m.scrollBar.maximum)
        m.rows[14]:Fire('OnClick');assert(calls==1 and not m:IsShown())
        m:Show();m.dismissFrame:Fire('OnClick');assert(not m:IsShown() and not m.dismissFrame:IsShown())''')

    def test_choice_popup_scrolls_past_fourteen_and_keeps_selected_callback(self):
        runtime().execute('''local U=GRM335.UI;local choices={};for i=1,40 do choices[i]={value=tostring(i),label='Choice '..i}end
        local selected;local b=U.CreateChoiceDropdown(UIParent,210,24,0,0,choices,function(value)selected=value end)
        b:Fire('OnClick');local m=U.frames.choiceMenu
        assert(m.template=='Default' and m.background[4]==1 and m:GetFrameStrata()=='FULLSCREEN_DIALOG')
        assert(#m.rows==14 and m.rows[1].item.value=='1' and m.scrollBar:IsShown())
        m.scrollBar:SetValue(1000);assert(m.rows[m.visibleRows].item.value=='40')
        m.rows[m.visibleRows]:Fire('OnClick');assert(selected=='40' and b:GetGRMValue()=='40' and not m:IsShown())
        b:Fire('OnClick');m:Fire('OnMouseWheel',-100);assert(m.rows[m.visibleRows].item.value=='40')
        m.dismissFrame:Fire('OnClick');assert(not m:IsShown() and not m.dismissFrame:IsShown())''')

if __name__=='__main__':unittest.main()
