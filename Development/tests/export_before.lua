function M:Export(p,noWindow)
    p=p or self.selected or self.db.current or self.db.history[1];if not p then return end
    local out={"MRF "..self.version.." schema=1"..(p.demo and " DEMO - SYNTHETIC DATA" or ""),p.id,p.boss.." "..p.result.." "..p.coverage}
    for id,guids in pairs(p.mechanicAssignments or {}) do for guid,on in pairs(guids) do if on then out[#out+1]='MECHANIC_ASSIGNMENT | '..id..' | '..guid end end end
    for id,on in pairs(p.mechanicOptions or {}) do out[#out+1]='TANK_HOLD_POLICY | '..id..' | '..tostring(on) end
    for _,i in ipairs(p.incidents) do self:PrepareReview(i)
        for guid,r in pairs(i.playerReviews) do out[#out+1]=table.concat({"REVIEW",guid,p.roster[guid] or "?",r.decision,tostring(r.amount),r.reason,r.actor or "?",tostring(r.revision)}," | ") end
        for _,r in ipairs(i.reviewAudit or {}) do out[#out+1]=table.concat({"AUDIT",r.guid,r.after.decision,tostring(r.after.amount),r.after.reason,r.after.actor or "?",tostring(r.after.at)}," | ") end
        out[#out+1]=table.concat({i.id,i.rule or "",i.target or "",i.review or "",i.reviewReason or ""}," | ")
        for guid,s in pairs(i.mechanicPlayers or {}) do out[#out+1]='MECHANIC | '..guid..' | '..s.state..' | '..s.reason..' | source='..tostring(s.sourceGUID)..' | tank='..tostring(s.tankGUID)..' | evidence='..tostring(s.tankEvidence or s.roleSource)..' | at='..tostring(s.at) end
        if i.sourceId then out[#out+1]="EXTERNAL | "..i.sourceId.." | "..tostring(i.externalResult).." | revision="..tostring(i.externalRevision).." | "..(i.summary or "");for key,value in pairs(i.assignment or {}) do out[#out+1]="ASSIGNMENT_CONTEXT | "..key.." | "..tostring(value) end;for _,revision in ipairs(i.priorReviews or {}) do for guid,decision in pairs(revision.decisions) do out[#out+1]="INVALIDATED_REVIEW | "..guid.." | evidence revision="..revision.revision.." | "..decision.decision.." | "..decision.amount.." | "..decision.reason end end end
        for _,e in ipairs(i.evidence or {}) do out[#out+1]=string.format("%.3f %s %s %s -> %s amount=%s outcome=%s extra=%s",e.time-p.started,e.event,tostring(e.spellId),e.sourceName or "?",e.destName or "?",tostring(e.amount),tostring(e.outcome),tostring(e.extraSpellId)).." drained="..tostring(e.drained).." powerType="..tostring(e.powerType).." healing="..tostring(e.healAmount) end
        for _,e in ipairs(i.evidence or {}) do if e.mechanic then local s=e.mechanic;out[#out+1]='MECHANIC_EVIDENCE | '..tostring(e.time)..' | '..s.state..' | tank='..tostring(s.tankGUID)..' | tankSource='..tostring(s.tankSourceGUID)..' | tankAt='..tostring(s.tankAt)..' | pinned='..tostring(s.pinned)
            for _,buff in ipairs(s.defensives or {}) do out[#out+1]='MECHANIC_DEFENSIVE | '..tostring(e.time)..' | '..tostring(buff.spellId)..' | '..buff.name..' | expires='..tostring(buff.expires) end
        end end
    end
    out[#out+1]="TIMELINE (local, bounded)";for _,e in ipairs(p.timeline or {}) do out[#out+1]=string.format("%.3f %s spell=%s source=%s target=%s extra=%s aura=%s stacks=%s",e.time-p.started,e.event,tostring(e.spellId),tostring(e.sourceGUID),tostring(e.destGUID),tostring(e.extraSpellId),tostring(e.auraType),tostring(e.stacks)) end
    out[#out+1]="DROPPED incidents="..tostring(p.dropped or 0).." timeline="..tostring(p.timelineDropped or 0);local value=table.concat(out,"\n");if noWindow then return value end;self:ShowExport(value)
end
