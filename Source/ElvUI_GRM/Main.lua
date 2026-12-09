if not GRM335 or not GRM335.Enabled then return end

local Util = GRM335.Util
local Store = GRM335.Store
local Roster = GRM335.Roster
local External = GRM335.External
local Profile = GRM335.Profile
local Tooltip = GRM335.Tooltip
local Sync = GRM335.Sync
local UI = GRM335.UI

local initialized = false
local syncInitialized = false
local eventFrame = CreateFrame("Frame", "GRM335EventFrame")

local function initialize()
    if initialized then return end
    Store.Initialize()
    GRM335.Permissions.Initialize()
    if GRM335.GuildStructure and GRM335.GuildStructure.Initialize then GRM335.GuildStructure.Initialize() end
    GRM335.Membership.Initialize()
    GRM335.DataView.Initialize()
    GRM335.Requests.Initialize()
    if External and External.Initialize then External.Initialize() end
    if Profile and Profile.Initialize then Profile.Initialize() end
    if Tooltip and Tooltip.Initialize then Tooltip.Initialize() end
    if not syncInitialized then Sync.Initialize(); syncInitialized = true end
    if UI.InitializeLightweight then UI.InitializeLightweight() end
    initialized = true
    GRM335.State.loggedIn = IsLoggedIn and IsLoggedIn() or false
end

GRM335.Initialize = initialize

local function showHelp()
    GRM335.Print("commands:")
    GRM335.Print("  /grm help | requests | setup | backups | rules")
    GRM335.Print("  /grm                    open/close")
    GRM335.Print("  /grm scan               refresh the guild roster")
    GRM335.Print("  /grm sync [member]     exchange current data")
    GRM335.Print("  /grm fullsync [member] force complete snapshots")
    GRM335.Print("  /grm link <alt> <main>  link an alt to a person")
    GRM335.Print("  /grm main <character>   make the character main of its group")
    GRM335.Print("  /grm warn <character> <1-3> <category> <reason>")
    GRM335.Print("  /grm export             open JSON export/import")
    GRM335.Print("  /grm status             print database and sync status")
    GRM335.Print("  /grm perf               print lightweight performance diagnostics")
    GRM335.Print("  /grm notes              list detected guild-note main/alt relationships")
    GRM335.Print("  /grm capture [unit]     capture player/target/mouseover GearScore profile")
    GRM335.Print("  /grm guilds             browse saved guilds or purge selected local data")
    GRM335.Print("  /grm confirmgear        confirm your equipped set after a talent switch")
    GRM335.Print("  /grm writenote <char>   queue the generated Guild Note")
    GRM335.Print("  /grm altnotes [char]    update mapped alt Officer Note(s)")
    GRM335.Print("  /grm external           open verified external-character manager")
end

local function printStatus()
    local stats = Store.GetStatistics()
    local sync = Sync.GetStatus(true)
    GRM335.Print("v" .. GRM335.Version .. " | client " .. GRM335.Runtime.version .. " build " .. tostring(GRM335.Runtime.build))
    GRM335.Print("guild=" .. tostring(GRM335.State.guildName or "none") .. " | node=" .. tostring(sync.nodeId) .. " | digest=" .. tostring(sync.digest))
    GRM335.Print(tostring(stats.persons) .. " people, " .. tostring(stats.characters) .. " characters, " .. tostring(stats.activeWarnings) .. " active warnings, " .. tostring(stats.conflicts) .. " conflicts")
    GRM335.Print("sync queue=" .. tostring(sync.queue) .. ", peers=" .. tostring(sync.peers) .. ", sent/received docs=" .. tostring(sync.stats.documentsSent) .. "/" .. tostring(sync.stats.documentsReceived))
end


