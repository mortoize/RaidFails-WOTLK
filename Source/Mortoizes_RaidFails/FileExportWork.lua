local function __m(text)local L=_G["Mortoizes_RaidFails_DocumentationLocale"];return L and L:Source(text)or text end
local M=MortoizesRaidFails
local CHUNK=32768
local job,frame,serial
local stats={started=0,completed=0,cancelled=0,failed=0,active=0,bytes=0,polls=0,pending=0,maxStepMS=0,maxCommitMS=0}
M.FileExportDiagnostics=stats
local function shown(f)return f and f.IsShown and f:IsShown()end
local function capture(p)local out={};for k,v in pairs(p)do out[k]=v end;return out end
local function same(a,b)return a==b or a~=a and b~=b end
local function unchanged(p,values)
    for k,v in pairs(values)do if not same(rawget(p,k),v)then return false end end
    for k,v in pairs(p)do if not same(values[k],v)then return false end end
    return true
end
local function current(j,formatted)
    if job~=j or j.cancelled or M.db~=j.db or M.db.history~=j.history or M.demoPulls~=j.demo then return false end
    if j.owner and not shown(j.owner)then return false end
    local roots=M:ArchiveExportScope();if #roots~=#j.roots then return false end
    for i,p in ipairs(roots)do if p~=j.roots[i]then return false end end
    if formatted then
        if j.epoch~=(M.exportSourceEpoch or 0)then return false end
        for p,values in pairs(j.bindings)do if not unchanged(p,values)then return false end end
    end
    return true
end
local function checksum(a,b,text)
    local i,blocks=1,0
    while i+15<=#text do
        local p,q,r,s,t,u,v,w,x,y,z,j,k,l,m,n=text:byte(i,i+15)
        b=b+16*a+16*p+15*q+14*r+13*s+12*t+11*u+10*v+9*w+8*x+7*y+6*z+5*j+4*k+3*l+2*m+n
        a=a+p+q+r+s+t+u+v+w+x+y+z+j+k+l+m+n;i=i+16;blocks=blocks+1
        if blocks==300 then a=a%65521;b=b%65521;blocks=0 end
    end
    while i<=#text do a=a+text:byte(i);b=b+a;i=i+1 end
    return a%65521,b%65521
end
local function quiet()if not job and frame then frame:SetScript("OnUpdate",nil);frame:Hide()end end
local function release(j,reason,path)
    if job~=j then return end
    job=nil;j.thread=nil;j.roots=nil;j.bindings=nil;j.needed=nil;j.cold=nil;j.chunk=nil
    stats.active=0;stats.phase="idle";stats.bytes=j.written or 0
    local notice
    if reason=="ready"then
        stats.completed=stats.completed+1;stats.lastFile=path
        notice=string.format(__m("File export ready: %s (%d bytes)."),path,j.written)
        M.uiMessage=__m("File export ready. The path is in chat.")
    elseif reason=="cancelled"then
        stats.cancelled=stats.cancelled+1;M.uiMessage=__m("File export cancelled. Original data retained.")
    else
        stats.failed=stats.failed+1
        M.uiMessage=reason=="limit"and __m("File export exceeds 64 MiB. Select fewer encounters.")or __m("File export failed. Original data retained.")
    end
    quiet();M:Print(notice or M.uiMessage);M:NotifyView()
end
local function cancel(reason)
    local j=job;if not j or j.cancelled then return end
    j.cancelled=true;j.reason=reason or"cancelled";j.phase="drain"
    j.thread=nil;j.chunk=nil;j.roots=nil;j.needed=nil;j.cold=nil;j.bindings=nil
    if j.api.pending then
        local ok,err=j.api:Cancel();if not ok then j.cancelError=err end
    end
end
function M:CancelFileExport()cancel("cancelled")end
local previousInterested=M.ArchiveExportInterested
function M:ArchiveExportInterested(p)
    if job and job.needed and job.needed[p]then return true end
    if previousInterested then return previousInterested(self,p)end
