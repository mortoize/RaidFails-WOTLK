local function __m(value) local L=_G["Mortoizes_RaidFails_DocumentationLocale"];return L and L:Source(value)or value end
-- UI implementation stays in the original TOC entry for cached-client compatibility.
local M=MortoizesRaidFails
function M:NotifyView(...)return self:Notify(...)end
local U={fonts={},frames={}};M.UI=U
local C={gold={215/255,181/255,109/255},blue={118/255,184/255,231/255},warning={225/255,191/255,117/255},good={134/255,206/255,155/255},bad={225/255,146/255,146/255}}
local function colored(kind,text) local c=C[kind];return string.format("|cff%02x%02x%02x%s|r",math.floor(c[1]*255+.5),math.floor(c[2]*255+.5),math.floor(c[3]*255+.5),text) end
local function deduction(n) return n>0 and colored("bad",M:PenaltyText(n)) or M:PenaltyText(n) end
local function elv() return ElvUI and ElvUI[1] end
local function skins() local e=elv();return e and e.GetModule and e:GetModule("Skins",true) end
local function visible(f,on) if on then f:Show() else f:Hide() end end
local function shown(f) return f and f:IsShown() end
local function count(t) local n=0;for _ in pairs(t or {}) do n=n+1 end;return n end
local function font(fs,kind)
    local e=elv();local g=e and e.db and e.db.general or {};local media=e and e.media or {}
    local size=(tonumber(g.fontSize) or 12)+(kind=="heading" and 1 or 0);local path=media.normFont or STANDARD_TEXT_FONT
    if path then if fs.FontTemplate then fs:FontTemplate(path,size,g.fontStyle or "OUTLINE") else fs:SetFont(path,size,g.fontStyle or "OUTLINE") end end
    if C[kind] then fs:SetTextColor(unpack(C[kind])) elseif GameFontHighlight and GameFontHighlight.GetTextColor then fs:SetTextColor(GameFontHighlight:GetTextColor()) end
end
local function skin(f,solid)
    if f.SetTemplate then f:SetTemplate("Default") else
        f:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
        local c=TOOLTIP_DEFAULT_BACKGROUND_COLOR;if c then f:SetBackdropColor(c.r,c.g,c.b,1) end
    end
    if solid then local e=elv();local c=e and e.media and e.media.backdropcolor;if c then f:SetBackdropColor(c[1],c[2],c[3],1) end;f:SetAlpha(1);f.mrfSolid=true end
    U.frames[#U.frames+1]=f
end
local function label(parent,kind)
    local t=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight");t:SetJustifyH("LEFT");t:SetJustifyV("TOP");t.mrfFontKind=kind;font(t,kind);U.fonts[#U.fonts+1]=t;return t
end
local function point(f,parent,x,y,w,h)
    f:ClearAllPoints();f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);if w then f:SetWidth(math.max(1,w)) end;if h then f:SetHeight(math.max(1,h)) end
