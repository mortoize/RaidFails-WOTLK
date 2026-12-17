-- SPDX-License-Identifier: MIT
-- Own optional API1 adapter. No native getter outside its actual CLEU callback.
local M=MortoizesRaidFails
local MAJOR='LibMortoizeWrathAPI-1.0'
local function capture(...) return {n=select('#',...),...} end
local function shared()
    local stub=LibStub
    if type(stub)~='table' or type(stub.GetLibrary)~='function' then return end
    local ok,lib=pcall(stub.GetLibrary,stub,MAJOR,true)
    if ok and type(lib)=='table' and lib.API_VERSION==1 and type(lib.GetCombatLogEventInfo)=='function' then return lib end
end
function M:GetCombatLogEventInfo(...)
    local count=select('#',...)
    -- A latest-event getter alone cannot establish this callback's identity.
    if count<8 then return end
    local lib=shared()
    if lib then
        local result=capture(pcall(lib.GetCombatLogEventInfo,lib,...))
        if result[1] and result.n==count+1 then return unpack(result,2,result.n) end
    end
    return ...
end
