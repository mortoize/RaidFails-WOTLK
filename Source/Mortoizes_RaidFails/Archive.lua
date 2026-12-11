local function __m(value) local L=_G["Mortoizes_RaidFails_DocumentationLocale"];return L and L:Source(value)or value end
local M = MortoizesRaidFails
-- Opt-in, lossless cold history. Schema 2 makes older readers fail closed.
local FORMAT, MAX_BYTES = "MRFArchive1", 8388608
local function instance() return M.NewStorageCodecInstance() end
local function checksum(text, cooperate)
    local a,b,i,blocks=1,0,1,0
    local byte=string.byte
    while i+15<=#text do
        local p,q,r,s,t,u,v,w,x,y,z,j,k,l,m,n=byte(text,i,i+15)
        b=b+16*a+16*p+15*q+14*r+13*s+12*t+11*u+10*v+9*w+8*x+7*y+6*z+5*j+4*k+3*l+2*m+n
        a=a+p+q+r+s+t+u+v+w+x+y+z+j+k+l+m+n
        i=i+16;blocks=blocks+1
        if blocks==300 then a=a%65521;b=b%65521;blocks=0;if cooperate then cooperate(true) end end
    end
    while i<=#text do a=a+byte(text,i);b=b+a;i=i+1 end
    return (b%65521)*65536+(a%65521)
end

function M:IsArchivedPull(p) return type(p)=="table" and rawget(p,"archiveFormat")~=nil end
local function decode(p, cooperate, trustedChecksum)
    if p.archiveFormat~=FORMAT or type(p.archivePayload)~="string" or #p.archivePayload>MAX_BYTES
        or type(p.archiveFields)~="table" or (not trustedChecksum and checksum(p.archivePayload,cooperate)~=p.archiveChecksum) then
        return nil,"Invalid archive header or checksum"
    end
    local reader=instance();local read=reader._ReadObject;local objects,depth=0,0
    reader._ReadObject=function(self,...)
        objects=objects+1;depth=depth+1
        if cooperate then cooperate() end
        if objects>2000000 or depth>64 then error("Archive object budget exceeded") end
        local value=read(self,...);depth=depth-1;return value
    end
    local ok,value,extra
    if cooperate then value,extra=reader:DeserializeValue(p.archivePayload);ok=true
    else ok,value,extra=reader:Deserialize(p.archivePayload) end
    if not ok or extra~=nil or type(value)~="table" or value.id~=p.id or type(value.incidents)~="table"
        or type(value.roster)~="table" then return nil,"Invalid archive payload" end
    return value
end
function M:MaterializeHistory(p)
    if not self:IsArchivedPull(p) then return p end
    if rawget(p,"archiveError") then return nil,p.archiveError end
    local value,why=decode(p)
    if not value then rawset(p,"archiveError",why);return nil,why end
    -- Preserve the root pointer held by selection/after-encounter views.
    setmetatable(p,nil)
    for key in pairs(p) do p[key]=nil end
    for key,v in pairs(value) do p[key]=v==value and p or v end
    return p
end
local archiveMeta={__index=function(p,key)
    local fields=rawget(p,"archiveFields")
    if fields and fields[key] then
        local full=M:MaterializeHistory(p)
        if full then return rawget(full,key) end
    end
end}
local initialize=M.InitializeStore
function M:InitializeStore(db,char,now)
    for _,p in ipairs(db.history or {}) do if self:IsArchivedPull(p) then setmetatable(p,archiveMeta) end end
    return initialize(self,db,char,now)
end
local pending=M.HasPendingReview
function M:HasPendingReview(p)
    if self:IsArchivedPull(p) then
        -- Unknown/broken entries are always retained, never silently trimmed.
        if p.archiveFormat~=FORMAT or rawget(p,"archiveError") then return true end
        return p.archivePending~=false
    end
    return pending(self,p)
