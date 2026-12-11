
now=100
function GetTime() return now end
function time() return 1000 end
function GetNumRaidMembers() return 10 end
function UnitGUID(u) return u=="player" and "observer" or u end
function UnitName(u) return u end
function GetInstanceInfo() return "Test", "raid", 4 end
function IsRaidLeader() return true end
function InCombatLockdown() return false end
SlashCmdList={};UISpecialFrames={};DEFAULT_CHAT_FRAME={AddMessage=function() end}
local methods={}
function methods:SetScript(k,v) self.scripts=rawget(self,"scripts") or {};self.scripts[k]=v end
function methods:RegisterEvent(e) self.events=rawget(self,"events") or {};self.events[e]=true end
function methods:GetWidth() return 980 end
function methods:GetHeight() return 640 end
function methods:GetStringHeight() return 750 end
function methods:GetCenter() return 490,320 end
function methods:IsShown() return self.shown end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:SetText(t) self.textValue=t end
function methods:GetText() return rawget(self,"textValue") or "" end
function methods:CreateFontString() return CreateFrame() end
function methods:CreateTexture() return CreateFrame() end
function methods:SetValue(value)
 self.value=value
 local scripts=rawget(self,"scripts")
 if scripts and scripts.OnValueChanged then scripts.OnValueChanged(self,value) end
end
function methods:SetMinMaxValues(low,high)
 self.low,self.high=low,high
 local value=rawget(self,"value")
 if value and (value<low or value>high) then self:SetValue(math.max(low,math.min(high,value))) end
end
function CreateFrame(kind,name,parent,template)
 local f=setmetatable({}, {__index=function(t,k) return methods[k] or function() end end})
 if template=="UIPanelScrollBarTemplate" then
  f.scripts={OnValueChanged=function() error("Inherited scrollbar handler called SetVerticalScroll on a non-ScrollFrame parent") end}
 end
 return f
end
UIParent=CreateFrame();ChatFontNormal={}
DBM={callbacks={}}
function DBM:RegisterCallback(e,fn) self.callbacks[e]=fn end
ElvUI={{Options={args={}},media={normFont="font"}}}
ElvUI[1].GetModule=function() return nil end