local function printPerformance()
    local metrics = Roster.GetMetrics()
    local sync = Sync.GetStatus(false)
    local memory = collectgarbage and collectgarbage("count") or 0
    GRM335.Print("performance: " .. tostring(metrics.scans) .. " roster scan(s), last "
        .. string.format("%.1f", tonumber(metrics.lastDurationMs) or 0) .. " ms, "
        .. tostring(metrics.incompleteScans) .. " incomplete, " .. tostring(metrics.serverRequests) .. " server request(s), "
        .. tostring(metrics.coalescedEvents or 0) .. " background roster event(s) coalesced into "
        .. tostring(metrics.deferredScans or 0) .. " deferred scan(s), "
        .. tostring(metrics.structuralEvents or 0) .. " immediate membership event(s), "
        .. tostring(metrics.watchdogRequests or 0) .. " watchdog refresh(es), "
        .. tostring(metrics.automaticOfficerLinks or 0) .. " Officer Note link(s) applied")
    GRM335.Print("performance: sync queue " .. tostring(sync.queue) .. ", incoming " .. tostring(sync.incoming)
        .. ", outgoing " .. tostring(sync.outgoing) .. ", addon memory " .. string.format("%.0f", tonumber(memory) or 0) .. " KiB")
    GRM335.Print("performance: full UI " .. (UI.frames and UI.frames.main and "created" or "not created")
        .. ", visible " .. (UI.frames and UI.frames.main and UI.frames.main:IsShown() and "yes" or "no")
        .. ", build " .. string.format("%.1f", tonumber(UI.metrics and UI.metrics.buildMs) or 0) .. " ms"
        .. ", roster renders " .. tostring(UI.metrics and UI.metrics.rosterRefreshes or 0)
        .. ", last " .. string.format("%.1f", tonumber(UI.metrics and UI.metrics.lastRosterRefreshMs) or 0) .. " ms"
        .. ", hidden refreshes skipped " .. tostring(UI.metrics and UI.metrics.hiddenRefreshesSkipped or 0))
    if Profile and Profile.GetMetrics then
        local profile = Profile.GetMetrics()
        GRM335.Print("performance: profile captures " .. tostring(profile.captureSuccess or 0)
            .. "/" .. tostring(profile.captureAttempts or 0)
            .. ", throttled " .. tostring(profile.captureSkipped or 0)
            .. ", inspect requests " .. tostring(profile.inspectRequests or 0)
            .. ", queued note writes " .. tostring(profile.writeQueue or 0)
            .. ", public/officer writes " .. tostring(profile.publicNoteWrites or 0)
            .. "/" .. tostring(profile.officerNoteWrites or 0))
    end
end