end
-- Retention protection is separate from the truthful cached review status.
function M:TrimHistory()
    for n=#self.db.history,self.db.maxPulls+1,-1 do
        local p=self.db.history[n]
        if not self:IsArchivedPull(p) and not self:HasPendingReview(p) then table.remove(self.db.history,n) end
    end
end
local copy=M.Copy
function M:Copy(value)
    if self:IsArchivedPull(value) then
        local full,why=self:MaterializeHistory(value)
        if not full then error(why) end
    end
    return copy(self,value)
end
-- UI reads use their own private coroutine/codec instance. A first review
-- must not move the saved login cost into one long rendering callback.
local scope=M.UIScope
function M:ArchiveExportScope()return scope(self)end
local readJobs,readCount,readSerial={},0,0
local readFrame,readGeneration,readActive=nil,0,nil
local readStats={queued=0,started=0,resumes=0,completed=0,cancelled=0,failed=0,restarts=0,peakJobs=0}
M.ArchiveReadDiagnostics=readStats
local function retained(db,history,p)
    if M.db~=db or db.history~=history or type(history)~="table"then return false end
    for _,value in ipairs(history)do if value==p then return true end end
    return false
end
local function membership()
    local present={}
    for _,p in ipairs(M.db and M.db.history or {})do present[p]=true end
    return present
end
local function same(a,b)return a==b or a~=a and b~=b end -- preserve codec NaN scalars
local function readCurrent(j,present)
    if M.db~=j.db or j.db.history~=j.history then return false end
    if present then if not present[j.pull]then return false end
    elseif not retained(j.db,j.history,j.pull)then return false end
    -- Bind every raw header field, not just the immutable payload string.
    -- Presentation Notify calls must not invalidate an unchanged cold source.
    for key,value in pairs(j.header)do if not same(rawget(j.pull,key),value)then return false end end
    for key,value in pairs(j.pull)do if not same(j.header[key],value)then return false end end
    local fields=rawget(j.pull,"archiveFields")
    if type(fields)~="table"then return true end -- unchanged malformed header is reported by decode
    for key,value in pairs(j.fields)do if not same(rawget(fields,key),value)then return false end end
    for key,value in pairs(fields)do if not same(j.fields[key],value)then return false end end
    return true
end
local function release(j,cancelled)
    if readJobs[j.pull]~=j then return end
    readJobs[j.pull]=nil;readCount=readCount-1;j.closed=true;j.thread=nil
    if readActive==j then readActive=nil end
    if cancelled and M.archivePendingAfter==j.pull then M.archivePendingAfter=nil end
    if cancelled then readStats.cancelled=readStats.cancelled+1 end
end
local function visible(f)return f and f.IsShown and f:IsShown()end
local function uiInterest()
    local selected={}
    if visible(M.window)then for _,p in ipairs(scope(M))do selected[p]=true end end
    return selected
end
local function priority(j,selected)
    if j.owners.export and M.ArchiveExportInterested and M:ArchiveExportInterested(j.pull)then return 0 end
    if j.owners.after and M.archivePendingAfter==j.pull then return 1 end
    if j.owners.ui and selected[j.pull]then return 1 end
    if j.owners.explicit then return 2 end
end
local function quiet()
    if readCount==0 and readFrame then readFrame:SetScript("OnUpdate",nil);readFrame:Hide()end
