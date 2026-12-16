"""Mandatory Windows source/installer IO evidence, separate from portable CI."""
from pathlib import Path
import os,subprocess,sys,json
ROOT=Path(__file__).resolve().parents[1]
assert os.name=='nt','Windows IO evidence cannot be skipped on another host.'
def run(name,env=None):subprocess.run([sys.executable,'-X','utf8','-B',*name],cwd=ROOT,env=env,check=True)
run(['Development/publication.py','build'])
m=json.loads((ROOT/'dist/build-manifest.json').read_text(encoding='utf-8'));archive=ROOT/'dist'/m['asset']
run(['Development/test_file_export.py'])
run(['Development/test_file_export.py'],dict(os.environ,MRF_FILE_EXPORT_ARCHIVE=str(archive)))
run(['Development/native_file_export.py','--output',str(ROOT/'dist/native-file-source.json')])
run(['Development/native_file_export.py','--archive',str(archive),'--output',str(ROOT/'dist/native-file-installer.json')])
for name in ['native-file-source.json','native-file-installer.json']:
    d=json.loads((ROOT/'dist'/name).read_text(encoding='utf-8'))
    assert d['status']=='passed'and d['tested_runtime_matches_source_commit']and d['source_commit']==m['source_commit']
    assert d['failures']==d['skipped_required_tests']==0
print('Required Windows source and actual installer native IO checks passed.')
