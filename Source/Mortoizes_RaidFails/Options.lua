-- Select only at the native constructor boundary; base retains its semantic kind.
local function MortoizeNativeWidget(gui,kind)
 if gui and gui.GetWidgetVersion and gui:GetWidgetVersion(kind..'-ElvUI')then return kind..'-ElvUI'end
 return kind
end
local function __m(value) local L=_G["Mortoizes_RaidFails_DocumentationLocale"];return L and L:Source(value)or value end
local M=MortoizesRaidFails
local raids={
    ["Icecrown Citadel"]={Marrowgar="Lord Marrowgar",Deathwhisper="Lady Deathwhisper",Gunship="Gunship Battle",Saurfang="Deathbringer Saurfang",Festergut="Festergut",Rotface="Rotface",Professor="Professor Putricide",BloodPrinces="Blood Prince Council",LanaThel="Blood-Queen Lana'thel",Valithria="Valithria Dreamwalker",Sindragosa="Sindragosa",TheLichKing="The Lich King",ColdflameTrap="Trash"},
    ["Ulduar"]={Deconstructor="XT-002 Deconstructor",Algalon="Algalon",Auriaya="Auriaya",Council="Assembly of Iron",Freya="Freya",Hodir="Hodir",Ignis="Ignis",Kologarn="Kologarn",Mimiron="Mimiron",Razorscale="Razorscale",Thorim="Thorim",Vezax="General Vezax",Yogg="Yogg-Saron"},
    ["Naxxramas"]={Frogger="Trash",Grobbulus="Grobbulus",Heigan="Heigan",Horsemen="Four Horsemen",KelThuzad="Kel'Thuzad",Sapphiron="Sapphiron",Thaddius="Thaddius"},
    ["Trial of the Crusader"]={Acidmaw="Northrend Beasts",Dreadscale="Northrend Beasts",Gormok="Northrend Beasts",Icehowl="Northrend Beasts",Jaraxxus="Lord Jaraxxus",FactionChampions="Faction Champions",Valkyr="Twin Val'kyr",Anubarak="Anub'arak"},
    ["Vault of Archavon"]={Archavon="Archavon",Emalon="Emalon",Koralon="Koralon"},
    ["The Ruby Sanctum"]={Halion="Halion"},["The Obsidian Sanctum"]={Sartharion="Sartharion"},
    ["The Eye of Eternity"]={Malygos="Malygos"},["Onyxia's Lair"]={Onyxia="Onyxia"}
}
local aliases={MRF_Valithria_ManaVoid="Valithria",MRF_Putricide_PlagueHeal="Professor",MRF_Festergut_GastricExplosion="Festergut",HALION_CUTTER="Halion",MIMIRON_MINE="Mimiron",JARAXXUS_FLAME="Jaraxxus",JARAXXUS_INFERNO="Jaraxxus",CHAMPIONS_UA="FactionChampions",INTERRUPT="Jaraxxus",ANUB_SHADOWSTRIKE="Anubarak",VEZAX_FLAMES="Vezax",EMALON_CHAIN="Emalon",KT_VOID="KelThuzad"}
function M:RuleLocation(id)
    local r=self.rules[id];if r and r.sourceId then return "External addons",self.incidentSources[r.sourceId].displayName end
    local family=aliases[id] or id:match("^Fail_([^_]+)")
    for raid,bosses in pairs(raids) do if bosses[family] then return raid,bosses[family] end end
    return "Other",(self.rules[id] and self.rules[id].boss or "Unknown")
end

local M=MortoizesRaidFails
-- Source insertion for Options.lua; addon-local native AceGUI pools only.
local sectionLeases=setmetatable({},{__mode="k"})
local sectionOwners=setmetatable({},{__mode="k"})
function M:ReleaseSection(owner)
    local surface=sectionOwners[owner];if not surface then return end;sectionOwners[owner]=nil
    local lease=sectionLeases[surface];lease.count=lease.count-1
    if lease.count==0 then surface:SetBackdropBorderColor(unpack(lease.color));sectionLeases[surface]=nil end
