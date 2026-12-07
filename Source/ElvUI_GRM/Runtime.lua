local function __m(value) local L=_G["ElvUI_GRM_DocumentationLocale"];return L and L:Source(value)or value end
-- Guild Roster Manager - WotLK runtime operations and compatibility layer.
-- Original WoW 3.3.5a only (build 12340 / interface 30300).

local _version, _build, _date, _toc = GetBuildInfo()
if tostring(_build) ~= "12340" or tonumber(_toc) ~= 30300 or not tostring(_version or ""):match("^3%.3%.5") then
    return
end

local Patch = {}
_G.GRM335_Runtime = Patch
_G.GRM335_RC17 = Patch -- legacy compatibility alias
_G.GRM335_RC15 = Patch -- legacy compatibility alias
_G.GRM335_RC14 = Patch -- legacy compatibility alias
_G.GRM335_RC13 = Patch -- legacy compatibility alias
_G.GRM335_RC12 = Patch -- legacy compatibility alias
_G.GRM335_RC11 = Patch -- legacy compatibility alias
Patch.VERSION = "1.1.0"

local floor, max, min = math.floor, math.max, math.min
local lower, gsub, match, find, format = string.lower, string.gsub, string.match, string.find, string.format
local tinsert, tremove, sort = table.insert, table.remove, table.sort
local unpack = unpack

local function now()
    return time and time() or 0
end

local function trim(value)
    value = tostring(value or "")
    value = gsub(value, "^%s+", "")
    value = gsub(value, "%s+$", "")
    return value
end

local function plainName(value)
    value = trim(value)
    value = match(value, "^([^%-]+)") or value
    return value
end

local function norm(value)
    return lower(plainName(value or ""))
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, a, b, c, d, e = pcall(fn, ...)
    if not ok then return false end
    return true, a, b, c, d, e
end

local function printMsg(message)
    local text = "|cff66ccffGRM335:|r " .. tostring(message or "")
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(text)
    end
end

-- ---------------------------------------------------------------------------
-- Small WotLK-safe scheduler. It executes no work when the queue is empty.
-- ---------------------------------------------------------------------------
local scheduler = CreateFrame("Frame", "GRM335RuntimeScheduler", UIParent)
local scheduled = {}
local schedulerActive = false
local elapsedTotal = 0

local function updateSchedulerState()
    if #scheduled > 0 and not schedulerActive then
        schedulerActive = true
        scheduler:Show()
    elseif #scheduled == 0 and schedulerActive then
        schedulerActive = false
        scheduler:Hide()
    end
end

function Patch.After(delay, callback, key)
    if type(callback) ~= "function" then return end
    if key then
        for i = #scheduled, 1, -1 do
            if scheduled[i].key == key then
                tremove(scheduled, i)
            end
        end
    end
    tinsert(scheduled, { due = GetTime() + max(0, tonumber(delay) or 0), callback = callback, key = key })
    updateSchedulerState()
end

scheduler:SetScript("OnUpdate", function(_, elapsed)
    elapsedTotal = elapsedTotal + (elapsed or 0)
    if elapsedTotal < 0.03 then return end
    elapsedTotal = 0
    local current = GetTime()
    local due = {}
    for i = #scheduled, 1, -1 do
        if scheduled[i].due <= current then
            tinsert(due, 1, scheduled[i])
            tremove(scheduled, i)
        end
    end
    updateSchedulerState()
    for i = 1, #due do
        pcall(due[i].callback)
    end
end)
scheduler:Hide()

-- ---------------------------------------------------------------------------
-- Guild roster snapshot helpers.
-- ---------------------------------------------------------------------------
local rosterByName = {}
local rosterArray = {}
local rosterGeneration = 0
local rosterLastBuiltAt = 0
local ROSTER_INDEX_MAX_AGE = 45

local function rebuildRosterIndex(force)
    local current = GetTime and GetTime() or 0
    if not force and next(rosterByName) ~= nil and current - rosterLastBuiltAt < ROSTER_INDEX_MAX_AGE then
        return false
    end

    local byName, rows = {}, {}
    local grm = _G.GRM335
    local guild = grm and grm.Store and grm.Store.GetGuild and grm.Store.GetGuild() or nil
    local canonicalReady = grm and grm.State and grm.State.guildReady and guild and type(guild.roster) == "table"

    if canonicalReady then
        -- Consume the canonical roster snapshot instead of doing another full native API walk.
        -- The compatibility layer only needs a small name/index cache for its retained bulk/minimap helpers.
        for characterKey, record in pairs(guild.roster) do
            if record.status == "member" and record.name then
                local row = {
                    index = record.rosterIndex,
                    name = record.name,
                    fullName = record.fullName or record.name,
                    key = norm(record.name),
                    characterKey = characterKey,
                    rank = record.rankName or "",
                    rankIndex = record.rankIndex,
                    level = record.level or 0,
                    class = record.class or "",
                    classFile = record.classFile or "",
                    note = record.publicNote or "",
                    officerNote = record.officerNote or "",
                    online = record.online and true or false,
                }
                byName[row.key] = row
                tinsert(rows, row)
            end
        end
        sort(rows, function(a,b)
            local ai, bi = tonumber(a.index) or 999999, tonumber(b.index) or 999999
            if ai ~= bi then return ai < bi end
            return lower(a.name or "") < lower(b.name or "")
        end)
    else
        -- Bootstrap fallback only: before the canonical scan is ready there may still be a direct caller.
        local count = GetNumGuildMembers and GetNumGuildMembers(true) or 0
        for i = 1, count do
            local name, rank, rankIndex, level, class, zone, note, officerNote, online,
                status, classFileName, achievementPoints, achievementRank, isMobile,
                canSoR, reputation = GetGuildRosterInfo(i)
            if name then
                local short = plainName(name)
                local row = {
                    index = i,
                    name = short,
                    fullName = name,
                    key = norm(short),
                    rank = rank or "",
                    rankIndex = rankIndex,
                    level = level,
                    class = class or "",
                    classFile = classFileName or "",
                    note = note or "",
                    officerNote = officerNote or "",
                    online = online and true or false,
                }
                byName[row.key] = row
                tinsert(rows, row)
            end
        end
    end

    -- Verified external characters participate in profile auto-detection and main/alt resolution,
    -- but are deliberately excluded from rosterArray so native bulk writes still target guild members only.
    if guild and grm.External and grm.External.MaterializeAll then
        grm.External.MaterializeAll(true)
    end
    for characterKey, record in pairs(guild and guild.roster or {}) do
        if record.status == "external" and record.name and not byName[norm(record.name)] then
            byName[norm(record.name)] = {
                index = nil,
                name = record.name,
                fullName = record.fullName or record.name,
                key = norm(record.name),
                characterKey = characterKey,
                rank = "External",
                rankIndex = 999,
                level = record.level or 0,
                class = record.class or "",
                classFile = record.classFile or "",
                note = record.publicNote or "",
                officerNote = record.officerNote or "",
                online = false,
                external = true,
            }
        end
    end
    rosterByName, rosterArray = byName, rows
    rosterGeneration = rosterGeneration + 1
    rosterLastBuiltAt = current
    return true