end
local function beginFormat(j)
    j.cold=nil;j.enqueued=nil;j.bindings={}
    for _,p in ipairs(j.roots)do j.bindings[p]=capture(p)end
    j.epoch=M.exportSourceEpoch or 0;j.phase="formatting";stats.phase="formatting"
    j.thread=coroutine.create(function()
        local pieces,bytes,rows,operations={},0,0,0
        local function checkpoint()
            if job~=j or j.cancelled then error("File export cancelled",0)end
            operations=operations+1
            if operations%256==0 and(not debugprofilestop or not j.started or debugprofilestop()-j.started>=2)then coroutine.yield()end
        end
        local function flush()
            if bytes==0 then return end
            local text=table.concat(pieces);pieces={};bytes=0
            coroutine.yield(text)
        end
        local function append(text)
            local at=1
            while at<=#text do
                local n=math.min(CHUNK-bytes,#text-at+1)
                pieces[#pieces+1]=text:sub(at,at+n-1);bytes=bytes+n;at=at+n
                if bytes==CHUNK then flush()end
            end
        end
        local function add(value)
            local text=type(value)=="number"and tostring(value)or value
            if type(text)~="string"then error("Invalid file export row",0)end
            if rows>0 then append("\n")end
            append(text);rows=rows+1;checkpoint()
        end
        for i,p in ipairs(j.roots)do
            if i>1 then add("")end
            M:WriteExportLines(p,add,true)
        end
        flush()
    end)
end
local function drain(j)
    if j.api.pending then
        local state,value=j.api:Poll();stats.polls=stats.polls+1
        if state=="pending"then return end
        if state=="error"and value~=995 then j.reason="error"end
    end
    local ok=pcall(function()local closed,why=j.api:Discard();if not closed then error(why or"discard")end end)
    if not ok then
        local safe,closed=pcall(j.api.Shutdown,j.api)
        stats.pendingShutdown=not safe or not closed;j.reason="error"
    end
    release(j,(j.reason=="cancelled"or j.reason=="combat"or j.reason=="source"or j.reason=="scope")and"cancelled"or j.reason=="limit"and"limit"or"error")
end
local function step(j)
    if j.cancelled then drain(j);return end
    if not current(j,j.bindings~=nil)then cancel("source");drain(j);return end
    if InCombatLockdown and InCombatLockdown()or M.db.current then cancel("combat");drain(j);return end
    if j.api.pending then
        local state,value=j.api:Poll();stats.polls=stats.polls+1
        if state=="pending"then return end
        if state~="complete"or value~=j.requestBytes then error("Short or failed file transfer",0)end
        if j.ioKind=="write"then
            j.written=j.written+value;j.chunk=nil;j.phase="formatting"
        else
            j.ra,j.rb=checksum(j.ra,j.rb,j.api:ReadText(value));j.read=j.read+value;j.phase="verifying"
        end
        return "progress"
    end
    if j.phase=="waiting"then
        local waiting=false
        for _,p in ipairs(j.roots)do if M:IsArchivedPull(p)then
            if rawget(p,"archiveError")then error("Unavailable archive",0)end
            if j.cold[p]and not unchanged(p,j.cold[p])then cancel("source");return end
            waiting=true
            if not j.enqueued[p]then
                local ok,why=M:QueueHistoryRead(p,"export")
                if ok then j.enqueued[p]=true elseif why=="capacity"then break end
            end
        end end
        if waiting then return end
        beginFormat(j)
    end
    if j.phase=="formatting"then
        j.started=debugprofilestop and debugprofilestop()
        local ok,text=coroutine.resume(j.thread)
        if job~=j or j.cancelled then return end
        if not ok then error(text,0)end
        if not current(j,true)then cancel("source");return end
        if text~=nil then
            if type(text)~="string"or #text<1 or #text>CHUNK or j.written+#text>j.api.maxFile then error("File export size limit",0)end
            j.chunk=text;j.wa,j.wb=checksum(j.wa,j.wb,text);j.requestBytes=#text;j.ioKind="write"
            local state,why=j.api:Write(text,j.written)
            if state~="immediate"and state~="pending"then error(why or"write",0)end
            if state=="pending"then stats.pending=stats.pending+1 end
            j.phase="writing";return
        end
        if coroutine.status(j.thread)=="dead"then
            j.thread=nil
            local length=j.api:Length();if length~=j.written then error("File export length mismatch",0)end
            j.phase="verifying";stats.phase="verifying"
            return "progress"
        end
        return
    end
    if j.phase=="verifying"then
        if j.read<j.written then
            j.requestBytes=math.min(CHUNK,j.written-j.read);j.ioKind="read"
            local state,why=j.api:Read(j.requestBytes,j.read)
            if state~="immediate"and state~="pending"then error(why or"read",0)end
            if state=="pending"then stats.pending=stats.pending+1 end
            j.phase="reading";return
        end
        if j.wa~=j.ra or j.wb~=j.rb then error("File export read-back checksum mismatch",0)end
        if not current(j,true)then cancel("source");return end
        local start=j.api:Now();local ok,path=j.api:Commit()
        stats.maxCommitMS=math.max(stats.maxCommitMS,j.api:Now()-start)
        if not ok then error(path or"commit",0)end
        release(j,"ready",path)
    end
end
local function tick()
    local j=job;if not j then quiet();return end
    local start=j.api:Now();local ok,why=true,nil
    -- One outstanding request, at most three state transitions per frame.
    -- A newly submitted request always returns control to the client.
    for _=1,3 do
        ok,why=pcall(step,j)
        if not ok or job~=j or why~="progress"or j.api:Now()-start>=1 then break end
    end
    stats.maxStepMS=math.max(stats.maxStepMS,j.api:Now()-start)
    if not ok and job==j then
        stats.lastError=tostring(why);cancel(why=="File export size limit"and"limit"or"error")
    end
end
local copyExport=M.ExportSelection
function M:ExportSelectionToFile()
    if job then self:Print(__m("A file export is already running. Use /mrf exportfile stop."));return false end
    if type(self.db)~="table"or type(self.db.history)~="table"or type(self.db.schema)~="number"
        or self.db.schema%1~=0 or self.db.schema<1 or self.db.schema>self.schema then
        self:Print(__m("Original history must be loaded before file export."));return false
    end
    if InCombatLockdown and InCombatLockdown()or self.db.current then
        self:Print(__m("Leave combat and finish the encounter before exporting to a file."));return false
    end
    local roots=self:ArchiveExportScope()
    if #roots==0 then self:Print(__m("No retained encounters selected for file export."));return false end
    local api=self:CreateFileExportBackend()
    if not api then
        self:Print(__m("File export is unavailable in this client. Opening the copyable export."))
        return copyExport(self)
    end
    serial=(serial or 0)+1
    local stamp=type(date)=="function"and date("!%Y%m%d%H%M%S")or"00000000000000"
    if type(stamp)~="string"or not stamp:match("^%d%d%d%d%d%d%d%d%d%d%d%d%d%d$")then stamp="00000000000000"end
    local opened,why
    for _=1,16 do
        local token=stamp.."-"..string.format("%.0f",api.pid).."-"..string.format("%.0f",serial)
        local safe
        safe,opened,why=pcall(api.Open,api,token)
        if not safe then opened=false;why="open"end
        if opened or why~="exists"then break end
        serial=serial+1
    end
    if not opened then pcall(api.Shutdown,api);self:Print(__m("File export failed. Original data retained."));return false end
    if self.CancelExport then self:CancelExport()end
    local list,needed,cold={},{},{}
    for i,p in ipairs(roots)do list[i]=p;needed[p]=true;if self:IsArchivedPull(p)then cold[p]=capture(p)end end
    job={api=api,db=self.db,history=self.db.history,demo=self.demoPulls,roots=list,needed=needed,cold=cold,enqueued={},
        phase="waiting",written=0,read=0,wa=1,wb=0,ra=1,rb=0,
        owner=shown(self.window)and self.window or shown(self.afterWindow)and self.afterWindow or nil}
    stats.started=stats.started+1;stats.active=1;stats.phase="waiting";stats.lastError=nil
    frame=frame or CreateFrame("Frame");self.fileExportWorker=frame;frame:Show();frame:SetScript("OnUpdate",tick)
    if not frame.mrfLogout then
        frame.mrfLogout=true;frame:RegisterEvent("PLAYER_LOGOUT")
        frame:SetScript("OnEvent",function()
            local j=job
            if j then
                j.thread=nil;local ok,closed=pcall(j.api.Shutdown,j.api)
                stats.pendingShutdown=not ok or not closed
                job=nil;stats.active=0;stats.phase="idle";quiet()
            end
        end)
    end
    self.uiMessage=__m("Writing and verifying the file export...");self:NotifyView();return true
end
function M:ExportSelection(...)cancel("cancelled");return copyExport(self,...)end
local cancelExport=M.CancelExport
function M:CancelExport(...)cancel("cancelled");return cancelExport(self,...)end
local notify=M.Notify
function M:Notify(...)
    if job and(job.bindings or not current(job,false))then cancel("source")end
    return notify(self,...)
end
local stop=M.StopArchive
function M:StopArchive(...)cancel("cancelled");return stop(self,...)end
local slash=SlashCmdList.MORTOIZESRAIDFAILS
SlashCmdList.MORTOIZESRAIDFAILS=function(msg)
    local command=(msg or""):lower():match("^%s*exportfile%s*(.-)%s*$")
    if command~=nil then
        if command=="stop"then M:CancelFileExport()else M:ExportSelectionToFile()end
        return
    end
    return slash(msg)
end
