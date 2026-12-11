"""Actual TOC presentation cache, scalar invalidation and operational tick."""
import unittest
from export_fixture import client

class PresentationSignatureTests(unittest.TestCase):
    def setUp(self):
        self.l=client(full_toc=True)
        self.l.execute('''UIEnableSkins();Hot(1);M:RefreshPresentationState();M:RefreshUI();M.dirty=false
          function NativeTick()now=now+.25;M.frame.scripts.OnUpdate(M.frame,.25)end
          function FontCount()return UISkinCalls.font or 0 end
          function TemplateCount()return UISkinCalls.template or 0 end''')

    def test_unchanged_visible_and_hidden_ticks_skip_signature_conversion_and_restyle(self):
        self.l.execute('''local original=tostring;local calls=0;tostring=function(...)calls=calls+1;return original(...)end
          local fonts,templates=FontCount(),TemplateCount()
          for n=1,120 do NativeTick()end;M.window:Hide();for n=1,120 do NativeTick()end
          tostring=original
          assert(calls==0 and FontCount()==fonts and TemplateCount()==templates and not M.dirty)''')

    def test_every_profile_scalar_mutation_is_observed_in_place_and_then_settles(self):
        for field in range(1,12):
            with self.subTest(field=field):
                v=client(full_toc=True);v.globals().Field=field
                v.execute('''UIEnableSkins();Hot(1);M:RefreshPresentationState();M:RefreshUI();M.dirty=false
                  local e=ElvUI[1];local before=UISkinCalls.template or 0
                  if Field==1 then e.media.normFont='ChangedFont'
                  elseif Field==2 then e.db.general.fontSize=17
                  elseif Field==3 then e.db.general.fontStyle='MONOCHROME'
                  elseif Field<=7 then e.media.bordercolor[Field-3]=.37
                  else e.media.backdropcolor[Field-7]=.37 end
                  M:RefreshPresentationState();assert(M.dirty and(UISkinCalls.template or 0)>before)
                  for _,fs in ipairs(M.UI.fonts)do
                   assert(fs.fontPath==e.media.normFont and fs.fontSize==e.db.general.fontSize+(fs.mrfFontKind=='heading'and 1 or 0)and fs.fontStyle==e.db.general.fontStyle)
                  end
                  local templates=UISkinCalls.template;M.dirty=false;M:RefreshPresentationState()
                  assert(not M.dirty and UISkinCalls.template==templates)''')

    def test_replaced_equivalent_profile_tables_do_not_force_restyle(self):
        self.l.execute('''local e=ElvUI[1];local templates=TemplateCount();local signature=M.uiFontSignature
          e.db.general=M:Copy(e.db.general);e.media=M:Copy(e.media)
          M:RefreshPresentationState();assert(not M.dirty and TemplateCount()==templates and M.uiFontSignature==signature)''')

    def test_external_signature_reset_reapplies_the_current_style(self):
        self.l.execute('''local templates=TemplateCount();M.uiFontSignature=nil;M:RefreshPresentationState()
          assert(M.dirty and TemplateCount()>templates and type(M.uiFontSignature)=='string')''')

    def test_nil_boolean_numeric_and_string_transitions_keep_original_signature_semantics(self):
        self.l.execute('''local e=ElvUI[1]
          for _,value in ipairs({false,0,13,'13'})do
           local previous=M.uiFontSignature;e.db.general.fontSize=value;M.dirty=false;M:RefreshPresentationState()
           assert(M.dirty==(M.uiFontSignature~=previous))
           assert(M.uiFontSignature:find(':'..tostring(value)..':',1,true))
          end
          e.media.bordercolor=nil;e.media.backdropcolor=nil;e.db.general=nil
          M:RefreshPresentationState();M.dirty=false;M:RefreshPresentationState();assert(not M.dirty)''')

    def test_mutable_non_scalar_tostring_values_use_the_legacy_fallback(self):
        self.l.execute('''local e=ElvUI[1];local value='FirstFont'
          e.media.normFont=setmetatable({},{__tostring=function()return value end})
          M:RefreshPresentationState();local first=M.uiFontSignature;M.dirty=false
          value='SecondFont';M:RefreshPresentationState()
          assert(M.dirty and M.uiFontSignature~=first and M.uiFontSignature:find(value,1,true))''')

    def test_nan_fields_keep_the_original_stable_tostring_behavior(self):
        self.l.execute('''ElvUI[1].media.bordercolor[1]=0/0;M:RefreshPresentationState()
          local signature=M.uiFontSignature;M.dirty=false;M:RefreshPresentationState()
          assert(not M.dirty and M.uiFontSignature==signature)''')

    def test_unsupported_profile_values_are_not_retained_by_the_scalar_cache(self):
        self.l.execute('''local weak=setmetatable({},{__mode='v'})
          local value=setmetatable({},{__tostring=function()return '12'end});weak[1]=value
          ElvUI[1].db.general.fontSize=value;M:RefreshPresentationState()
          ElvUI[1].db.general.fontSize=nil;value=nil;collectgarbage('collect');collectgarbage('collect')
          assert(not weak[1])''')

    def test_missing_and_returning_elvui_restyles_without_a_stale_profile(self):
        self.l.execute('''local e=ElvUI;ElvUI=nil;M:RefreshPresentationState()
          for _,fs in ipairs(M.UI.fonts)do assert(fs.fontPath==STANDARD_TEXT_FONT and fs.fontSize==12+(fs.mrfFontKind=='heading'and 1 or 0))end
          M.dirty=false;M:RefreshPresentationState();assert(not M.dirty)
          ElvUI=e;e[1].media.normFont='ReturnedFont';M:RefreshPresentationState()
          assert(M.dirty and M.UI.fonts[1].fontPath=='ReturnedFont')''')

    def test_combat_authority_and_deferred_configuration_run_without_a_style_change(self):
        self.l.execute('''local templates=TemplateCount();local calls=0
          M.OpenConfiguration=function(self,one,two)assert(one=='x'and two=='y');calls=calls+1 end
          Combat=true;IsRaidLeader=function()return false end;M.pendingConfiguration={'x','y'};NativeTick()
          assert(M.uiCombat and not M.uiAuthority and M.pendingConfiguration and calls==0)
          Combat=false;IsRaidLeader=function()return true end;NativeTick()
          assert(not M.uiCombat and M.uiAuthority and not M.pendingConfiguration and calls==1 and TemplateCount()==templates)''')

    def test_runtime_tick_keeps_reports_raidrun_wipe_and_ending_finalization(self):
        self.l.execute('''local calls={};for _,name in ipairs({'ReconcileLocalWipe','TickReports','TickRaidRun','Finalize','TickExportState'})do
           local fn=M[name];M[name]=function(self,...)calls[name]=(calls[name]or 0)+1;return fn(self,...)end
          end
          M:SetUIScope({});M.window:Hide()
          assert(M:Start({boss='Halion',name='Halion',mode=4,observer='observer',epoch=1000,roster=M:Roster()},now))
          now=now+1;assert(M:End('WIPE',now));local pull=M.db.current
          now=pull.finalizeAt;NativeTick()
          assert(pull.status=='FINAL'and not M.db.current and calls.Finalize==1)
          assert(calls.ReconcileLocalWipe==1 and calls.TickReports==1 and calls.TickRaidRun==1 and calls.TickExportState>=1)''')

    def test_resize_view_notify_and_new_widgets_use_the_current_profile(self):
        self.l.execute('''local templates=TemplateCount();local paints=0;local paint=M.PaintMain
          M.PaintMain=function(self,...)paints=paints+1;return paint(self,...)end
          UIParent:SetWidth(1600);NativeTick();assert(M.uiScreenWidth==1600 and paints==1)
          M:NotifyView();NativeTick();assert(paints==2 and TemplateCount()==templates)
          M:ShowExport('complete');assert(M.exportEdit.fontPath==ElvUI[1].media.normFont)
          assert(M.exportEdit:GetText()=='complete'and M.exportWindow:IsShown())''')

    def test_locale_change_and_repaint_keep_live_controls_without_full_restyle(self):
        self.l.execute('''local L=M.DocumentationLocale;L.savedReady=true;L:InitializeSelection();local templates=TemplateCount()
          local search=M.search;local changed=search:GetScript('OnTextChanged')
          assert(L:SetSelection('huHU'));NativeTick();M:RefreshUI()
          assert(M.window:IsShown()and M.search==search and search:GetScript('OnTextChanged')==changed and M.exportEdit==nil and L.guideState=='not-ready'and TemplateCount()==templates)
          M:ExportSelection();DrainExport();assert(Ready()and M.uiMessage=='Az export másolható.')
          assert(M.exportEdit:GetText()==M:Export(P,true))''')

if __name__=='__main__':unittest.main(verbosity=2)