end

local function getRosterRow(name)
    local row = rosterByName[norm(name)]
    if not row then
        rebuildRosterIndex(true)
        row = rosterByName[norm(name)]
    end
    return row
end

local function hasGuild()
    return IsInGuild and IsInGuild()
end

-- ---------------------------------------------------------------------------
-- Generic lookup of GRM functions/tables, intentionally limited to GRM roots.
-- This keeps RC11 compatible with the RC10 module layout without global scans.
-- ---------------------------------------------------------------------------
local function rootTables()
    local roots = {}
    local seen = {}
    local function add(value)
        if type(value) == "table" and not seen[value] then
            seen[value] = true
            tinsert(roots, value)
        end
    end
    add(_G.GRM335)
    add(_G.GRM335_API)
    add(_G.GuildRosterManager335)
    for key, value in pairs(_G) do
        if type(key) == "string" and type(value) == "table" and match(key, "^GRM335") then
            add(value)
        end
    end
    return roots
end

local function walkTables(callback, maxDepth)
    local seen = {}
    local function walk(value, path, depth)
        if type(value) ~= "table" or seen[value] or depth > (maxDepth or 5) then return end
        seen[value] = true
        callback(value, path, depth)
        for key, child in pairs(value) do
            if type(child) == "table" then
                walk(child, path .. "." .. tostring(key), depth + 1)
            end
        end
    end
    local roots = rootTables()
    for i = 1, #roots do walk(roots[i], "root" .. i, 0) end
end

local function findMethod(names)
    local wanted = {}
    for i = 1, #names do wanted[lower(names[i])] = true end
    local result, owner, methodName
    walkTables(function(tbl)
        if result then return end
        for key, value in pairs(tbl) do
            if type(key) == "string" and type(value) == "function" and wanted[lower(key)] then
                result, owner, methodName = value, tbl, key
                return
            end
        end
    end, 4)
    return result, owner, methodName
end

local function invokeMethod(names, variants)
    local fn, owner = findMethod(names)
    if not fn then return false end
    for i = 1, #variants do
        local args = variants[i]
        local ok, a, b, c, d = safeCall(fn, unpack(args))
        if ok then return true, a, b, c, d end
        ok, a, b, c, d = safeCall(fn, owner, unpack(args))
        if ok then return true, a, b, c, d end
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Character-bound editor session repair.
-- RC10 could leave a focused field bound to the previous character. The save
-- callback then read the new selection and wrote the old text to the wrong row.
-- RC11 commits before selection/tab changes and clears focus before rendering.
-- ---------------------------------------------------------------------------
local editor = {
    mainFrame = nil,
    profileInputs = {},
    saveByInput = setmetatable({}, { __mode = "k" }),
    hookedRows = setmetatable({}, { __mode = "k" }),
    hookedTabs = setmetatable({}, { __mode = "k" }),
    hookedInputs = setmetatable({}, { __mode = "k" }),
    selectedAtFocus = setmetatable({}, { __mode = "k" }),
    suppress = false,
}

local function objectType(frame)
    if not frame or not frame.GetObjectType then return nil end
    local ok, value = pcall(frame.GetObjectType, frame)
    return ok and value or nil
end

local function getButtonText(button)
    if not button or not button.GetText then return "" end
    local ok, text = pcall(button.GetText, button)
    return ok and trim(text) or ""
end

local function allChildren(parent, result, depth)
    result = result or {}
    depth = depth or 0
    if not parent or depth > 12 or not parent.GetChildren then return result end
    local children = { parent:GetChildren() }
    for i = 1, #children do
        local child = children[i]
        tinsert(result, child)
        allChildren(child, result, depth + 1)
    end
    return result
end

local function frameContainsTitle(frame)
    if not frame or not frame.GetRegions then return false end
    local regions = { frame:GetRegions() }
    for i = 1, #regions do
        local region = regions[i]
        if region and region.GetText then
            local ok, text = pcall(region.GetText, region)
            text = ok and lower(tostring(text or "")) or ""
            if find(text, "guild roster", 1, true) or find(text, "guildrostermanager", 1, true) then
                return true
            end
        end
    end
    return false
end

local function locateMainFrame()
    local candidates = {
        _G.GRM335MainFrame,
        _G.GuildRosterManager335Frame,
        _G.GRM335Frame,
    }
    for i = 1, #candidates do
        if candidates[i] and objectType(candidates[i]) == "Frame" then return candidates[i] end
    end
    if not EnumerateFrames then return nil end
    local frame = EnumerateFrames()
    local guard = 0
    while frame and guard < 12000 do
        guard = guard + 1
        local name = frame.GetName and frame:GetName() or ""
        if (type(name) == "string" and (find(name, "GRM335", 1, true) or find(name, "GuildRosterManager335", 1, true))) or frameContainsTitle(frame) then
            local width = frame.GetWidth and frame:GetWidth() or 0
            local height = frame.GetHeight and frame:GetHeight() or 0
            if width > 500 and height > 350 then return frame end
        end
        frame = EnumerateFrames(frame)
    end
    return nil
