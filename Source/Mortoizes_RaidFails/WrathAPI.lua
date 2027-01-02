-- SPDX-License-Identifier: MIT
-- Own optional API1 adapter. Combat-log reads are callback-local; aura reads
-- are explicit incident-demand queries, never a background raid subscription.
local M=MortoizesRaidFails
-- Optional Lua Lab v1. Only constant keys and aggregate counts cross this boundary.
function M.LabMeter()
    local m=rawget(_G,"MortoizeLabMeter")
    if type(m)=="table" and rawget(m,"version")==1 and type(rawget(m,"Count"))=="function" then return m end
end
function M.LabCount(m,key,n)
    pcall(rawget(m,"Count"),m,"RF",key,n or 1)
end
function M.LabStart(m,key)
    local start=rawget(m,"Start")
    if type(start)=="function" and type(rawget(m,"Finish"))=="function" then
        local ok,t=pcall(start,m,"RF",key)
        if ok then return t end
    end
end
function M.LabFinish(m,key,t)
    if t~=nil then pcall(rawget(m,"Finish"),m,"RF",key,t) end
end
local MAJOR='LibMortoizeWrathAPI-1.0'
local function capture(...) return {n=select('#',...),...} end
local function shared()
    local stub=rawget(_G,'LibStub')
    local getLibrary=type(stub)=='table' and rawget(stub,'GetLibrary')
    if type(getLibrary)~='function' then return end
    local ok,lib=pcall(getLibrary,stub,MAJOR,true)
    if ok and type(lib)=='table' and rawget(lib,'API_VERSION')==1 then
        local getter=rawget(lib,'GetCombatLogEventInfo')
        if type(getter)=='function' then return lib,getter,rawget(lib,'GetCapability') end
    end
end
function M:GetCombatLogEventInfo(...)
    local m=M.LabMeter()
    local count=select('#',...)
    -- A latest-event getter alone cannot establish this callback's identity.
    if count<8 then return end
    local lib,getter,capability=shared()
    if lib then
        if type(capability)~='function' then if m then M.LabCount(m,'cleuFallback') end;return ... end
        local ok,status,provider=pcall(capability,lib,'combatlog')
        -- No result pack on the healthy no-native path. Presence is re-read on
        -- every callback so late native installation/removal remains observable.
        if not ok or status~='available' or provider~='native' then
            if m then M.LabCount(m,ok and 'cleuLegacy' or 'cleuError') end
            return ...
        end
        if m then M.LabCount(m,'cleuGetter') end
        local result=capture(pcall(getter,lib,...))
        if result[1] and result.n==count+1 then
            for n=1,count do if not rawequal(result[n+1],(select(n,...))) then
                if m then M.LabCount(m,'cleuFallback') end
                return ...
            end end
            if m then M.LabCount(m,'cleuMatch') end
            return unpack(result,2,result.n)
        end
        if m and not result[1] then M.LabCount(m,'cleuError') end
    end
    if m then M.LabCount(m,'cleuFallback') end
    return ...
end

local function finite(n) return type(n)=='number' and n==n and n>-math.huge and n<math.huge end
local function auraReader()
    local ns=rawget(_G,'C_UnitAuras');if type(ns)~='table' then return end
    local f=rawget(ns,'GetBuffDataByIndex');if type(f)=='function' then return f,false end
    f=rawget(ns,'GetAuraDataByIndex');if type(f)=='function' then return f,true end
end
local function auraValues(record)
    if type(record)~='table' then return end
    local name,spell,expires=rawget(record,'name'),rawget(record,'spellId'),rawget(record,'expirationTime')
    if type(name)=='string' and name~='' and finite(spell) and spell>0 and spell%1==0 and finite(expires) and expires>=0 then
        return true,name,expires,spell
    end
end
local function readNativeAura(unit,index)
    local lib=shared()
    local read=lib and rawget(lib,'ReadAuraByIndex')
    if type(read)=='function' then
        local ok,status,record=pcall(read,lib,unit,index,'HELPFUL')
        if not ok then return 'error' end
        if status=='end' then return 'end' end
        if status=='ok' then local valid,name,expires,spell=auraValues(record);if valid then return 'ok',name,expires,spell end end
        -- An error never switches to a second native provider mid-query.
        -- An unsupported generic capability can still have a narrower buff API.
        if status~='unsupported' then return 'error' end
    end
    local reader,filter=auraReader();if not reader then return 'unsupported' end
    local guid,exists,visible=rawget(_G,'UnitGUID'),rawget(_G,'UnitExists'),rawget(_G,'UnitIsVisible')
    if type(guid)~='function' or type(exists)~='function' or type(visible)~='function' then return 'unsupported' end
    local function binding()
        local a,b=exists(unit),visible(unit)
        if (a~=true and a~=1) or (b~=true and b~=1) then return end
        return guid(unit)
    end
    local before,expected=pcall(binding)
    if not before or type(expected)~='string' or expected=='' then return 'unsupported' end
    local ok,record
    if filter then ok,record=pcall(reader,unit,index,'HELPFUL') else ok,record=pcall(reader,unit,index) end
    if not ok then return 'error' end
    local current,currentFilter=auraReader();if current~=reader or currentFilter~=filter then return 'error' end
    local after,actual=pcall(binding)
    if not after or actual~=expected or rawget(_G,'UnitGUID')~=guid or rawget(_G,'UnitExists')~=exists or rawget(_G,'UnitIsVisible')~=visible then return 'error' end
    if record==nil then return 'end' end
    local valid,name,expires,spell=auraValues(record)
    if valid then return 'ok',name,expires,spell end
    return 'error'
