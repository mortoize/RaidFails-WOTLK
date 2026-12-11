"""Native LoadAddOn contract for the local Lua tests; never an eager fallback."""
from pathlib import Path
import os
ROOT=Path(os.environ['MRF_TEST_SOURCE']).parent if os.environ.get('MRF_TEST_SOURCE') else Path(__file__).resolve().parent.parent/'Source'

def install(lua):
    loaded=set();calls=[]
    def load(name):
        name=str(name);calls.append(name)
        if name in loaded:return True,None
        folder=ROOT/name;toc=folder/(name+'.toc')
        if not toc.is_file():return None,'MISSING'
        for line in toc.read_text('utf-8').splitlines():
            if line and not line.startswith('#'):lua.execute((folder/line).read_text('utf-8'))
        loaded.add(name)
        return True,None
    lua.globals().LoadAddOn=load
    return {'loaded':loaded,'calls':calls,'load':load}
