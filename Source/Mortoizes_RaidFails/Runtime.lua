local function __m(value) local L=_G["Mortoizes_RaidFails_DocumentationLocale"];return L and L:Source(value)or value end
local M=MortoizesRaidFails
local frame=CreateFrame("Frame");M.frame=frame
local function clock() return GetTime() end
function M:Print(s) DEFAULT_CHAT_FRAME:AddMessage(self.title..": "..tostring(s)) end
local function yes(v) return v==true or v==1 end
function M:IsLeader() return IsRaidLeader and yes(IsRaidLeader()) end
function M:CanReview() return self:IsLeader() or (IsRaidOfficer and yes(IsRaidOfficer())) or (GetNumRaidMembers and GetNumRaidMembers()==0) end
function M:Roster()
    local r={};for n=1,GetNumRaidMembers() do local u="raid"..n;local g=UnitGUID(u);if g then r[g]=UnitName(u) end end
    local g=UnitGUID("player");if g then r[g]=UnitName("player") end;return r
end
-- Read-only original-client role/threat data. No inspect request or idle poll.
local function mechanicContext(self)
    if not self.mechanicLive then self:ResetMechanicContext() end
    return self.db and self.db.current,self.mechanicLive,self.mechanicQueryEpoch
end
local function mechanicFresh(self,p,live,epoch,unit,guid)
    if unit and (not UnitGUID or UnitGUID(unit)~=guid) then return false end
    return (self.db and self.db.current)==p and self.mechanicLive==live and self.mechanicQueryEpoch==epoch
end
function M:InvalidateMechanicUnits()
    self.mechanicQueryEpoch=(self.mechanicQueryEpoch or 0)+1
    if self.mechanicLive then self.mechanicLive.units=nil end
end
function M:MechanicUnits()
    local live=self.mechanicLive;if not live then self:ResetMechanicContext();live=self.mechanicLive end
    if not UnitGUID or not GetNumRaidMembers then return {},{} end
    local now=GetTime()
    if live.units and now>=live.unitAt and now-live.unitAt<.25 then return live.units,live.tokens end
    local units,tokens={},{'target','focus','mouseover','boss1','boss2','boss3','boss4'}
    local function add(unit) local guid=UnitGUID(unit);if guid then units[guid]=unit end;tokens[#tokens+1]=unit..'target' end
    for n=1,math.min(40,GetNumRaidMembers()) do add('raid'..n) end;add('player')
    live.units,live.tokens,live.unitAt=units,tokens,now;return units,tokens
end
function M:MechanicUnit(guid)
    local resolve=rawget(_G,'UnitTokenFromGUID')
    if type(resolve)=='function' then
        local ok,unit=pcall(resolve,guid)
        if ok and type(unit)=='string' and unit~='' and UnitGUID and UnitGUID(unit)==guid then return unit end
    end
    local units=self:MechanicUnits();return units[guid]
end
function M:MechanicRole(guid)
    local p,live,epoch=mechanicContext(self)
    local unit=self:MechanicUnit(guid)
    if not unit or not mechanicFresh(self,p,live,epoch,unit,guid) or UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit) then return nil,'Role unavailable' end
    local result,via
    if GetPartyAssignment then local assigned=GetPartyAssignment('MAINTANK',unit);if assigned==true or assigned==1 then result,via=true,'Raid MAINTANK assignment' end end
    if result==nil and UnitGroupRolesAssigned then
        local role=UnitGroupRolesAssigned(unit)
        if role=='TANK' then result,via=true,'Native assigned TANK role'
        elseif role=='HEALER' or role=='DAMAGER' then result,via=false,'Native assigned '..role..' role' end
    end
    if not mechanicFresh(self,p,live,epoch,unit,guid) then return nil,'Role unavailable' end
    return result,via or 'No explicit native tank role'