local function printNoteSuggestions()
    local guild = Store.GetGuild()
    local entries = {}
    for characterKey, suggestion in pairs(Roster.noteSuggestions or {}) do
        local record = guild and guild.roster[characterKey]
        entries[#entries + 1] = {
            name = record and record.name or Util.ShortName(characterKey),
            suggestion = suggestion,
        }
    end
    table.sort(entries, function(left, right) return string.lower(left.name) < string.lower(right.name) end)
    local summary = Roster.GetSuggestionSummary()
    GRM335.Print("guild-note relationships: " .. tostring(summary.total) .. " detected, "
        .. tostring(summary.resolved) .. " resolvable, " .. tostring(summary.autoApplicable) .. " safe to auto-apply")
    for index = 1, math.min(#entries, 30) do
        local entry = entries[index]
        local suggestion = entry.suggestion
        GRM335.Print("  " .. entry.name .. " -> " .. tostring(suggestion.mainName or "?")
            .. " [" .. tostring(suggestion.source or "?") .. ", " .. tostring(suggestion.format or "?")
            .. ", " .. tostring(suggestion.confidence or 0) .. "%, raw='" .. tostring(suggestion.raw or "") .. "']")
    end
    if #entries > 30 then GRM335.Print("  ... " .. tostring(#entries - 30) .. " more; use the Roster / Characters tab") end
end

local function resolvePersonByCharacter(name)
    local key = Roster.ResolveCharacterKey(name)
    if not key then return nil, nil, "character not found in current or saved guild roster" end
    local personId = Store.GetPersonIdForCharacter(key)
    if not personId then return nil, nil, "character has no person record" end
    return personId, key, nil
end

local function slashCommand(message)
    initialize()
    local command, arguments = string.match(Util.Trim(message), "^(%S*)%s*(.-)$")
    command = string.lower(command or "")
    arguments = Util.Trim(arguments)

    if command == "" or command == "show" or command == "toggle" then UI.Toggle(); return end
    if command == "hide" then UI.Hide(); return end
    if command == "help" or command == "?" then GRM335.OpenHelp(); return end
    if command == "personal" then UI.Show();UI.ShowTab("PERSONAL");return end
    if command == "search" or command == "find" then GRM335.SearchPersonal(arguments);return end
    if command == "reports" then UI.Show();UI.ShowTab("ROSTER");return end
    if command == "profession" then GRM335.GuildProfiles:OpenLinkWindow();return end
    if command == "rules" or command == "macro" or command == "tool" or command == "promote" or command == "demote" or command == "kick" then UI.Show(); UI.ShowTab("RULES"); return end
    if command == "requests" then UI.Show(); UI.ShowTab("REQUESTS"); return end
    if command == "permissions" or command == "setup" then GRM335.OpenOptions("setup"); return end
    if command == "guilds" then GRM335.GuildContext.Open();return end
    if command == "confirmgear" then
        local ok,err=GRM335.ObservationGate.ConfirmPlayerGear()
        if ok then GRM335.Print(err) else GRM335.Error(err) end
        return
    end
    if command == "backups" then
        local extension = GRM335.ExtensionUI
        local ok, err = extension and extension.OpenBackups and extension.OpenBackups()
        if not ok then GRM335.Error(err or "note backup window is unavailable") end
        return
    end
    if command == "commands" then showHelp(); return end
    if command == "scan" or command == "refresh" then Roster.RequestScan(0.05); GRM335.Print("guild roster refresh requested"); return end
    if command == "status" or command == "debug" then printStatus(); return end
    if command == "perf" or command == "performance" then printPerformance(); return end
    if command == "notes" or command == "suggestions" then printNoteSuggestions(); return end
    if command == "capture" then
        local unit = string.lower(arguments ~= "" and arguments or "target")
        if unit == "self" then unit = "player" end
        if unit ~= "player" and unit ~= "target" and unit ~= "mouseover" then
            GRM335.Error("usage: /grm capture [player|target|mouseover]")
            return
        end
        local key, err, profile = Profile.CaptureUnit(unit, { manual = true })
        if key then
            local record = Roster.GetRecord(key)
            GRM335.Print(tostring(record and record.name or Util.ShortName(key)).." | "..tostring(err or "Observation requested"))
        else
            GRM335.Error(err)
        end
        return
    end
    if command == "writenote" then
        if arguments == "" then GRM335.Error("usage: /grm writenote <character>"); return end
        local ok, err = Profile.QueueExplicitPublicNote(arguments)
        if ok then GRM335.Print("Guild Note update queued for " .. arguments) else GRM335.Error(err) end
        return
    end
    if command == "altnotes" then
        if arguments ~= "" then
            local personId, _, err = resolvePersonByCharacter(arguments)
            if not personId then GRM335.Error(err); return end
            local count
            count, err = Profile.QueuePersonAltNotes(personId, true, true)
            if err then GRM335.Error(err) else GRM335.Print(tostring(count) .. " mapped alt Officer Note update(s) queued") end
        else
            local count, err = Profile.QueueAllMappedAltNotes(true, true)
            if err then GRM335.Error(err) else GRM335.Print(tostring(count) .. " mapped alt Officer Note update(s) queued") end
        end
        return
    end
    if command == "external" then
        UI.Show()
        if UI.OpenExternalDialog then UI.OpenExternalDialog()
        else GRM335.Error("external-character manager is unavailable") end
        return
    end
    if command == "export" then UI.Show(); UI.ShowTab("EXPORT"); UI.GenerateExport(); return end
    if command == "sync" then
        if arguments ~= "" then
            local ok, err = Sync.SyncTarget(arguments, false)
            if ok then GRM335.Print("sync started with " .. arguments) else GRM335.Error(err) end
        else
            local count, err = Sync.SyncAll(false)
            if err then GRM335.Error(err) else GRM335.Print("hello sent to " .. tostring(count) .. " guild peer(s)") end
        end
        return
    end
    if command == "fullsync" then
        if arguments ~= "" then
            local ok, err = Sync.SyncTarget(arguments, true)
            if ok then GRM335.Print("full sync queued for " .. arguments) else GRM335.Error(err) end
        else
            local count, err = Sync.SyncAll(true)
            if err then GRM335.Error(err) else GRM335.Print("full sync queued for " .. tostring(count) .. " guild peer(s)") end
        end
        return
    end
    if command == "link" then
        local character, target = string.match(arguments, "^(%S+)%s+(%S+)$")
        if not character or not target then GRM335.Error("usage: /grm link <alt> <main>"); return end
        if not Roster.CanEdit() then GRM335.Error("your rank is read-only"); return end
        local operation, err = Store.LinkCharacter(character, target)
        if operation then GRM335.Print(character .. " linked to " .. target) else GRM335.Error(err) end
        return
    end
    if command == "main" then
        if arguments == "" then GRM335.Error("usage: /grm main <character>"); return end
        if not Roster.CanEdit() then GRM335.Error("your rank is read-only"); return end
        local personId, key, err = resolvePersonByCharacter(arguments)
        if not personId then GRM335.Error(err); return end
        local operation
        operation, err = Store.SetMain(personId, key)
        if operation then GRM335.Print(arguments .. " is now the main of its group") else GRM335.Error(err) end
        return
    end
    if command == "warn" then
        local character, severity, category, reason = string.match(arguments, "^(%S+)%s+(%d)%s+(%S+)%s+(.+)$")
        if not character then GRM335.Error("usage: /grm warn <character> <1-3> <category> <reason>"); return end
        if not Roster.CanEdit() then GRM335.Error("your rank is read-only"); return end
        local personId, _, err = resolvePersonByCharacter(character)
        if not personId then GRM335.Error(err); return end
        local operation
        operation, err = Store.AddWarning(personId, tonumber(severity), category, reason)
        if operation then GRM335.Print("warning added to " .. Store.GetDisplayName(personId)) else GRM335.Error(err) end
        return
    end
    showHelp()
end

SLASH_GRM3351 = "/grm"
SLASH_GRM3352 = "/grm335"
SlashCmdList.GRM335 = slashCommand

GRM335_API = {
    GetVersion = function() return GRM335.Version end,
    GetRuntime = function() return Util.DeepCopy(GRM335.Runtime) end,
    GetGuildKey = function() return GRM335.State.guildKey end,
    GetPersonIdForCharacter = Store.GetPersonIdForCharacter,
    GetCharacterIdentity = Store.GetCharacterIdentity,
    GetPerson = function(personId) return Util.DeepCopy(Store.GetPerson(personId)) end,
    GetPersonDetails = function(personId) return Util.DeepCopy(Roster.GetPersonDetails(personId)) end,
    GetWarnings = function(personId, includeResolved) return Store.GetWarnings(personId, includeResolved) end,
    LinkCharacter = Store.LinkCharacter,
    SetMain = Store.SetMain,
    AddWarning = Store.AddWarning,
    ResolveWarning = Store.ResolveWarning,
    CaptureProfile = Profile.CaptureUnit,
    GetProfile = function(character) return Util.DeepCopy(Profile.GetProfile(character)) end,
    ParseGearScoreFromNote = Profile.ParseGearScoreFromNote,
    GetRosterGearScore = Profile.GetRosterGearScore,
    SetGearScoreOverride = Profile.SetGearScoreOverride,
    SetOffGearScoreOverride = Profile.SetOffGearScoreOverride,
    SetBuild1GearScore = Profile.SetBuild1GearScore,
    SetBuild2GearScore = Profile.SetBuild2GearScore,
    GetBuild1GearScore = Profile.GetBuild1GearScore,
    GetBuild2GearScore = Profile.GetBuild2GearScore,
    SetSpecOverride = Profile.SetSpecOverride,
    SetOffSpecOverride = Profile.SetOffSpecOverride,
    SetBuild1Spec = Profile.SetBuild1Spec,
    SetBuild2Spec = Profile.SetBuild2Spec,
    GetEffectiveBuild1Spec = Profile.GetEffectiveBuild1Spec,
    GetEffectiveBuild2Spec = Profile.GetEffectiveBuild2Spec,
    GetOffGearScore = Profile.GetOffGearScore,
    GetEffectiveOffSpec = Profile.GetEffectiveOffSpec,
    SetProfessionFields = Profile.SetProfessionFields,
    BuildPublicNote = Profile.BuildPublicNote,
    QueuePublicNote = Profile.QueuePublicNote,
    QueueOfficerAltNote = Profile.QueueOfficerAltNote,
    VerifyExternalUnit = External and External.VerifyUnit or nil,
    VerifyExternalWho = External and External.BeginWhoVerification or nil,
    AddExternalCharacter = External and External.AddVerified or nil,
    RemoveExternalCharacter = External and External.Remove or nil,
    GetExternalCharacter = External and External.GetMetadata or nil,
    ExportJson = Store.ExportJson,
    ExportJsonParts = Store.ExportJsonParts,
    ImportJson = Store.ImportJson,
    SyncAll = Sync.SyncAll,
    Open = UI.Show,
}

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_GUILD_UPDATE")
eventFrame:RegisterEvent("GUILD_ROSTER_UPDATE")
eventFrame:RegisterEvent("CHAT_MSG_ADDON")
eventFrame:RegisterEvent("CHAT_MSG_WHISPER")
eventFrame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
eventFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
eventFrame:RegisterEvent("PARTY_MEMBERS_CHANGED")
eventFrame:RegisterEvent("RAID_ROSTER_UPDATE")

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local addonName = ...
        if addonName == "ElvUI_GRM" then
            GRM335.State.addonLoaded = true
        elseif addonName == "Blizzard_GuildUI" then
            UI.TryAttachGuildButton()
        end
    elseif event == "PLAYER_LOGIN" then
        initialize()
        GRM335.State.loggedIn = true
        if Roster.StartMonitoring then Roster.StartMonitoring() else Roster.RequestScan(0.05) end
        Util.After(3, UI.TryAttachGuildButton)
        GRM335.Print("loaded. Type /grm to open.")
    elseif event == "PLAYER_ENTERING_WORLD" then
        initialize()
        if Roster.NotifyGuildContextChanged then
            Roster.NotifyGuildContextChanged("entering-world")
        else
            Store.RefreshGuildContext()
            Roster.RequestScan(0.2)
        end
    elseif event == "PLAYER_GUILD_UPDATE" then
        initialize()
        if Roster.NotifyGuildContextChanged then
            Roster.NotifyGuildContextChanged("player-guild-update")
        else
            Store.RefreshGuildContext()
            Roster.RequestScan(0.2)
        end
    elseif event == "GUILD_ROSTER_UPDATE" then
        initialize()
        Roster.OnRosterUpdate()
    elseif event == "CHAT_MSG_WHISPER" then
        initialize()
        if not GRM335.WhisperProvider then GRM335.Requests.OnWhisper(...) end
    elseif event == "CHAT_MSG_ADDON" then
        initialize()
        Sync.OnAddonMessage(...)
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        initialize()
        if Profile and Profile.OnMouseoverChanged then Profile.OnMouseoverChanged() end
    elseif event == "PLAYER_TARGET_CHANGED" then
        initialize()
        if Profile and Profile.OnTargetChanged then Profile.OnTargetChanged() end
    elseif event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
        initialize()
        if UI and UI.OnGroupRosterChanged then UI.OnGroupRosterChanged() end
    elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "SKILL_LINES_CHANGED" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
        initialize()
        if Profile and Profile.OnPlayerProfileChanged then Profile.OnPlayerProfileChanged(event) end
    end
end)