end
local function enable(b,on) if on then b:Enable() else b:Disable() end end
local function button(parent,title,width,fn)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");b:SetSize(width or 110,22);b:SetText(title)
    local s=skins();if s and s.HandleButton then s:HandleButton(b) elseif b.SetTemplate then b:SetTemplate("Default") end
    local fs=b:GetFontString();if fs then font(fs);U.fonts[#U.fonts+1]=fs end;b:SetScript("OnClick",fn)
    local L=_G["Mortoizes_RaidFails_DocumentationLocale"];if L then L:FitButton(b)end
    b:HookScript("OnLeave",function() if b.mrfSelected then b:SetBackdropBorderColor(unpack(C.blue)) end end);return b
end
local function selectedButton(b,on)
    b.mrfSelected=on;local fs=b:GetFontString();if fs then font(fs,on and "blue" or nil) end
    local e=elv();b:SetBackdropBorderColor(unpack(on and C.blue or e and e.media and e.media.bordercolor or {0,0,0,1}))
end

-- Local focus ownership; no global AceGUI widget or other addon's skin changes.
local inputs=setmetatable({},{__mode="k"});U.inputs=inputs
local function inputPaint(r,color)
    r.painting=true;r.border:SetBackdropBorderColor(unpack(color));r.painting=nil
end
function M:InputFocus(edit,off)
    local r=inputs[edit];if not r then return end
    local active=not off and r.owner and r.owner() and edit:HasFocus() and edit:IsVisible() and not r.mouseDisabled and not r.keyboardDisabled
    if r.active and not active then
        r.active=nil;inputPaint(r,r.rest);r.rest=nil
        if r.blink~=nil and edit.SetBlinkSpeed then edit:SetBlinkSpeed(r.blink) end;r.blink=nil
    end
    if not active or not r.border or not r.border.GetBackdropBorderColor then return end
    if not r.active then
        local a,b,c,d=r.border:GetBackdropBorderColor();if a==nil then return end
        r.rest={a,b,c,d or 1};r.active=true
        if edit.GetBlinkSpeed then r.blink=edit:GetBlinkSpeed() end
        if edit.SetBlinkSpeed then edit:SetBlinkSpeed(.5) end
    end
    inputPaint(r,{C.blue[1],C.blue[2],C.blue[3],1})
end
function M:InputGeometry(edit,rebase)
    local r=inputs[edit];if not r or r.syncing or not r.owner or not r.owner() then return end;r.syncing=true
    local parent=edit:GetParent();local host=r.viewport and r.viewport:GetParent() or parent
    local level=(host and host:GetFrameLevel() or 0)+2
    if r.viewport then
        local vlevel=rebase and level or math.max(level,r.viewport:GetFrameLevel())
        if r.viewport:GetFrameLevel()~=vlevel then r.viewport:SetFrameLevel(vlevel) end;level=vlevel+1
    end
    level=rebase and level or math.max(level,edit:GetFrameLevel())
    if r.border and r.border~=edit and r.border~=r.viewport then r.border:EnableMouse(false);r.border:SetFrameLevel(r.viewport and r.viewport:GetFrameLevel()-1 or level-1) end
    if edit:GetFrameLevel()~=level then edit:SetFrameLevel(level) end;r.syncing=nil
end
local inputOwner=function() return true end
function M:StyleInput(edit,border,viewport,owner)
    if not edit then return end
    local r=inputs[edit];if not r then r={};inputs[edit]=r end
    if r.border~=(border or edit.backdrop or edit) or r.owner~=(owner or inputOwner) then self:InputFocus(edit,true) end
    r.border=border or edit.backdrop or edit;r.viewport=viewport;r.owner=owner or inputOwner
    if edit.IsMouseEnabled then r.mouseDisabled=not edit:IsMouseEnabled() end
    if edit.IsKeyboardEnabled then r.keyboardDisabled=not edit:IsKeyboardEnabled() end
    r.borders=r.borders or setmetatable({},{__mode="k"})
    if not r.borders[r.border] and hooksecurefunc then
        local surface=r.border;r.borders[surface]=true
        hooksecurefunc(surface,"SetBackdropBorderColor",function(_,red,green,blue,alpha)
            if r.border==surface and r.active and not r.painting then
                if red~=C.blue[1] or green~=C.blue[2] or blue~=C.blue[3] or (alpha or 1)~=1 then r.rest={red,green,blue,alpha or 1} end
                M:InputFocus(edit)
            end
        end)
    end
    if not r.hooked then
        r.hooked=true
        edit:HookScript("OnEditFocusGained",function() M:InputGeometry(edit);M:InputFocus(edit) end)
        edit:HookScript("OnEditFocusLost",function() M:InputFocus(edit,true) end)
        edit:HookScript("OnHide",function() if r.owner and r.owner() then edit:ClearFocus() end;M:InputFocus(edit,true) end)
        edit:HookScript("OnShow",function() M:InputGeometry(edit);M:InputFocus(edit) end)
        if hooksecurefunc then
            for _,method in ipairs({"EnableMouse","EnableKeyboard"}) do local key=method
                hooksecurefunc(edit,key,function(_,enabled)
                    if key=="EnableMouse" then r.mouseDisabled=not enabled else r.keyboardDisabled=not enabled end
                    if not enabled and r.owner and r.owner() then edit:ClearFocus() end;M:InputFocus(edit)
                end)
            end
            hooksecurefunc(edit,"SetParent",function() M:InputGeometry(edit,true) end)
            hooksecurefunc(edit,"SetFrameLevel",function() M:InputGeometry(edit) end)
        end
    end
    self:InputGeometry(edit);self:InputFocus(edit)
end
function M:ReleaseInput(edit)
    local r=inputs[edit];if not r then return end
    edit:ClearFocus();self:InputFocus(edit,true);r.owner=nil
end
function M:ClearWindowInputFocus(owner)
    for edit,r in pairs(inputs) do local f=edit
        while f and f~=owner do f=f:GetParent() end
        if f then edit:ClearFocus();self:InputFocus(edit,true) end
    end
end
-- Borders occupy their own frame level behind the existing, unchanged controls.
function M:Section(parent,key,title,x,y,w,h)
    parent.mrfSections=parent.mrfSections or {};local f=parent.mrfSections[key]
    if not f then
        f=CreateFrame("Frame",nil,parent);parent.mrfSections[key]=f;f:EnableMouse(false);f:SetFrameLevel(parent:GetFrameLevel())
        skin(f);f.mrfSection=true;f.caption=label(f,"gold");f.mask=f:CreateTexture(nil,"BACKGROUND")
    end
    point(f,parent,x,y,w,h);f:Show();f:SetBackdropColor(0,0,0,0);f:SetBackdropBorderColor(C.gold[1],C.gold[2],C.gold[3],1)
    point(f.caption,f,9,-8,w-18,18);f.caption:SetText(title)
    local e=elv();local bg=e and e.media and e.media.backdropcolor or {.125,.125,.125,1}
    point(f.mask,f,5,-8,math.min(w-10,f.caption:GetStringWidth()+12),18);f.mask:SetTexture(bg[1],bg[2],bg[3],1)
    return f
end
function M:HideSections(parent)
    for _,f in pairs(parent.mrfSections or {}) do f:Hide() end
end

local function edit(parent,width,height,multi)
    local f=CreateFrame("EditBox",nil,parent,"InputBoxTemplate");f:SetSize(width,height or 26);f:SetAutoFocus(false)
    if multi then f:SetMultiLine(true);f:SetTextInsets(6,6,5,5) end
    local s=skins();if s and s.HandleEditBox then s:HandleEditBox(f) elseif f.SetTemplate then f:SetTemplate("Default") end
    font(f);U.fonts[#U.fonts+1]=f;M:StyleInput(f);f:SetScript("OnEscapePressed",function(x) x:ClearFocus() end);return f
end
local serial=0
local function scrollbar(parent,onvalue,step)
    serial=serial+1;local f=CreateFrame("Slider","MortoizesRaidFailsScroll"..serial,parent,"UIPanelScrollBarTemplate")
    -- Install our callback before any operation can invoke the template's ScrollFrame callback.
    f:SetScript("OnValueChanged",function(_,v) if not f.updating then onvalue(math.floor(v+0.5)) end end)
    f.updating=true;f:SetValueStep(1);f:SetMinMaxValues(0,0);f:SetValue(0);f.updating=false
    for suffix,direction in pairs({ScrollUpButton=-1,ScrollDownButton=1}) do
        local arrow=_G[f:GetName()..suffix]
        if arrow then local delta=direction*(step or 1);arrow:SetParent(f);arrow:SetScript("OnClick",function() f:SetValue(math.max(0,math.min(f.maximum or 0,f:GetValue()+delta))) end) end
    end
    local s=skins();if s and s.HandleScrollBar then s:HandleScrollBar(f) end;return f
end
local function range(f,high,value)
    f.updating=true;f.maximum=math.max(0,high);f:SetMinMaxValues(0,f.maximum);f:SetValue(math.max(0,math.min(value or 0,f.maximum)));f.updating=false
end
local function scrollArea(parent)
    local a=CreateFrame("Frame",nil,parent);a.scroll=CreateFrame("ScrollFrame",nil,a);a.content=CreateFrame("Frame",nil,a.scroll);a.scroll:SetScrollChild(a.content);a.content:SetPoint("TOPLEFT",a.scroll,"TOPLEFT",0,0)
    a.scroll:SetPoint("TOPLEFT",0,0);a.scroll:SetPoint("BOTTOMRIGHT",-22,0);a.offset=0
    a.bar=scrollbar(a,function(v) a.offset=v;a.scroll:SetVerticalScroll(v) end,36);a.bar:SetPoint("TOPRIGHT",-1,-18);a.bar:SetPoint("BOTTOMRIGHT",-1,18)
    function a:Layout(width,height,contentHeight)
        local header=self.headerHeight or 0;local viewport=math.max(1,height-header)
        self:SetSize(width,height);self.scroll:ClearAllPoints();self.scroll:SetPoint("TOPLEFT",0,-header);self.scroll:SetPoint("BOTTOMRIGHT",-22,0)
        self.bar:ClearAllPoints();self.bar:SetPoint("TOPRIGHT",-1,-header-18);self.bar:SetPoint("BOTTOMRIGHT",-1,18)
        self.content:SetSize(math.max(1,width-24),math.max(viewport,contentHeight or viewport))
        local high=math.max(0,(contentHeight or viewport)-viewport);self.offset=math.min(self.offset,high);range(self.bar,high,self.offset);self.scroll:SetVerticalScroll(self.offset);visible(self.bar,high>0)
    end
    a:EnableMouseWheel(true);a:SetScript("OnMouseWheel",function(_,d) a.bar:SetValue(math.max(0,math.min(a.bar.maximum or 0,a.offset-d*36))) end)
    a.scroll:EnableMouseWheel(true);a.scroll:SetScript("OnMouseWheel",a:GetScript("OnMouseWheel"));return a
end
local function dropdown(parent,name,width,items,select)
    local f=CreateFrame("Frame",name,parent,"UIDropDownMenuTemplate");f:SetSize(width,30)
    -- Keep the fork's field/arrow skin, but never open its unbounded global list.
    f.mrfItems=items;f.mrfSelect=select
    local s=skins();if s and s.HandleDropDownBox then s:HandleDropDownBox(f,width) end
    local arrow=_G[name.."Button"]
    if arrow then arrow:SetScript("OnClick",function(_,mouse) if not mouse or mouse=="LeftButton" then M:ToggleChoice(f) end end) end
    f:EnableMouse(true)
    f:SetScript("OnMouseDown",function(_,mouse) if mouse=="LeftButton" then M:ToggleChoice(f) end end)
    f:HookScript("OnHide",function() M:CloseChoice(f) end)
    function f:Value(value,title) self.value=value;if UIDropDownMenu_SetText then UIDropDownMenu_SetText(self,title or tostring(value)) end;local fs=_G[name.."Text"];if fs then font(fs) end end
    return f
end
local function placeChoice(f,parent,x,y,width)
    -- Native dropdown skins inset their visible backdrop by 20 units.
    point(f,parent,x-20,y-3,width+28,30)
    if UIDropDownMenu_SetWidth then UIDropDownMenu_SetWidth(f,math.max(40,width-24)) end;f:SetWidth(width+28)
    local text=_G[f:GetName().."Text"];if text then point(text,f,22,5,width-26,20);text:SetJustifyH("LEFT");text:SetWordWrap(false) end
end
-- Bounded row pools with aligned, independently anchored columns.
local function list(parent)
    local v=CreateFrame("Frame",nil,parent);v.rows={};v.offset=0;v.capacity=1
    v.empty=label(v);v.empty:SetPoint("TOPLEFT",8,-44);v.empty:SetWidth(350)
    v.head=CreateFrame("Frame",nil,v);v.head:SetPoint("TOPLEFT");v.head:SetHeight(22);v.headings={}
    v.bar=scrollbar(v,function(value) v.offset=value;v:Paint() end)
    v:EnableMouseWheel(true);v:SetScript("OnMouseWheel",function(_,d) v.offset=math.max(0,math.min(math.max(0,#(v.items or {})-v.capacity),v.offset-d*3));v:Paint() end)
    function v:Layout(width,height,rowHeight,columns)
        self:SetSize(width,height);self.rowHeight=rowHeight;self.columns=columns;self.head:SetWidth(width-25);self.empty:SetWidth(math.max(80,width-32));self.capacity=math.max(1,math.floor((height-24)/rowHeight))
        self.bar:ClearAllPoints();self.bar:SetPoint("TOPRIGHT",-2,-40);self.bar:SetPoint("BOTTOMRIGHT",-2,18)
        for n,col in ipairs(columns) do local fs=self.headings[n];if not fs then fs=label(self.head,"gold");self.headings[n]=fs end;point(fs,self.head,col.x+4,3,col.w-7,19);fs:SetText(col.title);fs:Show() end
        for n=#columns+1,#self.headings do self.headings[n]:Hide() end
        for n=1,self.capacity do
            local row=self.rows[n]
            if not row then
                row=CreateFrame("Button",nil,self);row.cells={};row.highlight=row:CreateTexture(nil,"BACKGROUND");row.highlight:SetAllPoints();row.highlight:SetTexture(unpack(C.blue));row.highlight:SetAlpha(0.16)
                row:SetScript("OnClick",function() if row.item and self.onClick then self.onClick(row.item) end end)
                row:SetScript("OnEnter",function()
                    if not row.item then return end;row.highlight:Show()
                    if GameTooltip and self.tip then self.tooltipOwner=row;GameTooltip:SetOwner(row,"ANCHOR_RIGHT");for _,line in ipairs(self.tip(row.item)) do GameTooltip:AddLine(tostring(line),1,1,1,true) end;GameTooltip:Show() end
                end)
                row:SetScript("OnLeave",function() if not row.selected then row.highlight:Hide() end;if GameTooltip then GameTooltip:Hide() end;if self.tooltipOwner==row then self.tooltipOwner=nil end end)
                row.rule=row:CreateTexture(nil,"BORDER");row.rule:SetPoint("BOTTOMLEFT",0,0);row.rule:SetPoint("BOTTOMRIGHT",0,0);row.rule:SetHeight(1)
                local e=elv();row.rule:SetTexture(unpack(e and e.media and e.media.bordercolor or {0,0,0,1}));row.rule:SetAlpha(.65);self.rows[n]=row
            end
            point(row,self,0,23+(n-1)*rowHeight,width-25,rowHeight-1)
            for j,col in ipairs(columns) do
                local fs=row.cells[j];if not fs then fs=label(row);row.cells[j]=fs end;fs:SetWordWrap(self.multiline==true)
                point(fs,row,col.x+4,self.actionColumn==j and not self.actionOnly and 28 or 3,col.w-7,self.actionColumn==j and not self.actionOnly and rowHeight-30 or rowHeight-6);fs:SetJustifyH(col.align or "LEFT");visible(fs,not (self.actionColumn==j and self.actionOnly))
            end
            if self.actionColumn then
                local col=columns[self.actionColumn]
                if not row.action then row.action=button(row,__m("Review"),90,function() if row.item and self.onClick then self.onClick(row.item) end end) end
                point(row.action,row,col.x+4,3,col.w-8,22);row.action:Show()
            elseif row.action then row.action:Hide() end
            for j=#columns+1,#row.cells do row.cells[j]:Hide() end
        end
        for n=self.capacity+1,#self.rows do self.rows[n]:Hide() end
    end
    function v:SetItems(items,render,onclick,selected,empty,tip)
        -- Tooltip ownership follows the row schema, just like rendering and clicking.
        if self.tip~=tip and self.tooltipOwner then if GameTooltip then GameTooltip:Hide() end;self.tooltipOwner=nil end
        self.items=items or {};self.render=render;self.onClick=onclick;self.selection=selected;self.tip=tip
        self.empty:SetText(empty or __m("No matching records."));self:Paint()
    end
    function v:Paint()
        local data=self.items or {};local high=math.max(0,#data-self.capacity);self.offset=math.max(0,math.min(self.offset,high));range(self.bar,high,self.offset);visible(self.bar,high>0);visible(self.empty,#data==0)
        for n,row in ipairs(self.rows) do local item=n<=self.capacity and data[self.offset+n]
            if item then row.item=item;local values=self.render(item);row.selected=self.selection and self.selection(item) or false;for j,fs in ipairs(row.cells) do fs:SetText(values[j] or "") end
                if row.action and self.actionColumn then row.action:SetText(self.actionText and self.actionText(item) or __m("Review")) end
                visible(row.highlight,row.selected);row:Show()
            else
                if self.tooltipOwner==row then if GameTooltip then GameTooltip:Hide() end;self.tooltipOwner=nil end
                row.item=nil;row:Hide()
            end
        end
    end
    return v
end
-- One opaque, bounded popup for our three runtime selectors. Shared Blizzard
-- DropDownList frames, their global anchor logic and other addons stay untouched.
function M:CloseChoice(owner)
    local p=self.choicePopup;if not p or not p:IsShown() then return end
    if owner then
        local f=p.owner;while f and f~=owner do f=f:GetParent() end
        if not f then return end
    end
    p:Hide()
end
function M:PaintChoice()
    local p=self.choicePopup;if not p or not p.owner then return end
    local high=math.max(0,#p.entries-p.capacity);p.offset=math.max(0,math.min(p.offset,high))
    range(p.bar,high,p.offset);visible(p.bar,high>0);visible(p.counter,high>0)
    p.counter:SetText((p.offset+1).."-"..math.min(#p.entries,p.offset+p.capacity).." / "..#p.entries)
    for n,row in ipairs(p.rows) do
        local entry=n<=p.capacity and p.entries[p.offset+n]
        if entry then
            row.entry=entry;row:SetText(entry.text or tostring(entry.value));selectedButton(row,entry.value==p.owner.value)
            row:SetFrameStrata(p:GetFrameStrata());row:SetFrameLevel(p:GetFrameLevel()+2)
            row:SetAlpha(1);row:GetFontString():Show();row:Show()
        else row.entry=nil;row:Hide() end
    end
end
function M:ToggleChoice(owner)
    local p=self.choicePopup
    if p and p:IsShown() and p.owner==owner then p:Hide();return end
    self:CloseChoice()
    if not owner:IsVisible() then return end
    local entries=owner.mrfItems();if #entries==0 then return end
    if not p then
        p=CreateFrame("Frame","MortoizesRaidFailsChoicePopup",UIParent);self.choicePopup=p;skin(p,true)
        p:SetFrameStrata("FULLSCREEN_DIALOG");p:SetFrameLevel(20);p:SetToplevel(false);p:SetClampedToScreen(true);p:EnableMouse(true);p:EnableMouseWheel(true)
        p.rows={};p.offset=0;p.measure=label(p);p.measure:SetWordWrap(false);p.measure:Hide();p.counter=label(p)
        p.bar=scrollbar(p,function(value) p.offset=value;M:PaintChoice() end)
        p:SetScript("OnMouseWheel",function(_,delta) p.offset=p.offset-delta*3;M:PaintChoice() end)
        p:SetScript("OnHide",function()
            if p.tooltipOwner and GameTooltip then GameTooltip:Hide() end
            p.tooltipOwner=nil;p.owner=nil;p.entries={}
            for _,row in ipairs(p.rows) do row.entry=nil end
        end)
        -- The original client has no global mouse-down event. Like its native
        -- menu, only a visible popup checks outside mouse presses; no idle timer.
        p:SetScript("OnUpdate",function()
            if IsMouseButtonDown and MouseIsOver and (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton"))
                and not MouseIsOver(p) and not (p.owner and MouseIsOver(p.owner)) then p:Hide() end
        end)
        UISpecialFrames[#UISpecialFrames+1]="MortoizesRaidFailsChoicePopup";p:Hide()
    end
    p.owner=owner;p.entries=entries
    local anchor=owner.backdrop or owner
    local scale=(anchor.GetEffectiveScale and anchor:GetEffectiveScale() or 1)/(UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1)
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight();local margin,gap=8,3
    local left,top,bottom=anchor:GetLeft(),anchor:GetTop(),anchor:GetBottom()
    if not left or not top or not bottom then p:Hide();return end
    left,top,bottom=left*scale,top*scale,bottom*scale
    local e=elv();local rowHeight=math.max(24,(e and e.db and e.db.general and tonumber(e.db.general.fontSize) or 12)+9)
    local below=math.max(0,bottom-gap-margin);local above=math.max(0,sh-top-gap-margin)
    local down=below>=math.min(2,#entries)*rowHeight+24 or below>=above
    local room=down and below or above
    local capacity=math.max(1,math.min(10,#entries,math.floor((room-24)/rowHeight)))
    local height=math.min(sh-margin*2,capacity*rowHeight+24)
    local longest,selected=0,1
    for n,entry in ipairs(entries) do
        p.measure:SetText(entry.text or tostring(entry.value));longest=math.max(longest,p.measure:GetStringWidth())
        if entry.value==owner.value then selected=n end
    end
    local width=math.min(sw-margin*2,math.max(anchor:GetWidth()*scale,math.min(560,longest+48)))
    left=math.max(margin,math.min(left,sw-margin-width))
    local y=down and bottom-gap or top+gap+height
    y=math.max(margin+height,math.min(y,sh-margin))
    p.direction=down and "DOWN" or "UP";p.capacity=capacity;p.rowHeight=rowHeight
    -- FULLSCREEN_DIALOG already places this above the DIALOG owner. Large
    -- levels and Raise are unreliable on the original client; keep headroom
    -- for explicitly layered child buttons instead of relying on inheritance.
    p:SetFrameLevel(20);p:ClearAllPoints();p:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left,y);p:SetSize(width,height)
    p.offset=math.max(0,math.min(#entries-capacity,selected-math.ceil(capacity/2)))
    local scroll=#entries>capacity
    point(p.bar,p,width-21,22,16,math.max(1,height-50));point(p.counter,p,8,height-18,width-38,16)
    p.bar:SetFrameStrata(p:GetFrameStrata());p.bar:SetFrameLevel(p:GetFrameLevel()+3)
    if p.bar.backdrop then
        p.bar.backdrop:SetFrameStrata(p:GetFrameStrata());p.bar.backdrop:SetFrameLevel(p:GetFrameLevel()+1);p.bar.backdrop:EnableMouse(false)
    end
    for _,child in ipairs({p.bar:GetChildren()}) do
        if child~=p.bar.backdrop then child:SetFrameStrata(p:GetFrameStrata());child:SetFrameLevel(p:GetFrameLevel()+4) end
    end
    for n=1,capacity do
        local row=p.rows[n]
        if not row then
            row=button(p,"",width-16,function()
                local target=p.owner;local entry=p.rows[n].entry
                p:Hide();if target and entry then target.mrfSelect(entry.value) end
            end);p.rows[n]=row;row:GetFontString():SetWordWrap(false)
            row:SetScript("OnEnter",function()
                if not row.entry or not GameTooltip then return end
                p.tooltipOwner=row;GameTooltip:SetOwner(row,"ANCHOR_RIGHT");GameTooltip:AddLine(row.entry.text or tostring(row.entry.value),1,1,1,true);GameTooltip:Show()
            end)
            row:SetScript("OnLeave",function() if p.tooltipOwner==row then p.tooltipOwner=nil;if GameTooltip then GameTooltip:Hide() end end end)
        end
        point(row,p,8,6+(n-1)*rowHeight,width-(scroll and 34 or 16),rowHeight-1)
        local text=row:GetFontString();text:SetJustifyH("LEFT");point(text,row,6,3,row:GetWidth()-12,rowHeight-6)
    end
    p:Show();self:PaintChoice()
end
function M:PullTime(p,t) local sec=math.max(0,(t or p.ended or GetTime())-(p.started or 0));return string.format("%02d:%02d",math.floor(sec/60),math.floor(sec)%60) end
function M:ModeText(p) return ({[1]="10N",[2]="25N",[3]="10H",[4]="25H"})[tonumber(p.mode)] or tostring(p.mode or "Unknown mode") end
function M:IncidentTitle(i) return i.eventTitle or (self.rules[i.rule] and self.rules[i.rule].en) or i.rule or "Observation" end
function M:InvolvedNames(i) local names={};for _,name in pairs(i.affected or {}) do names[#names+1]=name end;table.sort(names);return table.concat(names,", ") end
function M:ReviewBadge(p,i)
    if i.retracted then return "Retracted" elseif i.contextOnly then return "Context only" elseif i.afterEnd then return "After encounter" end
    if i.mechanicPlayers and not self:HasReviewCandidates(i) then
        local label;for _,s in pairs(i.mechanicPlayers) do local v=self:MechanicLabel(s);label=not label and v or label==v and label or 'Mechanic context' end;return label or 'Mechanic context'
    end
    local done,total=self:ReviewProgress(p,i);return colored(total>0 and done==total and "good" or "warning",total==0 and "Manual review" or done==total and "Reviewed" or done>0 and "Partial" or "Pending").."\n"..done.."/"..total.." reviewed"
end
function M:UIPulls()
    if self.demoPulls then return self.demoPulls end;local rows,seen={},{}
    if self.db.current then rows[#rows+1]=self.db.current;seen[self.db.current.id]=true end
    for _,p in ipairs(self.db.history or {}) do if not seen[p.id] then rows[#rows+1]=p;seen[p.id]=true end end;return rows
end
function M:SetUIScope(pulls)
    self.scopeIds={};for _,p in ipairs(pulls) do self.scopeIds[p.id]=true end
    self.selected=pulls[1];self.scopeAnchor=self.selected;self.selectedIncident=nil;self.reviewGUID=nil;self.uiMessage=nil;self.offset=0;if self.mainList then self.mainList.offset=0 end;self:NotifyView()
end
function M:UIScope()
    local available=self:UIPulls();local found={};local selectedPresent=false
    for _,p in ipairs(available) do if p==self.selected then selectedPresent=true end end
    if not selectedPresent then self.selected=available[1];self.scopeIds=nil;self.selectedIncident=nil;self.reviewGUID=nil end
    if self.scopeAnchor~=self.selected then self.scopeIds=nil;self.scopeAnchor=self.selected end
    for _,p in ipairs(available) do if self.scopeIds and self.scopeIds[p.id] or not self.scopeIds and p==self.selected then found[#found+1]=p end end
    if #found==0 and available[1] then self.selected=available[1];found[1]=available[1];self.scopeIds=nil;self.scopeAnchor=self.selected end;return found
end
function M:ScopeProgress(pulls)
    local out={incidents=0,context=0,players={},pending=0,pendingIncidents=0}
    for _,p in ipairs(pulls) do for _,i in ipairs(p.incidents or {}) do
        if self:HasReviewCandidates(i) then out.incidents=out.incidents+1 else out.context=out.context+1 end
        for guid in pairs(i.affected or {}) do if self:IsReviewCandidate(i,guid) then out.players[guid]=true end end
        local done,total=self:ReviewProgress(p,i);out.pending=out.pending+total-done;if total>done then out.pendingIncidents=out.pendingIncidents+1 end
    end end
    out.involved=count(out.players);return out
end
function M:PenaltyRows(pulls)
    local byGUID,total={},0
    for _,p in ipairs(pulls) do local preview=self:Preview(p);local raw={}
        for _,i in ipairs(p.incidents or {}) do if not i.retracted and not i.contextOnly and not i.afterEnd then for guid,r in pairs(i.playerReviews or {}) do if r.decision=="INCLUDE" and p.roster[guid] then raw[guid]=(raw[guid] or 0)+r.amount end end end end
        for guid,value in pairs(preview.players) do local x=byGUID[guid] or {guid=guid,name=value.name,amount=0,raw=0,incidents=0,pulls=0};byGUID[guid]=x;x.amount=x.amount+value.amount;x.raw=x.raw+(raw[guid] or 0);x.incidents=x.incidents+value.incidents;x.pulls=x.pulls+1;total=total+value.amount end
    end
    local rows={};for _,r in pairs(byGUID) do rows[#rows+1]=r end;table.sort(rows,function(a,b) return a.name<b.name end);return rows,total
end
function M:IncidentRows(pulls)
    local rows={};local search=(self.search and self.search:GetText() or ""):lower()
    for _,p in ipairs(pulls) do for _,i in ipairs(p.incidents or {}) do
        local done,total=self:ReviewProgress(p,i);local category=i.contextOnly or i.retracted or i.afterEnd or i.mechanicPlayers and not self:HasReviewCandidates(i)
        local sourceOK=not self.sourceFilter or self.sourceFilter=="ALL" or self.sourceFilter==i.sourceId or self.sourceFilter=="BUILTIN" and not i.sourceId
        local statusOK=not self.statusFilter or self.statusFilter=="ALL" or self.statusFilter=="PENDING" and total>done or self.statusFilter=="REVIEWED" and total>0 and total==done or self.statusFilter=="CONTEXT" and category
        local haystack=(self:IncidentTitle(i).." "..self:InvolvedNames(i).." "..(i.rule or "").." "..(i.actor or "")):lower()
        if sourceOK and statusOK and (search=="" or haystack:find(search,1,true)) then rows[#rows+1]={pull=p,incident=i} end
    end end;return rows
end
function M:OverviewRows(pulls,byMechanic)
    local all={};local penalties=self:PenaltyRows(pulls);local amounts={};for _,r in ipairs(penalties) do amounts[r.guid]=r.amount end
    for _,p in ipairs(pulls) do for _,i in ipairs(p.incidents or {}) do self:PrepareReview(i)
      if not i.mechanicPlayers or self:HasReviewCandidates(i) then
        if byMechanic then
            local key=i.rule or self:IncidentTitle(i);local r=all[key] or {name=self:IncidentTitle(i),observed=0,included=0,pending=0,names={},query=self:IncidentTitle(i)};all[key]=r;r.observed=r.observed+1
            local done,total=self:ReviewProgress(p,i);r.pending=r.pending+total-done;for guid,name in pairs(i.affected or {}) do if self:IsReviewCandidate(i,guid) then r.names[name]=true end end
            if not i.contextOnly and not i.retracted and not i.afterEnd then for _,d in pairs(i.playerReviews) do if d.decision=="INCLUDE" then r.included=r.included+1 end end end
        else
            local candidates={};for guid,name in pairs(i.affected or {}) do if self:IsReviewCandidate(i,guid) then candidates[guid]=name end end;for guid in pairs(i.playerReviews) do candidates[guid]=p.roster[guid] end
            for guid,name in pairs(candidates) do
                local r=all[guid] or {guid=guid,name=name,observed=0,included=0,pending=0,names={},amount=amounts[guid] or 0,query=name};all[guid]=r;r.names[self:IncidentTitle(i)]=true
                if i.affected and i.affected[guid] and self:IsReviewCandidate(i,guid) then r.observed=r.observed+1 end
                if not i.contextOnly and not i.retracted and not i.afterEnd then local d=i.playerReviews[guid];if d and d.decision=="INCLUDE" then r.included=r.included+1 end;if i.affected and i.affected[guid] and p.roster[guid] and self:IsReviewCandidate(i,guid) and not d then r.pending=r.pending+1 end end
            end
        end
      end
    end end
    local rows={};for _,r in pairs(all) do local names={};for name in pairs(r.names) do names[#names+1]=name end;table.sort(names);r.description=table.concat(names,", ");rows[#rows+1]=r end;table.sort(rows,function(a,b) return a.name<b.name end);return rows
end
function M:CoverageText(p)
    local values={p.demo and "DEMO - synthetic data" or "Local observer"}
    if p.coverage and p.coverage~="local_observer" and not p.demo then values[#values+1]="Coverage: "..p.coverage end
    if (p.dropped or 0)>0 then values[#values+1]=p.dropped.." omitted incidents" end;if (p.timelineDropped or 0)>0 then values[#values+1]=p.timelineDropped.." omitted timeline records" end
    if p.correctionsPending then values[#values+1]="External evidence corrected" end;return table.concat(values," | ")
end
function M:DetailText(p,i,section)
    local lines={}
    if section=="EVIDENCE" then
        for _,e in ipairs(i.evidence or {}) do local name=e.spellName or (e.spellId and GetSpellInfo and GetSpellInfo(e.spellId)) or tostring(e.spellId or "")
            local amount=e.amount and " damage="..e.amount or e.healAmount and " healing="..e.healAmount or e.drained and " drained="..e.drained or ""
            lines[#lines+1]=self:PullTime(p,e.time).."  "..(e.event or "Observation").."  "..name.."\n"..(e.sourceName or e.sourceGUID or "?").." -> "..(e.destName or e.destGUID or "?")..amount..(e.outcome and " "..e.outcome or "")..(e.extraSpellId and " extraSpell="..e.extraSpellId or "")..(e.mechanic and '\n'..self:MechanicLabel(e.mechanic)..': '..e.mechanic.reason or '')
        end
        if (i.omitted or 0)>0 then lines[#lines+1]="Partial evidence: "..i.omitted.." additional records were omitted." end;if #lines==0 then lines[1]="No detailed evidence was retained for this observation." end
    elseif section=="ASSIGNMENT" then
        for guid,s in pairs(i.mechanicPlayers or {}) do
            lines[#lines+1]=(p.roster[guid] or guid)..': '..self:MechanicLabel(s)..'\n'..s.reason..'\nSource: '..tostring(s.sourceGUID)..' | Tank: '..tostring(p.roster[s.tankGUID] or s.tankGUID or 'unknown')..' | '..tostring(s.tankEvidence or s.roleSource or '')
        end
        if i.sourceId then lines[#lines+1]="Source: "..i.sourceId.." | Result: "..tostring(i.externalResult).." | Evidence revision: "..tostring(i.externalRevision or "?") end
        local keys={};for key in pairs(i.assignment or {}) do keys[#keys+1]=key end;table.sort(keys);for _,key in ipairs(keys) do local value=i.assignment[key];lines[#lines+1]=key..": "..tostring(p.roster[value] or value) end
        if #lines==0 then lines[1]="No assignment context is attached to this incident." end
    elseif section=="HISTORY" then
        for _,r in ipairs(i.reviewAudit or {}) do local d=r.after;lines[#lines+1]=(p.roster[r.guid] or r.guid)..": "..(d.decision=="INCLUDE" and self:PenaltyText(d.amount).." penalty approved" or "No penalty").."\n"..(d.reason or "").."\nReviewer: "..tostring(d.actor or "?").." | Revision "..tostring(d.revision) end
        if #lines==0 then for guid,d in pairs(i.playerReviews or {}) do lines[#lines+1]=(p.roster[guid] or guid)..": "..(d.decision=="INCLUDE" and self:PenaltyText(d.amount).." penalty approved" or "No penalty").."\n"..(d.reason or "") end end
        if #(i.priorReviews or {})>0 then lines[#lines+1]="Earlier decisions were invalidated by corrected external evidence. They remain in Export." end;if #lines==0 then lines[1]="No review decisions have been recorded." end
    end;return table.concat(lines,"\n\n")
end
function M:Draft(p,i,guid)
    self.uiDrafts=self.uiDrafts or {};local key=p.id.."\031"..i.id.."\031"..guid;local d=self.uiDrafts[key]
    if not d or d.revision~=i.externalRevision then local old=i.playerReviews and i.playerReviews[guid];d={amount=tostring(old and old.amount or i.proposed or 0),reason=old and old.reason or "",revision=i.externalRevision};self.uiDrafts[key]=d end;return d
end
function M:SaveUIDecision(v,decision)
    local p,i,guid=v.pull,v.incident,v.guid
    if not p or not i or not guid then v.error="Choose a player to review.";self:NotifyView();return end
    if v.revision~=i.externalRevision then v.guid=nil;v.error="Evidence changed. Select the player and review the new evidence.";self:NotifyView();return end
    local d=self:Draft(p,i,guid);local ok,why=self:ReviewPlayer(p,i.id,guid,decision,decision=="EXCLUDE" and 0 or d.amount,d.reason,UnitName("player"))
    v.error=not ok and why or nil;v.notice=ok and ("Saved for "..(p.roster[guid] or guid)..". No DKP has been deducted.") or nil
    if ok then
        v.guid=nil;self.reviewGUID=nil
        local done,total=self:ReviewProgress(p,i);if decision=="EXCLUDE" and done==total and not self:HasIncidentPenalty(i) then self:CloseIncidentUI(v) end
    end;self:NotifyView()
end
function M:CloseIncidentUI(v)
    local p,i=v.pull,v.incident;v.guid=nil;self.reviewGUID=nil
    local prefix=p.id.."\031"..i.id.."\031";for key in pairs(self.uiDrafts or {}) do if key:sub(1,#prefix)==prefix then self.uiDrafts[key]=nil end end
    if v==self.mainInspector then
        self:HideSidekick(self.window);self.selectedIncident=nil;self.selectedIncidentPull=nil;self.inspectedIncident=nil;self.inspectorRequested=nil
        self.uiMessage="Incident review closed without penalties. Other incidents are unchanged."
    elseif self.afterWindow and v==self.afterWindow.inspector then
        self.afterIncident=nil;self.afterView="SUMMARY";self.afterWindow.resultMessage="Incident review closed without penalties."
    end
end
function M:SaveIncidentWithoutPenalties(v)
    local p,i=v.pull,v.incident;if not p or not i then return end
    if v.revision~=i.externalRevision then v.guid=nil;v.error="Evidence changed. Review the current evidence before closing this incident.";self:NotifyView();return end
    local ok,why=self:CloseIncidentWithoutPenalties(p,i.id,UnitName("player"));v.error=not ok and why or nil
    if ok then self:CloseIncidentUI(v) end;self:NotifyView()
end
local function inspector(parent)
    local v=scrollArea(parent);skin(v);v.headerHeight=62;local c=v.content;v.title=label(v,"gold");v.meta=label(v);v.summary=label(c);v.facts=label(c)
    v.tabs={};for n,entry in ipairs({{"EVIDENCE","Evidence"},{"ASSIGNMENT","Assignment"},{"HISTORY","Decisions"}}) do local key=entry[1];v.tabs[n]=button(c,entry[2],110,function() v.section=v.section~=key and key or nil;v.offset=0;M:NotifyView() end) end
    v.body=label(c);v.playerHeading=label(c,"gold");v.playerHeading:SetText(__m("Involved players"))
    v.roster=button(c,__m("Show full roster"),145,function() v.all=not v.all;v.players.offset=0;M:NotifyView() end);v.players=list(c)
    v.playerTooltip=function(x) return {x.name,x.involved and "Observed involvement" or "Manual attribution",x.decision and x.decision.reason or "No decision recorded"} end
    v.playerLabel=label(c,"blue");v.amountLabel=label(c);v.amountLabel:SetText(__m("Deduct (DKP)"));v.amount=edit(c,76,26);v.amount:SetMaxLetters(3)
    v.reasonLabel=label(c);v.reasonLabel:SetText(__m("Reason (required for penalty only)"));v.reason=edit(c,350,52,true);v.reason:SetMaxLetters(200)
    v.amount:SetScript("OnTextChanged",function(x) if not v.loading and v.pull and v.incident and v.guid then M:Draft(v.pull,v.incident,v.guid).amount=x:GetText() end end)
    v.reason:SetScript("OnTextChanged",function(x) if not v.loading and v.pull and v.incident and v.guid then M:Draft(v.pull,v.incident,v.guid).reason=x:GetText() end end)
    v.include=button(c,__m("Approve penalty"),135,function() M:SaveUIDecision(v,"INCLUDE") end);v.exclude=button(c,__m("No penalty"),120,function() M:SaveUIDecision(v,"EXCLUDE") end)
    v.closeIncident=button(v,__m("No penalties - close incident"),260,function() M:SaveIncidentWithoutPenalties(v) end)
    v.cancel=button(c,__m("Cancel"),70,function() v.guid=nil;M.reviewGUID=nil;M:NotifyView() end);v.message=label(c,"warning");return v
end
function M:PaintInspector(v,p,i,width,height)
    local c=v.content;local w=width-24;v:SetSize(width,height)
    if v.pull~=p or v.incident~=i then v.guid=nil;v.all=false;v.error=nil;v.notice=nil;v.offset=0;v.pull=p;v.incident=i;v.section=nil end
    if v.guid and v.revision~=i.externalRevision then v.guid=nil;v.error="Evidence updated. Review the current evidence before approving a penalty." end;v.revision=i.externalRevision
    self:HideSections(v);self:HideSections(c)
    local noPenalty=not self:HasIncidentPenalty(i);v.headerHeight=70;v.closeIncident:SetParent(c);visible(v.closeIncident,noPenalty)
    self:Section(v,"observation","Observation",3,10,width-6,54)
    point(v.title,v,8,18,w-16,21);v.title:SetText(self:IncidentTitle(i));point(v.meta,v,8,40,w-16,21);v.meta:SetText(self:PullTime(p,i.first).." | "..(i.sourceId or __m("Raid Fails")).." | "..self:ReviewBadge(p,i):gsub("\n"," | "))
    local summary=i.summary or ("Observed effect on: "..self:InvolvedNames(i)..". Responsibility requires review.")
    for guid,s in pairs(i.mechanicPlayers or {}) do summary=summary..'\n'..(p.roster[guid] or guid)..': '..self:MechanicLabel(s)..'. '..s.reason end
    point(v.summary,c,8,19,w-16);v.summary:SetText(summary);local sh=math.max(32,v.summary:GetStringHeight());v.summary:SetHeight(sh)
    local y=25+sh;local facts={tostring(i.count or #(i.evidence or {})).." recorded events"};if (i.damage or 0)>0 then facts[#facts+1]=i.damage.." damage" end;if (i.manaDrained or 0)>0 then facts[#facts+1]=i.manaDrained.." mana drained" end;if (i.healing or 0)>0 then facts[#facts+1]=i.healing.." healing" end
    point(v.facts,c,8,y,w-16,34);v.facts:SetText(table.concat(facts," | "));y=y+35
    for n,b in ipairs(v.tabs) do point(b,c,8+(n-1)*((w-24)/3+4),y,(w-24)/3,22) end;y=y+28
    if v.section then point(v.body,c,8,y,w-16);v.body:SetText(self:DetailText(p,i,v.section));local h=math.max(40,v.body:GetStringHeight());v.body:SetHeight(h);v.body:Show();y=y+h+14 else v.body:Hide() end
    self:Section(c,"evidence","Evidence / context",2,9,w-4,y-1)
    y=y+17;local playersTop=y;point(v.playerHeading,c,8,y+4,w-138,23);v.playerHeading:Hide();point(v.roster,c,w-130,y+2,122,22);v.roster:SetText(v.all and __m("Involved only") or __m("Show full roster"));y=y+31
    local candidates=self:Candidates(p,i,v.all);local lh=math.min(5,math.max(1,#candidates))*29+24;local split=math.floor((w-25)*.44);local actionWidth=60
    v.players.actionColumn=3;v.players.actionOnly=true
    point(v.players,c,0,y,w,lh);v.players:Layout(w,lh,29,{{title="Player",x=0,w=split},{title="Decision",x=split,w=w-25-split-actionWidth},{title="",x=w-25-actionWidth,w=actionWidth}})
    v.players:SetItems(candidates,function(x) local d=x.decision;return {x.name..(not x.involved and " [manual]" or ""),d and (d.decision=="INCLUDE" and deduction(d.amount) or colored("good","No penalty")) or x.mechanic and x.mechanic.state~='CANDIDATE' and self:MechanicShort(x.mechanic) or "Pending"} end,function(x) v.guid=x.guid;self.reviewGUID=x.guid;v.error=nil;v.notice=nil;v.scrollToEditor=true;self:NotifyView() end,function(x) return x.guid==v.guid end,"No involved players. Show full roster enables manual attribution.",v.playerTooltip)
    y=y+lh+7;self:Section(c,"players","Involved players",2,playersTop-5,w-4,y-playersTop+5);y=y+19;local decisionTop=y;local can=p.status=="FINAL" and (p.demo or self:CanReview()) and not InCombatLockdown();enable(v.closeIncident,can)
    if v.guid and p.roster[v.guid] then
        local d=self:Draft(p,i,v.guid);v.loading=true;v.amount:SetText(d.amount);v.reason:SetText(d.reason);v.loading=false
        v.playerLabel:SetText(__m("Decision for ")..p.roster[v.guid]);point(v.playerLabel,c,8,y,w-120,26);point(v.amountLabel,c,w-104,y,100,20);point(v.amount,c,w-104,y+21,90,26);y=y+54
        point(v.reasonLabel,c,8,y,w-16,20);point(v.reason,c,8,y+23,w-16,52);y=y+85
        local bw=(w-28)*.39;local ew=(w-28)*.35;local cw=(w-28)*.26;point(v.include,c,8,y,bw,24);point(v.exclude,c,14+bw,y,ew,24);point(v.cancel,c,20+bw+ew,y,cw,24);y=y+32;self:Section(c,"decision","Decision",2,decisionTop-9,w-4,y-decisionTop+9);y=y+10
        for _,f in ipairs({v.playerLabel,v.amountLabel,v.amount,v.reasonLabel,v.reason,v.include,v.exclude,v.cancel}) do f:Show() end;enable(v.include,can and not i.afterEnd and not i.contextOnly and not i.retracted and self:CanAttributeMechanic(i,v.guid));enable(v.exclude,can)
        v.amount:EnableMouse(can);v.amount:EnableKeyboard(can);v.reason:EnableMouse(can);v.reason:EnableKeyboard(can);if not can then v.amount:ClearFocus();v.reason:ClearFocus() end
    else for _,f in ipairs({v.playerLabel,v.amountLabel,v.amount,v.reasonLabel,v.reason,v.include,v.exclude,v.cancel}) do f:Hide() end end
    local message=v.error or v.notice or (not can and (InCombatLockdown() and "Review is read-only during combat." or p.status~="FINAL" and "Review is available after encounter finalization." or "Raid leader or assistant review authority required.") or v.guid and "A reason is required only for Approve penalty. No penalty needs no reason. No DKP has been deducted." or noPenalty and "Choose a player to review, or close this incident without penalties. No reason is needed to close." or "Choose a player to review. Approval records a penalty; no DKP has been deducted.")
    if i.contextOnly or i.retracted or i.afterEnd then message=(i.retracted and "Retracted" or i.afterEnd and "Post-end" or "Context-only").." observation: no penalty can be approved." end
    point(v.message,c,8,y,w-16);v.message:SetText(message);v.message:SetTextColor(unpack(v.error and C.bad or v.notice and C.blue or C.warning));local mh=math.max(38,v.message:GetStringHeight());v.message:SetHeight(mh);y=y+mh+16
    if noPenalty then self:Section(c,"incidentActions","Incident actions",2,y,w-4,40);point(v.closeIncident,c,8,y+9,w-16,24);y=y+48 end
    v:Layout(width,height,y+12)
    if v.scrollToEditor then v.scrollToEditor=nil;v.offset=v.bar.maximum or 0;range(v.bar,v.offset,v.offset);v.scroll:SetVerticalScroll(v.offset) end
end

local function savePosition(f)
    local x,y=f:GetCenter();local ux,uy=UIParent:GetCenter();local key=f.mrfKey
    M.char[key.."X"],M.char[key.."Y"]=x-ux,y-uy;if key=="main" then M.char.x,M.char.y=x-ux,y-uy end
end
local function window(name,width,height,key)
    local f=CreateFrame("Frame",name,UIParent);f.mrfKey=key;f:SetSize(width,height);f:SetFrameStrata("DIALOG");f:SetFrameLevel(100);f:SetToplevel(true);f:SetClampedToScreen(true);f:SetMovable(true);f:EnableMouse(true);skin(f,true)
    f:SetPoint("CENTER",UIParent,"CENTER",M.char[key.."X"] or (key=="main" and M.char.x) or 0,M.char[key.."Y"] or (key=="main" and M.char.y) or 0)
    f.titlebar=button(f,M.title,width-36,function() end)
    local title=f.titlebar:GetFontString();if title then title:SetJustifyH("LEFT");title:ClearAllPoints();title:SetPoint("LEFT",f.titlebar,"LEFT",7,0);title:SetPoint("RIGHT",f.titlebar,"RIGHT",-7,0) end
    f.titlebar:RegisterForDrag("LeftButton");f.titlebar:SetScript("OnDragStart",function() local owner=f.dockOwner or f;M:CloseChoice(owner);owner:StartMoving() end)
    f.titlebar:SetScript("OnDragStop",function() local owner=f.dockOwner or f;owner:StopMovingOrSizing();M:ReflowSidekick(owner);savePosition(owner) end)
    f.close=button(f,"X",23,function() f:Hide() end)
    f.chrome=function() local w=f:GetWidth();point(f.titlebar,f,4,4,w-34,23);point(f.close,f,w-27,4,23,23) end;f.chrome()
    f:SetScript("OnSizeChanged",function() M:CloseChoice(f);if f.chrome then f.chrome() end;if f.layout and not f.layingOut then f.layingOut=true;f.layout();f.layingOut=false;M:NotifyView() end;if not M.docking then M:ReflowSidekick(f) end end)
    f:SetScript("OnHide",function() M:CloseChoice(f);M:ClearWindowInputFocus(f);if M.sidekick==f then M.sidekick=nil end;M:HideSidekick(f) end)
    UISpecialFrames[#UISpecialFrames+1]=name;f:Hide();return f
end
-- Our own secondary windows share one adjacent dock. Native ElvUI configuration stays native.
function M:HideSidekick(owner)
    local f=self.sidekick;if f and (not owner or f.dockOwner==owner) then self.sidekick=nil;f:Hide() end
end
function M:SidekickOwner()
    if shown(self.afterWindow) then return self.afterWindow end
    self:BuildUI();if not shown(self.window) then self:ShowUI() end;return self.window
end
function M:DockSidekick(f,owner,width,height)
    if self.docking then return end;self.docking=true
    if self.sidekick and self.sidekick~=f then self:HideSidekick() end
    f.dockOwner=owner;f.dockWidth=width or f.dockWidth or 360;f.dockHeight=height or f.dockHeight
    f:SetParent(owner);f:SetClampedToScreen(false);f:SetFrameStrata(owner:GetFrameStrata());f:SetFrameLevel(owner:GetFrameLevel()+20);f:SetAlpha(1)
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight();local gap,margin=8,12
    local dw=math.min(f.dockWidth,math.max(260,sw-480-gap-margin*2))
    local ow=math.min(owner:GetWidth(),math.max(480,sw-dw-gap-margin*2));local oh=math.min(owner:GetHeight(),sh-margin*2)
    if owner:GetWidth()~=ow or owner:GetHeight()~=oh then owner:SetSize(ow,oh);self.uiDockRelayout=true end
    local cx,cy=owner:GetCenter();local left=cx-ow/2;local top=cy+oh/2;local side
    if left+ow+gap+dw<=sw-margin then side="RIGHT"
    elseif left-gap-dw>=margin then side="LEFT"
    else side="RIGHT";left=math.max(margin,math.min(left,sw-margin-ow-gap-dw)) end
    local dh=math.min(f.dockHeight or oh,sh-margin*2);top=math.max(math.max(oh,dh)+margin,math.min(top,sh-margin))
    local target=side=="LEFT" and math.max(margin+dw+gap,math.min(left,sw-margin-ow)) or math.max(margin,math.min(left,sw-margin-ow-gap-dw))
    owner:ClearAllPoints();owner:SetPoint("TOPLEFT",UIParent,"TOPLEFT",target,top-sh)
    f:ClearAllPoints();if side=="RIGHT" then f:SetPoint("TOPLEFT",owner,"TOPRIGHT",gap,0) else f:SetPoint("TOPRIGHT",owner,"TOPLEFT",-gap,0) end
    f.dockSide=side;f:SetSize(dw,dh);self.sidekick=f;f:Show();f:Raise();if f.layout and not f.layingOut then f.layingOut=true;f.layout();f.layingOut=false end
    self.docking=false
end
function M:ReflowSidekick(owner)
    local f=self.sidekick;if f and f.dockOwner==owner and not self.docking then self:DockSidekick(f,owner) end
end
function M:ShowInspector(p,i)
    if not self.inspectorWindow then
        local f=window("MortoizesRaidFailsInspector",380,520,"inspector");self.inspectorWindow=f;self.mainInspector:SetParent(f)
        f.titlebar:SetText(__m("Incident review"));f.layout=function() local v=self.mainInspector;local w,h=f:GetWidth()-16,f:GetHeight()-42;point(v,f,8,34,w,h);v:Show();if f.pull and f.incident then self:PaintInspector(v,f.pull,f.incident,w,h) end end
    end
    local f=self.inspectorWindow;self.mainInspector:SetParent(f);f.pull=p;f.incident=i;self:DockSidekick(f,self.window,380)
end
function M:OpenConfiguration(group,topic)
    if InCombatLockdown() then self.pendingConfiguration={group,topic};self:Print(__m("ElvUI settings will open after combat."));return end
    local e=elv();if not e or not e.ToggleOptionsUI then self:Print(__m("ElvUI is required for settings."));return end;local d=e.Libs and e.Libs.AceConfigDialog
    if not (d and d.OpenFrames and d.OpenFrames.ElvUI) then e:ToggleOptionsUI() end;self:InstallOptions();d=e.Libs and e.Libs.AceConfigDialog
    if d and d.SelectGroup then if group then if topic then d:SelectGroup("ElvUI","mortoizesRaidFails",group,topic) else d:SelectGroup("ElvUI","mortoizesRaidFails",group) end else d:SelectGroup("ElvUI","mortoizesRaidFails") end end
end
function M:BuildUI()
    if self.window then return end
    if not self.char.compactLayoutVersion then
        self.char.previousReviewGeometry={width=self.char.uiWidth,height=self.char.uiHeight};self.char.uiWidth=math.min(self.char.uiWidth or 760,760);self.char.uiHeight=math.min(self.char.uiHeight or 520,520);self.char.compactLayoutVersion=1
    end
    local width=math.max(480,math.min(self.char.uiWidth or 760,UIParent:GetWidth()-24));local height=math.max(420,math.min(self.char.uiHeight or 520,UIParent:GetHeight()-24))
    local f=window("MortoizesRaidFailsWindow",width,height,"main");self.window=f;f:SetResizable(true);f:SetMinResize(480,420)
    f.resize=button(f,"/",20,function() end);f.resize:SetPoint("BOTTOMRIGHT",-4,4);f.resize:SetScript("OnMouseDown",function() f:StartSizing("BOTTOMRIGHT") end);f.resize:SetScript("OnMouseUp",function() f:StopMovingOrSizing();self:ReflowSidekick(f);self.char.uiWidth,self.char.uiHeight=f:GetWidth(),f:GetHeight() end)
    self.scopeLabel=label(f,"gold");self.scopeLabel:SetText(__m("Review scope"))
    self.scopeChoice=dropdown(f,"MortoizesRaidFailsScope",500,function() local values={};for _,p in ipairs(self:UIPulls()) do values[#values+1]={value=p.id,text=p.name.." | "..self:ModeText(p).." | "..p.result.." | "..self:PullTime(p).." | "..(p.epoch and p.epoch>0 and date and date("%m-%d %H:%M",p.epoch) or "DEMO")} end;return values end,function(id) for _,p in ipairs(self:UIPulls()) do if p.id==id then self:SetUIScope({p});break end end end)
    self.choosePulls=button(f,__m("Choose pulls"),120,function() self:ShowPullPicker() end);self.settingsButton=button(f,__m("Settings"),88,function() self:OpenConfiguration() end);self.toolsButton=button(f,__m("More"),65,function() if self.sidekick==self.tools then self.tools:Hide() else self:DockSidekick(self.tools,self.window,230,236) end end)
    self.status=label(f);self.tabs={};for n,entry in ipairs({{"OVERVIEW","Overview"},{"EVENTS","Incidents"},{"REVIEW","DKP penalties"}}) do local page=entry[1];self.tabs[n]=button(f,entry[2],135,function() self.page=page;self.mainList.offset=0;self.detailOnly=false;self:NotifyView() end) end
    self.stats=label(f,"blue");self.searchLabel=label(f);self.searchLabel:SetText(__m("Find mechanic or player"));self.search=edit(f,260,26);self.searchHint=label(self.search);self.searchHint:SetText(__m("Find mechanic / player"));self.searchHint:SetTextColor(.65,.65,.65);self.search:SetScript("OnTextChanged",function() if not self.painting then self.mainList.offset=0;self:NotifyView() end end)
    self.sourceChoice=dropdown(f,"MortoizesRaidFailsSource",160,function() local rows={{value="ALL",text="All sources"},{value="BUILTIN",text="Raid Fails"}};for id,s in pairs(self.incidentSources or {}) do rows[#rows+1]={value=id,text=s.displayName or id} end;return rows end,function(value) self.sourceFilter=value;self.mainList.offset=0;self:NotifyView() end)
    self.stateChoice=dropdown(f,"MortoizesRaidFailsReviewState",175,function() return {{value="ALL",text="All incidents"},{value="PENDING",text="Needs review"},{value="REVIEWED",text="Reviewed"},{value="CONTEXT",text="Context / retracted"}} end,function(value) self.statusFilter=value;self.mainList.offset=0;self:NotifyView() end)
    self.groupButtons={};for n,entry in ipairs({{"PLAYERS","By player"},{"MECHANICS","By mechanic"},{"TIMELINE","Fight context"},{"ASSIGNMENTS","Assignments"}}) do local group=entry[1];self.groupButtons[n]=button(f,entry[2],130,function() self.overviewGroup=group;self.mainList.offset=0;self:NotifyView() end) end
    self.mainList=list(f);self.mainList.incidentTooltip=function(x) return {self:IncidentTitle(x.incident),x.pull.name,self:InvolvedNames(x.incident),self:ReviewBadge(x.pull,x.incident)} end
    self.mainList.overviewTooltip=function(x) return {x.name,x.description,"Observed: "..x.observed.." | Pending: "..x.pending,"Click to inspect matching incidents."} end
    self.rows=self.mainList.rows;self.scrollbar=self.mainList.bar;self.mainInspector=inspector(f);self.mainInspector:Hide();self.inspectorEmpty=label(f);self.inspectorEmpty:SetText(__m("Select an incident to inspect its evidence and review each involved player."))
    self.backButton=button(f,__m("Back to incidents"),155,function() self.detailOnly=false;self:NotifyView() end);self.footer=label(f);self.footerReason=label(f,"warning")
    self.nextButton=button(f,__m("Next pending"),125,function() self:NextPending(false) end);self.finishButton=button(f,__m("Finish review"),125,function() self:FinishSelectedReview() end)
    self.closeEncounter=button(f,__m("No penalties - close encounter"),232,function() self:CloseEncounterReview(false) end)
    self.applyButton=button(f,__m("Apply penalties"),200,function() end);self.applyButton:Disable();self.penaltyInfo=label(f,"warning")
    self.tools=window("MortoizesRaidFailsTools",230,236,"tools");self.tools.titlebar:SetText(__m("More actions"))
    local entries={{"Load demo",function() self.toolsShown=false;self:LoadDemo() end},{"Clear demo",function() self.toolsShown=false;self:ClearDemo() end},{"Export selection",function() self.toolsShown=false;self:ExportSelection() end},{"Report encounter",function() self:ReportSelection() end},{"Encounter summary",function() local p=self:UIScope()[1];if p then self.toolsShown=false;self:ShowAfterEncounter(p) end end},{"Close without penalties",function() local pulls=self:UIScope();if #pulls==1 then self.toolsShown=false;self:ShowArchive(pulls[1]) else self.uiMessage="Choose one encounter to close without penalties." end;self:NotifyView() end},{"Help",function() self.toolsShown=false;self:ShowHelp() end}}
    self.toolsButtons={};for n,e in ipairs(entries) do self.toolsButtons[n]=button(self.tools,e[1],190,e[2]);point(self.toolsButtons[n],self.tools,6,6+(n-1)*31,190,26) end;self.tools.layout=function() self:Section(self.tools,"actions","Actions",4,40,self.tools:GetWidth()-8,190);for n,b in ipairs(self.toolsButtons) do point(b,self.tools,8,45+(n-1)*26,self.tools:GetWidth()-16,23) end end
    for _,b in ipairs(self.toolsButtons) do b:HookScript("OnClick",function() if self.sidekick==self.tools then self.tools:Hide() end end) end
    f:SetScript("OnMouseWheel",function(_,d) local v=self.mainList;v.offset=math.max(0,math.min(math.max(0,#(v.items or {})-v.capacity),v.offset-d*3));self.offset=v.offset;v:Paint() end);f:EnableMouseWheel(true)
    f.layout=function() self:LayoutMain() end;self.page=self.page or "OVERVIEW";self:LayoutMain()
    self.amount,self.reason,self.include,self.exclude,self.ownerButton=self.mainInspector.amount,self.mainInspector.reason,self.mainInspector.include,self.mainInspector.exclude,self.mainInspector.roster;self.detail=self.mainInspector.summary
end

function M:LayoutMain()
    local f=self.window;local w,h=f:GetWidth(),f:GetHeight();local e=elv();local size=e and e.db and e.db.general and tonumber(e.db.general.fontSize) or 12
    f.chrome();self.scopeLabel:Hide();self.searchLabel:Hide();self.backButton:Hide();self.uiSideBySide=true
    self:HideSections(f)
    self:Section(f,"scope","Selected pulls",6,42,w-12,60)
    placeChoice(self.scopeChoice,f,14,49,w-274)
    point(self.choosePulls,f,w-252,48,110,24);point(self.settingsButton,f,w-136,48,70,24);point(self.toolsButton,f,w-60,48,46,24)
    point(self.status,f,14,76,w-28,22)
    local tw=math.min(138,(w-32)/3);for n,b in ipairs(self.tabs) do point(b,f,10+(n-1)*(tw+6),110,tw,24) end
    point(self.stats,f,14,155,w-28,20);local fw=math.max(130,(w-48)*.42);point(self.search,f,14,155,fw,24)
    point(self.searchHint,self.search,6,4,fw-12,20);local cw=(w-fw-32)/2
    placeChoice(self.stateChoice,f,20+fw,157,cw-4);placeChoice(self.sourceChoice,f,22+fw+cw,157,cw-4)
    local gw=math.min(135,(w-38)/4);for n,b in ipairs(self.groupButtons) do point(b,f,14+(n-1)*(gw+6),155,gw-2,24) end
    self:Section(f,"actions","Review actions",6,h-67,w-12,63)
    point(self.footer,f,14,h-54,w-282,22);point(self.footerReason,f,10,h-29,w-40,23);point(self.nextButton,f,w-264,h-57,120,23);point(self.finishButton,f,w-138,h-57,128,23)
    point(self.closeEncounter,f,w-266,h-29,232,23)
    point(self.applyButton,f,w-242,h-92,232,24);point(self.penaltyInfo,f,10,h-120,w-20,27)
    self.uiListWidth=w-20;self.uiIncidentRowHeight=math.max(38,size*2+10);self.uiOverviewRowHeight=math.max(24,size+10)
end
function M:ShowUI(page)
    self:BuildUI();if self.afterWindow then self.afterWindow:Hide() end;if page then self.page=page end
    if self.page=="EVENTS" and self.selectedIncident then self.inspectorRequested=true end;self.window:Show();self.window:Raise();self:RefreshUI()
end
function M:NextPending(compact)
    local pulls=compact and {self.afterPull} or self:UIScope();local all={};local selected=compact and self.afterIncident or self.selectedIncident;local index=0
    for _,p in ipairs(pulls) do if p then for _,i in ipairs(p.incidents or {}) do all[#all+1]={pull=p,incident=i};if i==selected then index=#all end end end end
    local nextRow;for step=1,#all do local row=all[(index+step-1)%#all+1];local a,b=self:ReviewProgress(row.pull,row.incident);if b>a then nextRow=row;break end end
    if not nextRow then self.uiMessage="No player decisions are pending.";self:NotifyView();return end
    self.selectedIncident=nextRow.incident;self.reviewGUID=nil;self.uiMessage=nil
    if compact then self.afterIncident=nextRow.incident;self.afterView="REVIEW" else self.page="EVENTS";self.statusFilter="PENDING";self.sourceFilter="ALL";self.search:SetText("");self.detailOnly=true;self.inspectorRequested=true end;self:NotifyView()
end
function M:FinishSelectedReview()
    local pulls=self:UIScope();if #pulls~=1 then self.uiMessage="Choose one encounter to finish its review.";self:NotifyView();return end
    local ok,why=self:CompleteReview(pulls[1]);self.uiMessage=pulls[1].reviewCompleted and "Review complete. Approved penalties have not been deducted." or why;self:NotifyView()
end
function M:ReportSelection()
    local pulls=self:UIScope();if #pulls~=1 then self.uiMessage="Choose one encounter to report." else local ok,why=self:ReportEncounter(pulls[1],self.db.afterEncounter.channel,false);self.uiMessage=not ok and why or "Report sent to "..self.db.afterEncounter.channel.."." end;self:NotifyView()
end
function M:RefreshUI()
    if not self.db then return end;if shown(self.window) then self:PaintMain() end;if shown(self.afterWindow) then self:PaintAfterEncounter() end
end

function M:PaintMain()
    self.painting=true;self:LayoutMain();self:ReflowSidekick(self.window);local scope=self:UIScope();local p=scope[1];local progress=self:ScopeProgress(scope);local penaltyRows,total=self:PenaltyRows(scope);local page=self.page or "OVERVIEW";local aux
    if page=="HELP" then self.page="OVERVIEW";self:ShowHelp();self.painting=false;return end
    if page=="PLAYERS" then page="OVERVIEW";self.overviewGroup="PLAYERS" elseif page=="TIMELINE" or page=="ASSIGNMENTS" then aux=page;page="OVERVIEW" elseif page=="PULLS" then aux="PULLS";page="OVERVIEW" elseif page=="INVOLVED" then page="EVENTS" end
    local events=page=="EVENTS";local penalties=page=="REVIEW";local overview=not events and not penalties;local group=aux or self.overviewGroup or "PLAYERS";local width=self.window:GetWidth();local vw=width-20
    self.scopeChoice:Value(#scope==1 and p.id or "MULTI",#scope==1 and p.name or #scope>1 and "Raid review - "..#scope.." selected pulls" or "No encounters")
    self.status:SetText(p and (#scope==1 and (self:ModeText(p).." | "..p.result.." | "..self:PullTime(p).." | "..self:CoverageText(p)) or (#scope..__m(" selected encounters | Retained records only; full raid coverage is not guaranteed."))) or __m("No recorded encounter. Use More > Load demo to explore the interface."))
    self.stats:SetText(__m("Candidates: ")..progress.incidents..__m(" | Context: ")..progress.context..__m(" | Players: ")..progress.involved..__m(" | Pending: ")..progress.pending..__m(" | Penalties: ")..self:PenaltyText(total))
    for n,b in ipairs(self.tabs) do selectedButton(b,n==(events and 2 or penalties and 3 or 1)) end
    for n,b in ipairs(self.groupButtons) do selectedButton(b,group==({"PLAYERS","MECHANICS","TIMELINE","ASSIGNMENTS"})[n]) end
    visible(self.stats,penalties);visible(self.search,events);visible(self.searchHint,events and self.search:GetText()=="");self.searchLabel:Hide();visible(self.stateChoice,events);visible(self.sourceChoice,events);for _,b in ipairs(self.groupButtons) do visible(b,overview) end
    self.stateChoice:Value(self.statusFilter or "ALL",({ALL="All incidents",PENDING="Needs review",REVIEWED="Reviewed",CONTEXT="Context / retracted"})[self.statusFilter or "ALL"])
    self.sourceChoice:Value(self.sourceFilter or "ALL",self.sourceFilter and self.sourceFilter~="ALL" and (self.sourceFilter=="BUILTIN" and "Raid Fails" or ((self.incidentSources or {})[self.sourceFilter] and self.incidentSources[self.sourceFilter].displayName) or self.sourceFilter) or "All sources")
    self.inspectorEmpty:Hide();self.backButton:Hide();self.mainList:Show();visible(self.applyButton,penalties);visible(self.penaltyInfo,penalties)
    self:Section(self.window,"filters",events and "Filters" or overview and "View" or "Selection totals",6,148,width-12,36)
    local rows={};local y=206;local h=math.max(75,self.window:GetHeight()-y-(penalties and 142 or 82));local rw=vw-25
    self:Section(self.window,"list",events and "Incidents" or penalties and "DKP penalties" or group=="PLAYERS" and "Players" or group=="MECHANICS" and "Mechanics" or "Recorded context",6,y-4,width-12,h+8)
    if penalties then self:Section(self.window,"settlement","Settlement",6,self.window:GetHeight()-133,width-12,59) end
    self.mainList.multiline=events or group=="TIMELINE" or group=="ASSIGNMENTS" or group=="PULLS"
    if events then
        rows=self:IncidentRows(scope);point(self.mainList,self.window,10,y,vw,h);self.mainList:Layout(vw,h,self.uiIncidentRowHeight,{{title="Time",x=0,w=48},{title="Mechanic / involved",x=48,w=rw-146},{title="Review",x=rw-98,w=98}})
        self.mainList:SetItems(rows,function(x) local i=x.incident;return {self:PullTime(x.pull,i.first),self:IncidentTitle(i).."\n"..self:InvolvedNames(i),self:ReviewBadge(x.pull,i)} end,function(x) self.selectedIncident=x.incident;self.selectedIncidentPull=x.pull;self.reviewGUID=nil;self.inspectorRequested=true;self:NotifyView() end,function(x) return x.incident==self.selectedIncident end,"No incidents match the selected scope and filters.",self.mainList.incidentTooltip)
        local chosen;for _,r in ipairs(rows) do if r.incident==self.selectedIncident then chosen=r;break end end
        if chosen then
            local open=self.inspectorRequested or self.inspectedIncident~=chosen.incident;self.inspectedIncident=chosen.incident;self.inspectorRequested=nil
            if open then self:ShowInspector(chosen.pull,chosen.incident)
            elseif self.sidekick==self.inspectorWindow then self.inspectorWindow.pull=chosen.pull;self.inspectorWindow.incident=chosen.incident;self.inspectorWindow.layout() end
        elseif self.sidekick==self.inspectorWindow then self:HideSidekick(self.window) end
    elseif penalties then
        rows=penaltyRows;point(self.mainList,self.window,10,y,vw,h);self.mainList:Layout(vw,h,self.uiOverviewRowHeight,{{title="Player",x=0,w=rw*.31},{title="Subtotal",x=rw*.31,w=rw*.16,align="RIGHT"},{title="Capped",x=rw*.47,w=rw*.14,align="RIGHT"},{title="Deduction",x=rw*.61,w=rw*.21,align="RIGHT"},{title="Status",x=rw*.82,w=rw*.18}})
        self.mainList:SetItems(rows,function(x) return {x.name,deduction(x.raw),tostring(x.raw-x.amount).." DKP",deduction(x.amount),"Not deducted"} end,function(x) self.page="EVENTS";self.search:SetText(x.name);self.statusFilter="ALL";self:NotifyView() end,nil,"No DKP penalties have been approved.")
        self.applyButton:SetText(__m("Apply penalties (")..self:PenaltyText(total)..")");self.applyButton:Disable();self.penaltyInfo:SetText(__m("DKP deduction unavailable: GuildDKP penalty adapter is missing. Caps apply per encounter."))
    elseif group=="TIMELINE" or group=="ASSIGNMENTS" or group=="PULLS" then
        if group=="PULLS" then for _,pull in ipairs(self:UIPulls()) do rows[#rows+1]={pull=pull} end else for _,pull in ipairs(scope) do if group=="TIMELINE" then for _,event in ipairs(pull.timeline or {}) do rows[#rows+1]={pull=pull,event=event} end else
            for _,assignment in pairs(pull.assignments or {}) do rows[#rows+1]={pull=pull,assignment=assignment} end
            for _,event in pairs(pull.externalEvents or {}) do local i=event.incident;if i and i.assignment and next(i.assignment) and not i.retracted and i.sourceId~="Cooldowns" then
                local a=self:Copy(i.assignment);a.result=i.externalResult;a.reason=i.summary;a.assignmentId=a.assignmentId or i.id
                rows[#rows+1]={pull=pull,assignment=a}
            end end
        end end end
        point(self.mainList,self.window,10,y,vw,h);self.mainList:Layout(vw,h,self.uiIncidentRowHeight,{{title="Encounter / time",x=0,w=rw*.30},{title=group=="PULLS" and "Result / coverage" or "Recorded context",x=rw*.30,w=rw*.70}})
        self.mainList:SetItems(rows,function(x)
            if x.event then local e=x.event;return {x.pull.name.."\n"..self:PullTime(x.pull,e.time),(e.event or "").." | "..(e.spellName or tostring(e.spellId or "")).."\n"..(e.sourceName or "?").." -> "..(e.destName or "?")}
            elseif x.assignment then local a=x.assignment;return {x.pull.name,(a.assignmentName or a.spellName or a.spellFamily or a.assignmentId).." | "..a.result.."\n"..(a.reason or "Producer result; responsibility requires review.")}
            else return {x.pull.name,self:ModeText(x.pull).." | "..x.pull.result.." | "..self:PullTime(x.pull).."\n"..self:CoverageText(x.pull)} end
        end,group=="PULLS" and function(x) self:SetUIScope({x.pull});self.page="OVERVIEW";self.overviewGroup="PLAYERS" end or nil,nil,"No retained context records. This is not a full combat log.")
    else
        rows=self:OverviewRows(scope,group=="MECHANICS");point(self.mainList,self.window,10,y,vw,h);self.mainList:Layout(vw,h,self.uiOverviewRowHeight,{{title=group=="MECHANICS" and "Mechanic" or "Player",x=0,w=rw*.44},{title="Observed",x=rw*.44,w=rw*.14},{title="Penalties",x=rw*.58,w=rw*.14},{title="Pending",x=rw*.72,w=rw*.13},{title="Deduction",x=rw*.85,w=rw*.15,align="RIGHT"}})
        self.mainList:SetItems(rows,function(x) return {x.name,tostring(x.observed),tostring(x.included),tostring(x.pending),x.amount and deduction(x.amount) or "See DKP"} end,function(x) self.page="EVENTS";self.search:SetText(x.query);self.statusFilter="ALL";self.sourceFilter="ALL";self.mainList.offset=0;self:NotifyView() end,nil,"No observed involvement in the selected encounters.",self.mainList.overviewTooltip)
    end
    if not events and self.sidekick==self.inspectorWindow then self:HideSidekick(self.window) end
    self.totalRows=#rows;self.offset=self.mainList.offset;self.footer:SetText(__m("Pending: ")..progress.pending..__m(" | Context: ")..progress.context..__m(" | Penalties: ")..self:PenaltyText(total))
    local encounterOnly=#scope==1;visible(self.closeEncounter,encounterOnly);self.footerReason:SetWidth(width-(encounterOnly and 280 or 40))
    local hasPenalty=p and self:HasEncounterPenalty(p);enable(self.closeEncounter,encounterOnly and p.status=="FINAL" and not hasPenalty and not p.reviewArchived and not InCombatLockdown() and (p.demo or self:CanReview()))
    self.footerReason:SetText(self.uiMessage or (#scope>1 and "Selected retained pulls only. DKP has not been deducted." or p and (p.demo and "DEMO - synthetic data. " or "")..(p.reviewArchived and not hasPenalty and "Review closed | No penalties" or "Not deducted | "..(p.dkp and p.dkp.enabled and self.db.dkp.enabled and not p.dkpStopped and "Penalty policy ON" or "Penalty policy OFF")) or __m("No recorded encounters.")))
    enable(self.finishButton,#scope==1 and p.status=="FINAL" and progress.pending==0 and not InCombatLockdown() and (p.demo or self:CanReview()));visible(self.nextButton,not penalties);enable(self.nextButton,progress.pending>0);self.painting=false
    if self.uiDockRelayout then self.uiDockRelayout=nil;self:PaintMain() end
end

function M:ShowPullPicker()
    if not self.pullPicker then
        local f=window("MortoizesRaidFailsPullPicker",380,520,"picker");self.pullPicker=f;f.titlebar:SetText(__m("Choose pulls"));f.explanation=label(f);f.list=list(f);f.list.multiline=true
        f.apply=button(f,__m("Review selected pulls"),200,function() local rows={};for _,p in ipairs(self:UIPulls()) do if f.picks[p.id] then rows[#rows+1]=p end end;if #rows==0 then f.explanation:SetText(__m("Select at least one encounter."));return end;self:SetUIScope(rows);f:Hide();self.page="OVERVIEW";self:NotifyView() end)
        f.all=button(f,__m("All retained"),130,function() for _,p in ipairs(self:UIPulls()) do f.picks[p.id]=true end;f.list:Paint() end)
        f.none=button(f,__m("Clear selection"),130,function() f.picks={};f.list:Paint() end)
        f.layout=function() local w,h=f:GetWidth(),f:GetHeight();self:Section(f,"selection","Retained encounters",4,42,w-8,h-125);self:Section(f,"actions","Selection actions",4,h-77,w-8,72);point(f.explanation,f,10,51,w-20,36);point(f.list,f,8,92,w-16,h-180);f.list:Layout(w-16,h-180,39,{{title="Selected encounters / result",x=0,w=w-41}});point(f.all,f,10,h-70,(w-26)/2,23);point(f.none,f,16+(w-26)/2,h-70,(w-26)/2,23);point(f.apply,f,10,h-39,w-20,25) end
    end
    local f=self.pullPicker;f.picks={};for _,p in ipairs(self:UIScope()) do f.picks[p.id]=true end
    f.explanation:SetText(__m("Select retained encounters to review together. Kills and wipes are both available."))
    f.list:SetItems(self:UIPulls(),function(p) local stamp=p.epoch and p.epoch>0 and date and date("%m-%d %H:%M",p.epoch) or "DEMO";return {(f.picks[p.id] and "[x] " or "[ ] ")..p.name.."\n"..stamp.." | "..self:ModeText(p).." | "..p.result.." | "..self:PullTime(p)} end,function(p) f.picks[p.id]=not f.picks[p.id];f.list:Paint() end,function(p) return f.picks[p.id] end)
    self:DockSidekick(f,self:SidekickOwner(),380)
end
function M:HasEncounterPenalty(p)
    for _,i in ipairs(p and p.incidents or {}) do if self:HasIncidentPenalty(i) then return true end end;return false
end
function M:CloseEncounterReview(compact)
    local p
    if compact then p=self.afterPull else local pulls=self:UIScope();if #pulls==1 then p=pulls[1] end end
    local ok,why
    if not p then why="Choose one encounter to close without penalties."
    else ok,why=self:CloseWithoutPenalties(p,"",true) end
    if not ok then
        if compact and self.afterWindow then self.afterWindow.resultMessage=why else self.uiMessage=why end;self:NotifyView();return nil,why
    end
    local prefix=p.id.."\031";for key in pairs(self.uiDrafts or {}) do if key:sub(1,#prefix)==prefix then self.uiDrafts[key]=nil end end
    self.reviewGUID=nil;self.uiMessage="Encounter review closed without penalties."
    if compact then self.afterIncident=nil;self.afterView="SUMMARY";self.afterWindow:Hide()
    else self.selectedIncident=nil;self.selectedIncidentPull=nil;self.inspectedIncident=nil;self.inspectorRequested=nil;self.window:Hide() end
    self:NotifyView();return true
end
function M:CloseWithoutPenalties(p,reason,pendingOnly)
    if not p or p.status~="FINAL" or InCombatLockdown() or not (p.demo or self:CanReview()) then return nil,"A final encounter and review authority outside combat are required." end
    if reason==nil then reason="" end;if type(reason)~="string" then return nil,"Invalid review reason." end
    local hasPenalty=self:HasEncounterPenalty(p)
    if pendingOnly and hasPenalty then return nil,"This encounter has approved penalties. Review those decisions before closing without penalties." end
    if not reason:find("%S") then if hasPenalty then return nil,"Enter a reason to clear existing approved penalties." end;reason="" end
    if pendingOnly and p.reviewArchived then return true end
    local jobs={};for _,i in ipairs(p.incidents or {}) do
        self:PrepareReview(i);local all={};for guid in pairs(i.affected or {}) do if p.roster[guid] and self:IsReviewCandidate(i,guid) then all[guid]=true end end;for guid in pairs(i.playerReviews) do if p.roster[guid] then all[guid]=true end end
        local writes=0;for guid in pairs(all) do if not pendingOnly or not i.playerReviews[guid] then jobs[#jobs+1]={incident=i,guid=guid};writes=writes+1 end end
        if #(i.reviewAudit or {})+writes>200 then return nil,"Review audit is full. Export this encounter before closing it." end
    end
    for _,job in ipairs(jobs) do local ok,why=self:ReviewPlayer(p,job.incident.id,job.guid,"EXCLUDE",0,reason,UnitName("player"));if not ok then return nil,why end end
    p.reviewArchived=true;p.archiveReason=reason:sub(1,200);p.archivedBy=UnitName("player");if not p.demo then self:TrimHistory() end;self:Notify();return true
end

function M:ShowArchive(p)
    if not self.archiveWindow then
        local f=window("MortoizesRaidFailsArchive",380,330,"archive");self.archiveWindow=f;f.titlebar:SetText(__m("Close without penalties"));f.description=label(f)
        f.reasonLabel=label(f,"gold");f.reasonLabel:SetText(__m("Reason (required)"));f.reason=edit(f,340,62,true);f.reason:SetMaxLetters(200);f.message=label(f,"warning")
        f.apply=button(f,__m("Close without penalties"),205,function() local ok,why=self:CloseWithoutPenalties(f.pull,f.reason:GetText());if not ok then f.message:SetText(why);return end;f:Hide();self.uiMessage="Closed without penalties. Evidence and decision history are retained.";if self.afterPull==f.pull then self.afterView="SUMMARY" end;self:NotifyView() end)
        f.cancel=button(f,__m("Cancel"),100,function() f:Hide() end)
        f.layout=function() local w=f:GetWidth();self:Section(f,"scope","Selected encounter",4,42,w-8,91);self:Section(f,"reason","Review reason",4,151,w-8,76);self:Section(f,"actions","Review actions",4,283,w-8,42);point(f.description,f,10,37,w-20,95);point(f.reasonLabel,f,10,139,w-20,20);point(f.reason,f,10,161,w-20,62);point(f.message,f,10,231,w-20,43);point(f.apply,f,10,289,w-100,25);point(f.cancel,f,w-84,289,74,25) end
    end
    local f=self.archiveWindow;f.pull=p;local hasPenalty=false;for _,i in ipairs(p.incidents or {}) do if self:HasIncidentPenalty(i) then hasPenalty=true;break end end
    f.reasonLabel:SetText(hasPenalty and __m("Reason (required to clear penalties)") or __m("Reason (optional - no penalties)"))
    f.description:SetText(p.name.."\n"..(hasPenalty and __m("Clear approved penalties and record No penalty decisions for involved players.") or __m("Close this encounter and record No penalty decisions for involved players. No reason is required."))..__m(" Evidence and decision history are retained."));f.reason:SetText("");f.message:SetText("");self:DockSidekick(f,self:SidekickOwner(),380,330)
end
function M:BuildAfterEncounter()
    if self.afterWindow then return end
    local w=math.min(620,math.max(480,UIParent:GetWidth()-24));local h=math.min(520,math.max(420,UIParent:GetHeight()-24));local f=window("MortoizesRaidFailsAfterEncounter",w,h,"after");self.afterWindow=f
    f.boss=label(f,"gold");f.meta=label(f);f.stats=label(f,"warning");f.message=label(f,"warning");f.list=list(f);f.inspector=inspector(f)
    f.back=button(f,__m("Back to summary"),155,function() self.afterView="SUMMARY";self:NotifyView() end);f.next=button(f,__m("Next pending incident"),180,function() self:NextPending(true) end)
    f.later=button(f,__m("Later"),80,function() f:Hide() end);f.penalties=button(f,__m("DKP penalties"),130,function() self.afterView="PENALTIES";self:NotifyView() end);f.review=button(f,__m("Review incidents"),175,function() self:NextPending(true) end)
    f.full=button(f,__m("Full review"),130,function() self:SetUIScope({self.afterPull});self.selectedIncident=self.afterIncident;self:ShowUI("EVENTS") end);f.archive=button(f,__m("No penalties - close encounter"),205,function() if self:HasEncounterPenalty(self.afterPull) then self:ShowArchive(self.afterPull) else self:CloseEncounterReview(true) end end)
    f.apply=button(f,__m("Apply penalties"),235,function() end);f.apply:Disable();f.footer=label(f);f.note=label(f);f.layout=function() self:PaintAfterEncounter() end
end
function M:ShowAfterEncounter(p)
    if not p then return end;if self.db.current or InCombatLockdown() then self.deferredAfterReview=p;return end
    self:BuildAfterEncounter();self.afterPull=p;self.afterIncident=nil;self.afterView="SUMMARY";self.afterWindow.resultMessage=nil;self.afterWindow.inspector.incident=nil;self.afterWindow.inspector.guid=nil;self.afterWindow.list.offset=0;if self.window then self.window:Hide() end;self.afterWindow:Show();self:PaintAfterEncounter()
end
function M:PaintAfterEncounter()
    local f,p=self.afterWindow,self.afterPull;if not f or not p then return end;local w,h=f:GetWidth(),f:GetHeight();local progress=self:ScopeProgress({p});local rows,total=self:PenaltyRows({p});local view=self.afterView or "SUMMARY"
    point(f.boss,f,10,36,w-20,22);f.boss:SetText(p.name.." | "..p.result);point(f.meta,f,10,62,w-20,32);f.meta:SetText(self:ModeText(p).." | "..self:PullTime(p).." | "..self:CoverageText(p))
    point(f.stats,f,10,99,w-20,35);f.stats:SetText(progress.pendingIncidents..__m(" incidents need review | ")..progress.pending..__m(" player decisions pending\nApproved penalties: ")..self:PenaltyText(total)..__m(" | Not deducted"))
    self:HideSections(f);self:Section(f,"encounter","Encounter",5,34,w-10,99);self:Section(f,"actions","Review actions",5,h-94,w-10,90)
    local y=153;local bh=math.max(80,h-y-117);point(f.back,f,10,104,150,23);visible(f.back,view~="SUMMARY");visible(f.stats,view=="SUMMARY");f.inspector:Hide();f.list:Hide();f.apply:Hide();f.message:Hide();f.next:Hide()
    if view~="REVIEW" then self:Section(f,"observations",view=="PENALTIES" and "DKP penalties" or "Observed incidents",7,y-3,w-14,math.max(65,bh+9)) end
    if view=="REVIEW" and self.afterIncident then point(f.inspector,f,16,y,w-32,bh);f.inspector:Show();self:PaintInspector(f.inspector,p,self.afterIncident,w-32,bh);point(f.next,f,w-204,h-114,188,23);f.next:Show()
    elseif view=="PENALTIES" then
        local ph=math.max(60,h-y-226);f.list.multiline=false;f.list.actionColumn=nil;point(f.list,f,16,y,w-32,ph);local rw=w-57;f.list:Layout(w-32,ph,26,{{title="Player",x=0,w=rw*.52},{title="Deduction",x=rw*.52,w=rw*.25,align="RIGHT"},{title="Status",x=rw*.77,w=rw*.23}})
        f.list:SetItems(rows,function(x) return {x.name,deduction(x.amount),"Not deducted"} end,nil,nil,"No DKP penalties have been approved.");f.list:Show()
        point(f.message,f,16,h-218,w-32,48);f.message:SetText(__m("DKP deduction unavailable: GuildDKP penalty adapter is missing.\nMaximum deduction per player for this encounter: ")..(p.dkp.cap or 0)..__m(" DKP."));f.message:Show();point(f.apply,f,w-267,h-166,251,27);f.apply:SetText(__m("Apply penalties (")..self:PenaltyText(total)..")");f.apply:Show();f.apply:Disable()
    else
        local items={};for _,i in ipairs(p.incidents or {}) do items[#items+1]={pull=p,incident=i} end
        f.list.multiline=true;f.list.actionColumn=3;f.list.actionOnly=false;f.list.actionText=function(x) local a,b=self:ReviewProgress(p,x.incident);return b>a and "Review" or "View" end
        point(f.list,f,16,y,w-32,bh);local rw=w-57;f.list:Layout(w-32,bh,math.max(48,(elv() and elv().db.general.fontSize or 12)*2+20),{{title="Time",x=0,w=56},{title="Mechanic / involved",x=56,w=rw-174},{title="Review",x=rw-118,w=118}})
        f.list:SetItems(items,function(x) local a,b=self:ReviewProgress(p,x.incident);return {self:PullTime(p,x.incident.first),self:IncidentTitle(x.incident).."\n"..self:InvolvedNames(x.incident),b>0 and a.."/"..b.." reviewed" or self:ReviewBadge(p,x.incident)} end,function(x) self.afterIncident=x.incident;self.selectedIncident=x.incident;self.afterView="REVIEW";self:NotifyView() end,nil,"No observations were recorded. This is not proof of flawless play.");f.list:Show()
    end
    point(f.footer,f,10,h-87,w-20,20);f.footer:SetText(__m("Approved penalties: ")..self:PenaltyText(total)..__m(" | Not deducted"));point(f.later,f,10,h-61,72,23);point(f.penalties,f,88,h-61,125,23);point(f.review,f,w-205,h-61,195,23)
    f.review:SetText(progress.pending>0 and __m("Review incidents (")..progress.pendingIncidents..")" or __m("Finish review"));f.review:SetScript("OnClick",function() if progress.pending>0 then self:NextPending(true) else local ok,why=self:CompleteReview(p);f.resultMessage=p.reviewCompleted and "Review complete. No DKP has been deducted." or why;self:NotifyView() end end)
    local hasPenalty=self:HasEncounterPenalty(p);f.archive:SetText(hasPenalty and __m("Close without penalties") or __m("No penalties - close encounter"))
    enable(f.review,p.status=="FINAL" and (p.demo or self:CanReview()) and not InCombatLockdown());point(f.full,f,10,h-31,120,23);point(f.archive,f,136,h-31,220,23);point(f.note,f,10,h-113,w-225,20);f.note:SetText(f.resultMessage or (p.demo and __m("DEMO - synthetic data. ") or "")..(p.reviewArchived and not hasPenalty and __m("Review closed | No penalties") or __m("Local review")));enable(f.archive,p.status=="FINAL" and (p.demo or self:CanReview()) and not InCombatLockdown() and (hasPenalty or not p.reviewArchived))
end
local presentation,emptyPresentation={valid=false},{}
local function presentationSignature(self,general,media)
    local border,backdrop=media.bordercolor or emptyPresentation,media.backdropcolor or emptyPresentation
    local a,b,c=media.normFont,general.fontSize,general.fontStyle
    local d,e,f,g=border[1],border[2],border[3],border[4]
    local h,i,j,k=backdrop[1],backdrop[2],backdrop[3],backdrop[4]
    local p=presentation
    if p.valid and a==p[1]and b==p[2]and c==p[3]and d==p[4]and e==p[5]and f==p[6]and g==p[7]and h==p[8]and i==p[9]and j==p[10]and k==p[11]then return p.signature end
    -- Cache only immutable scalar values. Unknown __tostring owners and NaN
    -- retain the exact previous per-poll signature behavior.
    local values={a,b,c,d,e,f,g,h,i,j,k};local valid=true
    for n=1,11 do local value=values[n];local kind=type(value)
        if kind~="nil"and kind~="string"and kind~="number"and kind~="boolean"or value~=value then valid=false end
    end
    local signature=tostring(media.normFont)..":"..tostring(general.fontSize)..":"..tostring(general.fontStyle);for _,color in ipairs({media.bordercolor or {},media.backdropcolor or {}}) do for n=1,4 do signature=signature..":"..tostring(color[n]) end end
    if valid then values.valid=true;values.signature=signature;presentation=values else presentation.valid=false end
    return signature
end
function M:RefreshPresentationState()
    local combat=InCombatLockdown();local authority=self:CanReview();local e=elv();local general=e and e.db and e.db.general or emptyPresentation;local media=e and e.media or emptyPresentation;local signature=presentationSignature(self,general,media)
    if signature~=self.uiFontSignature then self:CloseChoice();self.uiFontSignature=signature;for _,fs in ipairs(U.fonts) do font(fs,fs.mrfFontKind) end;for _,f in ipairs(U.frames) do if f.SetTemplate then f:SetTemplate("Default");if f.mrfSection then f:SetBackdropColor(0,0,0,0);f:SetBackdropBorderColor(C.gold[1],C.gold[2],C.gold[3],1) elseif f.mrfSolid and media.backdropcolor then f:SetBackdropColor(media.backdropcolor[1],media.backdropcolor[2],media.backdropcolor[3],1) end end end;self:NotifyView() end
    if combat~=self.uiCombat or authority~=self.uiAuthority then self.uiCombat=combat;self.uiAuthority=authority;self:NotifyView() end
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight();if self.uiScreenWidth~=sw or self.uiScreenHeight~=sh then self.uiScreenWidth,self.uiScreenHeight=sw,sh;local f=self.sidekick;if f then self:ReflowSidekick(f.dockOwner) end;self:NotifyView() end
    if combat and shown(self.afterWindow) then self.deferredAfterReview=self.afterPull;self.afterWindow:Hide() end
    if not combat and not self.db.current and self.deferredAfterReview then local p=self.deferredAfterReview;self.deferredAfterReview=nil;if authority or p.demo then self:ShowAfterEncounter(p) end end
    if not combat and self.pendingConfiguration then local args=self.pendingConfiguration;self.pendingConfiguration=nil;self:OpenConfiguration(unpack(args)) end
end
M:Subscribe("RaidFailsPresentation",function(event) if event=="PULL_OPEN" then M:HideSidekick();for _,f in pairs({M.window,M.afterWindow,M.archiveWindow,M.pullPicker}) do f:Hide() end;M.deferredAfterReview=nil;M.scopeIds=nil;M.scopeAnchor=nil end end)

function M:ToggleLauncherMenu(anchor)
    if self.launcherMenu then self.launcherMenu:Hide() end
    return self:OpenConfiguration("appearance")
end

local preparedExport={}
function M:ExportLayoutChars(width)
    width=width or math.min(420,math.max(260,UIParent:GetWidth()-480-8-24))
    return math.max(8,math.floor((width-58)/8))
end
function M:ShowExport(value,metrics,marker)
    if self.BeforeShowExport then self:BeforeShowExport()end
    self.exportPublishSerial=(self.exportPublishSerial or 0)+1
    local serial=self.exportPublishSerial
    if not self.exportWindow then
        local f=window("MortoizesRaidFailsExport",420,520,"export");self.exportWindow=f;f.titlebar:SetText(__m("Export selection"));f.area=scrollArea(f);self.exportEdit=edit(f.area.content,360,500,true);f.area.inputBorder=CreateFrame("Frame",nil,f.area);skin(f.area.inputBorder);f.area.inputBorder:SetAllPoints(f.area.scroll);f.area.inputBorder:EnableMouse(false);if self.exportEdit.backdrop then self.exportEdit.backdrop:Hide() end
        self.exportEdit:SetScript("OnEscapePressed",function() f:Hide() end)
        self.exportEdit:HookScript("OnTextChanged",function()
            self.exportTextRevision=(self.exportTextRevision or 0)+1;self.exportMetrics=nil
        end)
        f.layout=function()
            local w,h=f:GetWidth()-16,f:GetHeight()-58
            self:Section(f,"export","Copy retained data",4,43,f:GetWidth()-8,f:GetHeight()-48)
            point(f.area,f,8,49,w,h);M:StyleInput(self.exportEdit,f.area.inputBorder,f.area.scroll);point(self.exportEdit,f.area.content,4,0,w-32)
            local chars=self:ExportLayoutChars(f:GetWidth());local cached=self.exportMetrics;local lines=cached and cached.byChars[chars]
            if not lines then
                local text=self.exportEdit:GetText();lines=0
                for line in(text.."\n"):gmatch("(.-)\n")do lines=lines+math.max(1,math.ceil(#line/chars))end
                if not cached or cached.count>=16 then cached={byChars={},count=0};self.exportMetrics=cached end
                cached.byChars[chars]=lines;cached.count=cached.count+1
            end
            self.exportEdit:SetHeight(math.max(h,lines*18+30));f.area:Layout(w,h,self.exportEdit:GetHeight())
        end
    end
    self.exportMetrics=nil;self.exportEdit:SetText(value)
    if serial~=self.exportPublishSerial then
        if marker==preparedExport then return false,"replaced"end
        return
    end
    if marker==preparedExport and self.exportEdit:GetText()~=value then self.exportWindow:Hide();return false,"text_changed"end
    if marker==preparedExport and type(metrics)=="table"and type(metrics.chars)=="number"and type(metrics.lines)=="number"then
        self.exportMetrics={byChars={[metrics.chars]=metrics.lines},count=1}
    end
    self:DockSidekick(self.exportWindow,self:SidekickOwner(),420);self.exportEdit:HighlightText()
    if marker==preparedExport then return true end
end
local nativeShowExport=M.ShowExport
function M:ShowPreparedExport(value,metrics)
    if self.ShowExport==nativeShowExport then return nativeShowExport(self,value,metrics,preparedExport)end
    return self:ShowExport(value)
end
function M:WriteExportLines(p,emit,private)
    emit("MRF "..self.version.." schema=1"..(p.demo and " DEMO - SYNTHETIC DATA"or ""));emit(p.id);emit(p.boss.." "..p.result.." "..p.coverage)
    for id,guids in pairs(p.mechanicAssignments or {})do for guid,on in pairs(guids)do if on then emit('MECHANIC_ASSIGNMENT | '..id..' | '..guid)end end end
    for id,on in pairs(p.mechanicOptions or {})do emit('TANK_HOLD_POLICY | '..id..' | '..tostring(on))end
    for _,i in ipairs(p.incidents)do
        local projection=i
        if private and not i.playerReviews then projection={};for key,value in pairs(i)do projection[key]=value end end
        self:PrepareReview(projection)
        for guid,r in pairs(projection.playerReviews)do emit(table.concat({"REVIEW",guid,p.roster[guid]or "?",r.decision,tostring(r.amount),r.reason,r.actor or "?",tostring(r.revision)}," | "))end
        for _,r in ipairs(i.reviewAudit or {})do emit(table.concat({"AUDIT",r.guid,r.after.decision,tostring(r.after.amount),r.after.reason,r.after.actor or "?",tostring(r.after.at)}," | "))end
        emit(table.concat({i.id,i.rule or "",i.target or "",i.review or "",i.reviewReason or ""}," | "))
        for guid,s in pairs(i.mechanicPlayers or {})do emit('MECHANIC | '..guid..' | '..s.state..' | '..s.reason..' | source='..tostring(s.sourceGUID)..' | tank='..tostring(s.tankGUID)..' | evidence='..tostring(s.tankEvidence or s.roleSource)..' | at='..tostring(s.at))end
        if i.sourceId then
            emit("EXTERNAL | "..i.sourceId.." | "..tostring(i.externalResult).." | revision="..tostring(i.externalRevision).." | "..(i.summary or ""))
            for key,value in pairs(i.assignment or {})do emit("ASSIGNMENT_CONTEXT | "..key.." | "..tostring(value))end
            for _,revision in ipairs(i.priorReviews or {})do for guid,decision in pairs(revision.decisions)do emit("INVALIDATED_REVIEW | "..guid.." | evidence revision="..revision.revision.." | "..decision.decision.." | "..decision.amount.." | "..decision.reason)end end
        end
        for _,e in ipairs(i.evidence or {})do emit(string.format("%.3f %s %s %s -> %s amount=%s outcome=%s extra=%s",e.time-p.started,e.event,tostring(e.spellId),e.sourceName or "?",e.destName or "?",tostring(e.amount),tostring(e.outcome),tostring(e.extraSpellId)).." drained="..tostring(e.drained).." powerType="..tostring(e.powerType).." healing="..tostring(e.healAmount))end
        for _,e in ipairs(i.evidence or {})do if e.mechanic then local s=e.mechanic
            emit('MECHANIC_EVIDENCE | '..tostring(e.time)..' | '..s.state..' | tank='..tostring(s.tankGUID)..' | tankSource='..tostring(s.tankSourceGUID)..' | tankAt='..tostring(s.tankAt)..' | pinned='..tostring(s.pinned))
            for _,buff in ipairs(s.defensives or {})do emit('MECHANIC_DEFENSIVE | '..tostring(e.time)..' | '..tostring(buff.spellId)..' | '..buff.name..' | expires='..tostring(buff.expires))end
        end end
    end
    emit("TIMELINE (local, bounded)")
    for _,e in ipairs(p.timeline or {})do emit(string.format("%.3f %s spell=%s source=%s target=%s extra=%s aura=%s stacks=%s",e.time-p.started,e.event,tostring(e.spellId),tostring(e.sourceGUID),tostring(e.destGUID),tostring(e.extraSpellId),tostring(e.auraType),tostring(e.stacks)))end
    emit("DROPPED incidents="..tostring(p.dropped or 0).." timeline="..tostring(p.timelineDropped or 0))
end
function M:Export(p,noWindow)
    p=p or self.selected or self.db.current or self.db.history[1];if not p then return end
    local out,n={},0;self:WriteExportLines(p,function(line)n=n+1;out[n]=line end)
    local value=table.concat(out,"\n",1,n);if noWindow then return value end;self:ShowExport(value)
end
function M:ExportSelection() local values={};for _,p in ipairs(self:UIScope()) do values[#values+1]=self:Export(p,true) end;self:ShowExport(table.concat(values,"\n\n")) end

local M=MortoizesRaidFails
M.helpSections={
{title="Getting started",body=[[Raid Fails records raid observations and supports manual review after boss encounters. Open /mrf for Overview, Incidents and DKP penalties. The default main panel is 760 x 520 UI units with compact single-line overview rows. Hover a row for its mechanics; click to inspect matching incidents. Choose pulls selects one or more retained encounters, including kills and wipes, in an adjacent dock. Only recorded, retained data is included; this is not proof of complete raid coverage.

Enable Collect observations and the desired Rules under ElvUI settings. DBM provides encounter lifecycle and owns combat logging. Load demo under More, or use /mrf demo, to explore three isolated fictional encounters. Demo decisions never modify real history or balances.

A recorded observation links players to an effect. It does not automatically identify personal responsibility. This release stores review decisions and penalty previews; it does not deduct DKP or synchronize reviews between clients.]]},
{title="Rules by raid / boss",body=[[Rules uses a raid/boss tree and one compact list for the selected boss. Monitor enables a working detector. Catalog only means no detector is implemented; assigning a DKP amount does not enable collection. Observation support is not proof of personal blame.

Severity fills a starting deduction amount: Minor 10, Medium 25, Major 50, Wipe-causing 100. Type a whole-number 0-100 override directly. Selecting severity again replaces the amount with its default. A wipe does not automatically establish who caused it.

Rules and encounter caps are captured at pull start. Changes apply to the next pull. Global penalty-policy OFF immediately stops that pull's policy; turning it back on does not retroactively restore it. Existing saved values and policy snapshots are retained.]]},
{title="Incidents and involvement",body=[[Incidents shows time, mechanic, involved players and review progress. Search finds names, spell names and rule identifiers. Source and review-state dropdowns narrow the same selected pull scope. Partial 1/3 means one of three required player decisions is recorded; the incident stays under Needs review.

Click an incident to open its review inspector beside the compact main panel. The incident list stays visible. Choose pulls, More, export and close-without-penalties use the same side dock, one at a time. The dock prefers the right side, uses the left near the screen edge, and moves with its owner. Close it with X or Escape. Evidence, Assignment and Decisions reveal additional retained detail in the inspector.

Repeated ticks and shared effects may form one incident. Involvement is distinct from responsibility. Damage, immunity or a missing event alone does not establish position, intent or opportunity. Omitted evidence and coverage gaps are reported explicitly.]]},
{title="Review step by step",body=[[Select an incident, then use Review beside the player you want to evaluate. No player is preselected for a penalty. Approve penalty requires the amount to deduct and a reason. No penalty records an EXCLUDE decision with zero deduction; no reason is required, but an optional explanation is retained. The field reads Reason (required for penalty only).

If no penalty is approved for this incident, No penalties - close incident records No penalty for its remaining undecided involved players and closes this incident review immediately, without a reason or selecting each player. Existing exclusions and their reasons remain. The last per-player No penalty also closes the incident review when all involved players are reviewed and no approved penalties remain. The main list or compact summary stays available. Other incidents and encounter completion are unchanged; existing approved penalties must be reviewed individually first.

Show full roster permits manual attribution to another encounter participant. That decision remains marked manual and does not change the combat evidence. Editing a decision retains the previous version in the audit. Amount and reason drafts are kept in memory when navigating. Corrected external evidence invalidates stale drafts and decisions.

Real review requires RL/Assist authority outside combat and a final encounter. Context-only, retracted and post-end observations cannot receive approved penalties. Demo review is available for practice. Approving a penalty does not execute a deduction.]]},
{title="DKP penalties and permissions",body=[[DKP penalties displays approved deductions with a minus sign, such as -25 DKP, and Not deducted status. The encounter's per-player cap applies to its approved amounts. When several pulls are selected, each pull is capped first and those results are added. There is no single cap over the entire raid selection.

Apply penalties is disabled: this build has no compatible GuildDKP penalty adapter. Officer Note permission and RL rank do not create one. Existing financial policy values are retained, but no guild note, balance or transaction is written.

A future writer must verify authority, bank mapping, current balance and acknowledgement through GuildDKP. Raid Fails does not bypass it. Approved, pending and already executed deductions must remain distinct when financial integration is added. Demo data is never financially eligible.]]},
{title="History and archiving",body=[[Choose pulls selects retained encounters. Demo and real data remain separate. Overview can combine kills and wipes and group by player or mechanic; clicking a row drills into the corresponding Incidents filter. A selection contains retained records only, not necessarily the whole raid evening.

Ordinary history defaults to 20 pulls, configurable from 5 to 50. Pending reviews and approved unresolved penalties retain their protection. Collection stops at 200 retained real pulls instead of silently discarding decisions. Reload preserves interrupted evidence with a coverage-gap marker.

Later and the window close button preserve review data. With one encounter selected, No penalties - close encounter is directly available in the bottom action row and in the compact encounter summary. With no approved penalties, one click records No penalty for every undecided involved player in the entire fight, including incidents hidden by filters, and closes the review window without a reason or dialog. Existing exclusions and their reasons are preserved; other encounters are unchanged. It is hidden for multi-pull selections and disabled after closure or without review access.

Clearing existing approved penalties uses the separate Close without penalties dialog and still requires a reason. Evidence and audit history remain, while the encounter becomes eligible for ordinary retention cleanup. Closing only one incident does not archive the encounter. Export anything you need to preserve before archiving.]]},
{title="Fight context and export",body=[[Overview includes Fight context and Assignments. Context records can contain interrupts, dispels, deaths, resurrections and selected spell events. Each encounter has its own time origin; the table identifies the encounter. It is not a full combat log.

Assignment results remain producer reports: SUCCESS, DEVIATION, UNKNOWN and CANCELLED do not automatically become penalties. Raid Cooldowns owns assignments and their evaluation. Raid Fails does not cast spells or reassign players.

More > Export selection opens copyable text for every selected pull, including evidence, decisions, audit revisions, assignment context, invalidated reviews and dropped-data counters. Limits per real pull remain 500 incidents, 24 evidence rows per incident, 2000 context events and 200 assignment results. A synthetic export is explicitly marked DEMO.]]},
{title="Demo / visual testing",body=[[Use More > Load demo or /mrf demo outside combat and an active encounter. Three fictional pulls have enough observations for scrolling, shared involvement, partial approved/excluded examples, timeline records and assignment results. No real history, rule policy or serial number is changed.

Try Overview > a player > Incidents > Review a player > enter a reason > Approve penalty. Inspect the negative DKP penalty in DKP penalties. Use More > Encounter summary, or /mrf after, to open the compact window. Full review returns to the same encounter and decision data. Resize the main window and verify that the native profile font remains readable.

Clear demo removes only the fictional examples. Loading again resets them. All demo data is memory-only and disappears on reload; no demo penalty can be deducted. The UI uses the ElvUI profile font and the fork's native skin helpers.]]},
{title="Troubleshooting",body=[[No observations: check Collect observations, the selected boss, Monitor and detector support for the mechanic/mode. DBM automatic collection requires a raid inside a raid instance. No recorded observation is not proof of flawless play.

Cannot approve a penalty: finalize the encounter, leave combat, select a player, enter a whole-number 0-100 deduction and a reason. Real review requires RL/Assist authority. Retracted, context-only and post-end data cannot receive penalties. If external evidence changed, select and review the player again.

Apply penalties disabled is expected: financial integration is unavailable. No auto-open: enable After encounter > Open review when needed; existing preferences are preserved and fresh installations default OFF. Review waits for combat and active pulls to end.

Settings/Help opens the addon's native ElvUI category; it is deferred in combat. Report a problem with the addon version, boss/mode, steps, Lua error and exported incident. Native-client rendering is distinct from offline geometry previews.]]},
{title="Commands / integrations",body=[[Raid modules load automatically on physical instance entry or before an encounter starts. Install the core and all nine module folders together, then restart the client after adding the folders. ElvUI > Raid modules shows status and an individual Load module now action. Settings, demo and retained review work without loading every raid. Missing or mismatched modules report an error.

Mechanic roles in ElvUI settings configures expected tank mechanics and assigned soaks before a pull. Native MAINTANK/TANK role plus fresh source-specific threat identifies the active tank; class or a defensive alone is insufficient. Active tank may hold position defaults ON for Blistering Cold, Slime Spray and Festergut Malleable Goo. Co-tanks and other soakers can be selected per mechanic. Assignments and strategy are captured for the next pull, never applied to old history. Expected, assigned, prevented and below-threshold effects stay in Incidents > Context without personal Pending counts. Missing role/source evidence is Unknown context; a reasoned manual review remains possible. Defile, Shadow Trap, Twilight Cutter and Frost Bomb have no general tank exemption.

/mrf opens the full workspace. /mrf after opens the compact encounter summary. /mrf help opens this searchable English guide inside ElvUI. /mrf demo loads/resets fictional encounters; /mrf cleardemo removes them. /mrf start <DBM mod ID> starts a supported manual observation outside combat; /mrf stop finishes it. Manual completion is not a verified boss kill.

ElvUI provides profile media, fonts, skins and settings. ElvUI_OptionsUI is deliberately load-on-demand, never a TOC dependency. DBM supplies lifecycle and owns combat logging; Raid Fails never starts or stops the combat-log file.

Raid Cooldowns uses the versioned local result API. SavedVariables names/schema and legacy consumers are retained. GuildDKP owns all financial data. There is no remote review synchronization, arbitrary incoming financial command, note write, inspect loop or LibFail replacement.]]}
}
function M:ShowHelp(index) self:OpenConfiguration("help","topic"..(index or 1)) end

local M=MortoizesRaidFails
function M:LoadDemo()
    if not self.db or self.db.current or InCombatLockdown() then self:Print(__m("Load demo data outside an active encounter and combat."));return end
    local examples={
        {title="Empowered Shock Vortex",summary="Two players were hit during the spread. Review who moved into the group; the victims are not automatically responsible."},
        {title="Shadow Trap explosion",summary="A Shadow Trap hit two players. The log does not establish who first triggered it; review the incident before choosing a penalty."},
        {title="Pact of the Darkfallen",summary="Pact damage affected two players. Review the group's positioning and response; damage alone does not identify the player at fault."}
    }
    local roster={demoHealer="Demohealer",demoRunner="Demorunner",demoTank="Demotank",demoMage="Demomage"}
    local specs={{"BPCouncil","Blood Prince Council","Fail_BloodPrinces_SystemicShockVortex"},{"LichKing","The Lich King","Fail_TheLichKing_ShadowTrap"},{"Lanathel","Blood-Queen Lana'thel","Fail_LanaThel_Pact"}}
    self.demoPulls={}
    for n,s in ipairs(specs) do
        local p={id="DEMO:"..n,boss=s[1],name="[DEMO] "..s[2],demo=true,mode=4,status="FINAL",result=n==2 and "WIPE" or "KILL",started=1000,ended=1180,epoch=0,coverage="SYNTHETIC TEST DATA",roster=self:Copy(roster),incidents={},assignments={},timeline={},dkp={enabled=false,cap=100},dropped=0}
        for k=1,15 do
            local at=1000+k*10
            local i={id=p.id..":"..k,rule=s[3],first=at,last=at+.1,target="Demohealer",targetGUID="demoHealer",actor="Demo boss",actorGUID="demoBoss",verdict="OBSERVATION",quality="synthetic",count=2,damage=12000,affected={demoHealer="Demohealer",demoRunner="Demorunner"},evidence={},proposed=25,severity="MEDIUM",review="PENDING",playerReviews={}}
            for _,guid in ipairs({"demoHealer","demoRunner"}) do
                local e={time=at,event="SPELL_DAMAGE",spellId=({72816,73529,71341})[n],spellName=examples[n].title,sourceName="Demo boss",destName=roster[guid],destGUID=guid,amount=6000}
                i.evidence[#i.evidence+1]=e;p.timeline[#p.timeline+1]=self:Copy(e)
            end
            if k==2 then i.playerReviews.demoRunner={decision="INCLUDE",amount=50,reason="Example approved decision",actor="Demo RL",revision=1};i.manualDecision=true;i.review="REVIEWED" end
            if k==3 then i.playerReviews.demoHealer={decision="EXCLUDE",amount=0,reason="Example victim excluded",actor="Demo RL",revision=1};i.manualDecision=true;i.review="REVIEWED" end
            i.eventTitle=examples[n].title;i.summary=examples[n].summary
            p.incidents[#p.incidents+1]=i
        end
        for j,result in ipairs({"SUCCESS","DEVIATION","UNKNOWN","CANCELLED"}) do
            local key="demo-assignment-"..j;p.assignments[key]={assignmentId=key,result=result,reason="Synthetic Cooldowns result; no external addon contacted"}
        end
        self.demoPulls[#self.demoPulls+1]=p
    end
    self.selected=self.demoPulls[1];self.selectedIncident=nil;self.reviewGUID=nil;self.offset=0
    self:SetUIScope({self.selected});self:ShowUI("OVERVIEW");self.search:SetText("");self:Notify()
end
function M:ClearDemo()
    self.demoPulls=nil;self.scopeIds=nil;self.scopeAnchor=nil
    if self.afterPull and self.afterPull.demo then if self.afterWindow then self.afterWindow:Hide() end;self.afterPull=nil end
    if self.selected and self.selected.demo then
        self.selected=self.db.current or self.db.history[1];self.selectedIncident=nil;self.reviewGUID=nil;self.offset=0;self.page="EVENTS"
    end
    self:Notify()
end

table.insert(M.helpSections,{title="After encounter and external addons",body=[[After finalization, Open review when needed can show the compact boss review outside combat for eligible kills and wipes. The panel lists mechanics, involved players and pending decisions. Review opens the shared evidence/player inspector. DKP penalties shows signed approved deductions; Full review opens the main workspace. Later preserves work. Combat defers the panel, and a new pull hides review windows while keeping history.

Print summary and panel opening are independent. Default reports remain ON / Self / After encounter / kills and wipes; fresh auto-review is OFF. Settings are captured per pull. Self is local; Raid, Party and Say are public. Only RL sends automatic public reports; assistants may report manually. Up to six sanitized 255-byte lines are sent one per second. A new pull cancels queued output. Demo reports are Self only.

Cooldown assignments show their task, spell, target and observation limits in incidents and the Assignment view. UNKNOWN remains context; absence of evidence does not establish a missed usable opportunity.

External API 2 supports MISSED, LATE, WRONG_TARGET, DEVIATION and UNKNOWN context. SUCCESS/CANCELLED retract claims. Corrections invalidate previous decisions and remain audited. These are local producer reports, not proof of responsibility or network synchronization. This release has no financial adapter.]]})
