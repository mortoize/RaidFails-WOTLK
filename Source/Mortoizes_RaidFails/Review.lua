local M=MortoizesRaidFails
-- Additive migration; the Cooldowns schema-1 integration remains unchanged.
-- Shared read-only presentation helpers also support runtime-only API consumers.
function M:PenaltyText(n) return (tonumber(n) and n>0 and "-"..tostring(n) or "0").." DKP" end
function M:ReviewProgress(p,i)
    local total,done=0,0
    if i.retracted or i.contextOnly or i.afterEnd then return 0,0 end
    for guid in pairs(i.affected or {}) do if self:IsReviewCandidate(i,guid) and (not p or (p.roster or {})[guid]) then
        total=total+1;if i.playerReviews and i.playerReviews[guid] then done=done+1 end
    end end
    return done,total
end
function M:PrepareReview(i)
    if i.playerReviews then return end
    i.playerReviews={}
    if i.responsibleGUID and (i.review=="INCLUDE" or i.review=="EXCLUDE") then
        i.playerReviews[i.responsibleGUID]={decision=i.review,amount=i.proposed or 0,
            reason=i.reviewReason or "Legacy manual decision",actor=i.reviewer,revision=1,legacy=true}
    end
end
function M:HasIncidentPenalty(i)
    self:PrepareReview(i)
    for _,r in pairs(i.playerReviews) do if r.decision=="INCLUDE" then return true end end
    return false
end
function M:Candidates(p,i,all)
    local rows={};self:PrepareReview(i)
    for guid,name in pairs(p.roster) do
        if all or (i.affected and i.affected[guid]) or i.playerReviews[guid] then
            rows[#rows+1]={guid=guid,name=name,involved=i.affected and i.affected[guid]~=nil,
                decision=i.playerReviews[guid],incident=i,mechanic=self:MechanicState(i,guid)}
        end
    end
    table.sort(rows,function(a,b) return a.name<b.name end);return rows
