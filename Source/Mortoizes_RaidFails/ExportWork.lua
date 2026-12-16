local function __m(value)local L=_G["Mortoizes_RaidFails_DocumentationLocale"];return L and L:Source(value)or value end
local M=MortoizesRaidFails
local job,frame,result
-- Optional built-in LuaJIT buffer; original data format and Lua 5.1 path.
local newTextBuffer
do
    if type(jit)=="table" and type(require)=="function" then
        local ok,module=pcall(require,"string.buffer")
        if ok and type(module)=="table" and type(module.new)=="function" then newTextBuffer=module.new end
    end
end
local intent=0
local stats={started=0,resumes=0,published=0,cancelled=0,failed=0,active=0,maxResumeMS=0,totalResumeMS=0,maxPublishMS=0}
M.ExportDiagnostics=stats
local function shown(f)return f and f.IsShown and f:IsShown()end
local function same(a,b)return a==b or a~=a and b~=b end
local function capture(p)local values={};for key,value in pairs(p)do values[key]=value end;return values end
local function unchanged(p,values)
    for key,value in pairs(values)do if not same(rawget(p,key),value)then return false end end
    for key,value in pairs(p)do if not same(values[key],value)then return false end end
    return true
end
local function baseCurrent(j)
    if M.db~=j.db or j.db.history~=j.history or M.demoPulls~=j.demo then return false end
    if j.owner and not shown(j.owner)then return false end
    local current=M:ArchiveExportScope()
    if #current~=#j.roots then return false end
    for n,p in ipairs(current)do if p~=j.roots[n]then return false end end
    return true
end
local function dataCurrent(j)
    if j.intent~=intent or not baseCurrent(j)or j.epoch~=(M.exportSourceEpoch or 0)then return false end
    for p,values in pairs(j.bindings)do if not unchanged(p,values)then return false end end
    return true
end
local function quiet()
    if frame then frame:SetScript("OnUpdate",nil);frame:Hide()end
end
local function cancel(reason,notice)
    local old=job;if not old then return end
    intent=intent+1;M.exportPublishSerial=(M.exportPublishSerial or 0)+1
    job=nil;old.closed=true;old.thread=nil;old.bindings=nil;old.roots=nil;old.needed=nil;old.cold=nil;old.enqueued=nil
    stats.active=0;stats.cancelled=stats.cancelled+1;stats.lastReason=reason;stats.phase="idle"
    quiet()
    if notice then M.uiMessage=__m("Export cancelled. Start again with the current data.");M:NotifyView()end
end
function M:CancelExport()
    cancel("cancelled");intent=intent+1;self.exportPublishSerial=(self.exportPublishSerial or 0)+1
    self:TickExportState()
end
local function invalidateResult()
    if not result then return end
    result=nil
    if shown(M.exportWindow)then M.exportWindow:Hide()end
end
function M:TickExportState()
    if result and(not shown(self.exportWindow)or not dataCurrent(result))then invalidateResult()end
