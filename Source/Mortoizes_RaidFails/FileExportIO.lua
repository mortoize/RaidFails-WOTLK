-- MIT; Mortoize. Fixed own export namespace, one OVERLAPPED operation at a time.
-- Native buffers outlive pending OS requests, including a disappearing Lua VM.
local M=MortoizesRaidFails
local MAX,MAX_FILE=65536,67108864
local ROOT="MortoizeData\\Mortoizes_RaidFails\\Exports"
local function check(ok,why)if not ok then error(why,0)end end
local function create()
    if type(jit)~="table"or type(require)~="function"then return nil,"unavailable"end
    local ok,ffi=pcall(require,"ffi")
    if not ok or type(ffi)~="table"or ffi.os~="Windows"or not ffi.abi("64bit")then return nil,"unavailable"end
    if not pcall(ffi.typeof,"MRFExportOverlappedV1")then
        ffi.cdef[[
        typedef struct { uintptr_t Internal; uintptr_t InternalHigh;
          unsigned long Offset; unsigned long OffsetHigh; void *hEvent;
        } MRFExportOverlappedV1;
        void * __stdcall MRFX1_CreateFileW(const uint16_t*,unsigned long,unsigned long,void*,unsigned long,unsigned long,void*) __asm__("CreateFileW");
        int __stdcall MRFX1_ReadFile(void*,void*,unsigned long,unsigned long*,void*) __asm__("ReadFile");
        int __stdcall MRFX1_WriteFile(void*,const void*,unsigned long,unsigned long*,void*) __asm__("WriteFile");
        int __stdcall MRFX1_GetOverlappedResult(void*,void*,unsigned long*,int) __asm__("GetOverlappedResult");
        int __stdcall MRFX1_CancelIoEx(void*,void*) __asm__("CancelIoEx");
        int __stdcall MRFX1_CloseHandle(void*) __asm__("CloseHandle");
        unsigned long __stdcall MRFX1_GetLastError(void) __asm__("GetLastError");
        unsigned long __stdcall MRFX1_GetFileAttributesW(const uint16_t*) __asm__("GetFileAttributesW");
        int __stdcall MRFX1_CreateDirectoryW(const uint16_t*,void*) __asm__("CreateDirectoryW");
        int __stdcall MRFX1_DeleteFileW(const uint16_t*) __asm__("DeleteFileW");
        int __stdcall MRFX1_MoveFileExW(const uint16_t*,const uint16_t*,unsigned long) __asm__("MoveFileExW");
        int __stdcall MRFX1_FlushFileBuffers(void*) __asm__("FlushFileBuffers");
        int __stdcall MRFX1_GetFileSizeEx(void*,int64_t*) __asm__("GetFileSizeEx");
        unsigned long __stdcall MRFX1_GetCurrentProcessId(void) __asm__("GetCurrentProcessId");
        void * __stdcall MRFX1_GetProcessHeap(void) __asm__("GetProcessHeap");
        void * __stdcall MRFX1_HeapAlloc(void*,unsigned long,size_t) __asm__("HeapAlloc");
        int __stdcall MRFX1_HeapFree(void*,unsigned long,void*) __asm__("HeapFree");
        int __stdcall MRFX1_QueryPerformanceCounter(int64_t*) __asm__("QueryPerformanceCounter");
        int __stdcall MRFX1_QueryPerformanceFrequency(int64_t*) __asm__("QueryPerformanceFrequency");
        ]]
    end
    check(ffi.sizeof("MRFExportOverlappedV1")==32 and ffi.sizeof("unsigned long")==4
        and ffi.offsetof("MRFExportOverlappedV1","Offset")==16
        and ffi.offsetof("MRFExportOverlappedV1","hEvent")==24,"Export OVERLAPPED ABI mismatch")
    local k=ffi.load("kernel32")
    for _,name in ipairs({"CreateFileW","ReadFile","WriteFile","GetOverlappedResult","CancelIoEx","CloseHandle",
        "GetLastError","GetFileAttributesW","CreateDirectoryW","DeleteFileW","MoveFileExW","FlushFileBuffers",
        "GetFileSizeEx","GetCurrentProcessId","GetProcessHeap","HeapAlloc","HeapFree","QueryPerformanceCounter","QueryPerformanceFrequency"})do
        check(k["MRFX1_"..name]~=nil,"Missing export API: "..name)
    end
    local a={ffi=ffi,k=k,max=MAX,maxFile=MAX_FILE,root=ROOT,pid=tonumber(k.MRFX1_GetCurrentProcessId()),
        count=ffi.new("unsigned long[1]"),counter=ffi.new("int64_t[1]"),frequency=ffi.new("int64_t[1]"),length=ffi.new("int64_t[1]")}
    check(k.MRFX1_QueryPerformanceFrequency(a.frequency)~=0 and tonumber(a.frequency[0])>0,"Export clock unavailable")
    function a:Now()
        if self.k.MRFX1_QueryPerformanceCounter(self.counter)==0 then return 0 end
        return tonumber(self.counter[0])*1000/tonumber(self.frequency[0])
    end
    function a:Wide(path)
        check(type(path)=="string"and not path:find("[%z\128-\255]"),"Non-ASCII export path")
        local p=self.ffi.new("uint16_t[?]",#path+1)
        for i=1,#path do p[i-1]=path:byte(i)end
        return p
    end
    function a:Attribute(path)
        local attr=tonumber(self.k.MRFX1_GetFileAttributesW(path))
        if attr~=4294967295 then return attr end
        local err=tonumber(self.k.MRFX1_GetLastError())
        if err==2 or err==3 then return nil end
        return nil,err
    end
    function a:Directories()
        for _,name in ipairs({"MortoizeData","MortoizeData\\Mortoizes_RaidFails",ROOT})do
            local path=self:Wide(name);local attr,err=self:Attribute(path)
            if err then return nil,err end
            if not attr then
                if self.k.MRFX1_CreateDirectoryW(path,nil)==0 then
                    err=tonumber(self.k.MRFX1_GetLastError());if err~=183 then return nil,err end
                end
                attr,err=self:Attribute(path)
            end
            if not attr or math.floor(attr/16)%2~=1 or math.floor(attr/1024)%2==1 then return nil,err or "directory"end
        end
        return true
    end
    function a:Open(token)
        check(not self.handle and not self.memory and not self.closed,"Export backend already used")
        check(type(token)=="string"and #token>=8 and #token<=64 and token:match("^[0-9%-]+$"),"Invalid export token")
        local ready,err=self:Directories();if not ready then return nil,err end
        self.stageName=ROOT.."\\mrf-"..token..".partial";self.finalName=ROOT.."\\mrf-"..token..".txt"
        self.stagePath=self:Wide(self.stageName);self.finalPath=self:Wide(self.finalName)
        local attr,why=self:Attribute(self.finalPath);if why then return nil,why end;if attr then return nil,"exists"end
        attr,why=self:Attribute(self.stagePath);if why then return nil,why end;if attr then return nil,"exists"end
        self.heap=self.k.MRFX1_GetProcessHeap();self.memory=self.k.MRFX1_HeapAlloc(self.heap,8,MAX+32)
        if self.memory==nil then self.memory=nil;return nil,"allocation"end
        self.ov=self.ffi.cast("MRFExportOverlappedV1*",self.memory);self.buffer=self.ffi.cast("uint8_t*",self.memory)+32
        local handle=self.k.MRFX1_CreateFileW(self.stagePath,0xC0000000,0,nil,1,0x40000080,nil)
        if handle==self.ffi.cast("void*",-1)then
            err=tonumber(self.k.MRFX1_GetLastError());self:Free();return nil,(err==80 or err==183)and"exists"or err
        end
        self.handle=handle;self.created=true;return true
    end
    function a:Free()
        check(not self.pending and not self.handle,"Export buffer still owned by Windows")
        if self.memory then
            check(self.k.MRFX1_HeapFree(self.heap,0,self.memory)~=0,"Export HeapFree failed")
            self.memory=nil;self.ov=nil;self.buffer=nil
        end
    end
    function a:Submit(kind,n,offset)
        check(self.handle and not self.pending and not self.closed,"Invalid export operation lifetime")
        check(type(n)=="number"and n%1==0 and n>0 and n<=MAX and type(offset)=="number"and offset%1==0
            and offset>=0 and offset+n<=MAX_FILE,"Export byte range exceeded")
        self.ffi.fill(self.ov,32,0);self.ov.Offset=offset;self.count[0]=0
        local fn=kind=="write"and self.k.MRFX1_WriteFile or self.k.MRFX1_ReadFile
        local done=fn(self.handle,self.buffer,n,nil,self.ov)
        local err=done==0 and tonumber(self.k.MRFX1_GetLastError())or 0
        if done~=0 or err==997 then self.pending=true;return done~=0 and"immediate"or"pending"end
        return "error",err
    end
    function a:Write(text,offset)
        check(type(text)=="string"and #text>0 and #text<=MAX and not self.pending,"Invalid export chunk")
        self.ffi.copy(self.buffer,text,#text)
        return self:Submit("write",#text,offset)
    end
    function a:Read(n,offset)return self:Submit("read",n,offset)end
    function a:Poll()
        check(self.pending,"No pending export request")
        local done=self.k.MRFX1_GetOverlappedResult(self.handle,self.ov,self.count,0)
        local err=done==0 and tonumber(self.k.MRFX1_GetLastError())or 0
        if done~=0 then self.pending=false;return "complete",tonumber(self.count[0])end
        if err==996 then return "pending"end
        self.pending=false;return "error",err
    end
    function a:ReadText(n)
        check(not self.pending and n>=0 and n<=MAX,"Export read buffer still pending")
        return self.ffi.string(self.buffer,n)
    end
    function a:Cancel()
        if not self.pending then return true end
        local ok=self.k.MRFX1_CancelIoEx(self.handle,self.ov)
        local err=ok==0 and tonumber(self.k.MRFX1_GetLastError())or 0
        return ok~=0 or err==1168,err
    end
    function a:Length()
        check(self.handle and not self.pending,"Export file still pending")
        if self.k.MRFX1_GetFileSizeEx(self.handle,self.length)==0 then return nil,tonumber(self.k.MRFX1_GetLastError())end
        return tonumber(self.length[0])
    end
    function a:Close()
        check(not self.pending,"Export close before terminal completion")
        if not self.handle then return true end
        if self.k.MRFX1_CloseHandle(self.handle)==0 then return nil,tonumber(self.k.MRFX1_GetLastError())end
        self.handle=nil;return true
    end
    function a:Discard()
        check(not self.pending,"Export discard before terminal completion")
        local ok,err=self:Close();if not ok then return nil,err end
        local removed,deleteError=true,nil
        if self.created and not self.committed then
            removed=self.k.MRFX1_DeleteFileW(self.stagePath)~=0
            if removed then self.created=false end
            if not removed then deleteError=tonumber(self.k.MRFX1_GetLastError())end
        end
        self:Free();self.closed=true
        return removed,deleteError
    end
    function a:Commit()
        check(self.created and not self.pending and not self.closed,"Invalid export commit")
        if self.k.MRFX1_FlushFileBuffers(self.handle)==0 then return nil,tonumber(self.k.MRFX1_GetLastError())end
        local ok,err=self:Close();if not ok then return nil,err end
        -- No replacement or cross-volume copying: a pre-existing export wins.
        if self.k.MRFX1_MoveFileExW(self.stagePath,self.finalPath,0)==0 then return nil,tonumber(self.k.MRFX1_GetLastError())end
        self.committed=true;self.created=false;self:Free();self.closed=true
        return true,self.finalName
    end
    function a:Shutdown()
        if self.closed then return true end
        if self.pending then self:Cancel();self:Poll()end
        if self.pending then
            -- Close requests cancellation, but is not a terminal IO proof.
            if self.handle and self.k.MRFX1_CloseHandle(self.handle)~=0 then self.handle=nil end
            self.retainedUntilProcessExit=true;self.closed=true
            return nil,"pending_shutdown"
        end
        local ok,why=self:Discard()
        if not ok and self.memory then self.retainedUntilProcessExit=true end
        self.closed=true;return ok,why
    end
    return a
end
function M:CreateFileExportBackend()
    local ok,api,why=pcall(create)
    if not ok then return nil,"unavailable"end
    return api,why
end