end
function M:ReviewPlayer(p,id,guid,decision,amount,reason,actor)
    if InCombatLockdown and InCombatLockdown() then return nil,"Cannot review during combat" end
    if not (p and p.demo) and self.CanReview and not self:CanReview() then return nil,"Raid leader or assistant review required" end
    if not p or p.status~="FINAL" then return nil,"Encounter is not final" end
    if not p.roster[guid] then return nil,"Select a player from this encounter" end
    if decision~="INCLUDE" and decision~="EXCLUDE" then return nil,"Invalid decision" end
    amount=tonumber(amount)
    if not amount or amount~=math.floor(amount) or amount<0 or amount>100 then return nil,"Enter a whole DKP amount from 0 to 100" end
    if reason==nil then reason="" end
    if type(reason)~="string" then return nil,"Invalid review reason" end
    if not reason:find("%S") then
        if decision=="INCLUDE" then return nil,"Enter a reason to approve a penalty" end
        reason=""
    end
    for _,i in ipairs(p.incidents) do if i.id==id then
        if (i.afterEnd or i.retracted or i.contextOnly) and decision=="INCLUDE" then return nil,"Post-end observations cannot be sanctioned" end
        if decision=='INCLUDE' and not self:CanAttributeMechanic(i,guid) then return nil,'Expected, assigned or prevented mechanic: no penalty can be approved from this observation' end
        self:PrepareReview(i);i.reviewAudit=i.reviewAudit or {}
        if #i.reviewAudit>=200 then return nil,"Review audit is full; export this encounter" end
        local previous=i.playerReviews[guid]
        local r={decision=decision,amount=amount,reason=reason:sub(1,200),actor=actor,
            revision=(previous and previous.revision or 0)+1,at=time and time() or 0,actorGUID=UnitGUID and UnitGUID("player"),actorRole=self.IsLeader and self:IsLeader() and "LEADER" or "ASSIST_OR_SOLO",
            manualAttribution=not (i.affected and i.affected[guid])}
        i.playerReviews[guid]=r
        i.reviewAudit[#i.reviewAudit+1]={guid=guid,before=self:Copy(previous),after=self:Copy(r)}
        p.reviewArchived=nil
        i.manualDecision=true;i.review="REVIEWED";p.reviewRevision=(p.reviewRevision or 0)+1;p.reviewCompleted=nil;self:Notify();return true
    end end
    return nil,"Incident missing"
end
function M:CloseIncidentWithoutPenalties(p,id,actor)
    if InCombatLockdown and InCombatLockdown() then return nil,"Cannot review during combat" end
    if not (p and p.demo) and self.CanReview and not self:CanReview() then return nil,"Raid leader or assistant review required" end
    if not p or p.status~="FINAL" then return nil,"Encounter is not final" end
    local incident;for _,i in ipairs(p.incidents or {}) do if i.id==id then incident=i;break end end
    if not incident then return nil,"Incident missing" end
    if self:HasIncidentPenalty(incident) then return nil,"This incident has approved penalties. Review those decisions before closing without penalties." end
    local pending={};for guid in pairs(incident.affected or {}) do if p.roster[guid] and self:IsReviewCandidate(incident,guid) and not incident.playerReviews[guid] then pending[#pending+1]=guid end end
    if #(incident.reviewAudit or {})+#pending>200 then return nil,"Review audit is full; export this encounter" end
    table.sort(pending)
    for _,guid in ipairs(pending) do local ok,why=self:ReviewPlayer(p,id,guid,"EXCLUDE",0,"",actor);if not ok then return nil,why end end
    return true
end
function M:SettlementStatus()
    local permission=CanEditOfficerNote and CanEditOfficerNote()
    if permission~=true and permission~=1 then return "Blocked: Officer Note write permission required" end
    return "Blocked: GuildDKP penalty adapter unavailable"
end
function M:Preview(p)
    local out={total=0,players={},eligible=false,reason=self:SettlementStatus()}
    if not p then return out end
    if p.demo then out.reason="DEMO: synthetic preview, no settlement" end
    out.policyEnabled=not p.demo and p.dkp.enabled and self.db.dkp.enabled and not p.dkpStopped
    for _,i in ipairs(p.incidents) do
        self:PrepareReview(i)
        for guid,r in pairs(i.playerReviews) do
            if r.decision=="INCLUDE" and not i.afterEnd and not i.retracted and not i.contextOnly and p.roster[guid] and self:CanAttributeMechanic(i,guid) then
                local n=out.players[guid] or {name=p.roster[guid],amount=0,incidents=0};out.players[guid]=n
                n.amount=math.min(p.dkp.cap,n.amount+r.amount);n.incidents=n.incidents+1
            end
        end
    end
    for _,n in pairs(out.players) do out.total=out.total+n.amount end
    return out
end
function M:HasPendingReview(p)
    if p.reviewArchived then return false end
    for _,i in ipairs(p.incidents or {}) do
        self:PrepareReview(i)
        for guid in pairs(i.affected or {}) do
            if not i.retracted and not i.contextOnly and not i.afterEnd and p.roster[guid] and self:IsReviewCandidate(i,guid) and not i.playerReviews[guid] then return true end
        end
        for _,r in pairs(i.playerReviews) do if r.decision=="INCLUDE" then return true end end
    end
    return false
end
function M:TrimHistory()
    -- Never evict unresolved decisions to make room for ordinary history.
    for n=#self.db.history,self.db.maxPulls+1,-1 do
        if not self:HasPendingReview(self.db.history[n]) then table.remove(self.db.history,n) end
    end
end
local initialize=M.InitializeStore
function M:InitializeStore(db,char,now)
    -- Prevent the legacy initializer from trimming pending review before migration.
    local history=db.history;db.history={}
    local ok,why=initialize(self,db,char,now)
    if not ok then db.history=history;return ok,why end
    for _,p in ipairs(history or {}) do db.history[#db.history+1]=p end
    if db.afterEncounter==nil then
        db.afterEncounter={report=true,channel="SELF",timing="AFTER_ENCOUNTER",results="BOTH",empty=false}
        -- Preserve explicitly stored legacy review preference; new installations report only.
        if db.autoReview==nil then db.autoReview=false end
    end
    db.externalSources=db.externalSources or {}
    for id,source in pairs(self.incidentSources or {}) do for key,r in pairs(source.rules) do
        local full="EXT:"..id..":"..key;db.rules[full]=db.rules[full] or {enabled=true,severity=r.severity,dkp=self.severityAmounts[r.severity]}
    end end
    self:TrimHistory();return true
end

-- API 2 is local to this client. No incoming network data or money commands.
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<1e12 end
local function token(s,n) return type(s)=="string" and #s>0 and #s<=n and s:match("^[%w_:%-%.]+$") end
function M:CleanText(value,limit)
    local s=tostring(value or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|H.-|h(.-)|h","%1"):gsub("|T.-|t",""):gsub("|",""):gsub("[%c]"," ")
    limit=limit or 200
    if #s>limit then
        local cut=limit
        while cut>0 and s:byte(cut+1)>=128 and s:byte(cut+1)<192 do cut=cut-1 end
        s=s:sub(1,cut)
    end
    return s
end
function M:GetCapabilities() return {externalIncidents=2,assignmentResults=1,localReview=true,raidAssistReview=true,financialSettlement=false,networkReview=false} end
function M:RegisterIncidentSource(id,source)
    if not token(id,48) or type(source)~="table" or type(source.rules)~="table" then return nil,"invalid_source" end
    self.incidentSources=self.incidentSources or {}
    if self.incidentSources[id] then return nil,"already_registered" end
    local count=0;for _ in pairs(self.incidentSources) do count=count+1 end
    if count>=20 then return nil,"source_capacity" end
    local out={displayName=self:CleanText(source.displayName or id,80),version=self:CleanText(source.version,40),rules={}}
    count=0
    for key,r in pairs(source.rules) do
        if not token(key,64) or type(r)~="table" or type(r.name)~="string" then return nil,"invalid_rule" end
        count=count+1;if count>50 then return nil,"rule_capacity" end
        out.rules[key]={en=self:CleanText(r.name,100),boss="External",supported=true,sourceId=id,
            observationSummary=self:CleanText(r.description,200),severity=self.severityAmounts[r.severity] and r.severity or "MINOR"}
    end
    if count==0 then return nil,"empty_source" end
    self.incidentSources[id]=out
    for key,r in pairs(out.rules) do self:RegisterRule("EXT:"..id..":"..key,r) end
    if self.db then
        for key,r in pairs(out.rules) do local full="EXT:"..id..":"..key
            self.db.rules[full]=self.db.rules[full] or {enabled=true,severity=r.severity,dkp=self.severityAmounts[r.severity]}
        end
    end
    if self.RebuildOptions then self:RebuildOptions() end
    return true
end
local function array(t,limit)
    if type(t)~="table" then return false end
    local count=0;for k in pairs(t) do
        count=count+1;if count>limit or type(k)~="number" or k<1 or k>limit or k~=math.floor(k) then return false end
    end
    return count==#t
end
local results={MISSED=true,LATE=true,WRONG_TARGET=true,DEVIATION=true,UNKNOWN=true,SUCCESS=true,CANCELLED=true}
function M:PublishExternalIncident(x)
    if type(x)~="table" or x.apiVersion~=2 or not self.db or not self.db.enabled then return nil,"schema_or_disabled" end
    local source=self.incidentSources and self.incidentSources[x.sourceId]
    if not source or not source.rules[x.ruleId] then return nil,"unknown_source_or_rule" end
    if self.db.externalSources[x.sourceId]==false then return nil,"source_disabled" end
    if not token(x.eventId,128) or not finite(x.revision) or x.revision<1 or x.revision~=math.floor(x.revision) or x.revision>2147483647 or not results[x.result] then return nil,"invalid_identity_or_result" end
    local p=self.db.current
    if not p or p.id~=x.pullId then p=nil;for _,h in ipairs(self.db.history) do if h.id==x.pullId then p=h;break end end end
    if not p or p.demo then return nil,"wrong_pull" end
    local now=GetTime()
    -- Reject closed final pulls before touching a potentially cold payload.
    if p.status=="FINAL" and (not p.finalized or now>p.finalized+30 or self.db.current) then return nil,"correction_window_closed" end
    local key=x.sourceId..":"..x.eventId
    local old=p.externalEvents and p.externalEvents[key]
    if p.status=="FINAL" and not old then return nil,"correction_window_closed" end
    if not finite(x.occurredAt) or x.occurredAt<p.started or x.occurredAt>now+1 or x.occurredAt>(p.ended or now)+2 then return nil,"invalid_time" end
    if old and x.revision<=old.revision then return false,"stale" end
    local rule="EXT:"..x.sourceId..":"..x.ruleId
    if old and old.rule~=rule then return nil,"identity_rule_changed" end
    local policy=p.policy[rule]
    -- Sources may attach during a pull; snapshot their policy on first publication.
    if not policy then policy=self:Policy(rule) end
    if not policy.enabled then return nil,"rule_disabled" end
    if not array(x.involvedGUIDs,40) then return nil,"invalid_roster" end
    local affected={}
    for _,g in ipairs(x.involvedGUIDs) do if type(g)~="string" or not p.roster[g] then return nil,"invalid_roster" end;affected[g]=p.roster[g] end
    local evidence={}
    if x.evidence~=nil and not array(x.evidence,24) then return nil,"evidence_capacity" end
    for _,e in ipairs(x.evidence or {}) do
        if type(e)~="table" or not finite(e.time) or e.time<p.started or e.time>now+1 or e.time>(p.ended or now)+2 then return nil,"invalid_evidence_time" end
        local c={time=e.time,event=self:CleanText(e.event or "EXTERNAL",40)}
        for _,k in ipairs({"sourceGUID","destGUID"}) do if e[k]~=nil then if type(e[k])~="string" or #e[k]>128 then return nil,"invalid_evidence_guid" end;c[k]=e[k] end end
        for _,k in ipairs({"spellId","amount"}) do if e[k]~=nil then if not finite(e[k]) then return nil,"invalid_evidence_number" end;c[k]=e[k] end end
        c.outcome=self:CleanText(e.outcome,80);evidence[#evidence+1]=c
    end
    if old and old.incident and old.incident.priorReviews and #old.incident.priorReviews>=30 then return nil,"correction_audit_capacity" end
    local assignment={}
    if x.assignment~=nil and type(x.assignment)~="table" then return nil,"invalid_assignment" end
    local assignmentCount=0
    for k,v in pairs(x.assignment or {}) do
        assignmentCount=assignmentCount+1;if assignmentCount>16 then return nil,"assignment_capacity" end
        if k=="expectedCasterGUID" or k=="expectedTargetGUID" then
            if type(v)~="string" or not p.roster[v] then return nil,"invalid_assignment_roster" end;assignment[k]=v
        elseif k=="windowStart" or k=="windowEnd" or k=="observedCastAt" or k=="observedAuraAt" or k=="planRevision" or k=="coordinatorEpoch" then
            if not finite(v) then return nil,"invalid_assignment_number" end;assignment[k]=v
        elseif k=="assignmentId" or k=="spellFamily" or k=="opportunity" or k=="exclusionReason" or k=="spellName" or k=="assignmentName" or k=="instruction" or k=="targetText" then if type(v)~="string" then return nil,"invalid_assignment_text" end;assignment[k]=self:CleanText(v,128) end
    end
    if assignment.windowStart and assignment.windowEnd and assignment.windowEnd<assignment.windowStart then return nil,"invalid_window" end
    if not old and ((p.externalCount or 0)>=200 or #p.incidents>=500) then return nil,"capacity" end
    p.policy[rule]=policy;p.externalEvents=p.externalEvents or {}
    local i=old and old.incident
    if not i and (x.result=="SUCCESS" or x.result=="CANCELLED") then
        if not old then p.externalCount=(p.externalCount or 0)+1 end
        p.externalEvents[key]={revision=x.revision,rule=rule};return true
    end
    if not i then
        i={id=p.id..":external:"..key,rule=rule,first=x.occurredAt,last=x.occurredAt,count=1,damage=0,target="External task",review="PENDING",verdict="OBSERVATION",quality="producer_report",proposed=policy.dkp,severity=policy.severity}
        p.incidents[#p.incidents+1]=i;if not old then p.externalCount=(p.externalCount or 0)+1 end
    elseif i.playerReviews and next(i.playerReviews) then
        i.priorReviews=i.priorReviews or {};if #i.priorReviews>=30 then return nil,"correction_audit_capacity" end
        i.priorReviews[#i.priorReviews+1]={revision=old.revision,decisions=self:Copy(i.playerReviews)}
        i.playerReviews={};i.manualDecision=nil;i.review="PENDING";p.reviewArchived=nil;p.reviewCompleted=nil
    end
    i.sourceId=x.sourceId;i.sourceVersion=self:CleanText(x.sourceVersion or source.version,40)
    i.externalResult=x.result;i.externalRevision=x.revision;i.eventTitle=source.rules[x.ruleId].en.." - "..x.result
    if assignment.spellName then i.eventTitle=source.rules[x.ruleId].en..": "..assignment.spellName.." - "..x.result end
    i.summary=self:CleanText(x.reason or source.rules[x.ruleId].observationSummary,200)
    if assignment.spellFamily then i.summary=i.summary.." | "..assignment.spellFamily end
    if assignment.assignmentName then i.summary=i.summary.." | Task: "..assignment.assignmentName end
    if assignment.targetText then i.summary=i.summary.." | Target: "..assignment.targetText end
    if assignment.expectedCasterGUID then i.summary=i.summary.." | Assigned: "..p.roster[assignment.expectedCasterGUID] end
    if assignment.expectedTargetGUID then i.summary=i.summary.." -> "..p.roster[assignment.expectedTargetGUID] end
    if assignment.windowEnd then i.summary=i.summary.." | Deadline: "..string.format("%.1fs",assignment.windowEnd-p.started) end
    if assignment.observedCastAt then i.summary=i.summary.." | Cast: "..string.format("%.1fs",assignment.observedCastAt-p.started) end
    i.assignment=assignment;i.evidence=evidence;i.affected=affected;i.last=x.occurredAt
    i.retracted=x.result=="SUCCESS" or x.result=="CANCELLED";i.contextOnly=x.result=="UNKNOWN";i.afterEnd=x.occurredAt>(p.ended or now)
    p.externalEvents[key]={revision=x.revision,rule=rule,incident=i}
    if p.status=="FINAL" then p.correctionsPending=true;p.reviewCompleted=nil;p.reviewArchived=nil end
    self:Notify();return true
end
-- Existing Cooldowns callers remain compatible; DEVIATION is never relabelled MISSED.
local publishAssignment=M.PublishAssignmentResult
function M:PublishAssignmentResult(x)
    local ok,why=publishAssignment(self,x)
    if not ok then return ok,why end
    local p=self.db.current
    if not self.incidentSources or not self.incidentSources.Cooldowns then
        self:RegisterIncidentSource("Cooldowns",{displayName="Raid Cooldowns",version=x.producerVersion,rules={assignment={name="Cooldown assignment",description="Producer-reported task result. Review the assignment context before attributing responsibility."}}})
    end
    local involved={};if x.casterGUID and p.roster[x.casterGUID] then involved[1]=x.casterGUID end
    local old=p.externalEvents and p.externalEvents["Cooldowns:"..x.assignmentId]
    self:PublishExternalIncident({apiVersion=2,sourceId="Cooldowns",sourceVersion=x.producerVersion,eventId=x.assignmentId,revision=(old and old.revision or 0)+1,pullId=p.id,ruleId="assignment",occurredAt=GetTime(),result=x.result,involvedGUIDs=involved,reason=x.reason,
        assignment={spellFamily=x.spellFamily,expectedCasterGUID=involved[1],planRevision=x.planRevision,coordinatorEpoch=x.coordinatorEpoch}})
    return ok,why
end