end

local function getSelectedCharacter()
    local found
    walkTables(function(tbl)
        if found then return end
        for key, value in pairs(tbl) do
            if type(key) == "string" and type(value) == "string" then
                local lk = lower(key)
                if find(lk, "selected", 1, true) and find(lk, "character", 1, true) then
                    local candidate = plainName(value)
                    if rosterByName[norm(candidate)] then
                        found = candidate
                        return
                    end
                end
            end
        end
    end, 4)
    return found
end

local function clickIfEnabled(button)
    if not button or not button.Click then return end
    if button.IsEnabled then
        local ok, enabled = pcall(button.IsEnabled, button)
        if ok and not enabled then return end
    end
    pcall(button.Click, button)
end

function Patch.FlushProfileEditor()
    if editor.suppress then return end
    editor.suppress = true
    for i = 1, #editor.profileInputs do
        local box = editor.profileInputs[i]
        if box and box.HasFocus then
            local ok, hasFocus = pcall(box.HasFocus, box)
            if ok and hasFocus then clickIfEnabled(editor.saveByInput[box]) end
        end
    end
    for i = 1, #editor.profileInputs do
        local box = editor.profileInputs[i]
        if box and box.ClearFocus then pcall(box.ClearFocus, box) end
    end
    editor.suppress = false
end

local function isRosterCharacterButton(button)
    if objectType(button) ~= "Button" then return false end
    local text = getButtonText(button)
    if text ~= "" then
        local candidate = gsub(text, "^[MA]%s+", "")
        candidate = match(candidate, "^([^%s]+)") or candidate
        if rosterByName[norm(candidate)] then return true end
    end
    for key, value in pairs(button) do
        if type(value) == "string" then
            local lk = lower(tostring(key))
            if find(lk, "character", 1, true) or find(lk, "name", 1, true) or find(lk, "key", 1, true) then
                if rosterByName[norm(value)] then return true end
            end
        end
    end
    if button.GetRegions then
        local regions = { button:GetRegions() }
        for i = 1, #regions do
            local region = regions[i]
            if region and region.GetText then
                local ok, value = pcall(region.GetText, region)
                if ok and rosterByName[norm(value)] then return true end
            end
        end
    end
    return false
end

local function wrapScript(frame, scriptName, before, after)
    if not frame or not frame.GetScript or not frame.SetScript then return end
    local old = frame:GetScript(scriptName)
    frame:SetScript(scriptName, function(self, ...)
        if before then pcall(before, self, ...) end
        local results
        if old then results = { pcall(old, self, ...) } end
        if after then pcall(after, self, ...) end
        if results and results[1] then
            tremove(results, 1)
            return unpack(results)
        end
    end)
end

local function hookProfileInput(box, saveButton)
    if not box then return end
    editor.saveByInput[box] = saveButton
    if editor.hookedInputs[box] then return end
    editor.hookedInputs[box] = true
    local oldFocus = box:GetScript("OnEditFocusGained")
    box:SetScript("OnEditFocusGained", function(self, ...)
        editor.selectedAtFocus[self] = getSelectedCharacter()
        if oldFocus then pcall(oldFocus, self, ...) end
    end)
    local oldLost = box:GetScript("OnEditFocusLost")
    box:SetScript("OnEditFocusLost", function(self, ...)
        if oldLost then pcall(oldLost, self, ...) end
        if editor.suppress then return end
        local bound = editor.selectedAtFocus[self]
        local current = getSelectedCharacter()
        if bound and current and norm(bound) == norm(current) then
            editor.suppress = true
            clickIfEnabled(editor.saveByInput[self])
            editor.suppress = false
        end
        editor.selectedAtFocus[self] = nil
    end)
end

local function discoverEditorControls()
    local main = editor.mainFrame or locateMainFrame()
    if not main then return false end
    editor.mainFrame = main

    local ui = _G.GRM335 and _G.GRM335.UI
    local frames = ui and ui.frames or {}
    editor.profileInputs = {}
    editor.saveByInput = setmetatable({}, { __mode = "k" })
    local bindings = {
        { frames.profileGearScoreInput, frames.profileSaveGearScore },
        { frames.profileOffGearScoreInput, frames.profileSaveOffGearScore },
    }
    for i = 1, #bindings do
        local box, saveButton = bindings[i][1], bindings[i][2]
        if box and saveButton then
            tinsert(editor.profileInputs, box)
            hookProfileInput(box, saveButton)
        end
    end

    local children = allChildren(main)
    for i = 1, #children do
        local child = children[i]
        if objectType(child) == "Button" then
            local text = lower(getButtonText(child))
            if isRosterCharacterButton(child) and not editor.hookedRows[child] then
                editor.hookedRows[child] = true
                wrapScript(child, "OnClick", function(_, mouseButton)
                    if not mouseButton or mouseButton == "LeftButton" then Patch.FlushProfileEditor() end
                end, function()
                    Patch.After(0.02, discoverEditorControls, "editor-rediscover")
                end)
            elseif (find(text, "characters", 1, true) or find(text, "gear & notes", 1, true) or
                    text == "roster" or text == "options" or text == "warnings") and not editor.hookedTabs[child] then
                editor.hookedTabs[child] = true
                wrapScript(child, "OnClick", Patch.FlushProfileEditor, function()
                    Patch.After(0.02, discoverEditorControls, "editor-rediscover")
                end)
            end
        end
    end
    if not main.GRM335RC14HideHook then
        main.GRM335RC14HideHook = true
        wrapScript(main, "OnHide", Patch.FlushProfileEditor, nil)
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Profile extraction helpers used by the bulk projection. Existing RC10
-- getters are preferred; resilient DB inspection is only a fallback.
-- ---------------------------------------------------------------------------
local function unwrap(value)
    local guard = 0
    while type(value) == "table" and guard < 5 do
        guard = guard + 1
        if value.value ~= nil then value = value.value
        elseif value.current ~= nil then value = value.current
        elseif value.data ~= nil and type(value.data) ~= "table" then value = value.data
        else break end
    end
    return value
end

