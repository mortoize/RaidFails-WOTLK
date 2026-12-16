"""File-export actor, original owner, bounded queue and failure preservation."""
import json,os,tempfile,unittest,zipfile
from pathlib import Path
from file_export_fixture import client
ENGINES=('lua51','luajit21')

class FileExportTests(unittest.TestCase):
    def test_hot_private_legacy_export_bytes_and_original_database_are_preserved(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Hot(8)
              for _,i in ipairs(P.incidents)do i.playerReviews=nil;i.responsibleGUID='G';i.review='EXCLUDE';i.reviewReason='legacy'end
              Expected=OldM:Export(M:Copy(P),true);local before=Canon(M.db)
              assert(M:ExportSelectionToFile());assert(not Ready()and #FileOutputs==0);DrainFile()
              assert(#FileOutputs==1 and FileOutputs[1]==Expected and Canon(M.db)==before and not Ready())
              assert(LastAPI.writeCount>1 and LastAPI.maxChunk<=32768 and LastAPI.freeCount==1)
              assert(M.FileExportDiagnostics.completed==1 and M.FileExportDiagnostics.active==0)''')

    def test_long_rows_binary_utf8_empty_rows_numbers_and_multi_pull_separator(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Hot(1);M:SetUIScope({P,Q})
              M.WriteExportLines=function(self,p,add,private)
               assert(private);add('');add('UTF-8: á\\0z');add(0);add(string.rep('long',30000));add('')
              end
              local expected=CopyLines();assert(M:ExportSelectionToFile());DrainFile()
              assert(FileOutputs[1]==expected and LastAPI.maxChunk==32768 and not Ready())''')

    def test_cold_and_mixed_scope_keep_native_read_interest_until_materialized(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Cold(800);M:SetUIScope({P,Q});M:ShowUI('EVENTS')
              assert(P.archiveFormat and Q.archiveFormat);assert(M:ExportSelectionToFile())
              assert(M:ArchiveExportInterested(P));FileTick();assert(#FileOutputs==0)
              DrainFile();assert(not P.archiveFormat and not Q.archiveFormat)
              assert(FileOutputs[1]==M:Export(P,true)..'\\n\\n'..M:Export(Q,true))
              assert(not M:ArchiveExportInterested(P)and not Ready())''')

    def test_corrupt_cold_source_never_publishes_only_valid_subset(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Cold(100);P.archiveChecksum=0;local payload=P.archivePayload
              M:SetUIScope({P,Q});M:ShowUI('EVENTS');assert(M:ExportSelectionToFile());DrainFile()
              assert(#FileOutputs==0 and P.archivePayload==payload and P.archiveError and LastAPI.closed)
              assert(M.FileExportDiagnostics.failed==1)''')

    def test_cancel_drains_pending_io_before_free_even_when_completion_wins(self):
        for engine in ENGINES:
            for win in (False,True):
                v=client(engine);v.globals().CompletionWins=win
                v.execute('''Hot(8);PollDelay=3;assert(M:ExportSelectionToFile());AwaitFileWrite()
                  M:CancelFileExport();assert(LastAPI.pending and LastAPI.memory and not LastAPI.closed)
                  FileTick();assert(LastAPI.pending and LastAPI.memory)
                  DrainFile();assert(#FileOutputs==0 and LastAPI.closed and not LastAPI.memory and LastAPI.freeCount==1)
                  assert(M.FileExportDiagnostics.cancelled==1 and M.FileExportDiagnostics.failed==0)''')

    def test_source_root_scope_review_and_database_handover_cancel_before_commit(self):
        for engine in ENGINES:
            for mutation in ('name','scope','history','database','review','removed'):
                with self.subTest(engine=engine,mutation=mutation):
                    v=client(engine);v.globals().Mutation=mutation
                    v.execute('''Hot(8);if Mutation=='review'then table.remove(P.incidents[1].reviewAudit)end
                      assert(M:ExportSelectionToFile());AwaitFileWrite()
                      if Mutation=='name'then P.name='changed'
                      elseif Mutation=='scope'then M:SetUIScope({Q})
                      elseif Mutation=='history'then M.db.history={P,Q}
                      elseif Mutation=='database'then M.db={schema=3,history={P,Q}}
                      elseif Mutation=='review'then assert(M:ReviewPlayer(P,P.incidents[1].id,'G','EXCLUDE',0,'new review','Reviewer'))
                      else M.db.history={Q}end
                      DrainFile();assert(#FileOutputs==0 and LastAPI.commits==0 and LastAPI.closed)''')

    def test_combat_new_pull_hide_and_stop_cancel_without_new_requests(self):
        for engine in ENGINES:
            for reason in ('combat','pull','hide','stop'):
                v=client(engine);v.globals().Reason=reason
                v.execute('''Hot(8);assert(M:ExportSelectionToFile());AwaitFileWrite();local writes=LastAPI.writeCount
                  if Reason=='combat'then Combat=true elseif Reason=='pull'then M.db.current={}
                  elseif Reason=='hide'then M.window:Hide()else M:StopArchive()end
                  DrainFile();assert(#FileOutputs==0 and LastAPI.writeCount==writes and LastAPI.closed)''')

    def test_failed_open_write_read_short_length_checksum_and_commit_preserve_source(self):
        for engine in ENGINES:
            for failure in ('open','write','read','short','length','corrupt','commit','close'):
                with self.subTest(engine=engine,failure=failure):
                    v=client(engine);v.globals().Failure=failure
                    v.execute('''Hot(3);local before=Canon(M.db);M:ExportSelectionToFile();DrainFile()
                      assert(#FileOutputs==0 and Canon(M.db)==before)
                      if Failure=='close'then assert(LastAPI.retainedUntilProcessExit)
                      else assert(not LastAPI.memory and LastAPI.closed)end''')

    def test_collision_retries_are_bounded_and_do_not_replace_existing_exports(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Hot(1);OpenCollisions=3;assert(M:ExportSelectionToFile());DrainFile()
              assert(#FileOutputs==1 and OpenCollisions==0)
              local saved=FileOutputs[1];OpenCollisions=100;assert(M:ExportSelectionToFile()==false)
              assert(OpenCollisions==84 and #FileOutputs==1 and FileOutputs[1]==saved)''')

    def test_missing_backend_keeps_original_copyable_export(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Hot(1);FactoryMode='unavailable';Expected=M:Export(P,true)
              M:ExportSelectionToFile();DrainExport()
              assert(Ready()and M.exportEdit:GetText()==Expected and #FileOutputs==0 and #CreatedAPIs==0)''')

    def test_original_loader_missing_future_or_malformed_state_creates_no_file(self):
        for engine in ENGINES:
            for mode in ('missing','future','malformed','nan'):
                v=client(engine);v.globals().Mode=mode
                v.execute('''Hot(1)
                  if Mode=='missing'then M.db=nil elseif Mode=='future'then M.db.schema=M.schema+1
                  elseif Mode=='nan'then M.db.schema=0/0 else M.db.history=false end
                  assert(M:ExportSelectionToFile()==false and FactoryCalls==0 and #CreatedAPIs==0)''')

    def test_logout_keeps_pending_native_storage_instead_of_early_free(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Hot(8);PollDelay=100;assert(M:ExportSelectionToFile());AwaitFileWrite()
              local f=M.fileExportWorker;f.scripts.OnEvent(f,'PLAYER_LOGOUT')
              assert(LastAPI.shutdown and LastAPI.retainedUntilProcessExit and LastAPI.memory and LastAPI.freeCount==0)
              assert(M.FileExportDiagnostics.active==0 and M.FileExportDiagnostics.pendingShutdown and #FileOutputs==0)''')

    def test_normal_export_replaces_file_work_and_repaint_alone_does_not_cancel(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Hot(8);Expected=M:Export(P,true)
              assert(M:ExportSelectionToFile());AwaitFileWrite()
              for i=1,20 do M:RefreshUI();M:RefreshPresentationState()end
              DrainFile();assert(FileOutputs[1]==Expected)
              assert(M:ExportSelectionToFile());AwaitFileWrite();M:ExportSelection();DrainFile();DrainExport()
              assert(#FileOutputs==1 and Ready()and M.exportEdit:GetText()==Expected)''')

    def test_one_outstanding_request_size_limit_and_stop_then_retry(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Hot(8);assert(M:ExportSelectionToFile());AwaitFileWrite()
              local first=LastAPI;assert(M:ExportSelectionToFile()==false and LastAPI==first)
              M:CancelFileExport();DrainFile();TestMaxFile=16
              assert(M:ExportSelectionToFile());DrainFile();assert(#FileOutputs==0 and M.FileExportDiagnostics.failed==1)
              TestMaxFile=nil;assert(M:ExportSelectionToFile());DrainFile();assert(#FileOutputs==1)''')

    def test_file_name_components_are_decimal_for_large_uptime_and_no_date(self):
        for engine in ENGINES:
            v=client(engine);v.execute('''Hot(1);date=nil;GetTime=function()return 1.389355e9 end
              assert(M:ExportSelectionToFile());DrainFile()
              assert(LastAPI.token:match('^[0-9%-]+$')and not LastAPI.token:find('e',1,true))''')

def main():
    archive=os.environ.get('MRF_FILE_EXPORT_ARCHIVE')
    if not archive:unittest.main(verbosity=2);return
    with tempfile.TemporaryDirectory(prefix='mrf-file-export-installer-')as tmp:
        with zipfile.ZipFile(archive)as z:
            assert z.testzip()is None
            for name in z.namelist():
                assert not name.startswith('/')and '..'not in name.split('/')and ':'not in name and '\\'not in name
                if not name.endswith('/'):
                    p=Path(tmp)/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(z.read(name))
        os.environ['MRF_TEST_SOURCE']=str(Path(tmp)/'Mortoizes_RaidFails')
        unittest.main(verbosity=2)
if __name__=='__main__':main()