end
function M:ArchiveExportInterested(p)return job and job.needed[p]==true end
local function beginFormat(j)
    j.cold=nil
    j.enqueued=nil
    j.bindings={};for _,p in ipairs(j.roots)do j.bindings[p]=capture(p)end
    j.epoch=M.exportSourceEpoch or 0;j.chars=M:ExportLayoutChars();j.state="formatting"
    j.thread=coroutine.create(function()
        stats.phase="formatting"
        local batch,bytes,levels,highest,lines,operations,rowCount={},0,{},0,0,0,0
        local buffer=newTextBuffer and newTextBuffer()
        local append
        if buffer then append=function(text)buffer:put(text)end
        else append=function(text)batch[#batch+1]=text end end
        local function checkpoint(force)
            if j.closed or job~=j then error("Export cancelled",0)end
            operations=operations+1
            if (force or operations%256==0)and(not debugprofilestop or debugprofilestop()-j.started>=2)then coroutine.yield()end
        end
        local function flush()
            if bytes==0 then return end
            local piece=buffer and buffer:get()or table.concat(batch);if not buffer then batch={}end;bytes=0
            local level=1
            while levels[level]do
                piece=levels[level]..piece;levels[level]=nil;level=level+1
                checkpoint(true)
            end
            levels[level]=piece;highest=math.max(highest,level)
        end
        local function add(value)
            local text=type(value)=="number"and tostring(value)or value
            if type(text)~="string"then error("Invalid export row")end
            if rowCount>0 then append("\n");bytes=bytes+1 end
            append(text);bytes=bytes+#text;rowCount=rowCount+1
            local at=1
            while true do
                local last=string.find(text,"\n",at,true)
                lines=lines+math.max(1,math.ceil(((last or #text+1)-at)/j.chars))
                checkpoint()
                if not last then break end
                at=last+1
            end
            if bytes>=32768 then flush()end
        end
        for n,p in ipairs(j.roots)do
            if n>1 then add("")end
            M:WriteExportLines(p,add,true)
        end
        stats.phase="joining";flush()
        local value
        for level=highest,1,-1 do if levels[level]then
            value=value and value..levels[level]or levels[level];levels[level]=nil
            checkpoint(true)
        end end
        return value or "",{chars=j.chars,lines=lines}
    end)
end
local function tick()
    local j=job;if not j then quiet();return end
    if not baseCurrent(j)then cancel("scope",true);return end
    if InCombatLockdown and InCombatLockdown()or M.db.current then return end
    if j.state=="waiting"then
        local waiting=false
        for _,p in ipairs(j.roots)do if M:IsArchivedPull(p)then
            if rawget(p,"archiveError")then cancel("unavailable");M.uiMessage=__m("Export unavailable. Original data retained.");M:NotifyView();return end
            if j.cold[p]and not unchanged(p,j.cold[p])then cancel("source",true);return end
            waiting=true
            if not j.enqueued[p]then
                local ok,why=M:QueueHistoryRead(p,"export")
                if ok then j.enqueued[p]=true
                elseif why=="capacity"then break end
            end
        end end
        if waiting then return end
        beginFormat(j)
    end
    if not dataCurrent(j)or j.chars~=M:ExportLayoutChars()then cancel("source",true);return end
    j.started=debugprofilestop and debugprofilestop()
    local thread=j.thread
    if job~=j or j.closed then return end
    local ok,value,metrics=coroutine.resume(thread);stats.resumes=stats.resumes+1
    if debugprofilestop then local ms=math.max(0,debugprofilestop()-j.started);stats.totalResumeMS=stats.totalResumeMS+ms;stats.maxResumeMS=math.max(stats.maxResumeMS,ms)end
    if job~=j or j.closed then return end
    if not dataCurrent(j)or j.chars~=M:ExportLayoutChars()then cancel("source",true);return end
    if not ok then
        cancel("error");stats.failed=stats.failed+1;M.uiMessage=__m("Export failed. Original data retained.");M:NotifyView();return
    end
    if coroutine.status(thread)~="dead"then return end
    -- Release private work before native SetText/layout callbacks can reenter.
    job=nil;j.thread=nil;stats.active=0;quiet()
    local start=debugprofilestop and debugprofilestop()
    if not dataCurrent(j)then return end
    stats.phase="publishing"
    local ok,published,why=pcall(M.ShowPreparedExport,M,value,metrics)
    if debugprofilestop then stats.maxPublishMS=math.max(stats.maxPublishMS,math.max(0,debugprofilestop()-start))end
    if not ok or published==false and why~="replaced"then
        stats.failed=stats.failed+1
        if not job then
            M.uiMessage=__m("Export failed. Original data retained.")
            if shown(M.exportWindow)then M.exportWindow:Hide()end
            M:NotifyView();stats.phase="idle"
        end
        return
    end
    if published~=false and not job and dataCurrent(j)and shown(M.exportWindow)then
        j.needed=nil
        result=j;stats.published=stats.published+1;M.uiMessage=__m("Export ready to copy.")
        if not M.exportWindow.mrfExportResultHook then
            M.exportWindow.mrfExportResultHook=true
            M.exportWindow:HookScript("OnHide",function()result=nil end)
        end
        M:NotifyView()
    elseif not job and shown(M.exportWindow)then M.exportWindow:Hide()end
    if not job then stats.phase="idle"end
end
local exportSelection=M.ExportSelection
function M:ExportSelection()
    cancel("replaced");invalidateResult()
    intent=intent+1;self.exportPublishSerial=(self.exportPublishSerial or 0)+1
    if shown(self.exportWindow)then self.exportWindow:Hide()end
    local roots=self:ArchiveExportScope()
    if #roots==0 then self.uiMessage=nil;return exportSelection(self)end
    local list,needed,cold={},{},{}
    for n,p in ipairs(roots)do list[n]=p;needed[p]=true;if self:IsArchivedPull(p)then cold[p]=capture(p)end end
    job={intent=intent,db=self.db,history=self.db.history,demo=self.demoPulls,roots=list,needed=needed,cold=cold,enqueued={},state="waiting",
        owner=shown(self.window)and self.window or shown(self.afterWindow)and self.afterWindow or nil}
    stats.started=stats.started+1;stats.active=1
    stats.phase="waiting"
    self.uiMessage=__m("Preparing export...")
    self:NotifyView()
    frame=frame or CreateFrame("Frame");self.exportWorker=frame;frame:Show();frame:SetScript("OnUpdate",tick)
end
local notify=M.Notify
function M:Notify(...)
    self.exportSourceEpoch=(self.exportSourceEpoch or 0)+1
    self.exportPublishSerial=(self.exportPublishSerial or 0)+1
    if job and(job.state=="formatting"or not baseCurrent(job))then cancel("source",true)end
    invalidateResult()
    return notify(self,...)
end
function M:NotifyView(...)
    if job and not baseCurrent(job)then cancel("scope",true)end
    self:TickExportState()
    return notify(self,...)
end
local stop=M.StopArchive
function M:StopArchive(...)
    cancel("archive_stop",true);intent=intent+1;self.exportPublishSerial=(self.exportPublishSerial or 0)+1
    invalidateResult();return stop(self,...)
end
function M:BeforeShowExport()cancel("direct_export");invalidateResult()end
M:Subscribe("RaidFailsExportWork",function(event)if event=="PULL_OPEN"then cancel("pull");invalidateResult()end end)