end
function M:AcquireSection(owner,surface)
    if not surface or not surface.GetBackdropBorderColor then return end
    if sectionOwners[owner]~=surface then
        self:ReleaseSection(owner);local lease=sectionLeases[surface]
        if not lease then lease={count=0,color={surface:GetBackdropBorderColor()}};sectionLeases[surface]=lease end
        lease.count=lease.count+1;sectionOwners[owner]=surface
    end
    surface:SetBackdropBorderColor(215/255,181/255,109/255,1)
end
function M:DesignWidgets()
    local gui=LibStub and LibStub("AceGUI-3.0",true)
    if not gui or not gui.RegisterWidgetType or not gui.GetWidgetVersion then return end
    for _,spec in ipairs({{"MRFInput","EditBox"},{"MRFMultiInput","MultiLineEditBox"},{"MRFRange","Slider"}}) do
        local own,base=spec[1],spec[2]
        if not gui:GetWidgetVersion(own) then
            gui:RegisterWidgetType(own,function()
                local w=gui:Create(MortoizeNativeWidget(gui,base));w.type=own;local edit=w.editbox or w.editBox
                local acquire,release,parent,disabled=w.OnAcquire,w.OnRelease,w.SetParent,w.SetDisabled
                local owner=function() return w.mrfLease and not w.mrfDisabled end
                local function style()
                    local border=base=="MultiLineEditBox" and w.scrollBG or base=="Slider" and edit or edit.backdrop
                    if border and border.SetTemplate and not border.template then border:SetTemplate("Default") end
                    M:StyleInput(edit,border,base=="MultiLineEditBox" and w.scrollFrame or nil,owner)
                end
                w.OnAcquire=function(self) acquire(self);self.mrfLease=true;self.mrfDisabled=false;style() end
                w.OnRelease=function(self) M:ReleaseInput(edit);self.mrfLease=false;if release then release(self) end end
                w.SetParent=function(self,p) parent(self,p);M:InputGeometry(edit,true) end
                if disabled then w.SetDisabled=function(self,value,...)
                    self.mrfDisabled=not not value;disabled(self,value,...);if value then edit:ClearFocus() end;M:InputFocus(edit,value)
                end end
                w.frame:HookScript("OnHide",function() edit:ClearFocus();M:InputFocus(edit,true) end)
                w.frame:HookScript("OnShow",function() M:InputGeometry(edit);M:InputFocus(edit) end)
                return w
            end,1)
        end
    end
    if not gui:GetWidgetVersion("MRFSection") then
        gui:RegisterWidgetType("MRFSection",function()
            local w=gui:Create("Label");w.type="MRFSection";local release=w.OnRelease;w.frame:EnableMouse(false)
            w.frame:HookScript("OnShow",function() local p=w.parent;M:AcquireSection(w,p and p.content and p.content:GetParent()) end)
            w.frame:HookScript("OnHide",function() M:ReleaseSection(w) end)
            w.OnRelease=function(self) M:ReleaseSection(self);if release then release(self) end end
            return w
        end,1)
    end
    return true
end
local function group(name,order,args)
    return {type="group",inline=true,name="|cffd7b56d"..name.."|r",order=order,width="full",args=args}
end
local function wrap(page,key,name,order,ids)
    local args={};for _,id in ipairs(ids) do args[id]=page.args[id];page.args[id]=nil end
    page.args[key]=group(name,order,args)