end
function M:ReadMechanicTank(sourceGUID,tankNPC,at)
    if not UnitDetailedThreatSituation then return nil,false end
    local p,live,epoch=mechanicContext(self);if not p then return nil,false end
    local units,tokens=self:MechanicUnits();local mob,mobGUID
    for _,unit in ipairs(tokens) do local guid=UnitGUID(unit)
        if guid and (tankNPC and self:MechanicNPC(guid)==tankNPC or not tankNPC and guid==sourceGUID) then mob,mobGUID=unit,guid;break end
    end
    if not mob then return nil,false end
    if not mechanicFresh(self,p,live,epoch,mob,mobGUID) then return nil,true end
    local found,foundUnit,observed
    for guid,unit in pairs(units) do if p.roster[guid] and UnitGUID(unit)==guid then
        local _,status=UnitDetailedThreatSituation(unit,mob)
        -- A lost binding invalidates this query, including the cached-tank fallback.
        if not mechanicFresh(self,p,live,epoch,unit,guid) or not mechanicFresh(self,p,live,epoch,mob,mobGUID) then return nil,true end
        if type(status)=='number' then observed=true end
        local role=status and status>=2 and self:MechanicRole(guid)
        if not mechanicFresh(self,p,live,epoch,unit,guid) or not mechanicFresh(self,p,live,epoch,mob,mobGUID) then return nil,true end
        if role==true then
            if found then return nil,true end -- ambiguous ownership is not proof
            found={guid=guid,at=at,sourceGUID=mobGUID,via='Native source-specific threat status '..status}
            foundUnit=unit
        end
    end end
    if not mechanicFresh(self,p,live,epoch,mob,mobGUID) then return nil,true end
    if found and not mechanicFresh(self,p,live,epoch,foundUnit,found.guid) then return nil,true end
    return found,observed
