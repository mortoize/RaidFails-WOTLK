"""Actual launcher dispatch and legacy settings migration, original Lua 5.1."""
from pathlib import Path
import unittest
from lupa.lua51 import LuaRuntime
SOURCE=Path(__file__).resolve().parents[1]/'Source/Mortoizes_RaidFails'
def runtime():
    vm=LuaRuntime(unpack_returned_tuples=True)
    vm.execute('''M={char={},version='fixture',calls={}};MortoizesRaidFails=M
    function GetTime()return 100 end
    function IsShiftKeyDown()return shift end;function IsAltKeyDown()return alt end;function IsControlKeyDown()return ctrl end
    function M:Text(en)return en end
    function M:ShowUI()self.calls.open=(self.calls.open or 0)+1 end
    function M:OpenConfiguration(page)self.calls.settings=(self.calls.settings or 0)+1;self.calls.page=page end
    function M:UIPulls()return {{id='latest'}}end
    function M:ShowAfterEncounter(p)assert(p.id=='latest');self.calls.latest=(self.calls.latest or 0)+1 end
    function M:ToggleLauncherMenu()error('launcher created a menu')end''')
    text=(SOURCE/'Runtime.lua').read_text('utf-8-sig')
    chunk=text[text.index('function M:LauncherTooltip'):text.index('function M:StyleMinimap')]
    vm.execute('local M=M;local function __m(s)return s end\n'+chunk)
    return vm
class MinimapDesignTests(unittest.TestCase):
    def test_right_click_migrates_legacy_menu_and_preserves_explicit_open(self):
        vm=runtime()
        vm.execute('''for _,old in ipairs({'menu','invalid','settings'})do
          M.char.launcherRightAction=old;M:LauncherClick({},'RightButton')
          assert(M.char.launcherRightAction=='settings' and M.calls.page=='appearance')
        end
        assert(M.calls.settings==3);M.char.launcherRightAction='open';M:LauncherClick({},'RightButton')
        assert(M.calls.open==1 and M.char.launcherRightAction=='open')
        M.char.launcherRightAction=nil;M:LauncherClick({},'RightButton');assert(M.calls.settings==4)''')
    def test_drag_and_modifiers_keep_direct_actions_without_menu(self):
        runtime().execute('''M:LauncherClick({mrfDragging=true},'RightButton');M:LauncherClick({mrfSuppressClickUntil=101},'RightButton')
        assert(not M.calls.settings)
        alt=true;M:LauncherClick({},'LeftButton');assert(M.calls.settings==1)
        alt=nil;shift=true;M:LauncherClick({},'LeftButton');assert(M.calls.latest==1)
        ctrl=true;M:LauncherClick({},'LeftButton');assert(not M.calls.open)
        shift=nil;ctrl=nil;M:LauncherClick({},'LeftButton');assert(M.calls.open==1)''')
    def test_legacy_menu_entry_point_redirects_without_building_frames(self):
        vm=runtime();text=(SOURCE/'UI.lua').read_text('utf-8-sig')
        chunk=text[text.index('function M:ToggleLauncherMenu'):text.index('function M:ShowExport')]
        vm.execute('local M=M\n'+chunk)
        vm.execute("M:ToggleLauncherMenu({});assert(M.calls.settings==1 and M.calls.page=='appearance' and not M.launcherMenu)")
if __name__=='__main__':unittest.main()
