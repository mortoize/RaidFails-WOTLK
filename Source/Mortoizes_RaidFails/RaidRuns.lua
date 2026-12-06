-- A RAID run owns all its pulls. Neither a boss name nor a calendar day is a run ID.
local M=MortoizesRaidFails
local function limit(value)
    value=tonumber(value)
    if not value or value~=value or value==math.huge or value==-math.huge then value=2 end
    return math.max(1,math.min(3,math.floor(value)))
end
local function state(db)
    local s=db.raidRuns
    if type(s)~="table" then s={serial=0,order={},runs={}};db.raidRuns=s end
    if type(s.order)~="table" then s.order={} end
    if type(s.runs)~="table" then s.runs={} end
    s.serial=tonumber(s.serial) or 0
    if s.serial~=s.serial or s.serial<0 or s.serial>1e12 then s.serial=0 end
    db.maxRaids=limit(db.maxRaids)
    return s
end
function M:CloseRaidRun(now,reason)
    if not self.db or self.db.current then return nil,"encounter_active" end
    local s=state(self.db);local run=s.runs[s.active]
    if run then run.closedAt=now;run.reason=reason or "manual" end
    s.active=nil;self.raidAbsentSince=nil;self.raidGroupObserved=nil
    self:TrimHistory();self:Notify();return true
end
function M:AttachRaidRun(p)
    if not p or p.demo then return end
    local s=state(self.db);local key=p.raidKey or "manual"
    local run=s.runs[s.active]
    if run and run.raidKey~=key then
        run.closedAt=p.epoch or p.started;run.reason="raid_changed";s.active=nil;run=nil
    end
    if not run then
        s.serial=s.serial+1
        local id=tostring(p.observer)..":"..tostring(p.epoch)..":run:"..s.serial
        run={id=id,raidKey=key,started=p.epoch or p.started,pulls=0}
        s.runs[id]=run;table.insert(s.order,1,id);s.active=id
    end
    p.runId=run.id;run.pulls=run.pulls+1;run.lastAt=p.epoch or p.started
    self:TrimHistory()
end
local initialize=M.InitializeStore
function M:InitializeStore(db,char,now)
    if db.schema and db.schema>self.schema then return nil,"future_schema" end
    local s=state(db)
    -- Legacy pulls cannot be grouped reliably. Their removal was authorized;
    -- current interrupted evidence and all policy/settings remain intact.
    if db.raidRunVersion~=1 then
        db.removedLegacyPulls=(tonumber(db.removedLegacyPulls) or 0)+#(db.history or {})
        db.history={};db.raidRunVersion=1
    end
    self.db=db
    if db.current then
        local id=db.current.runId
        if id and s.runs[id] then s.active=id else self:AttachRaidRun(db.current) end
    end
    local ok,why=initialize(self,db,char,now)
    if not ok then return ok,why end
    db.schema=3;self.raidAbsentSince=nil;self.raidGroupObserved=nil;self.raidWorldReady=false
    self:TrimHistory();return true
end
function M:TrimHistory()
    if not self.db or not self.db.raidRuns then return end
    local db=self.db;local s=state(db);local keep={};local count=0
    if s.active and s.runs[s.active] then keep[s.active]=true;count=1 end
    for _,id in ipairs(s.order) do
        if s.runs[id] and not keep[id] and count<db.maxRaids then keep[id]=true;count=count+1 end
    end
    local dropped={};local changed=false
    for n=#db.history,1,-1 do
        local p=db.history[n]
        -- Header scalars are sufficient; never unpack cold evidence to prune it.
        local id=rawget(p,"runId")
        if not rawget(p,"demo") and (not id or not keep[id]) then
            dropped[p]=true;table.remove(db.history,n);changed=true
        end
    end
    for n=#s.order,1,-1 do
        local id=s.order[n]
        if not keep[id] then s.runs[id]=nil;table.remove(s.order,n);changed=true end
    end
    if changed then
        -- Cancel workers before their captured indices can refer to another run.
        if self.StopArchive then self:StopArchive() end
        self.archiveEpoch=(self.archiveEpoch or 0)+1
        for _,k in ipairs({"selected","pendingReview","pendingAfterEncounter"}) do if dropped[self[k]] then self[k]=nil end end
        if dropped[self.afterPull] then
            self.afterPull=nil;self.afterIncident=nil
            if self.afterWindow then self.afterWindow:Hide() end
        end
        if dropped[self.deferredAfterReview] then self.deferredAfterReview=nil end
        if self.reportQueue and dropped[self.reportQueue.pull] then self.reportQueue=nil end
        self.scopeIds=nil;self.scopeAnchor=nil;self.selectedIncident=nil;self.reviewGUID=nil
        self:Notify()
    end
end
function M:SetRaidRetention(value)
    self.db.maxRaids=limit(value);self:TrimHistory();self:Notify()
end
local start=M.Start
function M:Start(meta,now)
    local id,why=start(self,meta,now)
    if id then self:AttachRaidRun(self.db.current) end
    return id,why
end
function M:ObserveRaidWorld(event)
    if event=="PLAYER_ENTERING_WORLD" then self.raidWorldReady=true;self.raidAbsentSince=nil
    elseif event=="PLAYER_LEAVING_WORLD" then self.raidWorldReady=false;self.raidAbsentSince=nil end
end
function M:TickRaidRun(now)
    if not self.db or not GetNumRaidMembers or not self.db.raidRuns or not self.db.raidRuns.active then return end
    if GetNumRaidMembers()>0 then self.raidGroupObserved=true;self.raidAbsentSince=nil;return end
    -- Ignore zero members during loading. After world entry, stable absence
    -- can also close a run whose group disbanded while we were disconnected.
    -- An instance exit/Release with a surviving raid group never closes it.
    if self.raidWorldReady==false or self.db.current or not (self.raidGroupObserved or self.raidWorldReady) then self.raidAbsentSince=nil;return end
    self.raidAbsentSince=self.raidAbsentSince or now
    if now-self.raidAbsentSince>=30 then self:CloseRaidRun(now,"left_raid") end
end