local function keyLookup(tbl, candidates)
    if type(tbl) ~= "table" then return nil end
    local wanted = {}
    for i = 1, #candidates do wanted[lower(candidates[i])] = true end
    for key, value in pairs(tbl) do
        if type(key) == "string" and wanted[lower(key)] then
            value = unwrap(value)
            if value ~= nil and value ~= "" then return value end
        end
    end
    return nil
end

local function nameFromStoredKey(value)
    value = tostring(value or "")
    local last = match(value, "([^:|/]+)$") or value
    last = plainName(last)
    if rosterByName[norm(last)] then return rosterByName[norm(last)].name end
    local first = match(value, "^([^:|/]+)") or value
    first = plainName(first)
    if rosterByName[norm(first)] then return rosterByName[norm(first)].name end
    return plainName(value)
end

-- <summary>Read only the exact character profile inside the current guild namespace.</summary>
local function collectProfileTables(characterName)
    local row=getRosterRow(characterName)
    local guild=GRM335.Store.GetGuild()
    local key=row and GRM335.Roster.ResolveCharacterKey(row.name)
    local profile=key and guild and guild.profiles and guild.profiles[key]
    return type(profile)=="table" and {{table=profile,score=100}} or {}
end

local PROF_ALIASES = {
    ["alchemy"] = "Alch", ["alch"] = "Alch",
    ["blacksmithing"] = "BS", ["blacksmith"] = "BS", ["bs"] = "BS",
    ["enchanting"] = "Ench", ["enchant"] = "Ench", ["ench"] = "Ench",
    ["engineering"] = "Eng", ["engineer"] = "Eng", ["eng"] = "Eng",
    ["herbalism"] = "Herb", ["herb"] = "Herb",
    ["inscription"] = "Insc", ["insc"] = "Insc",
    ["jewelcrafting"] = "JC", ["jewelcraft"] = "JC", ["jc"] = "JC",
    ["leatherworking"] = "LW", ["lw"] = "LW",
    ["mining"] = "Mine", ["mine"] = "Mine",
    ["skinning"] = "Skin", ["skin"] = "Skin",
    ["tailoring"] = "Tail", ["tail"] = "Tail",
}

local function canonicalSpec(value, classFile)
    value = trim(unwrap(value))
    if value == "" or lower(value) == "unknown" or lower(value) == "none" then return nil end
    if not GRM335.SpecModel.Id(classFile,value) then return nil end
    return GRM335.SpecModel.Normalize(classFile,value)
end

local function canonicalProfession(value)
    value = trim(unwrap(value))
    if value == "" or lower(value) == "unknown" or lower(value) == "none" then return nil end
    return PROF_ALIASES[lower(value)] or value
end

local function numberGS(value)
    value = unwrap(value)
    if type(value) == "number" then
        if value >= 1000 and value <= 10000 then return floor(value + 0.5) end
        return nil
    end
    value = lower(trim(value))
    local n = tonumber((match(value, "([%d]+[%,%.]?[%d]*)") or ""):gsub(",", "."))
    if not n then return nil end
    if find(value, "k", 1, true) or n < 20 then n = n * 1000 end
    n = floor(n + 0.5)
    if n < 1000 or n > 10000 then return nil end
    return n
end

local function parseCanonicalGuildNote(note,classFile)
    note = trim(note)
    if note == "" then return nil end

    local professionBody = match(note, "%(([^()]*)%)%s*$")
    local p1, p2
    if professionBody then
        p1, p2 = match(professionBody, "^%s*([^,]+)%s*,?%s*(.-)%s*$")
        p1, p2 = canonicalProfession(p1), canonicalProfession(p2)
        note = trim(gsub(note, "%s*%([^()]*%)%s*$", ""))
    end

    local spec, gs
    if note ~= "" then
        for token in string.gmatch(note, "[^,]+") do
            local value = trim(token)
            local parsedGs = numberGS(value)
            if parsedGs and find(lower(value), "gs", 1, true) then
                gs = gs or parsedGs
            else
                spec = spec or canonicalSpec(value,classFile)
            end
        end
    end
    if not spec and not gs and not p1 and not p2 then return nil end
    return spec, gs, p1, p2
end

-- <summary>Keep compatibility observations scoped to the active guild.</summary>
local function detectedStore()
    local guild=GRM335.Store.GetGuild()
    if not guild then return {} end
    guild.runtimeDetected=guild.runtimeDetected or {}
    return guild.runtimeDetected
end

local function profileFor(name)
    local row = getRosterRow(name)
    if not row then return nil end
    local result = { name = row.name }
    local tables = collectProfileTables(row.name)
    local function first(keys)
        for i = 1, #tables do
            local value = keyLookup(tables[i].table, keys)
            if value ~= nil then return value end
        end
    end
    -- Manual entries are fallbacks. The canonical Profile module uses per-field
    -- observation timestamps so every later successful detection replaces an older
    -- manual value.
    result.spec = canonicalSpec(first({ "manualSpec", "specOverride", "manualSpecialization", "selectedSpec" }),row.classFile)
    result.gs = numberGS(first({ "manualGearScore", "gearScoreOverride", "manualGS", "gsOverride" }))
    result.prof1 = canonicalProfession(first({ "manualProfession1", "profession1Override", "manualProf1", "prof1Override" }))
    result.prof2 = canonicalProfession(first({ "manualProfession2", "profession2Override", "manualProf2", "prof2Override" }))

    local detected = detectedStore()[row.key] or {}
    result.spec = result.spec or canonicalSpec(first({ "detectedSpec", "observedSpec", "capturedSpec", "specialization", "spec" }),row.classFile) or canonicalSpec(detected.spec,row.classFile)
    result.gs = result.gs or numberGS(first({ "detectedGearScore", "observedGearScore", "capturedGearScore", "gearScore", "gearscore", "gs" })) or numberGS(detected.gs)
    result.prof1 = result.prof1 or canonicalProfession(first({ "detectedProfession1", "observedProfession1", "profession1", "prof1" })) or canonicalProfession(detected.prof1)
    result.prof2 = result.prof2 or canonicalProfession(first({ "detectedProfession2", "observedProfession2", "profession2", "prof2" })) or canonicalProfession(detected.prof2)

    local ns, ngs, np1, np2 = parseCanonicalGuildNote(row.note,row.classFile)
    result.spec = result.spec or ns
    result.gs = result.gs or ngs
    result.prof1 = result.prof1 or np1
    result.prof2 = result.prof2 or np2
    return result
