-- Route only this addon's ElvUI pages through the optional owned adapter.
local function MortoizeSelectGroup(dialog, app, ...)
 local engine = ElvUI and ElvUI[1]
 if app == 'ElvUI' and engine and engine.Mortoize and type(engine.Mortoize.SelectOptionsPath) == 'function' and type(engine.MortoizeOpenOptions) == 'function' then
  return engine:MortoizeOpenOptions({...})
 end
 return dialog:SelectGroup(app, ...)
end
-- End owned options route adapter.
local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
if not GRM335 or not GRM335.Enabled then return end

local E, G = ElvUI[1], GRM335
local Module = E:NewModule("GuildRosterManager")
local B = {}

E.GRMReader = {
    GetMain = function(_,...) return B:GetMain(...) end,
    GetProfessions = function(_,...) return B:GetProfessions(...) end,
}

function B:LiveGuild()
    if not G.Store.IsLiveGuild() then return end
    return G.Store.GetGuild()
end

function B:Member(name, realm)
    if type(name) ~= "string" or name == "" then return end
    local guild = self:LiveGuild()
    if not guild then return end
    local short, suffix = name:match("^([^%-]+)%-(.+)$")
    local key = G.Util.CharacterKey(short or name, suffix or realm or guild.realm)
    local record = guild.roster[key]
    if record and record.status == "member" then return record, key, guild end
end

function B:MainForKey(guild,key)
    -- Only public main-link fields. Do not copy a person record (which can
    -- include protected notes and warnings), or expose it to consumers.
    local link = guild.links and guild.links[key]
    local person = link and not link.d and guild.persons and guild.persons[link.v]
    local main = person and G.Store.GetField(person,"main")
    local record = main and guild.roster[main]
    if record and record.status == "member" then
        if main ~= key then return record.name, true end
        local revision = link.r
        if revision and revision.n ~= "bootstrap" then return nil, true end
    end
    if G.Store.GetLinkSuppression(key) then return nil, true end
    -- Unconfirmed note evidence is display-only. Never read cached Officer
    -- Note evidence after the native read permission has been lost.
    local notes = G.Roster.noteSuggestions
    local current = key
    for _ = 1, 8 do
        local suggestion = notes and notes[current]
        if not suggestion or not suggestion.resolved or suggestion.conflict or
            (suggestion.source ~= "public" and (suggestion.source ~= "officer" or not G.Roster.CanViewOfficerNotes())) then
            local target = current ~= key and guild.roster[current]
            if target and target.status == "member" then return target.name, true, "note", current end
            return nil, false
        end
        local nextKey = suggestion.mainKey
        if not nextKey or nextKey == key or nextKey == current or G.Store.GetLinkSuppression(current) then return nil, true end
        current = nextKey
    end
    return nil, true
end

function G.GetVisibleNoteMain(guild, key)
    local _, _, source, mainKey = B:MainForKey(guild, key)
    if source == "note" then return mainKey end
end

function B:GetMain(name,realm)
    local record,key,guild = self:Member(name,realm)
    if record then return self:MainForKey(guild,key) end
end

function B:GetProfessions(name,realm)
    local record,key = self:Member(name,realm)
    if record and G.Profile and G.Profile.GetProfessionText then
        return G.Profile.GetProfessionText(key)
    end
end

function G.GetGearLensScore(key)
    local score, state = E.InspectData:GetMetric(key, "GearLensScore")
    if score and (not E.GearLens or score.version == E.GearLens.characterFormulaVersion) then
        return score, state
    end
end

local skillIDs = {
    Alchemy = 171, Blacksmithing = 164, Enchanting = 333, Engineering = 202,
    Herbalism = 182, Inscription = 773, Jewelcrafting = 755, Leatherworking = 165,
    Mining = 186, Skinning = 393, Tailoring = 197,
}

local function publishOwnProfessions()
    if not GetNumSkillLines or not GetSkillLineInfo then return end
    local inspect = E.InspectData
    local ranks = {}
    for index = 1, GetNumSkillLines() do
        local name, header, _, rank = GetSkillLineInfo(index)
        local skill = skillIDs[name]
        if skill and not header and type(rank) == "number" and rank > 0 and rank <= 450 then
            ranks[skill] = rank
        end
    end
    if not next(ranks) then return end
    local previous = inspect:GetProfessions("player") or {}
    for skill, rank in pairs(ranks) do
        if previous[skill] ~= rank then
            inspect:SetProfessions("player", ranks, "GRM")
            return
        end
    end
    for skill in pairs(previous) do
        if not ranks[skill] then
            inspect:SetProfessions("player", ranks, "GRM")
            return
        end
    end
end

local function captureOption(key, name, order)
    return {
        type = "toggle", name = name, order = order,
        get = function() return G.Store.GetSettings()[key] end,
        set = function(_, value)
            G.Store.GetSettings()[key] = value
            if key=="syncEnabled" and value and G.GuildProfiles then
                G.GuildProfiles.discoveredScope=nil;G.GuildProfiles.lastDiscovery=nil;G.GuildProfiles:SchedulePublish(1)
            end
        end,
    }
end

