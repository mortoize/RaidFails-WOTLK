local function __m(value) local L=_G["Mortoizes_RaidFails_DocumentationLocale"];return L and L:Source(value)or value end
local M = MortoizesRaidFails
-- Opt-in, lossless cold history. Schema 2 makes older readers fail closed.
local FORMAT, MAX_BYTES = "MRFArchive1", 8388608
local codec = M.StorageCodec
local function instance() return setmetatable({}, {__index=codec}) end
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
local readQueue, readHead, readTail, readSet = {},1,0,{}
local readFrame, readJob
function M:QueueHistoryRead(p)
    if not self:IsArchivedPull(p) or rawget(p,"archiveError") or readSet[p] then return end
    if readTail-readHead+1>=200 then return end
    readSet[p]=true;readTail=readTail+1;readQueue[readTail]=p
    readFrame=readFrame or CreateFrame("Frame");self.archiveReadWorker=readFrame
    readFrame:Show()
    readFrame:SetScript("OnUpdate",function(self)
        if InCombatLockdown and InCombatLockdown() or M.db.current then return end
        if not readJob then
            local value=readQueue[readHead]
            if not value then self:SetScript("OnUpdate",nil);self:Hide();return end
            readQueue[readHead]=nil;readHead=readHead+1
            local j={pull=value,payload=rawget(value,"archivePayload"),operations=0}
            local function cooperate(force)
                j.operations=j.operations+1
                if (force or j.operations%256==0) and (not debugprofilestop or debugprofilestop()-j.started>=1) then coroutine.yield() end
            end
            j.thread=coroutine.create(function()
                local decoded,why=decode(value,cooperate)
                if not decoded then error(why) end
                return decoded
            end)
            readJob=j
        end
        local j=readJob;j.started=debugprofilestop and debugprofilestop()
        local ok,value=coroutine.resume(j.thread)
        if not ok or coroutine.status(j.thread)=="dead" then
            if M:IsArchivedPull(j.pull) and rawget(j.pull,"archivePayload")==j.payload then
                if ok then
                    setmetatable(j.pull,nil)
                    for key in pairs(j.pull) do j.pull[key]=nil end
                    for key,v in pairs(value) do j.pull[key]=v==value and j.pull or v end
                else rawset(j.pull,"archiveError",tostring(value)) end
            end
            if M.archivePendingAfter==j.pull then
                if ok then M.deferredAfterReview=j.pull end
                M.archivePendingAfter=nil
            end
            readSet[j.pull]=nil;readJob=nil;M:Notify()
            if readHead>readTail then
                readQueue,readHead,readTail={},1,0;self:SetScript("OnUpdate",nil);self:Hide()
            end
        end
    end)
end
local scope=M.UIScope
function M:UIScope()
    local pulls=scope(self);local result={};local loading,unavailable=false,false
    for _,p in ipairs(pulls) do
        if self:IsArchivedPull(p) then
            if rawget(p,"archiveError") then unavailable=true
            else self:QueueHistoryRead(p);loading=true end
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
            self.archivePendingAfter=p;self:QueueHistoryRead(p);return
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
local worker, job, cursor, mode
local function halt(reason)
    job=nil;M.archiveRunning=false;M.archiveLastResult=reason
    if worker then worker:SetScript("OnUpdate",nil);worker:Hide() end
end
function M:StopArchive()
    halt("cancelled");self.archivePendingAfter=nil;readQueue,readHead,readTail,readSet={},1,0,{};readJob=nil
    if readFrame then readFrame:SetScript("OnUpdate",nil);readFrame:Hide() end
end
local function step()
    if busy() then halt("paused: combat, encounter or review opened; run the command again");return end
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
        if mode=="expand" and (readJob or readHead<=readTail) then return end
        halt("complete");return
    end
    local index=cursor;cursor=cursor+1
    if mode=="expand" then
        if M:IsArchivedPull(p) then M:QueueHistoryRead(p) end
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
    if self.archiveRunning or readJob or readHead<=readTail then return nil,"Archive operation already running" end
    mode=action=="expand" and "expand" or "compact";cursor=1;job=nil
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