end
local defensives={[48707]=true,[48792]=true,[498]=true,[642]=true,[871]=true,[2565]=true,[12975]=true,[61336]=true,[22812]=true,[47585]=true,[19263]=true,[33206]=true,[47788]=true,[6940]=true}
-- Diagnostics live only inside the current callback, including on reentry.
local diagnostic
local function readDefenses(self,guid,m)
    local p,live,epoch=mechanicContext(self)
    local unit=self:MechanicUnit(guid)
    if m and unit then M.LabCount(m,"defCheck") end
    if not unit or not mechanicFresh(self,p,live,epoch,unit,guid) then
        if m then M.LabCount(m,"defInvalid") end
        return
    end
    if m and diagnostic and diagnostic.meter==m and diagnostic.pull==p and diagnostic.epoch==epoch then
        local previous=diagnostic[guid]
        if previous and previous.unit==unit and previous.live==live then M.LabCount(m,"defRepeat") end
        diagnostic[guid]={unit=unit,live=live}
    end
    if self.ReadDefensiveBuffs then
        local result=self:ReadDefensiveBuffs(unit,defensives,function()
            local fresh=mechanicFresh(self,p,live,epoch,unit,guid)
            if m then M.LabCount(m,"defCheck");if not fresh then M.LabCount(m,"defInvalid") end end
            return fresh
        end)
        if m then M.LabCount(m,"defCheck") end
        if mechanicFresh(self,p,live,epoch,unit,guid) then return result end
        if m then M.LabCount(m,"defInvalid") end
        return
    end
    if not UnitBuff then return end
    local result={}
    for n=1,40 do local name,_,_,_,_,_,expires,_,_,_,spell=UnitBuff(unit,n)
        if not name then break end
        if defensives[spell] then result[#result+1]={spellId=spell,name=name,expires=expires};if #result>=8 then break end end
    end
    if not mechanicFresh(self,p,live,epoch,unit,guid) then return end
    return result
end
function M:MechanicDefensives(guid)
    local m=self.LabMeter and self.LabMeter()
    if not m then return readDefenses(self,guid) end
    local t=M.LabStart(m,"defense")
    M.LabCount(m,"defRequest")
    local result=readDefenses(self,guid,m)
    M.LabCount(m,not result and "defUnknown" or #result>0 and "defPositive" or "defEmpty")
    if result then M.LabCount(m,"defMatches",#result) end
    M.LabFinish(m,"defense",t)
    if result then return result end
end
function M:GroupAllDead()
    if not UnitGUID or not UnitIsConnected or not UnitIsDeadOrGhost then return false end
    local found=false;local raid=GetNumRaidMembers()
    local count=raid>0 and raid or GetNumPartyMembers and GetNumPartyMembers() or 0
    local prefix=raid>0 and "raid" or "party"
    for i=0,count do
        local unit=i==0 and "player" or prefix..i
        if not UnitGUID(unit) then return false end
        if yes(UnitIsConnected(unit)) then
            if not yes(UnitIsDeadOrGhost(unit)) then return false end
            found=true
        end
    end
    return found
end
function M:GroupStillFighting()
    if not UnitAffectingCombat then return false end
    local raid=GetNumRaidMembers();local count=raid>0 and raid or GetNumPartyMembers and GetNumPartyMembers() or 0
    local prefix=raid>0 and "raid" or "party"
    for i=0,count do
        local unit=i==0 and "player" or prefix..i
        if not (UnitIsDeadOrGhost and yes(UnitIsDeadOrGhost(unit))) and yes(UnitAffectingCombat(unit)) then return true end
    end
    return false
end
function M:ReconcileLocalWipe(now)
    local p=self.db and self.db.current
    if not p or p.demo or p.localWipeReason or p.status~="ACTIVE" and not (p.status=="ENDING" and p.result=="WIPE") then return false end
    local ghost=UnitIsGhost and yes(UnitIsGhost("player"))
    if ghost or self:GroupAllDead() then
        if ghost then self.releasedEncounterAt=self.releasedEncounterAt or now end
        p.localWipeReason=ghost and "RELEASE" or "ALL_DEAD"
        if p.status=="ACTIVE" then return self:End("WIPE",now) end
        return true
    end
    return false
end
function M:Begin(boss,name,source,delay)
    local started=clock()-math.max(0,tonumber(delay) or 0)
    if UnitIsGhost and yes(UnitIsGhost("player")) then return nil,"released" end
    if self:GroupAllDead() then return nil,"all_dead" end
    if self.releasedEncounterAt then
        if started<=self.releasedEncounterAt or UnitIsDeadOrGhost and yes(UnitIsDeadOrGhost("player")) then return nil,"released" end
        self.releasedEncounterAt=nil
    end
    local _,kind,difficulty,_,_,dynamic,isDynamic=GetInstanceInfo()
    if kind=="raid" and (isDynamic==true or isDynamic==1) and dynamic==1 and (difficulty==1 or difficulty==2) then difficulty=difficulty+2 end
    if source=="DBM" and (kind~="raid" or GetNumRaidMembers()==0) then return end
    local id,why=self:Start({boss=boss,name=name,mode=difficulty,source=source,epoch=time(),observer=UnitGUID("player"),roster=self:Roster()},started)
    if not id and why then self:Print(why) end
    return id,why
end
function M:AttachDBM()
    if self.dbmAttached or not DBM or not DBM.RegisterCallback then return end
    self.dbmAttached=true
    DBM:RegisterCallback("DBM_Pull",function(_,mod,delay)
        if not M.db then return end
        if M.window then M.window:Hide() end
        M:Begin(tostring(mod.id),mod.localization and mod.localization.general and mod.localization.general.name or tostring(mod.id),"DBM",delay)
    end)
    local function ending(result,mod)
        if result=="WIPE" and UnitIsDeadOrGhost and yes(UnitIsDeadOrGhost("player")) and M:GroupStillFighting() and not M:GroupAllDead() then M:ReconcileLocalWipe(clock());return end
        local p=M.db and M.db.current;if p and p.source=="DBM" and p.boss==tostring(mod.id) then M:End(result,clock()) end
    end
    DBM:RegisterCallback("DBM_Kill",function(_,mod) ending("KILL",mod) end)
    DBM:RegisterCallback("DBM_Wipe",function(_,mod) ending("WIPE",mod) end)
end
local launcherIcon="Interface\\AddOns\\Mortoizes_RaidFails\\Media\\Launcher.tga"
function M:LauncherTooltip(t)
    local title="|cff76b8e7Mortoize's|r |cffd7b56dRaid Fails|r · v"..(self.version or "")
    if t.SetText then t:SetText(title,215/255,181/255,109/255) else t:AddLine(title,215/255,181/255,109/255) end
    t:AddLine(__m("Left click: Open Raid Fails"),.85,.85,.85)
    t:AddLine(__m("Right click: ")..(self:LauncherRightAction()=="open" and __m("Open Raid Fails") or self:Text("Settings","Beállítások")),.85,.85,.85)
    t:AddLine(__m("Alt + Left: Settings"),.85,.85,.85);t:AddLine(__m("Shift + Left: Latest encounter summary"),.85,.85,.85)
    local b=self.minimapButton
    t:AddLine(b and b:GetParent()~=Minimap and __m("Position owned by the button dock.") or __m("Drag to move the minimap icon."),118/255,184/255,231/255)
end
function M:OpenLatestEncounter()
    local p=self:UIPulls()[1]
    if p then self:ShowAfterEncounter(p) else self:Print(__m("No recorded encounter is available.")) end
end
function M:LauncherRightAction()
    if self.char.launcherRightAction~="open" then self.char.launcherRightAction="settings" end
    return self.char.launcherRightAction
end
function M:LauncherClick(button,mouse)
    if button and (button.mrfDragging or button.isMoving or GetTime()<(button.mrfSuppressClickUntil or 0)) then return end
    local shift=IsShiftKeyDown and IsShiftKeyDown();local ctrl=IsControlKeyDown and IsControlKeyDown();local alt=IsAltKeyDown and IsAltKeyDown()
    if (shift and 1 or 0)+(ctrl and 1 or 0)+(alt and 1 or 0)>1 or ctrl then return end
    if mouse=="LeftButton" then
        if alt then self:OpenConfiguration("appearance") elseif shift then self:OpenLatestEncounter() else self:ShowUI() end
    elseif mouse=="RightButton" and not shift and not alt then
        if self:LauncherRightAction()=="open" then self:ShowUI() else self:OpenConfiguration("appearance") end
    end
end
function M:StyleMinimap()
    local icons=LibStub and LibStub("LibDBIcon-1.0",true)
    local b=icons and ((icons.GetMinimapButton and icons:GetMinimapButton("Mortoizes_RaidFails")) or (icons.objects and icons.objects.Mortoizes_RaidFails)) or _G.LibDBIcon10_Mortoizes_RaidFails
    if not b or not b.icon then return end;self.minimapButton=b
    b:SetSize(32,32)
    for _,region in ipairs({b:GetRegions()}) do
        local texture=region.GetTexture and region:GetTexture()
        if texture=="Interface\\Minimap\\MiniMap-TrackingBorder" or texture=="Interface\\Minimap\\UI-Minimap-Background" then region:Hide() end
    end
    b.icon:ClearAllPoints();b.icon:SetAllPoints(b);b.icon:SetSize(32,32);b.icon:SetTexture(launcherIcon);b.icon:SetTexCoord(0,1,0,1)
    b:SetHighlightTexture(launcherIcon,"ADD");local highlight=b.GetHighlightTexture and b:GetHighlightTexture();if highlight then highlight:SetAlpha(.18) end
    if not b.mrfOwnLauncher then
        b.mrfOwnLauncher=true
        b:SetScript("OnMouseDown",function(s) s.icon:SetTexCoord(0,1,0,1);s.icon:SetVertexColor(.78,.78,.78) end)
        b:SetScript("OnMouseUp",function(s) s.icon:SetTexCoord(0,1,0,1);s.icon:SetVertexColor(1,1,1) end)
        b:HookScript("OnDragStart",function(s) s.mrfDragging=true end)
        b:HookScript("OnDragStop",function(s) s.mrfDragging=nil;s.mrfSuppressClickUntil=GetTime()+.25;s.icon:SetTexCoord(0,1,0,1);s.icon:SetVertexColor(1,1,1) end)
    end
end
function M:SetMinimapVisible(value)
    self.char.minimap=self.char.minimap or {};self.char.minimap.hide=not value
    self:AttachMinimap();local icons=LibStub and LibStub("LibDBIcon-1.0",true)
    if self.minimapAttached and icons then
        local b=self.minimapButton
        if value and b and b:GetParent()~=Minimap then if not icons.disabled then b:Show() end
        elseif value then icons:Show("Mortoizes_RaidFails") else icons:Hide("Mortoizes_RaidFails") end
        self:StyleMinimap()
    end
end
function M:AttachMinimap()
    if self.minimapAttached then self:StyleMinimap();return end
    if not LibStub then return end
    local broker,icons=LibStub("LibDataBroker-1.1",true),LibStub("LibDBIcon-1.0",true)
    if not broker or not icons then return end
    if not self.minimapEnableHook and icons.EnableLibrary and hooksecurefunc then
        self.minimapEnableHook=true;hooksecurefunc(icons,"EnableLibrary",function() M:AttachMinimap() end)
    end
    if icons.disabled then return end
    self.char.minimap=self.char.minimap or {}
    local object=broker.GetDataObjectByName and broker:GetDataObjectByName("Mortoizes_RaidFails")
    if not object then object=broker:NewDataObject("Mortoizes_RaidFails",{type="launcher",text="Raid Fails",icon=launcherIcon}) end
    object.icon=launcherIcon;object.OnClick=function(button,mouse) M:LauncherClick(button,mouse) end
    object.OnTooltipShow=function(t) M:LauncherTooltip(t) end
    if not icons.IsRegistered or not icons:IsRegistered("Mortoizes_RaidFails") then icons:Register("Mortoizes_RaidFails",object,self.char.minimap) end
    self.minimapAttached=true;self:StyleMinimap()
end

-- 3.3.5a CLEU has eight prefix arguments; no hideCaster/raidFlags fields.
function M:Normalize(timestamp,event,sg,sn,sf,dg,dn,df,...)
    local a1,a2,a3,a4,a5,a6,a7,a8,a9=...
    local e={time=clock(),logTime=timestamp,event=event,sourceGUID=sg,sourceName=sn,destGUID=dg,destName=dn}
    e.spellId=tonumber(a1);e.spellName=a2
    if event=="SWING_DAMAGE" then
        e.spellId=0;e.spellName="Melee";e.amount=tonumber(a1) or 0;e.overkill=tonumber(a2)
    elseif event=="SPELL_DAMAGE" or event=="SPELL_PERIODIC_DAMAGE" then
        e.amount=tonumber(a4) or 0;e.overkill=tonumber(a5);e.absorbed=tonumber(a9) or 0
    elseif event=="SPELL_DRAIN" then e.drained=tonumber(a4) or 0;e.powerType=tonumber(a5)
    elseif event=="SPELL_HEAL" then e.healAmount=tonumber(a4) or 0;e.overheal=tonumber(a5) or 0
    elseif event=="SPELL_MISSED" or event=="SPELL_PERIODIC_MISSED" then e.outcome=a4
    elseif event=="SPELL_DISPEL" or event=="SPELL_STOLEN" or event=="SPELL_INTERRUPT" then e.extraSpellId=tonumber(a4)
    elseif event=="SPELL_AURA_APPLIED" or event=="SPELL_AURA_REMOVED" or event=="SPELL_AURA_REFRESH" then e.auraType=a4
    elseif event=="SPELL_AURA_APPLIED_DOSE" or event=="SPELL_AURA_REMOVED_DOSE" then e.auraType=a4;e.stacks=tonumber(a5)
    end
    return e
end
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_LEAVING_WORLD")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:RegisterEvent("RAID_INSTANCE_WELCOME")
frame:RegisterEvent("RAID_ROSTER_UPDATE")
-- Registration alone is not dispatch proof. Legacy notifications stay active;
-- only an actually delivered modern callback uses this same guarded route.
local groupEvents={GROUP_JOINED=true,GROUP_FORMED=true,GROUP_LEFT=true,GROUP_ROSTER_UPDATE=true}
for event in pairs(groupEvents) do pcall(frame.RegisterEvent,frame,event) end
frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
frame:RegisterEvent("PLAYER_DEAD")
frame:RegisterEvent("PLAYER_ALIVE")
frame:RegisterEvent("PLAYER_UNGHOST")
frame:RegisterEvent("UNIT_FLAGS")
local function observeCombatLog(p,epoch,...)
    if select('#',...)<8 or M.db.current~=p or M.mechanicQueryEpoch~=epoch then return end
    local e=M:Normalize(...)
    if M.db.current==p and M.mechanicQueryEpoch==epoch then M:Observe(e) end
end
local function dispatchCombatLog(p,epoch,...)
    if M.GetCombatLogEventInfo then observeCombatLog(p,epoch,M:GetCombatLogEventInfo(...))
    else observeCombatLog(p,epoch,...) end
end
frame:SetScript("OnEvent",function(_,event,...)
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" or event=="RAID_INSTANCE_WELCOME" then M:ResetMechanicContext()
    elseif event=="RAID_ROSTER_UPDATE" or groupEvents[event] then M:InvalidateMechanicUnits() end
    if (event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD") and M.ObserveRaidWorld then M:ObserveRaidWorld(event) end
    if event=="ADDON_LOADED" then
        local addon=...
        if addon=="Mortoizes_RaidFails" then
            MortoizesRaidFailsDB=MortoizesRaidFailsDB or {};MortoizesRaidFailsCharDB=MortoizesRaidFailsCharDB or {}
            local ok,why=M:InitializeStore(MortoizesRaidFailsDB,MortoizesRaidFailsCharDB,clock())
            if not ok then M:Print(why);return end
            M:AttachDBM();M:AttachMinimap();if M.InstallOptions then M:InstallOptions() end
        elseif addon=="DBM-Core" then M:AttachDBM()
        elseif addon=="ElvUI_Options" and M.db and M.InstallOptions then M:InstallOptions() end
        if M.db and not M.minimapAttached then M:AttachMinimap() end
    elseif M.db and event=="PLAYER_LOGIN" then M:AttachMinimap();M:LoadRaidForZone()
    elseif M.db and (event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" or event=="RAID_INSTANCE_WELCOME") then M:ReconcileLocalWipe(clock());M:LoadRaidForZone()
    elseif M.db and (event=="PLAYER_DEAD" or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" or event=="UNIT_FLAGS") then M:ReconcileLocalWipe(clock())
    elseif event=="COMBAT_LOG_EVENT_UNFILTERED" then
        local p,epoch=M.db and M.db.current,M.mechanicQueryEpoch
        local m=M.LabMeter and M.LabMeter()
        if not m then
            if p and select('#',...)>=8 then dispatchCombatLog(p,epoch,...) end
            return
        end
        local t=M.LabStart(m,"cleu")
        M.LabCount(m,"cleu")
        if not p then M.LabCount(m,"cleuInactive")
        elseif select('#',...)<8 then M.LabCount(m,"cleuShort")
        else
            local parent=diagnostic
            diagnostic={meter=m,pull=p,epoch=epoch}
            local ok,err=pcall(dispatchCombatLog,p,epoch,...)
            diagnostic=parent
            if not ok then error(err,0) end
        end
        M.LabFinish(m,"cleu",t)
    elseif M.db and (event=="RAID_ROSTER_UPDATE" or groupEvents[event]) and M.db.current then
        if M.mechanicLive then M.mechanicLive.units=nil end
        for guid,name in pairs(M:Roster()) do M.db.current.roster[guid]=name end
    end
end)
local elapsed=0
frame:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt;if elapsed<0.25 then return end;elapsed=0
    M:ReconcileLocalWipe(clock())
    if M.TickReports then M:TickReports(clock()) end
    if M.TickRaidRun then M:TickRaidRun(clock()) end
    local p=M.db and M.db.current
    if p and p.status=="ENDING" and clock()>=p.finalizeAt then M:Finalize(clock()) end
    if M.pendingReview and not M.db.current and not InCombatLockdown() and M:CanReview() then
        local review=M.pendingReview;M.selected=review;M.pendingReview=nil;M:ShowAfterEncounter(review)
    end
    if M.db and M.RefreshPresentationState then M:RefreshPresentationState() end
    if M.db and M.TickExportState then M:TickExportState()end
    if M.dirty and M.RefreshUI then M:RefreshUI();M.dirty=false end
end)
SLASH_MORTOIZESRAIDFAILS1="/mrf"
SlashCmdList.MORTOIZESRAIDFAILS=function(msg)
    if not M.db then return end
    local cmd,arg=msg:match("^(%S*)%s*(.-)$")
    if cmd=="wrath" then
        if arg=="native" then M:SetNativeDefensiveAurasEnabled(true)
        elseif arg=="legacy" then M:SetNativeDefensiveAurasEnabled(false) end
        M:Print("/mrf wrath native | legacy | status: "..(M:IsNativeDefensiveAurasEnabled() and "native" or "legacy"))
    elseif cmd=="start" then
        if InCombatLockdown() or not M:CanReview() then return end
        local supported=false;for _,r in pairs(M.rules) do if r.boss==arg then supported=true end end
        if not supported then M:Print(__m("/mrf start Halion|Mimiron|Jaraxxus|Champions|Emalon|GeneralVezax|Kel'Thuzad|Anub'arak_Coliseum"));return end
        M:Begin(arg,arg,"manual",0)
    elseif cmd=="stop" then
        if not M:CanReview() then return end;M:End("MANUAL",clock())
    elseif cmd=="demo" then M:LoadDemo()
    elseif cmd=="cleardemo" then M:ClearDemo()
    elseif cmd=="after" then local p=M:UIScope()[1];if p then M:ShowAfterEncounter(p) end
    elseif cmd=="help" then M:ShowHelp()
    else M:ShowUI() end
end

function M:ReportAllowed(channel,automatic,p)
    if channel=="SELF" then return true end
    if p.demo then return nil,"Demo reports are Self only" end
    if InCombatLockdown() or self.db.current then return nil,"Public reports wait until combat and the encounter end" end
    if automatic and not self:IsLeader() then return nil,"Only the raid leader sends automatic public reports" end
    if not self:IsLeader() and not (IsRaidOfficer and yes(IsRaidOfficer())) then return nil,"Raid leader or assistant required" end
    if channel=="RAID" and GetNumRaidMembers()==0 then return nil,"Not in a raid" end
    if channel=="PARTY" and (not GetNumPartyMembers or GetNumPartyMembers()==0) then return nil,"Not in a party" end
    if channel~="RAID" and channel~="PARTY" and channel~="SAY" then return nil,"Invalid report channel" end
    return true
end
function M:IncidentStatus(i)
    if i.retracted then return "Retracted" end
    if i.contextOnly then return "Context only" end
    local done,total=self:ReviewProgress(nil,i)
    if total>0 and done==total then return "Reviewed / see players" end
    if done>0 then return "Partially reviewed" end
    return "Review required"
end
function M:ReportLines(p)
    local active,players,mechanics=0,{},{}
    for _,i in ipairs(p.incidents) do if not i.retracted and not i.contextOnly and self:HasReviewCandidates(i) then
        active=active+1
        for guid in pairs(i.affected or {}) do if self:IsReviewCandidate(i,guid) then players[guid]=true end end
        local title=i.eventTitle or (self.rules[i.rule] and self.rules[i.rule].en) or i.rule
        local m=mechanics[title] or {count=0,names={}};mechanics[title]=m;m.count=m.count+1
        for guid,name in pairs(i.affected or {}) do if self:IsReviewCandidate(i,guid) then m.names[name]=true end end
    end end
    local n=0;for _ in pairs(players) do n=n+1 end
    local lines={"[MRF] "..(p.demo and "DEMO " or "")..p.name.." (mode "..tostring(p.mode)..") "..p.result..": "..active.." review candidates, "..n.." players involved. Responsibility requires review."}
    local keys={};for k in pairs(mechanics) do keys[#keys+1]=k end;table.sort(keys)
    for index=1,math.min(4,#keys) do
        local m=mechanics[keys[index]];local names={};for name in pairs(m.names) do names[#names+1]=name end;table.sort(names)
        lines[#lines+1]="[MRF] "..keys[index]..": "..m.count.." | Involved: "..table.concat(names,", ")
    end
    local preview=self:Preview(p)
    lines[#lines+1]="[MRF] Approved penalties: "..self:PenaltyText(preview.total).." (NOT deducted)."..(p.correctionsPending and " Corrections pending." or "")..(#keys>4 and " More observations in /mrf." or "")
    for j,line in ipairs(lines) do lines[j]=self:CleanText(line,255) end
    return lines,active
end
function M:ReportEncounter(p,channel,automatic,timing)
    if not p or p.status~="FINAL" then return nil,"Encounter is not final" end
    channel=channel or (self.db.afterEncounter and self.db.afterEncounter.channel) or "SELF"
    local ok,why=self:ReportAllowed(channel,automatic,p);if not ok then return nil,why end
    local policy=p.afterEncounter or self.db.afterEncounter
    local lines,count=self:ReportLines(p)
    if automatic and count==0 and not policy.empty then return false,"empty" end
    local key=(timing or "MANUAL")..":"..tostring(p.reviewRevision or 0)
    p.reports=p.reports or {}
    if automatic and p.reports[key] then return false,"already_reported" end
    if self.reportQueue then return nil,"A report is already queued" end
    p.reports[key]=true
    if channel=="SELF" then for _,line in ipairs(lines) do DEFAULT_CHAT_FRAME:AddMessage(line) end
    else self.reportQueue={pull=p,channel=channel,automatic=automatic,lines=lines,index=1,nextAt=GetTime()} end
    return true
end
function M:TickReports(now)
    local q=self.reportQueue;if not q or now<q.nextAt then return end
    if self.db.current or not self.db.enabled or (q.automatic and not self.db.afterEncounter.report) then self.reportQueue=nil;return end
    if InCombatLockdown() then return end
    local ok,why=self:ReportAllowed(q.channel,q.automatic,q.pull)
    if not ok then self.reportQueue=nil;self:Print(why);return end
    SendChatMessage(q.lines[q.index],q.channel)
    q.index=q.index+1;q.nextAt=now+1;if q.index>#q.lines then self.reportQueue=nil end
end
function M:AfterEncounter(p)
    local policy=p.afterEncounter or self.db.afterEncounter
    if not policy or (p.result~="KILL" and p.result~="WIPE") or (policy.results~="BOTH" and policy.results~=p.result) then return end
    if p.autoReview and self:HasPendingReview(p) then self.pendingReview=p end
    if self.db.afterEncounter.report and policy.report and policy.timing=="AFTER_ENCOUNTER" then
        local ok,why=self:ReportEncounter(p,policy.channel,true,"AFTER_ENCOUNTER")
        if ok==nil and policy.channel=="SELF" then self:Print(why) end
    end
end
function M:CompleteReview(p)
    if not p or p.status~="FINAL" or InCombatLockdown() or (not p.demo and not self:CanReview()) then return nil,"Final encounter and raid leader/assistant required" end
    for _,i in ipairs(p.incidents) do if not i.retracted and not i.contextOnly and not i.afterEnd then
        self:PrepareReview(i)
        for guid in pairs(i.affected or {}) do if p.roster[guid] and self:IsReviewCandidate(i,guid) and not i.playerReviews[guid] then return nil,"Review all involved players, or close without deduction" end end
    end end
    p.reviewCompleted=true;p.reviewArchived=true;p.reviewedBy=UnitName("player");p.reviewedAt=time();self:Notify()
    local policy=p.afterEncounter or self.db.afterEncounter
    if not p.demo and self.db.afterEncounter.report and policy.report and policy.timing=="AFTER_REVIEW" and (p.result=="KILL" or p.result=="WIPE") and (policy.results=="BOTH" or policy.results==p.result) then
        return self:ReportEncounter(p,policy.channel,true,"AFTER_REVIEW")
    end
    return true
end