end
function M:DesignOptions(root)
    local p=root.args;root.childGroups="tree"
    wrap(root,"collection","Observation collection",1,{"intro","open","enabled"})
    wrap(root,"retention","Retained history",2,{"history","runHelp","endRun"})
    root.args.collection.inline=false
    root.args.retention.inline=false
    wrap(p.after,"output","Summary output",1,{"intro","report","channel","timing","results","empty","access"})
    wrap(p.after,"window","Review window",2,{"review"})
    wrap(p.dkp,"policy","Deduction policy",1,{"enabled","mode"})
    wrap(p.dkp,"limit","Per-encounter limit",2,{"cap"})
    wrap(p.dkp,"settlement","Settlement",3,{"warning"})
    p.dkp.args.settlement.args.apply={type="execute",order=0,name=function() return __m("Apply penalties") end,disabled=true,func=function() end,desc=function() return __m("GuildDKP penalty adapter is unavailable. No DKP deducted.") end}
    wrap(p.rules,"filter","Find rules",1,{"intro","search","scope"})
    for _,raid in pairs(p.rules.args) do if raid.type=="group" and not raid.inline then
        raid.childGroups="tree"
        for _,boss in pairs(raid.args) do if boss.type=="group" and not boss.inline then
            wrap(boss,"filter","Find rules",1,{"search","scope"})
            local rows={};for id,node in pairs(boss.args) do if id~="filter" then rows[id]=node;boss.args[id]=nil end end
            boss.args.observations=group(boss.name,2,rows)
        end end
    end end
    for _,page in pairs(p) do if page.type=="group" and not page.inline then page.childGroups="tree" end end
    local function help(page)
        wrap(page,"searchSection","Search help",1,{"search"})
        local texts={};for id,node in pairs(page.args) do if node.type~="group" then texts[id]=node;page.args[id]=nil end end
        page.args.reader=group(page==p.help and "Help" or page.name,2,texts)
    end
    for _,page in pairs(p.help.args) do if page.type=="group" and not page.inline then help(page) end end;help(p.help)
    local sources=p.sources.args;p.sources.args={producers=group("Local producers",1,sources)}
    p.appearance={type="group",name=function() return __m("Appearance / launcher") end,order=6.8,args={
        minimap=group("Minimap button",1,{
            visible={type="toggle",order=1,name=function() return __m("Show minimap button") end,get=function() return not (M.char.minimap and M.char.minimap.hide) end,set=function(_,v) M:SetMinimapVisible(v) end},
            note={type="description",order=2,width="full",name=function() return __m("Own 32 px round artwork. An active button dock owns its position; existing minimap position is retained.") end}}),
        mouse=group("Mouse actions",2,{
            left={type="description",order=1,width="full",name=function() return __m("Left click: Open Raid Fails") end},
            right={type="select",order=2,name=function() return __m("Right click") end,values=function() return {settings=M:Text("Settings","Beállítások"),open=__m("Open Raid Fails")} end,get=function() return M:LauncherRightAction() end,set=function(_,v) if v=="settings" or v=="open" then M.char.launcherRightAction=v end end},
            modifiers={type="description",order=3,width="full",name=function() return __m("Alt + Left: Settings\nShift + Left: Latest encounter summary\nMultiple modifiers and middle click have no action.") end}}),
        window=group("Window appearance",3,{
            note={type="description",order=1,width="full",name=function() return __m("Native ElvUI profile font and templates. Gold sections, blue selection and active text input. Existing window size and position are retained; fonts are not scaled down.") end}})
    }}
    local function mechanicID() return M.mechanicOptionSelection or 'Fail_Sindragosa_BlisteringCold' end
    local function locked() return M.db.current~=nil or InCombatLockdown() or not M:CanReview() end
    p.mechanicRoles={type='group',name=function() return __m('Mechanic roles') end,order=3.5,args={
        strategy=group('Tank strategy',1,{
            note={type='description',order=1,width='full',name=function() return __m('Expected tank hits and assigned soaks are context, not personal failures. Native assigned role plus source-specific threat identifies the active tank. Missing evidence stays Unknown. Changes apply to the next pull.') end},
            mechanic={type='select',order=2,width='double',name=function() return __m('Mechanic') end,values=function() local v={};for id,spec in pairs(M.mechanicRules) do local r=M.rules[id];if r and r.supported~=false and spec.kind~='PRIMARY' then v[id]=r.boss..' - '..r.en end end;return v end,get=function() return mechanicID() end,set=function(_,id) M.mechanicOptionSelection=id end},
            hold={type='toggle',order=3,width='full',name=function() return __m('Active tank may hold position') end,hidden=function() return M.mechanicRules[mechanicID()].kind~='HOLD' end,disabled=locked,get=function() return not M.db.mechanicOptions or M.db.mechanicOptions[mechanicID()]~=false end,set=function(_,v) M.db.mechanicOptions=M.db.mechanicOptions or {};M.db.mechanicOptions[mechanicID()]=v end},
        }),
        assigned=group('Assigned tank / soaker',2,{
            note={type='description',order=1,width='full',name=function() return __m('Select the characters assigned to this mechanic, including co-tanks or a non-tank Big Bang soaker. This is specific to the selected mechanic and expected NPC source, not a general tank exemption. No inspect requests are made. Clear assignments when the strategy changes.') end},
            players={type='multiselect',order=2,width='full',name=function() return __m('Assigned participants for next pull') end,values=function() return M:Roster() end,disabled=locked,get=function(_,guid) local a=M.db.mechanicAssignments;return a and a[mechanicID()] and a[mechanicID()][guid] or false end,set=function(_,guid,v) local ok,why=M:SetMechanicAssignment(mechanicID(),guid,v);if not ok then M:Print(why) end end},
            clear={type='execute',order=3,name=function() return __m('Clear selected mechanic assignments') end,disabled=locked,func=function() if not locked() and M.db.mechanicAssignments then M.db.mechanicAssignments[mechanicID()]=nil end end},
        }),
    }}
    p.raidModules={type='group',name=function() return __m('Raid modules') end,order=3.6,args={
        intro=group('Automatic loading',1,{note={type='description',order=1,width='full',name=function() return __m('Raid modules load automatically on instance entry or before the first encounter. Settings and retained history use the core catalog without loading every raid. Loaded modules remain in memory until reload; only the current encounter processes events. Install all module folders beside the core and restart the client after adding them.') end}})
    }}
    local order=2
    local moduleKeys={};for key in pairs(M.raidModules) do moduleKeys[#moduleKeys+1]=key end
    table.sort(moduleKeys,function(a,b) return M.raidModules[a].name<M.raidModules[b].name end)
    for _,key in ipairs(moduleKeys) do local id=key;local d=M.raidModules[key]
        p.raidModules.args[id]=group(d.name,order,{
            status={type='description',order=1,width='full',name=function() return d.addon..'\n'..M:RaidModuleStatus(id) end},
            load={type='execute',order=2,name=function() return __m('Load module now') end,disabled=function() return M.raidPacks[id]~=nil or M.db.current~=nil or InCombatLockdown() end,func=function() if M.db.current or InCombatLockdown() then return end;local ok,why=M:EnsureRaidPack(id);if not ok then M:Print(why) end end}
        });order=order+1
    end
    local widgets=self:DesignWidgets()
    local function decorate(node)
        if node.type=="group" and node.inline and node.name~="" and widgets then
            node.args.sectionBorder={type="description",name=" ",order=-100,width="full",dialogControl="MRFSection"}
        elseif widgets and node.type=="input" and not node.dialogControl and not node.control then node.dialogControl=node.multiline and "MRFMultiInput" or "MRFInput"
        elseif widgets and node.type=="range" and not node.dialogControl and not node.control then node.dialogControl="MRFRange" end
        for _,child in pairs(node.args or {}) do decorate(child) end
    end
    decorate(root);return root
end

function M:InstallOptions()
    local E=ElvUI and ElvUI[1];if not E then return end
    local function notify()
        local registry=E.Libs and E.Libs.AceConfigRegistry
        if registry then registry:NotifyChange("ElvUI") end
        M:Notify()
    end
    local function validAmount(_,s)
        local v=tonumber(s)
        return (v and v==math.floor(v) and v>=0 and v<=100) and true or "Enter a whole number from 0 to 100."
    end
    local function install()
        if not E.Options or not E.Options.args or E.Options.args.mortoizesRaidFails then return end
        local args={
            intro={type="description",order=1,name=function() return __m("Evidence-based review. DKP penalties are previews only; no DKP has been deducted.") end},
            open={type="execute",order=2,name=function() return __m("Open Raid Fails") end,func=function() M:ShowUI() end},
            enabled={type="toggle",order=3,name=function() return __m("Collect observations") end,get=function() return M.db.enabled end,set=function(_,v)
                M.db.enabled=v;if not v and M.db.current then M.db.current.coverage="collection_disabled";M:End("INTERRUPTED",GetTime()) end
            end},
            after={type="group",order=4.1,name=function() return __m("After encounter") end,args={
                intro={type="description",order=0,name=function() return __m("Default: report to Self after kills and wipes. Reports and the review panel are independent. Settings are captured at pull start; turning reporting off cancels queued output.") end},
                report={type="toggle",order=1,name=function() return __m("Print summary") end,get=function() return M.db.afterEncounter.report end,set=function(_,v) M.db.afterEncounter.report=v;if not v then M.reportQueue=nil end end},
                channel={type="select",order=2,name=function() return __m("Output") end,values={SELF="Self",RAID="Raid",PARTY="Party",SAY="Say"},get=function() return M.db.afterEncounter.channel end,set=function(_,v) M.db.afterEncounter.channel=v end},
                timing={type="select",order=3,name=function() return __m("Summary timing") end,values={AFTER_ENCOUNTER="After encounter",AFTER_REVIEW="After completed review"},get=function() return M.db.afterEncounter.timing end,set=function(_,v) M.db.afterEncounter.timing=v end},
                results={type="select",order=4,name=function() return __m("Process results") end,values={BOTH="Kills and wipes",KILL="Kills",WIPE="Wipes"},get=function() return M.db.afterEncounter.results end,set=function(_,v) M.db.afterEncounter.results=v end},
                review={type="toggle",order=5,name=function() return __m("Open review when needed") end,get=function() return M.db.autoReview end,set=function(_,v) M.db.autoReview=v;if not v then M.pendingReview=nil end end},
                empty={type="toggle",order=6,name=function() return __m("Report empty encounters") end,get=function() return M.db.afterEncounter.empty end,set=function(_,v) M.db.afterEncounter.empty=v end},
                access={type="description",order=7,name=function() return __m("RL and assistants can review local observations. Only the raid leader automatically reports publicly; assistants may report manually. Demo reports are Self only. Review completion is not a DKP deduction. No network review synchronization.") end}
            }},
            history={type="range",order=4,name=function() return __m("Retained raids (including active)") end,min=1,max=3,step=1,get=function() return M.db.maxRaids or 2 end,set=function(_,v) M:SetRaidRetention(v) end},
            runHelp={type="description",order=4.01,width="full",name=function() return __m("Each retained raid includes all its pulls. Reload resumes the same raid. Leaving the raid group closes it after 30 seconds; leaving the instance alone does not. End the current raid here to start a separate visit to the same instance. Legacy history without raid IDs is discarded on migration; settings remain.") end},
            endRun={type="execute",order=4.02,name=function() return __m("End current raid") end,disabled=function() return M.db.current~=nil or not (M.db.raidRuns and M.db.raidRuns.active) end,func=function() M:CloseRaidRun(GetTime(),"manual") end},
            dkp={type="group",order=5,name=function() return __m("DKP penalties") end,args={
                enabled={type="toggle",order=1,name=function() return __m("Enable deduction policy (preview)") end,get=function() return M.db.dkp.enabled end,set=function(_,v) M:SetDkpEnabled(v) end},
                mode={type="select",order=2,name=function() return __m("Future deduction mode") end,disabled=true,desc=function() return __m("Financial settlement is unavailable in this release. Existing policy preferences are retained.") end,values={REVIEW="RL review",AUTO="Automatic (unavailable)"},get=function() return M.db.dkp.mode end,set=function(_,v) M.db.dkp.mode=v end},
                cap={type="input",order=3,name=function() return __m("Maximum DKP deduction per player per encounter") end,desc=function() return __m("Combined cap for all included incidents. Default: 100. 0 means no deduction. Does not change individual rule amounts. Next pull only.") end,validate=validAmount,get=function() return tostring(M.db.dkp.cap) end,set=function(_,v) M:SetDkpCap(v);notify() end},
                warning={type="description",order=4,name=function() return __m("No banking adapter in this beta. Minor: 10; Medium: 25; Major: 50; Wipe-causing: 100. Selecting severity fills the amount; type any whole-number override from 0 to 100. A wipe does not automatically establish who caused it.") end}}},
            help={type="group",order=7,name=function() return __m("Help") end,childGroups="tree",args={}},
            rules={type="group",order=6,name=function() return __m("Rules") end,childGroups="tree",args={}}
        }
        local function helpSearch()
            return {type="input",order=1,name=function() return __m("Search help (English)") end,width="full",get=function() return M.helpSearch or "" end,set=function(_,v) M.helpSearch=v:lower();notify() end}
        end
        local function helpText(section)
            if not M.helpSearch or M.helpSearch=="" or (section.title.." "..section.body):lower():find(M.helpSearch,1,true) then return section.body end
            return "No matches in this chapter. Select Help to search all chapters, or clear Search help."
        end
        args.help.args.search=helpSearch()
        args.help.args.intro={type="description",order=2,width="full",fontSize="medium",name=function()
            if not M.helpSearch or M.helpSearch=="" then return M.helpSections[1].body.."\n\nSelect a chapter in the left tree. All interface text and help are English." end
            local matches={};for _,section in ipairs(M.helpSections) do if (section.title.." "..section.body):lower():find(M.helpSearch,1,true) then matches[#matches+1]=section.title.."\n"..section.body end end
            return #matches>0 and table.concat(matches,"\n\n") or "No matching help chapters. Clear Search help to show the guide."
        end}
        for n,section in ipairs(M.helpSections) do
            local chapter=section
            args.help.args["topic"..n]={type="group",order=10+n,name=chapter.title,args={search=helpSearch(),text={type="description",order=2,fontSize="medium",name=function() return helpText(chapter) end,width="full"}}}
        end
        M.ruleFilter=M.ruleFilter or "";M.ruleScope=M.ruleScope or "ALL"
        local ra=args.rules.args
        ra.intro={type="description",order=0,name=function() return __m("Select a raid and boss in the left tree. Only that boss is displayed. Observation = working detector, not validated personal blame. Catalog only = detector not ported; monitoring cannot be enabled. Changes apply to the next pull.") end}
        ra.search={type="input",order=1,name=function() return __m("Search rules") end,get=function() return M.ruleFilter end,set=function(_,v) M.ruleFilter=v:lower();notify() end}
        ra.scope={type="select",order=2,name=function() return __m("Show") end,values={ALL="All rules",READY="Working detectors",PENDING="Catalog only"},get=function() return M.ruleScope end,set=function(_,v) M.ruleScope=v;notify() end}
        args.sources={type="group",order=6.5,name=function() return __m("External addons") end,args={intro={type="description",order=0,name=function() return __m("Local producers registered in this session. Rule amounts and monitoring are under Rules > External addons. A producer report never approves a penalty.") end}}}
        for id,source in pairs(M.incidentSources or {}) do local key=id
            args.sources.args[key]={type="toggle",name=source.displayName,get=function() return M.db.externalSources[key]~=false end,set=function(_,v) M.db.externalSources[key]=v end}
        end
        local groups={}
        M.ruleOptionGroups={}
        local ids={};for id in pairs(M.rules) do ids[#ids+1]=id end
        table.sort(ids,function(a,b) return M.rules[a].en<M.rules[b].en end)
        for index,id in ipairs(ids) do
            local key=id;local r=M.rules[key];local pending=r.supported==false
            local raid,boss=M:RuleLocation(key)
            if not groups[raid] then
                groups[raid]={type="group",name=raid,childGroups="tree",args={}};ra[raid]=groups[raid]
            end
            local raidGroup=groups[raid]
            if not raidGroup.args[boss] then
                raidGroup.args[boss]={type="group",name=boss,args={}}
            end
            local ra=raidGroup.args[boss].args

            if not ra.search then
                ra.search={type="input",order=1,name=function() return __m("Search this boss") end,width="full",get=function() return M.ruleFilter end,set=function(_,v) M.ruleFilter=v:lower();notify() end}
                ra.scope={type="select",order=2,name=function() return __m("Show") end,values={ALL="All rules",READY="Working detectors",PENDING="Catalog only"},get=function() return M.ruleScope end,set=function(_,v) M.ruleScope=v;notify() end}
            end
            local function policy()
                M.db.rules[key]=M.db.rules[key] or {enabled=not pending,dkp=10,severity="MINOR"}
                local p=M.db.rules[key];p.severity=p.severity or "MINOR";return p
            end
            local function hidden()
                if M.ruleScope=="READY" and pending or M.ruleScope=="PENDING" and not pending then return true end
                return M.ruleFilter~="" and not (r.en.." "..r.boss.." "..key):lower():find(M.ruleFilter,1,true)
            end
            local leaf=ra
            ra={}
            leaf[key.."_row"]={type="group",inline=true,name="",order=10+index,width="full",args=ra,hidden=hidden}
            M.ruleOptionGroups[key]=ra
            local order=10
            ra[key.."_name"]={type="description",order=order,width=1.35,desc=r.observationSummary or r.unavailableReason or "Observed exposure; responsibility requires review.",name=r.en..(pending and " |cff888888[Catalog only]|r" or " |cff76b8e7[Observation]|r"),hidden=hidden}
            ra[key.."_enabled"]={type="toggle",order=order+1,width=0.5,name=function() return __m("Monitor") end,disabled=pending,hidden=hidden,get=function() return not pending and policy().enabled~=false end,set=function(_,v) policy().enabled=v end}
            ra[key.."_severity"]={type="select",order=order+2,width=0.65,name=function() return __m("Severity") end,hidden=hidden,values={MINOR="Minor",MEDIUM="Medium",MAJOR="Major",WIPE="Wipe-causing"},get=function() return policy().severity end,set=function(_,v) local p=policy();p.severity=v;p.dkp=M.severityAmounts[v];notify() end}
            ra[key.."_amount"]={type="input",order=order+3,width=0.4,name=function() return __m("Deduct DKP") end,hidden=hidden,validate=validAmount,get=function() return tostring(policy().dkp) end,set=function(_,v) policy().dkp=tonumber(v);notify() end}
        end
        E.Options.args.mortoizesRaidFails=M:DesignOptions({type="group",name=M.title,order=110,args=args})
    end
    if not self.pluginRegistered then
        local plugin=LibStub and LibStub("LibElvUIPlugin-1.0",true)
        if plugin then plugin:RegisterPlugin("Mortoizes_RaidFails",install);self.pluginRegistered=true end
    end
    install()
end

function M:RebuildOptions()
    local E=ElvUI and ElvUI[1]
    if self.db and E and E.Options and E.Options.args then
        E.Options.args.mortoizesRaidFails=nil;self:InstallOptions()
        if E.Libs and E.Libs.AceConfigRegistry then E.Libs.AceConfigRegistry:NotifyChange("ElvUI") end
    end
end