end

local function gsText(value)
    value = numberGS(value)
    if not value then return nil end
    local rounded = floor((value / 100) + 0.5) / 10
    return format("%.1fk GS", rounded)
end

local function buildGuildNote(name)
    -- The core profile module owns the canonical projection and all partial-note
    -- rules. Prefer it so the bulk writer cannot drift from the per-character
    -- Write Guild Note action. Keep the compatibility fallback below for a
    -- partially initialized UI during upgrades.
    local grm = _G.GRM335
    if grm and grm.Profile and type(grm.Profile.BuildPublicNote) == "function" then
        local note, err = grm.Profile.BuildPublicNote(name)
        if note and note ~= "" then return note end
        if err then return nil, err end
    end

    local profile = profileFor(name)
    if not profile then return nil, "profile unavailable" end

    local head = {}
    if profile.spec then head[#head + 1] = profile.spec end
    local scoreText = gsText(profile.gs)
    if scoreText then head[#head + 1] = scoreText end

    local professions = {}
    if profile.prof1 then professions[#professions + 1] = profile.prof1 end
    if profile.prof2 and profile.prof2 ~= profile.prof1 then professions[#professions + 1] = profile.prof2 end

    local text = table.concat(head, ", ")
    if #professions > 0 then
        local professionText = "(" .. table.concat(professions, ", ") .. ")"
        text = text ~= "" and (text .. " " .. professionText) or professionText
    end
    if text == "" then return nil, "no spec, GearScore or profession data" end
    if #text > 31 then return nil, "generated note exceeds 31 bytes" end
    return text
end

Patch.BuildGeneratedGuildNote = buildGuildNote

-- ---------------------------------------------------------------------------
-- Main/alt extraction, including the common links + people RC10 data model.
-- ---------------------------------------------------------------------------
local function buildMainMap()
    local map = {}
    local seen = {}
    local function accept(character, mainName)
        character, mainName = nameFromStoredKey(character), nameFromStoredKey(mainName)
        if character ~= "" and mainName ~= "" and rosterByName[norm(character)] and rosterByName[norm(mainName)] and norm(character) ~= norm(mainName)
            and not GRM335.OfficerNote.Parse(rosterByName[norm(mainName)].officerNote).bank then
            map[norm(character)] = rosterByName[norm(mainName)].name
        end
    end
    local function characterList(value)
        local result = {}
        if type(value) ~= "table" then return result end
        for key, item in pairs(value) do
            if type(item) == "string" then tinsert(result, item)
            elseif type(key) == "string" and (item == true or type(item) == "table") then tinsert(result, key) end
        end
        return result
    end
    local function walk(tbl, depth)
        if type(tbl) ~= "table" or seen[tbl] or depth > 8 then return end
        seen[tbl] = true
        local links = rawget(tbl, "links") or rawget(tbl, "characterLinks")
        local people = rawget(tbl, "people") or rawget(tbl, "persons")
        if type(links) == "table" and type(people) == "table" then
            for charKey, personId in pairs(links) do
                local person = people[unwrap(personId)] or people[personId]
                if type(person) == "table" then
                    local mainName = keyLookup(person, { "main", "mainCharacter", "mainCharacterKey", "mainName", "displayName" })
                    if mainName then accept(charKey, mainName) end
                end
            end
        end
        local mainName = keyLookup(tbl, { "main", "mainCharacter", "mainCharacterKey", "mainName" })
        local chars = rawget(tbl, "characters") or rawget(tbl, "alts") or rawget(tbl, "members")
        if mainName and type(chars) == "table" then
            local list = characterList(chars)
            for i = 1, #list do accept(list[i], mainName) end
        end
        for _, child in pairs(tbl) do if type(child) == "table" then walk(child, depth + 1) end end
    end
    local guild=_G.GRM335 and _G.GRM335.Store and _G.GRM335.Store.GetGuild()
    walk(guild, 0)

    -- Existing Officer Note is a useful fallback and supports QDKP2's first-token relation.
    for i = 1, #rosterArray do
        local row = rosterArray[i]
        local first = match(trim(row.officerNote), "^([^%s,;|]+)")
        first = first and gsub(first, "^[Aa][Ll][Tt]:?", "") or nil
        if first and rosterByName[norm(first)] and norm(first) ~= row.key and not map[row.key]
            and not GRM335.OfficerNote.Parse(rosterByName[norm(first)].officerNote).bank then
            map[row.key] = rosterByName[norm(first)].name
        end
    end
    return map
end

-- <summary>Recognize both supported QDKP2 field syntaxes using the shared codec.</summary>
local function extractQDKPPayload(note)
    local parsed=GRM335.OfficerNote.Parse(note)
    return parsed.provider=="QDKP2" and parsed.payload or nil
end

local function looksManagedGuildNote(note,classFile)
    note = trim(note)
    if note == "" then return true end
    if _G.GRM335 and _G.GRM335.Profile and type(_G.GRM335.Profile.IsManagedPublicNote) == "function" then
        local ok, managed = pcall(_G.GRM335.Profile.IsManagedPublicNote, note,classFile)
        if ok then return managed == true end
    end
    return parseCanonicalGuildNote(note,classFile) ~= nil or numberGS(note) ~= nil
end

local function looksRelationNote(note)
    note = trim(note)
    if note == "" then return true end
    local payload = extractQDKPPayload(note)
    local prefix = payload and trim(note:sub(1, find(note, payload, 1, true) - 1)) or note
    prefix = gsub(prefix, "^[Aa][Ll][Tt]%s*[:%-]?%s*", "")
    prefix = gsub(prefix, "^[Mm][Aa][Ii][Nn]%s*[:%-]?%s*", "")
    prefix = plainName(prefix)
    return rosterByName[norm(prefix)] ~= nil
end

-- <summary>Use the shared Officer Note codec for the retained bulk writer.</summary>
local function buildOfficerNote(row, mainName)
    return GRM335.OfficerNote.BuildRelation(row.officerNote,mainName,true)
end

-- ---------------------------------------------------------------------------
-- Bulk note projection with a throttled, cancellable progress UI.
-- ---------------------------------------------------------------------------
local bulk = {
    frame = nil,
    dock = nil,
    jobs = {},
    running = false,
    cancelled = false,
    cursor = 0,
    written = 0,
    skipped = 0,
    failed = 0,
    force = false,
}

local function backdrop(frame)
    GRM335.Style:Frame(frame)
end

local function setBulkStatus(text)
    if bulk.status then bulk.status:SetText(text or "") end
end

local function updateBulkProgress()
    local total = #bulk.jobs
    if bulk.bar then
        bulk.bar:SetMinMaxValues(0, max(1, total))
        bulk.bar:SetValue(min(bulk.cursor, total))
    end
    if bulk.barText then bulk.barText:SetText(format(__m("%d / %d"), min(bulk.cursor, total), total)) end
    setBulkStatus(format(__m("Written: %d   Skipped: %d   Failed: %d"), bulk.written, bulk.skipped, bulk.failed))
end

-- <summary>Revalidate the canonical roster index without adding a second full native scan.</summary>
local function findFreshIndex(name)
    local record=GRM335.Roster.GetRecord(name)
    local index=record and record.rosterIndex
    if index and norm(GetGuildRosterInfo(index))==norm(name) then return index end
end

local function completeBulk(message)
    bulk.running = false
    updateBulkProgress()
    if bulk.startSafe then bulk.startSafe:Enable() end
    if bulk.startForce then bulk.startForce:Enable() end
    if bulk.cancel then bulk.cancel:SetText(__m("Close")) end
    if message then setBulkStatus(message .. format(__m("  Written: %d, skipped: %d, failed: %d."), bulk.written, bulk.skipped, bulk.failed)) end
    if GuildRoster then pcall(GuildRoster) end
    rebuildRosterIndex()
end

local function runNextBulkJob()
    if not GRM335.Store.GuildWritesEnabled() then completeBulk("Guild writes are disabled in ElvUI > GuildRosterManager > Note management"); return end
    if not bulk.running then return end
    if bulk.guildKey ~= GRM335.State.guildKey or not GRM335.Store.IsLiveGuild() then completeBulk("Cancelled: guild changed.");return end
    if bulk.cancelled then completeBulk("Cancelled.") return end
    bulk.cursor = bulk.cursor + 1
    local job = bulk.jobs[bulk.cursor]
    if not job then completeBulk("Completed.") return end
    if not GRM335.Profile.CanWriteNote(job.kind=="guild" and "public" or "officer") then
        completeBulk("Stopped: note permission changed.")
        return
    end
    local index = findFreshIndex(job.name)
    local currentNote
    if index then
        local _,_,_,_,_,_,publicNow,officerNow=GetGuildRosterInfo(index)
        currentNote=job.kind=="guild" and publicNow or officerNow
    end
    if not index or (tostring(currentNote or "")~=tostring(job.old or "") and tostring(currentNote or "")~=job.value) then
        bulk.failed = bulk.failed + 1
    elseif job.kind=="guild" and GRM335.NoteSemantics.Equal(currentNote,job.value,(GRM335.Roster.GetRecord(job.key) or {}).classFile) then
        bulk.skipped=bulk.skipped+1
    elseif tostring(currentNote or "")==job.value then
        bulk.skipped=bulk.skipped+1
    elseif job.kind=="officer" and not GRM335.OfficerNote.CanWrite(currentNote,job.value) then
        bulk.skipped=bulk.skipped+1
    else
        local ok = false
        local profileModule = _G.GRM335 and _G.GRM335.Profile
        local noteKind = job.kind == "guild" and "public" or "officer"
        if profileModule and type(profileModule.BeginNativeNoteWrite) == "function" then
            profileModule.BeginNativeNoteWrite(noteKind, job.key or job.name, job.old, job.value, "GRM335 bulk note writer")
        end
        if job.kind == "guild" and GuildRosterSetPublicNote then
            ok = pcall(GuildRosterSetPublicNote, index, job.value)
        elseif job.kind == "officer" and GuildRosterSetOfficerNote then
            ok = pcall(GuildRosterSetOfficerNote, index, job.value)
        end
        if profileModule and type(profileModule.EndNativeNoteWrite) == "function" then
            profileModule.EndNativeNoteWrite()
        end
        if ok then
            bulk.written = bulk.written + 1
            if profileModule and type(profileModule.RecordNativeNoteWrite) == "function" then
                profileModule.RecordNativeNoteWrite(noteKind, index, job.value,
                    "GRM335 bulk note writer", job.old, job.key or job.name)
            else
                local store = _G.GRM335 and _G.GRM335.Store
                local util = _G.GRM335 and _G.GRM335.Util
                if store and type(store.RecordNoteChange) == "function" then
                    store.RecordNoteChange(noteKind, job.key or job.name, job.name, job.old, job.value, {
                        actorKnown = true,
                        actor = util and util.PlayerName and util.PlayerName() or (UnitName and UnitName("player") or "Unknown"),
                        localOnly = false,
                        source = "GRM335 bulk note writer",
                        detectedBy = util and util.PlayerName and util.PlayerName() or (UnitName and UnitName("player") or "Unknown"),
                        confirmed = true,
                        broadcast = true,
                    })
                end
            end
        else
            bulk.failed = bulk.failed + 1
        end
    end
    updateBulkProgress()
    Patch.After(0.45, runNextBulkJob, "bulk-next")
end

local function buildBulkPlan(force)
    Patch.FlushProfileEditor()
    rebuildRosterIndex()
    local jobs, skipped = {}, 0
    local mainMap = buildMainMap()
    for i = 1, #rosterArray do
        local row = rosterArray[i]
        local guildNote = buildGuildNote(row.name)
        if guildNote and not GRM335.NoteSemantics.Equal(guildNote,row.note,row.classFile) then
            if force or looksManagedGuildNote(row.note,row.classFile) then
                tinsert(jobs, { kind = "guild", key = row.key, name = row.name, value = guildNote, old = row.note })
            else skipped = skipped + 1 end
        end
        local mainName = mainMap[row.key]
        if mainName then
            local officerNote = buildOfficerNote(row, mainName)
            if officerNote and officerNote ~= row.officerNote then
                if force or looksRelationNote(row.officerNote) or extractQDKPPayload(row.officerNote) then
                    tinsert(jobs, { kind = "officer", key = row.key, name = row.name, value = officerNote, old = row.officerNote })
                else skipped = skipped + 1 end
            end
        end
    end
    sort(jobs, function(a, b)
        if a.name == b.name then return a.kind < b.kind end
        return lower(a.name) < lower(b.name)
    end)
    return jobs, skipped
end

local function startBulk(force)
    if not GRM335.Store.GuildWritesEnabled() then setBulkStatus(__m("Guild writes are disabled in ElvUI > GuildRosterManager > Note management")); return end
    if bulk.running then return end
    bulk.jobs, bulk.skipped = buildBulkPlan(force)
    bulk.force = force and true or false
    bulk.guildKey=GRM335.State.guildKey
    bulk.cursor, bulk.written, bulk.failed = 0, 0, 0
    bulk.cancelled, bulk.running = false, true
    if bulk.startSafe then bulk.startSafe:Disable() end
    if bulk.startForce then bulk.startForce:Disable() end
    if bulk.cancel then bulk.cancel:SetText(__m("Cancel")) end
    updateBulkProgress()
    if #bulk.jobs == 0 then completeBulk("Nothing to write.") return end
    local needsOfficer = false
    for _,job in ipairs(bulk.jobs) do if job.kind == "officer" then needsOfficer = true; break end end
    if GRM335.NoteBackup and GRM335.NoteBackup.Create then
        local snapshot, backupError = GRM335.NoteBackup.Create("Before bulk generated-note apply", needsOfficer, true)
        if not snapshot then
            bulk.running = false
            if bulk.startSafe then bulk.startSafe:Enable() end
            if bulk.startForce then bulk.startForce:Enable() end
            setBulkStatus(__m("Stopped: could not create safety snapshot - ") .. tostring(backupError))
            return
        end
    end
    setBulkStatus(format(__m("Safety snapshot saved. Applying %d note changes; queue is throttled."), #bulk.jobs))
    Patch.After(0.05, runNextBulkJob, "bulk-next")
end

local function createBulkFrame()
    if bulk.frame then return bulk.frame end
    local frame = CreateFrame("Frame", "GRM335RC11BulkNotesFrame", UIParent)
    frame:SetWidth(610); frame:SetHeight(230)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    backdrop(frame)
    frame:Hide()
    tinsert(UISpecialFrames, frame:GetName())

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 22, -20)
    title:SetText(__m("Apply all generated Guild / Officer Notes"))

    local description = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    description:SetPoint("RIGHT", frame, "RIGHT", -22, 0)
    description:SetJustifyH("LEFT")
    description:SetText(__m("Safe mode updates empty or GRM-managed Guild Notes and canonical alt Officer Notes. GuildDKP complete balance/bank notes and QDKP2 payloads are protected, including Force mode."))

    local bar = CreateFrame("StatusBar", nil, frame)
    bar:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -22)
    bar:SetPoint("RIGHT", frame, "RIGHT", -22, 0)
    bar:SetHeight(22)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 1); bar:SetValue(0)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(bar); bg:SetTexture(0.1, 0.1, 0.1, 0.85)
    local barText = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    barText:SetPoint("CENTER", bar, "CENTER", 0, 0); barText:SetText("0 / 0")
    bulk.bar, bulk.barText = bar, barText

    local status = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -10)
    status:SetPoint("RIGHT", frame, "RIGHT", -22, 0)
    status:SetJustifyH("LEFT")
    status:SetText(__m("Ready."))
    bulk.status = status

    local safe = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    safe:SetWidth(170); safe:SetHeight(25)
    safe:SetPoint("BOTTOMLEFT", 22, 20)
    safe:SetText(__m("Apply safe changes"))
    safe:SetScript("OnClick", function() startBulk(false) end)
    bulk.startSafe = safe

    local force = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    force:SetWidth(190); force:SetHeight(25)
    force:SetPoint("LEFT", safe, "RIGHT", 8, 0)
    force:SetText(__m("Apply all / overwrite"))
    force:SetScript("OnClick", function() startBulk(true) end)
    bulk.startForce = force

    local cancel = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    cancel:SetWidth(110); cancel:SetHeight(25)
    cancel:SetPoint("BOTTOMRIGHT", -22, 20)
    cancel:SetText(__m("Close"))
    cancel:SetScript("OnClick", function()
        if bulk.running then bulk.cancelled = true else frame:Hide() end
    end)
    bulk.cancel = cancel

    frame:SetScript("OnShow", function()
        bulk.jobs, bulk.skipped = buildBulkPlan(false)
        bulk.cursor, bulk.written, bulk.failed = 0, 0, 0
        updateBulkProgress()
        setBulkStatus(format(__m("Safe preview: %d changes ready; %d unmanaged or unavailable entries skipped."), #bulk.jobs, bulk.skipped))
    end)
    bulk.frame = frame
    return frame
end

function Patch.ToggleBulkFrame()
    local frame = createBulkFrame()
    if frame:IsShown() then frame:Hide() else frame:Show() end
end

local function createBulkDock(main)
    -- RC12 integrates the bulk action inside Options > Maintenance. The former
    -- frame anchored below the main window could overlap the Options layout on
    -- legacy UI scales, so no external dock is created anymore.
    bulk.dock = nil
    return nil
end

-- ---------------------------------------------------------------------------
-- Minimap launcher is owned by Modules/Launcher.lua, including legacy commands.
-- ---------------------------------------------------------------------------
-- Continuous, bounded Auto Detect for addressable in-range guild unit tokens.
-- Manual entries remain available as fallbacks, but detection is authoritative
-- when it succeeds later. The native Profile module timestamps each field so a
-- newly observed build, GearScore or profession replaces an older manual value.
-- ---------------------------------------------------------------------------
local auto = {
    enabled = false,
    lastByCharacter = {},
    pendingInspect = nil,
    scanInterval = 5,
    characterThrottle = 8,
    inspectTimeout = 3,
}

local function nativeCapture(unit)
    local profile = _G.GRM335 and _G.GRM335.Profile
    if not profile or type(profile.CaptureUnit) ~= "function" then return false end
    local ok, key = pcall(profile.CaptureUnit, unit, { manual = false })
    return ok and key ~= nil
end

local function unitInRange(unit)
    if unit == "player" then return true end
    if UnitIsVisible and not UnitIsVisible(unit) then return false end
    if CanInspect then
        local ok, can = safeCall(CanInspect, unit)
        if ok then return can and true or false end
    end
    if CheckInteractDistance then
        local ok, inRange = safeCall(CheckInteractDistance, unit, 1)
        if ok then return inRange and true or false end
    end
    return true
end

local function captureUnit(unit)
    if not auto.enabled or not UnitExists(unit) or not UnitIsPlayer(unit) then return end
    if UnitCanAttack("player", unit) then return end
    local name = plainName(UnitName(unit))
    local row = getRosterRow(name)
    if not row or not unitInRange(unit) then return end
    local current = GetTime()
    if current - (auto.lastByCharacter[row.key] or 0) < auto.characterThrottle then return end
    auto.lastByCharacter[row.key] = current

    -- The canonical Profile module owns GearScore, dual-talent inspection and
    -- profession resolution. Keeping one inspect owner avoids duplicate
    -- NotifyInspect calls and accidental assumptions that talent group 1/2 mean
    -- main/off spec. They are neutral Build 1/Build 2 slots.
    nativeCapture(unit)
end

local function unitTokens()
    local result = { "player", "target", "mouseover", "focus" }
    if GetNumRaidMembers and GetNumRaidMembers() > 0 then
        for i = 1, min(40, GetNumRaidMembers()) do tinsert(result, "raid" .. i) end
    else
        local count = GetNumPartyMembers and GetNumPartyMembers() or 0
        for i = 1, min(4, count) do tinsert(result, "party" .. i) end
    end
    return result
end

local function scanAddressableUnits()
    if auto.enabled and hasGuild() then
        rebuildRosterIndex()
        local tokens = unitTokens()
        for i = 1, #tokens do captureUnit(tokens[i]) end
    end
    if auto.enabled then Patch.After(auto.scanInterval, scanAddressableUnits, "auto-scan") end
end

-- ---------------------------------------------------------------------------
-- Events and lazy UI integration.
-- ---------------------------------------------------------------------------
local events = CreateFrame("Frame", "GRM335RC11Events", UIParent)
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("GUILD_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_GUILD_UPDATE")
events:RegisterEvent("PLAYER_TARGET_CHANGED")
events:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
events:RegisterEvent("RAID_ROSTER_UPDATE")
events:RegisterEvent("PARTY_MEMBERS_CHANGED")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("CHARACTER_POINTS_CHANGED")

events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        -- The canonical Roster module performs the startup guild scan. Avoid a second full
        -- GetGuildRosterInfo() pass here; the compatibility index is rebuilt lazily on demand.
        rosterLastBuiltAt = 0
        GRM335.Launcher:Ensure()
        if _G.GRM335MainFrame then Patch.After(0, Patch.BindMainUI, "discover-ui") end
        if auto.enabled then Patch.After(auto.scanInterval, scanAddressableUnits, "auto-scan") end
    elseif event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_GUILD_UPDATE" then
        -- Do not force a second full roster walk for every notification. Some Warmane addon
        -- stacks trigger this event frequently; invalidating the compatibility cache is enough.
        rosterLastBuiltAt = 0
        if _G.GRM335MainFrame then Patch.After(0, Patch.BindMainUI, "discover-ui") end
    elseif auto.enabled then
        Patch.After(0.1, function()
            if event == "PLAYER_TARGET_CHANGED" then captureUnit("target")
            elseif event == "UPDATE_MOUSEOVER_UNIT" then captureUnit("mouseover")
            elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "CHARACTER_POINTS_CHANGED" then captureUnit("player")
            else
                local tokens = unitTokens()
                for i = 1, #tokens do captureUnit(tokens[i]) end
            end
        end, "event-capture")
    end
end)

-- Bind only when the lazily-created main UI actually exists. Earlier builds
-- polled every 1.5 seconds until /grm was opened, which was needless background
-- work on the single-threaded client. UI.Initialize calls this hook directly.
function Patch.BindMainUI()
    if not discoverEditorControls() then return false end
    createBulkDock(editor.mainFrame)
    return true
end

SLASH_GRM335RC11NOTES1 = "/grmnotes"
SlashCmdList.GRM335RC11NOTES = function() Patch.ToggleBulkFrame() end

SLASH_GRM335RC11MINI1 = "/grmmini"
SlashCmdList.GRM335RC11MINI = function(message)
    GRM335.Launcher:Command(message)
end

SLASH_GRM335RC11AUTO1 = "/grmauto"
SlashCmdList.GRM335RC11AUTO = function(message)
    local setting = lower(trim(message))
    if setting == "off" then auto.enabled = false
    elseif setting == "on" then auto.enabled = true; Patch.After(0, scanAddressableUnits, "auto-scan")
    end
    printMsg("Auto Detect is " .. (auto.enabled and "ON" or "OFF")
        .. ". It scans only addressable, visible managed characters; every successful later detection replaces an older manual fallback.")
end

-- <summary>Invalidate compatibility queues and indexes immediately at a guild boundary.</summary>
function Patch.ResetGuildContext()
    bulk.cancelled=true;bulk.running=false;bulk.jobs={}
    auto.lastByCharacter={};auto.pendingInspect=nil
    rosterByName={};rosterArray={}
    for i=#scheduled,1,-1 do
        if scheduled[i].key=="bulk-next" then tremove(scheduled,i) end
    end
end
