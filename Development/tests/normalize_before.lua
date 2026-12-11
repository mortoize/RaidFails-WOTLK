function M:Normalize(timestamp,event,sg,sn,sf,dg,dn,df,...)
    local a={...};local e={time=clock(),logTime=timestamp,event=event,sourceGUID=sg,sourceName=sn,destGUID=dg,destName=dn}
    e.spellId=tonumber(a[1]);e.spellName=a[2]
    if event=="SWING_DAMAGE" then
        e.spellId=0;e.spellName="Melee";e.amount=tonumber(a[1]) or 0;e.overkill=tonumber(a[2])
    elseif event=="SPELL_DAMAGE" or event=="SPELL_PERIODIC_DAMAGE" then
        e.amount=tonumber(a[4]) or 0;e.overkill=tonumber(a[5]);e.absorbed=tonumber(a[9]) or 0
    elseif event=="SPELL_DRAIN" then e.drained=tonumber(a[4]) or 0;e.powerType=tonumber(a[5])
    elseif event=="SPELL_HEAL" then e.healAmount=tonumber(a[4]) or 0;e.overheal=tonumber(a[5]) or 0
    elseif event=="SPELL_MISSED" or event=="SPELL_PERIODIC_MISSED" then e.outcome=a[4]
    elseif event=="SPELL_DISPEL" or event=="SPELL_STOLEN" or event=="SPELL_INTERRUPT" then e.extraSpellId=tonumber(a[4])
    elseif event=="SPELL_AURA_APPLIED" or event=="SPELL_AURA_REMOVED" or event=="SPELL_AURA_REFRESH" then e.auraType=a[4]
    elseif event=="SPELL_AURA_APPLIED_DOSE" or event=="SPELL_AURA_REMOVED_DOSE" then e.auraType=a[4];e.stacks=tonumber(a[5])
    end
    return e
end