local function insertOptions()
    if not E.Options or not E.Options.args then return end
    local args = E.Options.args
    local P, S = G.Permissions, G.Store
    local function editorOnly() return not P.IsEditor() end
    local function execute(name, order, action, restricted)
        return {type="execute", name=name, order=order, func=action,
            disabled=restricted and editorOnly or nil}
    end
    local function savePolicy(update)
        if editorOnly() then return end
        local policy = G.Util.DeepCopy(P.Policy() or P.DefaultPolicy())
        update(policy)
        local ok, err = P.Save(policy)
        if not ok then G.Error(err) end
    end
    local function ranks()
        local values = {}
        for index, label in pairs(P.ranks) do values[tonumber(index)] = label end
        return values
    end
    local function noteOption(key, name, order, pause)
        local option = captureOption(key, name, order)
        option.disabled = editorOnly
        local set = option.set
        option.set = function(info, value)
            if editorOnly() then return end
            set(info, value)
            local guild = S.GetGuild()
            if value and guild and pause then guild[pause] = nil end
        end
        if pause then
            local get = option.get
            option.get = function()
                local guild = S.GetGuild()
                return get() and not (guild and guild[pause])
            end
        end
        return option
    end
    local setup = {
        access = {type="description", order=1, name=function()
            return P.IsEditor() and "Guildbeállítások szerkesztése" or "Olvasói hozzáférés"
        end},
        protected = {type="select", name=function() return __m("Védett adatok olvasása ettől a rangtól") end,
            order=2, values=ranks, disabled=editorOnly,
            get=function() return (P.Policy() or P.DefaultPolicy()).protectedThreshold end,
            set=function(_, value) savePolicy(function(p) p.protectedThreshold=value end) end},
        inactivity = {type="range", name=function() return __m("Inaktivitási küszöb (hónap)") end, order=3,
            min=1, max=24, step=1, disabled=editorOnly,
            get=function() return (P.Policy() or P.DefaultPolicy()).inactivityMonths end,
            set=function(_, value) savePolicy(function(p) p.inactivityMonths=value end) end},
        external = {type="toggle", name=function() return __m("Külső whisper kérelmek") end, order=4, disabled=editorOnly,
            get=function() return (P.Policy() or P.DefaultPolicy()).allowExternalRequests end,
            set=function(_, value) savePolicy(function(p) p.allowExternalRequests=value end) end},
        automation = {type="toggle", name=function() return __m("Automatikus alt-rangigazítás ezen a karakteren") end,
            order=5, disabled=editorOnly, get=G.GuildStructure.IsAutomationEnabled,
            set=function(_, value) if not editorOnly() then G.GuildStructure.SetAutomationEnabled(value) end end},
        reconcile = execute(__m("Rangok egyeztetése"), 6, function()
            local _, err = G.GuildStructure.Reconcile("manual")
            if err then G.Error(err) end
        end, true),
    }
    local mapping = {}
    for index=0,9 do
        local rank = index
        local key = tostring(rank)
        mapping["rank"..key] = {type="select", order=rank+1,
            name=function() return P.ranks[key] or key end,
            hidden=function() return not P.ranks[key] end, disabled=editorOnly,
            values=function() local v=ranks(); v[-1]="Nem lehet main"; return v end,
            get=function() return ((P.Policy() or P.DefaultPolicy()).rankMappings or {})[key] or -1 end,
            set=function(_, value)
                savePolicy(function(p) p.rankMappings[key] = value >= 0 and value or nil end)
            end}
    end
    args.grm = {type="group", name=G.DisplayName, args={
        open=execute(__m("Roster megnyitása"), 1, G.UI.Show),
        general={type="group", name=function() return __m("Általános") end, order=2, args={
            sync=captureOption("syncEnabled",__m("Guildszinkron"),1),
            auto=captureOption("autoSync",__m("Automatikus szinkron"),2),
            officerSearch=captureOption("includeOfficerNotesInSearch",__m("Keresés Officer Note-ban"),3),
            noteLinks=noteOption("autoLinkFromNotes","Automatikus összekötés Guild Note alapján",4),
            minimap={type="toggle", name=function() return __m("Minimap gomb") end, order=5,
                get=function() return G.Launcher:IsEnabled() end,
                set=function(_, value) G.Launcher:SetEnabled(value) end},
            syncNow=execute(__m("Szinkronizálás most"),9,function() G.Sync.SyncAll(false) end),
            debug=captureOption("debug",__m("Hibakeresési üzenetek"),6),
            armory={type="input", name=function() return __m("Armory URL-sablon") end, order=7, width="full",
                get=G.Profile.GetArmoryTemplate, set=function(_,value)
                    local ok,err=G.Profile.SetArmoryTemplate(value)
                    if not ok then G.Error(err) end
                end},
            resetArmory=execute(__m("Alap Armory URL visszaállítása"),8,G.Profile.ResetArmoryTemplate),
        }},
        setup={type="group", name=function() return __m("Guildbeállítások") end, order=3, args=setup},
        mapping={type="group", name=function() return __m("Main -> Alt rangok") end, order=4, args=mapping},
        notes={type="group", name=function() return __m("Note-kezelés") end, order=5, args={
            writes={type="toggle", name=function() return __m("Guildmódosítások engedélyezése") end, order=0, disabled=editorOnly,
                desc=function() return __m("Engedélyezi a note-írást, a rangmódosítást és a tageltávolítást a natív jogosultságok szerint.") end,
                get=S.GuildWritesEnabled,
                set=function(_, value)
                    if not editorOnly() then S.GetSettings().guildWritesEnabled = value == true end
                end},
            officerLinks=noteOption("autoLinkFromOfficerNotes","Officer Note-kapcsolatok automatikus megosztása",8),
            public=noteOption("profileAutoUpdatePublicNote","Automatikus Guild Note",1,"localAutoPublicPaused"),
            officer=noteOption("profileAutoUpdateAltOfficerNote","Automatikus Alt Officer Note",2,"localAutoOfficerPaused"),
            overwrite=noteOption("profileOverwriteUnmanagedNotes","Nem kezelt note-ok felülírása",3),
            backups=execute(__m("Note-mentések"),4,function() G.ExtensionUI.OpenBackups() end,true),
            snapshot=execute(__m("Note-pillanatkép készítése"),5,function()
                local result,err=G.NoteBackup.Create("Manual snapshot",true,false)
                if not result then G.Error(err) end
            end,true),
            bulk=execute(__m("Generált note-ok áttekintése"),6,function() GRM335_Runtime.ToggleBulkFrame() end,true),
            apply=execute(__m("Érvényes note-kapcsolatok alkalmazása"),7,function() G.Roster.ApplyNoteSuggestions(true) end,true),
        }},
        maintenance={type="group",name=function() return __m("Karbantartás") end,order=6,args={
            rescan=execute(__m("Guildlista frissítése"),1,function() G.Roster.RequestScan(0.05) end),
            clear=execute(__m("Ütközésnapló ürítése"),2,function() S.ClearConflicts(); G.UI.RefreshAll() end),
            reset=execute(__m("Rosterablak helyzetének visszaállítása"),3,G.UI.ResetWindowPosition),
        }},
    }}
    args.grm.args.help = G.BuildHelpOptions()
    args.grm.childGroups="tree"
    args.grm.args.overview={type="group",name=function()return __m("Overview")end,order=0,args={open=args.grm.args.open}}
    args.grm.args.open=nil
    args.grm.args.personal = G.BuildPersonalOptions()
    G.Style:StyleInputOptions(args.grm)
    G.LocalizeOptions(E.Options.args.grm)
    E.InspectData:InsertOptions()
    args.inspectData.args.grmProfiles = {type="group", name=function() return __m("GRM profilok rögzítése") end,
        order=20, inline=false, childGroups="tree", args={
            capture=captureOption("profileCaptureEnabled",__m("Profilok rögzítése"),1),
            target=captureOption("profileCaptureTarget",__m("Célpont profiljának rögzítése"),2),
            mouseover=captureOption("profileCaptureMouseover",__m("Egér alatti karakter profiljának rögzítése"),3),
        }}
    G.LocalizeOptions(args.inspectData.args.grmProfiles)