end
local function readStep(self)
    -- Remove abandoned/stale graphs even while actual decoding is paused.
    local selected=uiInterest();local present=membership();local nextJob,nextPriority
    for _,j in pairs(readJobs)do
        local rank=priority(j,selected)
        if not rank or not readCurrent(j,present)then
            release(j,true)
            if M.archivePendingAfter==j.pull then M.archivePendingAfter=nil end
        elseif not nextJob or rank<nextPriority or rank==nextPriority and j.serial<nextJob.serial then
            nextJob,nextPriority=j,rank
        end
    end
    quiet()
    if not nextJob or InCombatLockdown and InCombatLockdown()or M.db.current then return end
    local j=nextJob;local generation=readGeneration
    if readActive~=j then
        -- Only one partially decoded graph stays alive. An explicit request
        -- survives preemption, but restarts instead of retaining hidden graphs.
        if readActive and readActive.thread then
            readActive.thread=nil;readActive.operations=0;readStats.restarts=readStats.restarts+1
        end
        readActive=j
    end
    if not j.thread then
        local function cooperate(force)
            if j.closed then error("Archive read cancelled",0)end
            j.operations=j.operations+1
            if (force or j.operations%256==0)and(not debugprofilestop or debugprofilestop()-j.started>=1)then coroutine.yield()end
        end
        j.thread=coroutine.create(function()
            local decoded,why=decode(j.header,cooperate)
            if not decoded then error(why)end
            return decoded
        end)
        readStats.started=readStats.started+1
    end
    j.started=debugprofilestop and debugprofilestop()
    local thread=j.thread
    if generation~=readGeneration or j.closed then return end
    local ok,value=coroutine.resume(thread);readStats.resumes=readStats.resumes+1
    -- Provider/timer/UI hooks can replace the whole queue during a resume.
    if generation~=readGeneration or readJobs[j.pull]~=j then return end
    if not readCurrent(j)or not priority(j,uiInterest())then release(j,true);quiet();return end
    if not ok or coroutine.status(thread)=="dead"then
        if ok then
            setmetatable(j.pull,nil)
            for key in pairs(j.pull)do j.pull[key]=nil end
            for key,v in pairs(value)do j.pull[key]=v==value and j.pull or v end
            readStats.completed=readStats.completed+1
        else rawset(j.pull,"archiveError",tostring(value));readStats.failed=readStats.failed+1 end
        if M.archivePendingAfter==j.pull then
            if ok then M.deferredAfterReview=j.pull end
            M.archivePendingAfter=nil
        end
        release(j);M:Notify();quiet()
    end
end
function M:QueueHistoryRead(p,owner)
    owner=owner or "explicit"
    if owner~="explicit"and owner~="ui"and owner~="after"and owner~="export"then return nil,"owner"end
    if not self:IsArchivedPull(p)or rawget(p,"archiveError")then return nil,"unavailable"end
    local j=readJobs[p]
    if j and not readCurrent(j)then release(j,true);j=nil end
    if not j then
        if readCount>=200 then
            local selected,present=uiInterest(),membership()
            for _,old in pairs(readJobs)do
                if not priority(old,selected)or not readCurrent(old,present)then release(old,true)end
            end
        end
        -- The old queue could retain200waiting +1active. Reserve that201st
        -- descriptor for current UI/after/export interest while expand is full.
        if readCount>=(owner=="explicit"and 200 or 201)then return nil,"capacity"end
        if not self.db or not retained(self.db,self.db.history,p)then return nil,"source"end
        readSerial=readSerial+1
        local header,fields={},{}
        for key,value in pairs(p)do header[key]=value end
        local mask=rawget(p,"archiveFields")
        if type(mask)=="table"then for key,value in pairs(mask)do fields[key]=value end end
        j={pull=p,db=self.db,history=self.db.history,header=header,fields=fields,owners={},serial=readSerial,operations=0}
        readJobs[p]=j;readCount=readCount+1;readStats.queued=readStats.queued+1
        readStats.peakJobs=math.max(readStats.peakJobs,readCount)
    end
    j.owners[owner]=true
    readFrame=readFrame or CreateFrame("Frame");self.archiveReadWorker=readFrame
    readFrame:Show();readFrame:SetScript("OnUpdate",readStep)
    return true
