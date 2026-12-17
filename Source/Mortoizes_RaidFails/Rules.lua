local M=MortoizesRaidFails
-- Native 3.3.5 LoadOnDemand manager. Kept in Rules.lua for cached core TOCs.
M.damageRules={};M.researchRoutes={};M.contextSpells={};M.mechanicRules={}
M.raidPacks={};M.raidModuleErrors={};M.loadingRaidModules={}
M.raidPackApiVersion=1
function M:RegisterRaidPack(key,version,data)
    local descriptor=self.raidModules and self.raidModules[key]
    if not descriptor then return nil,'Unknown raid module' end
    -- Release labels are provenance. The payload ABI and catalog define compatibility.
    if type(data)~='table' or data.apiVersion~=nil and data.apiVersion~=self.raidPackApiVersion then return nil,'Unsupported raid module API' end
    if self.raidPacks[key] then return true end
    if type(data)~='table' or type(data.rules)~='table' then return nil,'Invalid raid module payload' end
    local function owned(id) return descriptor.rules[id] and data.rules[id] end
    for id in pairs(descriptor.rules) do
        local rule=data.rules[id];local meta=self.rules[id]
        if type(rule)~='table' or type(meta)~='table' or type(rule.spells)~='table' or rule.en~=meta.en or rule.boss~=meta.boss or (rule.supported~=false)~=(meta.supported~=false) then return nil,'Raid catalog mismatch: '..id end
    end
    for id in pairs(data.rules) do if not descriptor.rules[id] then return nil,'Foreign raid rule: '..tostring(id) end end
    for _,field in ipairs({'damageRules','researchRoutes','contextSpells','mechanicRules','numericGates','sharedRules','episodeKeys','destinationNPC','specialRoutes','positiveRules'}) do
        if type(data[field])~='table' then return nil,'Missing raid field: '..field end
    end
    for spell,id in pairs(data.damageRules) do if type(spell)~='number' or not owned(id) then return nil,'Invalid raid damage route' end end
    for route,ids in pairs(data.researchRoutes) do
        if type(route)~='string' or type(ids)~='table' then return nil,'Invalid raid event route' end
        for _,id in ipairs(ids) do if not owned(id) then return nil,'Foreign raid event route' end end
    end
    for _,field in ipairs({'mechanicRules','numericGates','sharedRules','episodeKeys','destinationNPC','positiveRules'}) do
        for id in pairs(data[field]) do if not owned(id) then return nil,'Foreign raid interpretation' end end
    end
    for _,route in ipairs(data.specialRoutes) do if type(route)~='table' or not owned(route.rule) or type(route.extraSpells)~='table' then return nil,'Invalid special raid route' end end
    for spell,on in pairs(data.contextSpells) do if type(spell)~='number' or spell<=0 or on~=true then return nil,'Invalid context spell' end end
    for _,gate in pairs(data.numericGates) do if gate~='OVERKILL' and gate~='RAID' and (type(gate)~='number' or gate<0) then return nil,'Invalid numeric mechanic gate' end end
    if data.pinSpells~=nil and type(data.pinSpells)~='table' then return nil,'Invalid cast context' end
    if data.mirrorAura~=nil and type(data.mirrorAura)~='number' then return nil,'Invalid mirror aura' end
    local tankNPCs={}
    for _,spec in pairs(data.mechanicRules) do
        if type(spec)~='table' or not ({TANK=true,HOLD=true,MIRROR=true,ASSIGN=true,TRANSFER=true,PRIMARY=true})[spec.kind] then return nil,'Invalid mechanic interpretation' end
        if spec.kind~='PRIMARY' and type(spec.sources)~='table' then return nil,'Missing mechanic source NPCs' end
        if spec.kind=='TANK' or spec.kind=='HOLD' or spec.kind=='MIRROR' then
            if type(spec.sources)~='table' then return nil,'Missing mechanic source NPCs' end
            for npc in pairs(spec.sources) do tankNPCs[npc]=true end
            if spec.tankNPC then tankNPCs[spec.tankNPC]=true end
        end
    end
    -- Validate first; a mismatched module cannot partially replace core metadata.
    data.tankNPCs=tankNPCs
    for id,rule in pairs(data.rules) do self:RegisterRule(id,rule) end
    for spell,id in pairs(data.damageRules) do self.damageRules[spell]=id end
    for route,ids in pairs(data.researchRoutes) do
        local list=self.researchRoutes[route] or {};self.researchRoutes[route]=list
        for _,id in ipairs(ids) do list[#list+1]=id end
    end
    for spell in pairs(data.contextSpells) do self.contextSpells[spell]=true end
    for id,spec in pairs(data.mechanicRules) do self.mechanicRules[id]=spec end
    data.sourceVersion=version
    self.raidPacks[key]=data;self.raidModuleErrors[key]=nil;self:Notify();return true
end
function M:EnsureRaidPack(key)
    if self.raidPacks[key] then return true end
    local descriptor=self.raidModules and self.raidModules[key]
    if not descriptor then return nil,'Unknown raid module' end
    if self.loadingRaidModules[key] then return nil,'Raid module load already in progress' end
    self.loadingRaidModules[key]=true
    local ok,loaded,why,native
    if self.LoadOwnedAddOn then ok,loaded,why,native=self:LoadOwnedAddOn(descriptor.addon)
    elseif LoadAddOn then ok,loaded,why=pcall(LoadAddOn,descriptor.addon) else why='LoadAddOn unavailable' end
    -- A loader may register then throw. Registration is authoritative, and a
    -- legitimate native refusal is never retried as a second load operation.
    if native and not ok and not self.raidPacks[key] and LoadAddOn then ok,loaded,why=pcall(LoadAddOn,descriptor.addon) end
    self.loadingRaidModules[key]=nil
    if self.raidPacks[key] then self.raidModuleErrors[key]=nil;return true end
    why=not ok and loaded or self.raidModuleErrors[key] or why or (loaded and 'Module did not register' or 'Load failed')
    self.raidModuleErrors[key]=tostring(why);self:Notify()
    return nil,descriptor.name..' module unavailable: '..tostring(why)
end
function M:RaidModuleStatus(key)
    if self.raidPacks[key] then return 'Loaded' end
    if self.raidModuleErrors[key] then return 'Unavailable: '..self.raidModuleErrors[key] end
    return 'Not loaded - automatic on entry or pull'
end
function M:LoadRaidForZone()
    if not self.db or not self.db.enabled or not GetInstanceInfo then return end
    local info={GetInstanceInfo()};if info[2]~='raid' then return end
    local key
    if type(info[8])=='number' then for id,d in pairs(self.raidModules) do if info[8]==d.instanceID then key=id;break end end end
    if not key and type(info[1])=='string' then
        local name=info[1]:lower()
        for id,d in pairs(self.raidModules) do for _,zone in ipairs(d.zones) do if name==zone:lower() then key=id;break end end;if key then break end end
    end
    if not key then return end
    local ok,why=self:EnsureRaidPack(key)
    if not ok and self.lastRaidModuleWarning~=why then self.lastRaidModuleWarning=why;self:Print(why) end
    return ok,why
end
function M:IsEncounterContextSpell(p,spell)
    local pack=p and self.raidPacks[p.raidKey]
    return self.commonContextSpells[spell] or pack and pack.contextSpells[spell]
end
function M:ProcessRules(e)
    local p=self.db.current;local pack=p and self.raidPacks[p.raidKey];if not pack then return end
    local epoch=self.mechanicQueryEpoch
    for _,id in ipairs(pack.researchRoutes[e.event..':'..tostring(e.spellId)] or {}) do
        local r=self.rules[id];local guid=r.participant=='source' and e.sourceGUID or e.destGUID
        local valid=r.boss==p.boss and p.roster[guid]
        if r.sourceNPC then valid=valid and self:MechanicNPC(e.sourceGUID)==r.sourceNPC end
        if pack.destinationNPC[id] then valid=valid and self:MechanicNPC(e.destGUID)==pack.destinationNPC[id] end
        if valid then
            self:AddIncident(id,e,pack.episodeKeys[id] or guid)
            if self.db.current~=p or self.mechanicQueryEpoch~=epoch then return end
        end
    end
    local rule=pack.damageRules[e.spellId]
    if rule and (e.event=='SPELL_DAMAGE' or e.event=='SPELL_PERIODIC_DAMAGE' or e.event=='SPELL_MISSED' or e.event=='SPELL_PERIODIC_MISSED') then
        self:AddIncident(rule,e,pack.sharedRules[rule] and 'raid' or e.destGUID)
        if self.db.current~=p or self.mechanicQueryEpoch~=epoch then return end
    end
    for _,route in ipairs(pack.specialRoutes) do if e.event==route.event and route.extraSpells[e.extraSpellId] then
        self:AddIncident(route.rule,e,route.key=='sourceTime' and tostring(e.sourceGUID)..':'..tostring(e.time) or e.sourceGUID)
        if self.db.current~=p or self.mechanicQueryEpoch~=epoch then return end
    end end
end

-- Shared interpretation and review helpers; raid spell/NPC data is loaded on demand.
function M:MechanicNPC(guid)
    return type(guid)=='string' and guid:match('^0xF1') and tonumber(guid:sub(7,12),16) or nil
end
function M:MechanicState(i,guid) return i.mechanicPlayers and i.mechanicPlayers[guid] end
function M:IsReviewCandidate(i,guid)
    local s=self:MechanicState(i,guid)
    return not s or s.state=='CANDIDATE' or s.state=='UNKNOWN' and i.playerReviews and i.playerReviews[guid] and i.playerReviews[guid].decision=='INCLUDE'
end
function M:HasReviewCandidates(i)
    for guid in pairs(i.affected or {}) do if self:IsReviewCandidate(i,guid) then return true end end
    return false
end
function M:CanAttributeMechanic(i,guid)
    local s=self:MechanicState(i,guid)
    if not s and i.mechanicPlayers and not self:HasReviewCandidates(i) then
        for _,other in pairs(i.mechanicPlayers) do if other.state=='UNKNOWN' then return true end end
        return false
    end
    return not s or s.state=='CANDIDATE' or s.state=='UNKNOWN'
end
function M:MechanicLabel(s)
    return ({EXPECTED='Expected tank mechanic',ASSIGNED='Assigned mechanic',AVOIDED='Avoided / mitigated',
        CONTEXT='Mechanic context',UNKNOWN='Unknown mechanic context',CANDIDATE='Review candidate'})[s and s.state] or 'Legacy observation'
end
function M:MechanicShort(s)
    return ({EXPECTED='Expected',ASSIGNED='Assigned',AVOIDED='Avoided',CONTEXT='Context',UNKNOWN='Unknown',CANDIDATE='Pending'})[s and s.state] or 'Pending'
end
function M:SetMechanicAssignment(id,guid,on)
    if not self.db or not self.mechanicRules[id] or self.mechanicRules[id].kind=='PRIMARY' then return nil,'Unsupported mechanic' end
    if InCombatLockdown and InCombatLockdown() or self.db.current then return nil,'Configure mechanic roles before the pull' end
    if self.CanReview and not self:CanReview() then return nil,'Raid leader or assistant required' end
    if not self:Roster()[guid] then return nil,'Choose a current raid participant' end
    self.db.mechanicAssignments=self.db.mechanicAssignments or {}
    local a=self.db.mechanicAssignments[id] or {};self.db.mechanicAssignments[id]=a;a[guid]=on and true or nil
    local n=0;for _ in pairs(a) do n=n+1 end;if n>40 then a[guid]=nil;return nil,'Clear old mechanic assignments before adding more participants' end
    self:Notify();return true
end
function M:ResetMechanicContext()
    self.mechanicQueryEpoch=(self.mechanicQueryEpoch or 0)+1
    self.mechanicLive={tanks={},pins={},auras={}}
end
function M:TrackMechanicEvent(e)
    local live=self.mechanicLive;if not live then self:ResetMechanicContext();live=self.mechanicLive end
    local p=self.db.current;local pack=self.raidPacks[p.raidKey]
    local tankNPCs=pack and pack.tankNPCs or {};local pinSpells=pack and pack.pinSpells or {};local mirror=pack and pack.mirrorAura
    if e.event=='UNIT_DIED' then
        if not e.destGUID then return end
        live.tanks[e.destGUID]=nil;live.pins[e.destGUID]=nil;live.auras[e.destGUID]=nil
        for source,t in pairs(live.tanks) do if t.guid==e.destGUID then live.tanks[source]=nil;live.pins[source]=nil end end
        return
    end
    if e.spellId==mirror and e.destGUID then
        if e.event=='SPELL_AURA_REMOVED' then live.auras[e.destGUID]=nil
        elseif e.event=='SPELL_AURA_APPLIED' or e.event=='SPELL_AURA_REFRESH' then live.auras[e.destGUID]={at=e.time,sourceGUID=e.sourceGUID} end
    end
    local p=self.db.current
    if (e.event=='SWING_DAMAGE' or e.event=='SWING_MISSED') and p.roster[e.destGUID] and tankNPCs[self:MechanicNPC(e.sourceGUID)] then
        local role=self.MechanicRole and self:MechanicRole(e.destGUID)
        if role==true then
            local old=live.tanks[e.sourceGUID]
            if old and old.guid~=e.destGUID then live.pins[e.sourceGUID]=nil end
            if not live.tanks[e.sourceGUID] and (function() local n=0;for _ in pairs(live.tanks) do n=n+1 end;return n>=64 end)() then return end
            live.tanks[e.sourceGUID]={guid=e.destGUID,at=e.time,via='Melee on assigned tank',sourceGUID=e.sourceGUID}
        else live.tanks[e.sourceGUID]=nil;live.pins[e.sourceGUID]=nil end
    end
    if e.event=='SPELL_CAST_SUCCESS' and e.destGUID and ({[355]=true,[6795]=true,[56222]=true,[62124]=true,[49576]=true})[e.spellId] then live.pins[e.destGUID]=nil;live.tanks[e.destGUID]=nil end
    if pinSpells[e.spellId] and (e.event=='SPELL_CAST_START' or e.event=='SPELL_CAST_SUCCESS') then
        local t=live.tanks[e.sourceGUID]
        if (not t or e.time<t.at or e.time-t.at>3) and self.ReadMechanicTank then t=self:ReadMechanicTank(e.sourceGUID,nil,e.time) end
        if t and e.time>=t.at and e.time-t.at<=3 then live.pins[e.sourceGUID]={tank=self:Copy(t),untilAt=e.time+pinSpells[e.spellId]} end
    end
end
function M:ClassifyMechanic(id,e)
    local p=self.db.current;local pack=self.raidPacks[p.raidKey];local spec=pack and pack.mechanicRules[id];local gate=pack and pack.numericGates[id]
    local missed=e.event=='SPELL_MISSED' or e.event=='SPELL_PERIODIC_MISSED'
    if pack and pack.positiveRules[id] then return {state='CONTEXT',reason='Successful interrupt; positive mechanic context.',at=e.time,sourceGUID=e.sourceGUID,version=1} end
    if not spec and not gate and not missed then return end
    local guid=(self.rules[id].participant=='source') and e.sourceGUID or e.destGUID
    local s={state='CANDIDATE',reason='Observed effect; responsibility requires review.',at=e.time,sourceGUID=e.sourceGUID,version=1}
    if missed then s.state='AVOIDED';s.reason='Combat log reports '..tostring(e.outcome or 'no damage')..'; no personal failure is inferred.';return s end
    if spec then
        if spec.kind=='PRIMARY' then s.state='CONTEXT';s.reason='Initial selection, aura or summon is not evidence of a failed task.'
            if e.event=='SPELL_DAMAGE' or e.event=='SPELL_PERIODIC_DAMAGE' then s.state='UNKNOWN';s.reason='Primary target versus spread/transfer responsibility is not established by this hit.' end
            return s
        end
        if not spec.sources[self:MechanicNPC(e.sourceGUID)] then s.state='UNKNOWN';s.reason='Source NPC does not establish the expected mechanic context.';return s end
        if p.mechanicAssignments and p.mechanicAssignments[id] and p.mechanicAssignments[id][guid] then
            s.state='ASSIGNED';s.reason='Explicit mechanic assignment captured before this pull.';s.assignment=id
            if self.MechanicDefensives then s.defensives=self:MechanicDefensives(guid) end;return s
        end
        if spec.kind=='TRANSFER' then s.state='UNKNOWN';s.reason='Plague selection, intended transfer and dispel responsibility are not established by this hit.';return s end
        if spec.kind=='TANK' or spec.kind=='HOLD' or spec.kind=='MIRROR' then
            local live=self.mechanicLive or {};local t
            local pin=live.pins and live.pins[e.sourceGUID]
            if spec.kind=='HOLD' and pin and e.time<=pin.untilAt then t=pin.tank;s.pinned=true end
            local observed
            if not t and self.ReadMechanicTank then t,observed=self:ReadMechanicTank(e.sourceGUID,spec.tankNPC,e.time) end
            if not t and not observed and not spec.tankNPC then local old=live.tanks and live.tanks[e.sourceGUID];if old and e.time>=old.at and e.time-old.at<=2 then t=old end end
            local role,via;if self.MechanicRole then role,via=self:MechanicRole(guid) end
            s.roleSource=via;s.tankGUID=t and t.guid;s.tankSourceGUID=t and t.sourceGUID;s.tankAt=t and t.at;s.tankEvidence=t and t.via
            local matched=t and t.guid==guid
            if spec.kind=='MIRROR' then
                local aura=live.auras and live.auras[guid]
                matched=role==true and aura and e.time>=aura.at and e.time-aura.at<=30 and t and aura.sourceGUID==t.guid
            end
            local hold=spec.kind~='HOLD' or not p.mechanicOptions or p.mechanicOptions[id]~=false
            if matched and role==true and hold then
                s.state='EXPECTED';s.reason=spec.kind=='HOLD' and 'Active tank holding position for the configured mechanic strategy.' or spec.kind=='MIRROR' and 'Assigned tank linked by Blood Mirror to the active boss tank.' or 'Active tank of this source; expected tank damage.'
                if self.MechanicDefensives then s.defensives=self:MechanicDefensives(guid) end;return s
            end
            if role==nil or not t then s.state='UNKNOWN';s.reason='Fresh source-specific tank or role evidence is unavailable; no personal failure is inferred.' end
        end
    end
    if gate and e.overkill==nil then s.state='UNKNOWN';s.reason='Numeric outcome evidence is unavailable; no personal failure is inferred.'
    elseif gate and ((gate=='OVERKILL' or gate=='RAID') and e.overkill<=0 or type(gate)=='number' and (e.amount or 0)<=gate and e.overkill<=0) then
        s.state='CONTEXT';s.reason=gate=='RAID' and 'Expected raidwide damage; the hit does not establish missing protection.' or 'Below the historical numeric review threshold; retain as context.'
    end
    return s
end
