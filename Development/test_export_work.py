"""Full old text/arity, private work, source freshness and native layout model."""
import unittest
from export_fixture import client

class ExportWorkTests(unittest.TestCase):
    def setUp(self):self.l=client()
    def test_large_export_remains_private_until_complete(self):
        self.l.execute('''Hot();Expected=M:Export(P,true);M:ExportSelection();assert(not Ready())
          ExportTick();assert(not Ready());DrainExport()
          assert(Ready()and M.exportEdit:GetText()==Expected)''')
    def test_default_sync_export_keeps_original_text_arity_and_legacy_migration(self):
        self.l.execute('''Hot(1);local i=P.incidents[1];i.playerReviews=nil;i.responsibleGUID='G';i.review='INCLUDE';i.proposed=7;i.reviewReason='legacy\\nreason'
          local a,b=M:Copy(P),M:Copy(P);local old=Pack(OldM:Export(a,true));local new=Pack(M:Export(b,true))
          assert(old.n==1 and new.n==1 and old[1]==new[1]and a.incidents[1].playerReviews.G.amount==b.incidents[1].playerReviews.G.amount)
          assert(M:Export(P,true):find('legacy\\nreason',1,true)and P.incidents[1].playerReviews.G)
          M.selected=nil;M.db.history={};assert(Pack(M:Export(nil,true)).n==0)''')
    def test_private_export_does_not_migrate_or_write_native_legacy_reviews(self):
        self.l.execute('''Hot();for _,i in ipairs(P.incidents)do i.playerReviews=nil;i.responsibleGUID='G';i.review='EXCLUDE';i.reviewReason='legacy'end
          Expected=OldM:Export(M:Copy(P),true);local before=Canon(M.db)
          M:ExportSelection();DrainExport()
          assert(Ready()and M.exportEdit:GetText()==Expected and Canon(M.db)==before and not P.incidents[1].playerReviews)''')
    def test_selection_change_cancels_old_result_and_next_request_recovers(self):
        self.l.execute('''Hot();M:ExportSelection();ExportTick();M:SetUIScope({Q});M:RefreshUI();DrainExport()
          assert(not Ready());M:ExportSelection();DrainExport()
          assert(Ready()and M.exportEdit:GetText()==M:Export(Q,true))''')
    def test_native_review_during_format_cannot_publish_stale_text(self):
        self.l.execute('''Hot();table.remove(P.incidents[1].reviewAudit);M:ExportSelection();ExportTick()
          assert(M:ReviewPlayer(P,P.incidents[1].id,'G','EXCLUDE',0,'new review','Reviewer'));DrainExport();assert(not Ready())
          M:ExportSelection();DrainExport();assert(Ready()and M.exportEdit:GetText():find('new review',1,true))''')
    def test_pure_repaint_and_view_controls_do_not_cancel_work(self):
        self.l.execute('''Hot();M:ExportSelection();ExportTick()
          for n=1,20 do M:RefreshUI();M:RefreshPresentationState()end
          DrainExport();assert(Ready()and M.exportEdit:GetText()==M:Export(P,true))''')
    def test_hide_abandons_private_work_and_stop_does_not_publish(self):
        self.l.execute('''Hot();M:ExportSelection();ExportTick();M.window:Hide();DrainExport();assert(not Ready())
          M:ShowUI('EVENTS');M:ExportSelection();ExportTick();M:StopArchive();DrainExport();assert(not Ready())''')
    def test_cold_and_mixed_scope_use_incremental_reader_and_full_output(self):
        self.l.execute('''Cold();M:SetUIScope({P,Q});M:ShowUI('EVENTS');M:ExportSelection();assert(not Ready()and P.archiveFormat)
          ExportTick();assert(not Ready()and P.archiveFormat);DrainExport()
          assert(Ready()and not P.archiveFormat and not Q.archiveFormat)
          assert(M.exportEdit:GetText()==M:Export(P,true)..'\\n\\n'..M:Export(Q,true))''')
    def test_corrupt_cold_scope_never_publishes_only_valid_subset(self):
        self.l.execute('''Cold();P.archiveChecksum=0;M:SetUIScope({P,Q});M:ShowUI('OVERVIEW');M:ExportSelection();DrainExport()
          assert(not Ready()and P.archiveFormat and P.archiveError)''')
    def test_raw_source_change_and_root_removal_are_revalidated(self):
        for kind in ('name','history','root'):
            with self.subTest(kind=kind):
                v=client();v.globals().Kind=kind
                v.execute('''Hot();M:ExportSelection();ExportTick()
                  if Kind=='name'then P.name='changed'elseif Kind=='history'then M.db.history={P,Q}else M.db.history={Q}end
                  DrainExport();assert(not Ready())''')
    def test_prepared_layout_matches_original_and_skips_native_text_read(self):
        self.l.execute('''Hot();Expected=M:Export(P,true);M:ExportSelection();DrainExport();assert(Ready())
          local expected=OldLayout(Expected,M.exportWindow:GetWidth(),M.exportWindow:GetHeight())
          assert(M.exportEdit:GetHeight()==expected)
          local get=M.exportEdit.GetText;local reads=0;M.exportEdit.GetText=function(...)reads=reads+1;return get(...)end
          for n=1,20 do M.exportWindow.layout()end
          assert(reads==0 and M.exportEdit:GetHeight()==expected)''')
    def test_text_edit_invalidates_geometry_cache_and_resize_stays_correct(self):
        self.l.execute('''Hot(1);table.remove(P.incidents[1].reviewAudit);M:ExportSelection();DrainExport();assert(Ready())
          local value='a\\n\\n'..string.rep('x',400)..'\\n';M.exportEdit:SetText(value)
          M.exportWindow.layout()
          assert(M.exportEdit:GetHeight()==OldLayout(value,M.exportWindow:GetWidth(),M.exportWindow:GetHeight()))
          M.exportWindow:SetWidth(300);M.exportWindow.layout()
          local expected=OldLayout(value,M.exportWindow:GetWidth(),M.exportWindow:GetHeight())
          assert(M.exportEdit:GetText()==value and M.exportEdit:GetHeight()==expected)''')
    def test_published_export_is_invalidated_by_native_change_and_scope_switch(self):
        self.l.execute('''Hot(1);table.remove(P.incidents[1].reviewAudit);M:ExportSelection();DrainExport();assert(Ready())
          assert(M:ReviewPlayer(P,P.incidents[1].id,'G','EXCLUDE',0,'updated','Reviewer'));assert(not Ready())
          M:ExportSelection();DrainExport();assert(Ready());M:SetUIScope({Q});assert(not Ready())''')
    def test_combat_pauses_work_and_recovery_publishes_the_complete_value(self):
        self.l.execute('''Hot();Expected=M:Export(P,true);M:ExportSelection();ExportTick();Combat=true
          for n=1,10 do ExportTick()end;assert(not Ready())
          Combat=false;DrainExport();assert(Ready()and M.exportEdit:GetText()==Expected)''')
    def test_reentrant_stop_does_not_consume_replacement_export(self):
        self.l.execute('''Hot();local timer=debugprofilestop;local count=0;M:ExportSelection()
          debugprofilestop=function()
           count=count+1;if count==3 then M:StopArchive();M:SetUIScope({Q});M:ExportSelection()end
           return timer()
          end
          ExportTick();debugprofilestop=timer;DrainExport()
          assert(Ready()and M.exportEdit:GetText()==M:Export(Q,true))''')
    def test_stop_or_new_request_during_settext_cannot_publish_old_ready_result(self):
        for action in ('stop','replace'):
            with self.subTest(action=action):
                v=client();v.globals().Action=action
                v.execute('''Hot(1);M:ShowExport('prior');M.exportWindow:Hide();local once=true
                  M.exportEdit:HookScript('OnTextChanged',function()
                   if once then once=false
                    if Action=='stop'then M:StopArchive()else M:SetUIScope({Q});M:ExportSelection()end
                   end
                  end)
                  M:ExportSelection();DrainExport()
                  if Action=='stop'then assert(not Ready())
                  else assert(Ready()and M.exportEdit:GetText()==M:Export(Q,true))end''')
    def test_malformed_rows_fail_without_partial_output_or_native_legacy_writes(self):
        self.l.execute('''Hot();P.incidents[1].reviewAudit[2].after=nil
          for _,i in ipairs(P.incidents)do i.playerReviews=nil end
          M:ExportSelection();DrainExport();assert(not Ready()and not P.incidents[1].playerReviews and M.ExportDiagnostics.failed==1)''')
    def test_complete_native_toc_locale_bridge_keeps_prepared_layout_and_hungarian_status(self):
        v=client(full_toc=True)
        v.execute('''local L=M.DocumentationLocale;L.savedReady=true;L:InitializeSelection();assert(L:SetSelection('huHU'))
          Hot(2);Expected=M:Export(P,true);M:ExportSelection();assert(M.uiMessage=='Export előkészítése...')
          DrainExport();assert(Ready()and M.exportEdit:GetText()==Expected and M.uiMessage=='Az export másolható.')
          local get=M.exportEdit.GetText;local reads=0;M.exportEdit.GetText=function(...)reads=reads+1;return get(...)end
          M.exportWindow.layout();assert(reads==0 and L.guideState=='not-ready')''')
    def test_native_external_correction_invalidates_private_and_published_results(self):
        self.l.execute('''Hot();table.remove(P.incidents[1].reviewAudit)
          assert(M:RegisterIncidentSource('Test',{displayName='Test',version='1',rules={r={name='Task',description='Observed task',severity='MEDIUM'}}}))
          P.externalEvents={};P.policy=P.policy or {};P.policy['EXT:Test:r']={enabled=true,severity='MEDIUM',dkp=25}
          P.finalized=now;P.ended=now-1
          local function packet(revision,result)
           return {apiVersion=2,sourceId='Test',sourceVersion='1',ruleId='r',pullId=P.id,eventId='task',revision=revision,
            occurredAt=now-2,result=result,involvedGUIDs={'G'},reason='corrected task',
            assignment={expectedCasterGUID='G'},evidence={{time=now-2,event='SPELL_CAST_SUCCESS',spellId=123,sourceGUID='G'}}}
          end
          local payload=packet(1,'MISSED')
          -- Initial final-pull inserts are forbidden; create the native event while active.
          local oldStatus=P.status;P.status='ACTIVE';M.db.current=P;assert(M:PublishExternalIncident(payload))
          M.db.current=nil;P.status=oldStatus
          M:ExportSelection();ExportTick();assert(M:PublishExternalIncident(packet(2,'SUCCESS')));DrainExport();assert(not Ready())
          M:ExportSelection();DrainExport();assert(Ready())
          assert(M:PublishExternalIncident(packet(3,'UNKNOWN')));assert(not Ready())''')
    def test_async_cancellation_collects_the_private_coroutine(self):
        self.l.execute('''Hot();local create=coroutine.create;local weak=setmetatable({},{__mode='v'})
          coroutine.create=function(fn)local co=create(fn);weak[1]=co;return co end
          M:ExportSelection();ExportTick();assert(weak[1]);M:CancelExport();DrainExport()
          collectgarbage('collect');collectgarbage('collect');assert(not weak[1]and M.ExportDiagnostics.active==0)''')
    def test_all_export_fields_and_multiline_unicode_metrics_match_frozen_output(self):
        self.l.execute('''Hot(1);local i=P.incidents[1]
          P.mechanicAssignments={TASK={G=true}};P.mechanicOptions={HOLD=false}
          i.playerReviews.G={decision='EXCLUDE',amount=0,reason='árvíz\\n\\n~^',actor='Reviewer',revision=3}
          i.sourceId='Test';i.externalResult='MISSED';i.externalRevision=2;i.summary='corrected\\nsummary'
          i.assignment={spellFamily='Spell',windowStart=1}
          i.priorReviews={{revision=1,decisions={G={decision='INCLUDE',amount=7,reason='invalidated'}}}}
          i.mechanicPlayers={G={state='UNKNOWN',reason='context'}}
          i.evidence[1].mechanic={state='UNKNOWN',defensives={{spellId=123,name='Defensive',expires=3}}}
          P.timeline={{time=3,event='SPELL_AURA_APPLIED_DOSE',spellId=123,auraType='DEBUFF',stacks=4}};P.dropped=3;P.timelineDropped=2
          Expected=OldM:Export(P,true);assert(M:Export(P,true)==Expected)
          M:ExportSelection();DrainExport();assert(Ready()and M.exportEdit:GetText()==Expected)
          assert(M.exportEdit:GetHeight()==OldLayout(Expected,M.exportWindow:GetWidth(),M.exportWindow:GetHeight()))''')
    def test_invalid_missing_header_is_rejected_by_both_synchronous_formatters(self):
        self.l.execute('''local p=MakePull('valid',0);p.id=nil
          local old=pcall(OldM.Export,OldM,p,true);local new=pcall(M.Export,M,p,true)
          assert(not old and not new)''')
    def test_native_settext_truncation_or_publication_error_never_claims_ready(self):
        for action in ('truncate','error'):
            with self.subTest(action=action):
                v=client();v.globals().Action=action
                v.execute('''Hot(1);M:ShowExport('prior');M.exportWindow:Hide()
                  local set=M.exportEdit.SetText
                  M.exportEdit.SetText=function(self,text)
                   if Action=='truncate'then return set(self,text:sub(1,10))end
                   error('native fixture publication failure')
                  end
                  M:ExportSelection();local drained,why=pcall(DrainExport);assert(drained,'native publication escaped: '..tostring(why))
                  assert(not Ready()and M.ExportDiagnostics.published==0 and M.ExportDiagnostics.failed==1)''')
    def test_cold_selection_beyond_reader_capacity_retries_without_omitting_pulls(self):
        self.l.execute('''M.db.history={};for n=1,230 do M.db.history[n]=MakePull('P:'..n,0)end
          M:BuildUI();M.window:Hide();assert(M:StartArchive('compact'));DrainArchive()
          M:SetUIScope(M.db.history);M:ShowUI('EVENTS');M:ExportSelection();DrainExport()
          assert(Ready()and M.ArchiveReadDiagnostics.peakJobs<=201)
          local values={};for _,p in ipairs(M.db.history)do assert(not p.archiveFormat);values[#values+1]=OldM:Export(p,true)end
          assert(M.exportEdit:GetText()==table.concat(values,'\\n\\n'))''')
    def test_publication_reads_back_once_and_repaints_reuse_scalar_metrics(self):
        self.l.execute('''Hot();M:ShowExport('prior');M.exportWindow:Hide()
          local get=M.exportEdit.GetText;local reads=0;M.exportEdit.GetText=function(...)reads=reads+1;return get(...)end
          M:ExportSelection();DrainExport();assert(Ready()and reads==1)
          for n=1,20 do M.exportWindow.layout()end;assert(reads==1)
          for key,value in pairs(M.exportMetrics.byChars)do assert(type(key)=='number'and type(value)=='number')end''')
    def test_current_showexport_hook_is_called_once_with_original_argument_contract(self):
        self.l.execute('''Hot(1);Expected=M:Export(P,true);local show=M.ShowExport;local calls=0
          M.ShowExport=function(self,value,...)
           calls=calls+1;assert(select('#',...)==0);return show(self,value)
          end
          M:ExportSelection();DrainExport();assert(Ready()and M.exportEdit:GetText()==Expected and calls==1)''')
    def test_cancel_during_final_join_keeps_all_output_private(self):
        self.l.execute('''Hot(50);debugprofilestop=function()Clock=Clock+3;return Clock end
          M:ExportSelection();local found=false
          for n=1,10000 do ExportTick();if M.ExportDiagnostics.phase=='joining'then found=true;break end end
          assert(found and not Ready());M:CancelExport();DrainExport();assert(not Ready()and M.ExportDiagnostics.active==0)''')
    def test_explicit_export_without_visible_main_retains_its_cold_read_interest(self):
        self.l.execute('''Cold();assert(not M.window:IsShown());M:ExportSelection();assert(not Ready())
          local done,why=pcall(DrainExport);assert(done,'owned cold request did not finish: '..tostring(why))
          assert(Ready()and not P.archiveFormat and M.exportEdit:GetText()==M:Export(P,true))''')
    def test_publication_error_after_replacement_preserves_new_intent_status_and_work(self):
        self.l.execute('''Hot(1);M:ShowExport('prior');M.exportWindow:Hide();local once=true
          M.exportEdit:HookScript('OnTextChanged',function()
           if once then once=false;M:SetUIScope({Q});M:ExportSelection();error('old publication error after replacement')end
          end)
          M:ExportSelection();ExportTick()
          assert(M.ExportDiagnostics.active==1 and M.uiMessage=='Preparing export...'and not Ready())
          DrainExport();assert(Ready()and M.exportEdit:GetText()==M:Export(Q,true))''')

if __name__=='__main__':unittest.main(verbosity=2)
