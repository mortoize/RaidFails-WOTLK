-- Original-client widget contract, geometry and event fixture. No Retail SetShown API.
UIWidgets={};UISkinCalls={};local methods={};local id=0
local function call(f,event,...)
    if f.scripts and f.scripts[event] then f.scripts[event](f,...) end
end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event,fn) local old=self.scripts[event];self.scripts[event]=function(f,...) if old then old(f,...) end;fn(f,...) end end
function methods:RegisterEvent(event) self.events[event]=true end
function methods:UnregisterEvent(event) self.events[event]=nil end
function methods:Show() local was=self.shown;self.shown=true;if not was then call(self,"OnShow") end end
function methods:Hide() local was=self.shown;self.shown=false;if was then call(self,"OnHide") end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetParent(parent)
    if self.parent==parent then return end
    if self.parent then for n,child in ipairs(self.parent.children) do if child==self then table.remove(self.parent.children,n);break end end end
    self.parent=parent;if parent then parent.children[#parent.children+1]=self end
end
function methods:GetParent() return self.parent end
function methods:GetName() return self.name end
function methods:GetObjectType() return self.kind end
function methods:GetFrameLevel() return self.level or (self.parent and self.parent:GetFrameLevel()+1) or 0 end
function methods:SetFrameLevel(v) self.level=v end
function methods:SetFrameStrata(v) self.strata=v end
function methods:GetFrameStrata() return self.strata or (self.parent and self.parent:GetFrameStrata()) or "MEDIUM" end
function methods:SetSize(w,h) local changed=self.width~=w or self.height~=h;self.width,self.height=w,h;if changed then call(self,"OnSizeChanged",w,h) end end
function methods:SetWidth(w) self:SetSize(w,self.height) end
function methods:SetHeight(h) self:SetSize(self.width,h) end
methods.Width=methods.SetWidth;methods.Height=methods.SetHeight;methods.Size=methods.SetSize
function methods:GetWidth() return self.width or self.parent and self.parent:GetWidth() or 0 end
function methods:GetHeight() return self.height or self.parent and self.parent:GetHeight() or 0 end
function methods:SetPoint(a,b,c,d,e)
    if type(b)=="number" then self.points[#self.points+1]={a,self.parent,a,b,c or 0}
    elseif type(b)=="table" then if type(c)=="number" then self.points[#self.points+1]={a,b,a,c,d or 0} else self.points[#self.points+1]={a,b,c or a,d or 0,e or 0} end
    else self.points[#self.points+1]={a,self.parent,a,0,0} end
end
methods.Point=methods.SetPoint
function methods:ClearAllPoints() self.points={} end
function methods:SetAllPoints(parent) self:ClearAllPoints();parent=parent or self.parent;self:SetPoint("TOPLEFT",parent,"TOPLEFT",0,0);self:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",0,0) end
local fractions={TOPLEFT={0,0},TOP={.5,0},TOPRIGHT={1,0},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,1},BOTTOM={.5,1},BOTTOMRIGHT={1,1}}
function methods:Bounds(depth)
    depth=(depth or 0)+1;if depth>40 then error("Anchor cycle at "..tostring(self.name or self.id)) end
    if self==UIParent then return 0,0,self.width,self.height end
    local w,h=self:GetWidth(),self:GetHeight();local a=self.points[1];if not a then local x,y=0,0;if self.parent then x,y=self.parent:Bounds(depth) end;return x,y,w,h end
    local rx,ry,rw,rh=0,0,0,0;if a[2] then rx,ry,rw,rh=a[2]:Bounds(depth) end;local rf=fractions[a[3]];local af=fractions[a[1]]
    if #self.points>1 then
        local b=self.points[2];local bx,by,bw,bh=b[2]:Bounds(depth);local bf=fractions[b[1]];local br=fractions[b[3]]
        if not self.width and bf[1]~=af[1] then w=((bx+bw*br[1]+b[4])-(rx+rw*rf[1]+a[4]))/(bf[1]-af[1]) end
        if not self.height and bf[2]~=af[2] then h=((by+bh*br[2]-b[5])-(ry+rh*rf[2]-a[5]))/(bf[2]-af[2]) end
    end
    local x,y=rx+rw*rf[1]+a[4]-w*af[1],ry+rh*rf[2]-a[5]-h*af[2]
    if self.parent and self.parent.kind=="ScrollFrame" then y=y-(self.parent.verticalScroll or 0) end
    return x,y,w,h
end
function methods:GetCenter() local x,y,w,h=self:Bounds();return x+w/2,(UIParent and UIParent.height or 1080)-y-h/2 end
function methods:SetText(v) self.textValue=tostring(v or "");if self.fontString then self.fontString:SetText(v) end;call(self,"OnTextChanged",false) end
function methods:GetText() return self.textValue or "" end
function methods:SetFont(path,size,style) self.fontPath,self.fontSize,self.fontStyle=path,size,style end
function methods:GetFont() return self.fontPath,self.fontSize or 12,self.fontStyle end
function methods:FontTemplate(path,size,style) UISkinCalls.font=(UISkinCalls.font or 0)+1;self:SetFont(path,size,style) end
function methods:SetFontObject(v) self.fontObject=v end
function methods:SetNormalFontObject(v) self.fontObject=v end
function methods:SetJustifyH(v) self.justifyH=v end
function methods:SetJustifyV(v) self.justifyV=v end
function methods:SetWordWrap(v) self.wrap=v end
function methods:SetTextColor(...) self.textColor={...} end
function methods:GetTextColor() return unpack(self.textColor or {1,1,1,1}) end
function methods:SetShadowColor(...) self.shadowColor={...} end
function methods:SetShadowOffset(...) self.shadowOffset={...} end
function methods:GetStringHeight()
    local size=self.fontSize or 12;local width=math.max(1,self:GetWidth());local lines=0;local text=self:GetText():gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    for line in (text.."\n"):gmatch("(.-)\n") do lines=lines+(self.wrap==false and 1 or math.max(1,math.ceil(#line*size*.53/width))) end
    return math.max(1,lines)*(size+3)
end
function methods:GetStringWidth() return #self:GetText()*(self.fontSize or 12)*.53 end
function methods:SetValue(v) self.value=math.max(self.low or 0,math.min(v,self.high or math.huge));call(self,"OnValueChanged",self.value) end
function methods:GetValue() return self.value or 0 end
function methods:SetMinMaxValues(low,high) self.low,self.high=low,high;if self.value and (self.value<low or self.value>high) then self:SetValue(self.value) end end
function methods:SetValueStep(v) self.valueStep=v end
function methods:SetVerticalScroll(v) self.verticalScroll=v end
function methods:SetScrollChild(child) self.scrollChild=child;child.parent=self end
function methods:Enable() self.enabled=true end
function methods:Disable() self.enabled=false end
function methods:IsEnabled() return self.enabled end
function methods:EnableMouse(v) self.mouseEnabled=v end
function methods:EnableKeyboard(v) self.keyboardEnabled=v end
function methods:EnableMouseWheel(v) self.mouseWheel=v end
function methods:SetAutoFocus(v) self.autoFocus=v end
function methods:SetMaxLetters(v) self.maxLetters=v end
function methods:SetMultiLine(v) self.multiLine=v end
function methods:SetTextInsets(...) self.textInsets={...} end
function methods:ClearFocus() if self.focused then self.focused=false;call(self,"OnEditFocusLost") end end
function methods:SetFocus() if self.focused or not self:IsVisible() or self.mouseEnabled==false or self.keyboardEnabled==false then return end;for _,f in ipairs(UIWidgets) do if f~=self and f.kind=="EditBox" and f.focused then f:ClearFocus() end end;self.focused=true;call(self,"OnEditFocusGained") end
function methods:HasFocus() return self.focused end
function methods:HighlightText() self.highlighted=true end
function methods:SetAlpha(v) self.alpha=v end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetTexture(...) self.texture={...} end
function methods:GetTexture() return self.texture and self.texture[1] end
function methods:SetVertexColor(...) self.vertexColor={...} end
function methods:SetBackdrop(v) self.backdropDefinition=v end
function methods:SetBackdropColor(...) self.backdropColor={...} end
function methods:SetBackdropBorderColor(...) self.borderColor={...} end
function methods:SetTemplate(value)
    UISkinCalls.template=(UISkinCalls.template or 0)+1;self.template=value or "Default";local e=ElvUI and ElvUI[1];local media=e and e.media or {}
    self:SetBackdropColor(unpack(media.backdropcolor or {.125,.125,.125,1}));self:SetBackdropBorderColor(unpack(media.bordercolor or {0,0,0,1}))
end
function methods:CreateBackdrop() self.backdrop=CreateFrame("Frame",nil,self);self.backdrop:SetTemplate("Default") end
function methods:StripTextures() end
function methods:CreateFontString(name) local f=CreateFrame("FontString",name,self);self.regions[#self.regions+1]=f;return f end
function methods:CreateTexture(name) local f=CreateFrame("Texture",name,self);self.regions[#self.regions+1]=f;return f end
function methods:GetFontString() return self.fontString end
function methods:GetChildren() return unpack(self.children) end
function methods:GetRegions() return unpack(self.regions) end
function methods:GetThumbTexture() return self.thumbTexture end
function methods:GetNormalTexture() return self.normalTexture end
function methods:SetNormalTexture(v) self.normalTexture=self.normalTexture or self:CreateTexture();self.normalTexture:SetTexture(v) end
function methods:SetHighlightTexture(v) self.highlightTexture=v end
function methods:SetPushedTexture(v) self.pushedTexture=v end
function methods:SetDisabledTexture(v) self.disabledTexture=v end
function methods:RegisterForDrag(...) self.dragButtons={...} end
function methods:SetMovable(v) self.movable=v end
function methods:SetResizable(v) self.resizable=v end
function methods:SetMinResize(w,h) self.minWidth,self.minHeight=w,h end
function methods:SetClampedToScreen(v) self.clamped=v end
function methods:SetToplevel(v) self.toplevel=v end
function methods:Raise() self.raised=(self.raised or 0)+1 end
function methods:StartMoving() self.moving=true end
function methods:StartSizing(v) self.sizing=v end
function methods:StopMovingOrSizing() self.moving=false;self.sizing=nil end
function CreateFrame(kind,name,parent,template)
    id=id+1;local f=setmetatable({id=id,kind=kind or "Frame",name=name,parent=parent,children={},regions={},scripts={},events={},points={},enabled=true,shown=true,wrap=true,templateName=template},{__index=methods});UIWidgets[#UIWidgets+1]=f
    if parent then parent.children[#parent.children+1]=f end;if name then _G[name]=f end
    if kind=="Button" and template=="UIPanelButtonTemplate" then f.fontString=f:CreateFontString();f.fontString:SetAllPoints(f) end
    if template=="UIDropDownMenuTemplate" then
        f.Button=CreateFrame("Button",name.."Button",f);f.Button:SetSize(16,16);f.Button:SetPoint("RIGHT",f,"RIGHT",-10,3)
        f.Text=f:CreateFontString(name.."Text");f.Text:SetPoint("TOPLEFT",f,"TOPLEFT",22,-3);f.Text:SetSize(120,24)
    elseif template=="UIPanelScrollBarTemplate" then
        f.width=16;f.thumbTexture=f:CreateTexture(name.."ThumbTexture");f.thumbTexture:SetSize(16,24)
        f.scripts.OnValueChanged=function() error("Inherited ScrollFrame handler was not replaced before SetValue") end
        f.scrollUp=CreateFrame("Button",name.."ScrollUpButton",f);f.scrollUp:SetSize(16,16);f.scrollDown=CreateFrame("Button",name.."ScrollDownButton",f);f.scrollDown:SetSize(16,16)
    end;return f
end
function UIDropDownMenu_Initialize(f,fn) f.initialize=fn end
function UIDropDownMenu_CreateInfo() return {} end
UIDropDownEntries={}
function UIDropDownMenu_AddButton(info) UIDropDownEntries[#UIDropDownEntries+1]=info end
function UIDropDownMenu_SetWidth(f,width) f.menuWidth=width;if f.Text then f.Text:SetWidth(width-12) end end
function UIDropDownMenu_SetText(f,value) if f.Text then f.Text:SetText(value) end end
UIParent=CreateFrame("Frame","UIParent");UIParent:SetSize(1440,1000)
GameFontHighlight=CreateFrame("FontString");GameFontHighlight:SetTextColor(.9,.9,.9,1)
ChatFontNormal=GameFontHighlight;STANDARD_TEXT_FONT="Interface\\AddOns\\ElvUI\\Media\\Fonts\\PTSansNarrow.ttf"
function GetSpellInfo(id) return "Spell "..tostring(id) end
function date(format,epoch) return os.date(format,epoch) end
function UIEnableSkins()
    local e=ElvUI[1];e.db={general={fontSize=13,fontStyle="OUTLINE"}};e.media={normFont=STANDARD_TEXT_FONT,backdropcolor={.125,.125,.125,1},bordercolor={0,0,0,1},rgbvaluecolor={.46,.72,.9}}
    local skin={}
    function skin:HandleButton(f) UISkinCalls.button=(UISkinCalls.button or 0)+1;f:SetTemplate("Default");f.isSkinned=true end
    function skin:HandleEditBox(f) UISkinCalls.edit=(UISkinCalls.edit or 0)+1;f:CreateBackdrop() end
    function skin:HandleScrollBar(f) UISkinCalls.scroll=(UISkinCalls.scroll or 0)+1;f:CreateBackdrop() end
    function skin:HandleDropDownBox(f,width) UISkinCalls.dropdown=(UISkinCalls.dropdown or 0)+1;f:CreateBackdrop();f:SetWidth(width) end
    e.GetModule=function(_,name) return name=="Skins" and skin end;return skin
end

function UIUseFontTemplate(fn) methods.FontTemplate=fn end

-- Original-client primitives used by focus and own launcher. C rendering is not modeled.
function methods:GetBackdropBorderColor() return unpack(self.borderColor or {0,0,0,1}) end
function methods:IsMouseEnabled() return self.mouseEnabled~=false end
function methods:IsKeyboardEnabled() return self.keyboardEnabled~=false end
function methods:SetBlinkSpeed(v) self.blinkSpeed=v end
function methods:GetBlinkSpeed() return self.blinkSpeed or 0 end
function methods:SetTexCoord(...) self.texCoord={...} end
function methods:RegisterForClicks(...) self.clickButtons={...} end
function methods:GetHighlightTexture() return nil end
function hooksecurefunc(object,key,hook)
 local old=object[key];assert(type(old)=='function',key)
 object[key]=function(...) local values={old(...)};hook(...);return unpack(values) end
end

-- Original-client position/scale getters used by bounded popup placement.
function methods:GetLeft() local x=self:Bounds();return x end
function methods:GetRight() local x,y,w=self:Bounds();return x+w end
function methods:GetTop() local x,y=self:Bounds();return UIParent:GetHeight()-y end
function methods:GetBottom() local x,y,w,h=self:Bounds();return UIParent:GetHeight()-y-h end
function methods:GetScale() return self.scale or 1 end
function methods:SetScale(v) self.scale=v end
function methods:GetEffectiveScale() return self:GetScale()*(self.parent and self.parent:GetEffectiveScale() or 1) end
