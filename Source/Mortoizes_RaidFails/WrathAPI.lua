-- SPDX-License-Identifier: MIT
-- Own optional API1 adapter. No native getter outside its actual CLEU callback.
local M=MortoizesRaidFails
local MAJOR='LibMortoizeWrathAPI-1.0'
local function capture(...) return {n=select('#',...),...} end
local function shared()
    local stub=rawget(_G,'LibStub')
    local getLibrary=type(stub)=='table' and rawget(stub,'GetLibrary')
    if type(getLibrary)~='function' then return end
    local ok,lib=pcall(getLibrary,stub,MAJOR,true)
    if ok and type(lib)=='table' and rawget(lib,'API_VERSION')==1 then
        local getter=rawget(lib,'GetCombatLogEventInfo')
        if type(getter)=='function' then return lib,getter end
    end
end
function M:GetCombatLogEventInfo(...)
    local count=select('#',...)
    -- A latest-event getter alone cannot establish this callback's identity.
    if count<8 then return end
    local lib,getter=shared()
    if lib then
        local result=capture(pcall(getter,lib,...))
        if result[1] and result.n==count+1 then return unpack(result,2,result.n) end
    end
    return ...
end
