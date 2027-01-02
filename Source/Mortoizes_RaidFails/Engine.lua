-- Original 3.3.5a, Lua 5.1. No LibFail global or external saved data writes.
local M = { version = "0.10.11-RC1", schema = 3, rules = {}, listeners = {} }
MortoizesRaidFails = M
M.title = "|cff76b8e7Mortoize's|r |cffd7b56dRaid Fails|r"
M.severityAmounts={MINOR=10,MEDIUM=25,MAJOR=50,WIPE=100}
function M:Copy(t)
    if type(t) ~= "table" then return t end
    local r = {}; for k,v in pairs(t) do r[k] = self:Copy(v) end; return r
end
function M:Text(en) return en end
function M:InitializeStore(db, char, now)
    if db.schema and db.schema > self.schema then return nil, "future_schema" end
    db.schema, db.rules, db.history = (db.schema==2 or db.schema==3) and db.schema or 1, db.rules or {}, db.history or {}
    if db.enabled == nil then db.enabled = true end
    db.language = "enUS"
    db.maxPulls = math.max(5, math.min(50, tonumber(db.maxPulls) or 20))
    db.serial = tonumber(db.serial) or 0
    db.dkp = db.dkp or { enabled=false, mode="REVIEW", cap=100 }
    local oldCap=tonumber(db.dkp.cap) or 100
    db.dkp.cap = math.max(0, math.min(100, math.floor(oldCap)))
    if oldCap~=db.dkp.cap then db.legacyDkpCap=oldCap end
    for id,p in pairs(db.rules) do
        local old=tonumber(p.dkp) or 0
        p.dkp=math.max(0,math.min(100,math.floor(old)))
        if old~=p.dkp then db.legacyDkpAmounts=db.legacyDkpAmounts or {};db.legacyDkpAmounts[id]=old end
    end
    self.db, self.char = db, char
    -- Reload cannot prove encounter completion. Preserve interrupted evidence.
    if db.current then
        local p = db.current; p.status, p.result, p.ended = "FINAL", "INTERRUPTED", now
        p.coverage = "reload_gap"; table.insert(db.history, 1, p); db.current = nil
    end
    while #db.history > db.maxPulls do table.remove(db.history) end
    return true
end
function M:Notify() self.dirty = true end
function M:Subscribe(key, callback)
    if type(key)~="string" or type(callback)~="function" then return false end
    self.listeners[key]=callback;return true
end
function M:Unsubscribe(key) self.listeners[key]=nil end
function M:Emit(event)
    for _,fn in pairs(self.listeners) do pcall(fn,event,self:GetEncounterSnapshot()) end
end
function M:RegisterRule(id, rule) rule.id=id; self.rules[id]=rule end
function M:Policy(id)
    local p=self.db.rules[id] or {}; return {enabled=self.rules[id].supported~=false and p.enabled~=false, severity=p.severity or "MINOR",dkp=math.max(0,math.min(100,tonumber(p.dkp) or 10))}
end
function M:SetDkpCap(value)
    self.db.dkp.cap=math.max(0,math.min(100,math.floor(tonumber(value) or 0)))
    self:Notify()
end
function M:Start(meta, now)
    if not self.db or not self.db.enabled then return nil,"disabled" end
    if self.db.current then
        if self.db.current.status=="ACTIVE" then return nil,"already_active" end
        self:Finalize(now)
    end
    if not self.db.raidRunVersion and #self.db.history>=200 then return nil,"Review history full: export and archive old encounters" end
    local raidKey=self.bossRaid and self.bossRaid[tostring(meta.boss)]
    if raidKey then local ok,why=self:EnsureRaidPack(raidKey);if not ok then return nil,why end end
    self.db.serial=self.db.serial+1
    local p={id=tostring(meta.observer)..":"..tostring(meta.epoch)..":"..self.db.serial,
        raidKey=raidKey,boss=tostring(meta.boss), name=tostring(meta.name or meta.boss), mode=meta.mode or "unknown",
        started=now, epoch=meta.epoch, status="ACTIVE", result="UNKNOWN", source=meta.source or "manual",
        observer=meta.observer, roster=self:Copy(meta.roster or {}), incidents={}, assignments={},timeline={},
        mechanicContextVersion=1,mechanicAssignments=self:Copy(self.db.mechanicAssignments or {}),mechanicOptions=self:Copy(self.db.mechanicOptions or {}),
        afterEncounter=self:Copy(self.db.afterEncounter), autoReview=self.db.autoReview, policy={}, dkp=self:Copy(self.db.dkp), coverage="local_observer", dropped=0, rulePack=self.version}
    for id in pairs(self.rules) do p.policy[id]=self:Policy(id) end
    self.reportQueue=nil;self.pendingReview=nil;self.db.current=p; self.episodes={}; self.aura={}; self.selected=p;self.selectedIncident=nil;self.reviewGUID=nil
    if self.ResetMechanicContext then self:ResetMechanicContext() end
    self:Notify();self:Emit("PULL_OPEN"); return p.id