end
local function readLegacyAura(unit,index)
    local name,_,_,_,_,_,expires,_,_,_,spell=UnitBuff(unit,index)
    return name,expires,spell
end
local function scanLegacyDefensives(unit,whitelist,m)
    local result={}
    for index=1,40 do
        if m then M.LabCount(m,'defRows') end
        local name,expires,spell=readLegacyAura(unit,index)
        if not name then break end
        if whitelist[spell] then result[#result+1]={spellId=spell,name=name,expires=expires};if #result>=8 then break end end
    end
    return result
end
function M:ReadDefensiveBuffs(unit,whitelist,current)
    -- Rare incident-demand query only. No listener, raid cache or timeline claim.
    -- Full incident host measurements show extra work for the native table path
    -- at equal read counts. Keep it a session pilot pending native qualification.
    local result
    local m=M.LabMeter()
    if self.wrathNativeDefensives then
      if m then M.LabCount(m,'defNative') end
      result={}
      for index=1,40 do
        if not current() then return end
        if m then M.LabCount(m,'defRows') end
        local status,name,expires,spell=readNativeAura(unit,index)
        if not current() then return end
        if status=='end' then return result end
        if status~='ok' then
            if m then M.LabCount(m,'defRestart') end
            result=nil;break -- restart the entire original scan; no mixed list
        end
        if whitelist[spell] then result[#result+1]={spellId=spell,name=name,expires=expires};if #result>=8 then return result end end
      end
      if result then return result end
    end
    if type(UnitBuff)~='function' then return end
    if not current() then return end
    if m then M.LabCount(m,'defLegacy') end
    local ok;ok,result=pcall(scanLegacyDefensives,unit,whitelist,m)
    if not ok or not current() then return end
    return result
end
function M:SetNativeDefensiveAurasEnabled(enabled)
    self.wrathNativeDefensives=enabled==true
    return self.wrathNativeDefensives
end
function M:IsNativeDefensiveAurasEnabled() return self.wrathNativeDefensives==true end

function M:WrathSpellName(id)
    local ns=rawget(_G,'C_Spell')
    if type(ns)=='table' then
        local get=rawget(ns,'GetSpellName')
        if type(get)=='function' then local ok,name=pcall(get,id);if ok and type(name)=='string' and name~='' then return name end end
        get=rawget(ns,'GetSpellInfo')
        if type(get)=='function' then local ok,data=pcall(get,id);local name=ok and type(data)=='table' and rawget(data,'name');if type(name)=='string' and name~='' then return name end end
    end
    if type(GetSpellInfo)=='function' then local ok,name=pcall(GetSpellInfo,id);if ok and type(name)=='string' then return name end end
end
local function method(object,name)
    local ok,f=pcall(function()return object[name]end);if ok and type(f)=='function' then return f end
end
function M:WrathSetColor(texture,...)
    local native=method(texture,'SetColorTexture')
    if native and pcall(native,texture,...) then return end
    return texture:SetTexture(...)
end
function M:WrathSetResize(frame,w,h)
    local native=method(frame,'SetResizeBounds')
    if native and pcall(native,frame,w,h) then return end
    return frame:SetMinResize(w,h)
end
function M:LoadOwnedAddOn(name)
    local ns=rawget(_G,'C_AddOns');local load=type(ns)=='table' and rawget(ns,'LoadAddOn')
    if type(load)=='function' then
        local ok,loaded,why=pcall(load,name)
        if ok and (loaded~=nil and loaded~=false and loaded~=true and loaded~=1 or why~=nil and type(why)~='string') then return false,'Malformed C_AddOns.LoadAddOn result',nil,true end
        return ok,loaded,why,true
    end
    if LoadAddOn then return pcall(LoadAddOn,name) end
    return false,'LoadAddOn unavailable'
end