end

function G.OpenOptions(page)
    local dialog=E.Libs and E.Libs.AceConfigDialog
    if dialog and dialog.OpenFrames and dialog.OpenFrames.ElvUI then
        local nodes={"grm"};for node in tostring(page or ""):gmatch("[^,]+") do nodes[#nodes+1]=node end
        MortoizeSelectGroup(dialog, "ElvUI",unpack(nodes));return
    end
    E:MortoizeOpenOptions(page and ("grm,"..page) or "grm")
end

function Module:Initialize()
    G.Initialize()
    E.InspectData:RegisterCallback(self, function(_, event, guid)
        if event=="REPORTED" and G.RosterProfiles then G.RosterProfiles.Invalidate() end
        if (event == "METRIC" or event == "PROFESSIONS" or event == "UPDATE" or event=="REPORTED") and G.UI and G.UI.ScheduleRefresh then
            G.UI.ScheduleRefresh("ROSTER")
        end
        if (event=="UPDATE" or event=="METRIC" or event=="PROFESSIONS") and not E.InspectData.preparingMetrics then
            G.Profile.OnSharedObservation(guid)
        end
        if event == "UPDATE" and guid and G.Profile.pendingInspect
            and G.Profile.pendingInspect.guid == guid then
            G.Profile.OnInspectTalentReady(guid)
        end
    end)
    local skills = CreateFrame("Frame")
    skills:RegisterEvent("PLAYER_ENTERING_WORLD")
    skills:RegisterEvent("SKILL_LINES_CHANGED")
    skills:RegisterEvent("PLAYER_GUILD_UPDATE")
    skills:SetScript("OnEvent", publishOwnProfessions)
    local plugin = LibStub and LibStub("LibElvUIPlugin-1.0", true)
    if plugin then plugin:RegisterPlugin("ElvUI_GRM", insertOptions) end
    SLASH_ELVUIGRM1 = "/egrm"
    SlashCmdList.ELVUIGRM = function() G.UI.Toggle() end
end

E:RegisterModule(Module:GetName(), function() Module:Initialize() end)