end
function M:End(result, now)
    local p=self.db and self.db.current
    if not p or p.status~="ACTIVE" then return false end
    p.status,p.result,p.ended,p.finalizeAt="ENDING",result,now,now+2
    self:Notify();self:Emit("PULL_ENDING"); return true
end
function M:Finalize(now)
    local p=self.db and self.db.current; if not p then return end
    if p.status=="ACTIVE" then return end
    p.status="FINAL"; p.finalized=now; p.finalizeAt=nil
    table.insert(self.db.history,1,p)
    if self.TrimHistory then self:TrimHistory() end
    self:Emit("PULL_CLOSED");self.db.current=nil; self.episodes={}; self.aura={}; self.selected=p; self:Notify()
    if self.AfterEncounter then self:AfterEncounter(p) elseif self.db.autoReview and #p.incidents>0 then self.pendingReview=p end
end
function M:SetDkpEnabled(on)
    self.db.dkp.enabled=on
    if not on and self.db.current then self.db.current.dkp.enabled=false; self.db.current.dkpStopped=true end
    self:Notify()
end
function M:AddIncident(id, e, key)
    local p=self.db.current; local rule=self.rules[id]
    if not p or not rule or not p.policy[id] or not p.policy[id].enabled then return end
    if rule.boss~=p.boss then return end
    if rule.playerOnly and not p.roster[e.destGUID] then return end
    local epoch=self.mechanicQueryEpoch
    local interpretation=self.ClassifyMechanic and self:ClassifyMechanic(id,e)
    if self.db.current~=p or self.mechanicQueryEpoch~=epoch then return end
    key=id..":"..tostring(key or e.destGUID or "raid")
    if interpretation then key=key..":"..tostring(e.sourceGUID)..":"..interpretation.state end
    local i=self.episodes[key]
    if not i or e.time-i.last>(rule.gap or 3) then
        if #p.incidents>=500 then p.dropped=p.dropped+1; return end
        i={id=p.id..":"..(#p.incidents+1),rule=id,first=e.time,last=e.time,
            target=e.destName or "?",targetGUID=e.destGUID,actor=e.sourceName,actorGUID=e.sourceGUID,
            verdict="OBSERVATION",quality="local",count=0,damage=0,evidence={},affected={},
            afterEnd=e.time> (p.ended or math.huge),proposed=p.policy[id].dkp,severity=p.policy[id].severity,review="PENDING"}
        p.incidents[#p.incidents+1]=i;self.episodes[key]=i
    end
    i.last=e.time; i.count=i.count+1; i.damage=i.damage+(e.amount or 0)
    if rule.participant=="source" then
        i.affected[e.sourceGUID]=e.sourceName or "?";i.target=e.sourceName or "?";i.targetGUID=e.sourceGUID
    elseif e.destGUID then i.affected[e.destGUID]=e.destName or "?" end
    if interpretation then
        local guid=rule.participant=='source' and e.sourceGUID or e.destGUID
        if guid then i.mechanicPlayers=i.mechanicPlayers or {};i.mechanicPlayers[guid]=self:Copy(interpretation) end
    end
    if rule.observationSummary then i.summary=rule.observationSummary;i.eventTitle=rule.en end
    i.manaDrained=(i.manaDrained or 0)+(e.powerType==0 and e.drained or 0)
    i.healing=(i.healing or 0)+(e.healAmount or 0)
    if #i.evidence<24 then local evidence=self:Copy(e);evidence.mechanic=self:Copy(interpretation);i.evidence[#i.evidence+1]=evidence else i.omitted=(i.omitted or 0)+1 end
    self:Notify(); return i
end
function M:Observe(e)
    local p=self.db and self.db.current
    if type(e)~='table' or type(e.event)~='string' then return end
    if p and p.localWipeReason then return end
    if not p or not self.db.enabled or type(e.time)~="number" or e.time<p.started then return end
    if p.status=="ENDING" and e.time>p.finalizeAt then return end
    local epoch=self.mechanicQueryEpoch
    if self.TrackMechanicEvent then self:TrackMechanicEvent(e) end
    if self.db.current~=p or self.mechanicQueryEpoch~=epoch then return end
    if self:IsEncounterContextSpell(p,e.spellId) or e.event=="UNIT_DIED" or e.event=="SPELL_RESURRECT" or e.event=="SPELL_INTERRUPT" or e.event=="SPELL_DISPEL" or e.event=="SPELL_STOLEN" then
        if #p.timeline<2000 then p.timeline[#p.timeline+1]=self:Copy(e) else p.timelineDropped=(p.timelineDropped or 0)+1 end
        self:Notify()
    end
    if self.db.current~=p or self.mechanicQueryEpoch~=epoch then return end
    if self.ProcessRules then self:ProcessRules(e) end
end
-- Local, versioned integration. This is not a remote command or money API.
function M:PublishAssignmentResult(x)
    local p=self.db and self.db.current
    if type(x)~="table" or not p or x.schemaVersion~=1 or x.pullId~=p.id then return nil,"schema_or_pull" end
    local function revision(n) return type(n)=="number" and n>=1 and n<=2147483647 and n==math.floor(n) end
    if type(x.assignmentId)~="string" or #x.assignmentId==0 or #x.assignmentId>128 or not revision(x.resultRevision) then return nil,"invalid_identity" end
    local valid={SUCCESS=true,DEVIATION=true,UNKNOWN=true,CANCELLED=true}
    if not valid[x.result] or not revision(x.planRevision) or not revision(x.coordinatorEpoch) then return nil,"invalid_result" end
    local old=p.assignments[x.assignmentId]
    if old and (x.coordinatorEpoch<old.coordinatorEpoch or (x.coordinatorEpoch==old.coordinatorEpoch and x.resultRevision<=old.resultRevision)) then return false,"stale" end
    if old and x.coordinatorEpoch==old.coordinatorEpoch and x.planRevision<old.planRevision then return false,"stale_plan" end
    local count=0;for _ in pairs(p.assignments) do count=count+1 end
    if not old and count>=200 then return nil,"capacity" end
    local r={}
    for _,k in ipairs({"assignmentId","resultRevision","planRevision","coordinatorEpoch","result","casterGUID","targetGUID","spellFamily","producerVersion","reason"}) do
        local v=x[k];if type(v)=="string" then r[k]=v:sub(1,256) elseif type(v)=="number" then r[k]=v end
    end
    -- Producer verdict remains a producer verdict, never automatically a sanction.
    p.assignments[x.assignmentId]=r;self:Notify();return true
end
function M:GetEncounterSnapshot()
    local p=self.db and self.db.current;if not p then return nil end
    return {schemaVersion=1,pullId=p.id,boss=p.boss,mode=p.mode,status=p.status,started=p.started}
end
function M:Review(p,id,decision,reason,actor)
    if not p or p.status~="FINAL" then return nil,"not_final" end
    if decision~="INCLUDE" and decision~="EXCLUDE" then return nil,"decision" end
    if type(reason)~="string" or not reason:find("%S") then return nil,"reason_required" end
    for _,i in ipairs(p.incidents) do if i.id==id then
        i.decisions=i.decisions or {}
        if #i.decisions>=10 then return nil,"review_history_full" end
        i.decisions[#i.decisions+1]={decision=decision,reason=reason:sub(1,200),actor=actor,responsibleGUID=i.responsibleGUID}
        i.review=decision;i.reviewReason=reason:sub(1,200);i.reviewer=actor
        i.manualDecision=true;self:Notify();return true
    end end
    return nil,"incident_missing"
end
function M:Preview(p)
    local out={total=0,players={},eligible=false,reason="No validated GuildDKP settlement adapter"}
    if not p then return out end
    out.policyEnabled=p.dkp.enabled and self.db.dkp.enabled and not p.dkpStopped
    for _,i in ipairs(p.incidents) do
        if i.review=="INCLUDE" and not i.afterEnd then
            -- Affected target is not assumed to be the culprit. Explicit manual owner required.
            local guid=i.responsibleGUID
            if guid and p.roster[guid] then
                local n=out.players[guid] or {name=p.roster[guid],amount=0};out.players[guid]=n
                n.amount=math.min(p.dkp.cap,n.amount+(i.proposed or 0))
            end
        end
    end
    for _,n in pairs(out.players) do out.total=out.total+n.amount end
    return out
end