end
function M:UIScope()
    local pulls=scope(self);local result={};local loading,unavailable=false,false
    for _,p in ipairs(pulls) do
        if self:IsArchivedPull(p) then
            if rawget(p,"archiveError") then unavailable=true
            else self:QueueHistoryRead(p,self.window and "ui"or "explicit");loading=true end
        else result[#result+1]=p end
    end
    self.archiveUILoading=loading
    self.archiveUIUnavailable=unavailable
    if unavailable then self.uiMessage="Selected encounter data unavailable. Original archive retained."
    elseif loading then self.uiMessage="Loading retained encounter data..." end
    if loading or unavailable then return {} end -- never show partial totals as a full selection
    return result
end
local showAfter=M.ShowAfterEncounter
if showAfter then
    function M:ShowAfterEncounter(p)
        if self:IsArchivedPull(p) then
            if rawget(p,"archiveError") then self:Print(__m("Stored pull unavailable; original archive retained"));return nil end
            if self.archivePendingAfter~=p then self:Print(__m("Loading retained encounter data...")) end
            self.archivePendingAfter=p;self:QueueHistoryRead(p,"after");return
        end
        self.archivePendingAfter=nil
        return showAfter(self,p)
    end
end
local showMain=M.ShowUI
if showMain then
    function M:ShowUI(...)self.archivePendingAfter=nil;return showMain(self,...)end
end
M:Subscribe("RaidFailsArchive",function(event)if event=="PULL_OPEN" then M.archivePendingAfter=nil end end)
local refresh=M.RefreshUI
if refresh then
    function M:RefreshUI()
        refresh(self)
        if self.status then
            if self.archiveUIUnavailable then self.status:SetText(__m("Selected encounter data unavailable. Original archive retained."))
            elseif self.archiveUILoading then self.status:SetText(__m("Loading retained encounter data...")) end
        end
    end
end

local exportSelection=M.ExportSelection
if exportSelection then
    function M:ExportSelection()
        self:UIScope()
        if self.archiveUILoading or self.archiveUIUnavailable then return nil,self.uiMessage end
        return exportSelection(self)
    end
end

local export=M.Export
function M:Export(p,noWindow)
    p=p or self.selected or self.db.current or self.db.history[1]
    if p then
        local full,why=self:MaterializeHistory(p)
        if not full then return nil,why end
    end
    return export(self,p,noWindow)
end
local notify=M.Notify
function M:Notify(...)
    self.archiveEpoch=(self.archiveEpoch or 0)+1
    return notify(self,...)
end
local function shown(f)return f and f.IsShown and f:IsShown()end
local function busy()
    return not M.db or M.db.current or InCombatLockdown and InCombatLockdown()
        or shown(M.window) or shown(M.afterWindow) or shown(M.inspectorWindow) or shown(M.exportWindow)
end
function M:ArchiveStatus()
    local packed,hot,bytes,broken=0,0,0,0
    for _,p in ipairs(self.db and self.db.history or {}) do
        if self:IsArchivedPull(p) then
            packed=packed+1;bytes=bytes+#(p.archivePayload or "")
            if rawget(p,"archiveError") then broken=broken+1 end
        else hot=hot+1 end
    end
    return {packed=packed,hot=hot,bytes=bytes,broken=broken,running=self.archiveRunning or false}
end
local worker, job, cursor, mode, archiveDB, archiveHistory
local function halt(reason)
    job=nil;archiveDB,archiveHistory,cursor,mode=nil,nil,nil,nil
    M.archiveRunning=false;M.archiveLastResult=reason
    if worker then worker:SetScript("OnUpdate",nil);worker:Hide() end
end
function M:StopArchive()
    halt("cancelled");self.archivePendingAfter=nil;readGeneration=readGeneration+1
    for _,j in pairs(readJobs)do release(j,true)end
    readJobs={};readCount=0
    if readFrame then readFrame:SetScript("OnUpdate",nil);readFrame:Hide() end
end
local function step()
    if M.db~=archiveDB or M.db.history~=archiveHistory then halt("cancelled: archive source changed");return end
    if mode=="expand"then
        if InCombatLockdown and InCombatLockdown()or M.db.current then return end
    elseif busy()then halt("paused: combat, encounter or review opened; run the command again");return end
    if job then
        if job.epoch~=(M.archiveEpoch or 0) then job=nil;return end
        job.started=debugprofilestop and debugprofilestop()
        local ok,result=coroutine.resume(job.thread)
        if not ok then halt("Archive failed; original data retained: "..tostring(result));return end
        if coroutine.status(job.thread)=="dead" then
            if M.db.history[job.index]==job.pull and job.epoch==(M.archiveEpoch or 0) then
                local p=job.pull
                setmetatable(p,nil);for key in pairs(p) do p[key]=nil end
                for key,value in pairs(result) do p[key]=value end
                setmetatable(p,archiveMeta)
                M.db.schema=math.max(M.db.schema or 1,2)
            end
            job=nil
        end
        return
    end
    local p=M.db.history[cursor]
    if not p then
        if mode=="expand" and readCount>0 then return end
        halt("complete");return
    end
    local index=cursor;cursor=cursor+1
    if mode=="expand" then
        if M:IsArchivedPull(p)and not rawget(p,"archiveError")then
            local ok,why=M:QueueHistoryRead(p)
            if not ok and why=="capacity"then cursor=index end
        end
        return
    end
    if M:IsArchivedPull(p) or p==M.db.current or p.status~="FINAL" then return end
    local now=GetTime()
    -- A valid final-pull correction may still arrive during this window.
    if type(p.finalized)=="number" and now>=p.finalized and now-p.finalized<=30 then return end
    local protected=pending(M,p)
    local record={archiveFormat=FORMAT,archivePending=protected,archiveFields={}}
    for key,value in pairs(p) do
        if type(value)=="table" then record.archiveFields[key]=true
        else record[key]=value end
    end
    local current={index=index,pull=p,epoch=M.archiveEpoch or 0,operations=0}
    local function cooperate(force)
        current.operations=current.operations+1
        if (force or current.operations%256==0) and (not debugprofilestop or not current.started or debugprofilestop()-current.started>=1) then
            coroutine.yield()
        end
    end
    current.thread=coroutine.create(function()
        local writer=instance();writer._cooperate=cooperate
        local payload=writer:SerializeEx({errorOnUnserializableType=true},p)
        if #payload>MAX_BYTES then error("Archive size limit exceeded") end
        record.archivePayload=payload;record.archiveChecksum=checksum(payload,cooperate)
        local verified,why=decode(record,cooperate,true)
        if not verified then error(why) end
        -- Commit is postponed until the next resume returns. Review mutations
        -- invalidate the epoch and leave the original root completely intact.
        return record
    end)
    job=current
end
function M:StartArchive(action)
    if busy() then return nil,"Close review windows and leave combat before compacting history" end
    if self.archiveRunning or readCount>0 then return nil,"Archive operation already running" end
    mode=action=="expand" and "expand" or "compact";cursor=1;job=nil
    archiveDB,archiveHistory=self.db,self.db.history
    worker=worker or CreateFrame("Frame");self.archiveWorker=worker
    self.archiveRunning=true;worker:Show();worker:SetScript("OnUpdate",step)
    return true
end
-- Deliberately opt-in: no login, combat, logout or network-triggered migration.
local slash=SlashCmdList.MORTOIZESRAIDFAILS
SlashCmdList.MORTOIZESRAIDFAILS=function(msg)
    local command=(msg or ""):lower():match("^%s*archive%s*(.-)%s*$")
    if command~=nil then
        if command=="stop" then M:StopArchive()
        elseif command=="compact" or command=="expand" then
            local ok,why=M:StartArchive(command);if not ok then M:Print(why) end
        else local s=M:ArchiveStatus();M:Print(string.format(__m("Archive: %d packed / %d hot / %d bytes / %d unavailable; %s"),s.packed,s.hot,s.bytes,s.broken,M.archiveLastResult or "ready")) end
        return
    end
    if (msg or ""):lower():match("^%s*after%s*$") then
        local selected=scope(M)[1]
        if selected and M:IsArchivedPull(selected) and M.ShowAfterEncounter then M:ShowAfterEncounter(selected);return end
    end
    return slash(msg)
end
