--[[
    Guild Roster Manager - WotLK
    Strict bootstrap for the original Wrath of the Lich King 3.3.5a client.

    The TOC intentionally targets interface 30300. This additional runtime lock
    prevents the addon from executing when an out-of-date-addon override is used
    on any other World of Warcraft client.
]]

local version, build, buildDate, interface = GetBuildInfo()
local isTarget = tostring(version or ""):find("^3%.3%.5") ~= nil
    and tonumber(build) == 12340
    and tonumber(interface) == 30300

if not isTarget then
    GRM335 = { Enabled = false, Blocked = true }
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff2020Guild Roster Manager - WotLK refused to load: WoW 3.3.5a build 12340 is required.|r")
    end
    return
end

GRM335 = GRM335 or {}
GRM335.Enabled = true
GRM335.Name = "|cff76b8e7Mortoize's|r |cffd7b56dGuildRosterManager|r"
GRM335.DisplayName = "|cff76b8e7Mortoize's|r |cffd7b56dGuildRosterManager|r"
GRM335.ShortName = "GRM335"
GRM335.Version = "2.9.2-RC1"
GRM335.SchemaVersion = 1
GRM335.ProtocolVersion = 2
GRM335.AddonPrefix = "GRM335V2"
GRM335.Runtime = {
    version = tostring(version),
    build = tonumber(build),
    buildDate = tostring(buildDate or ""),
    interface = tonumber(interface),
}
GRM335.Modules = GRM335.Modules or {}
GRM335.Handlers = GRM335.Handlers or {}
GRM335.State = GRM335.State or {
    initialized = false,
    loggedIn = false,
    guildReady = false,
}

local function rawPrint(message)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(tostring(message))
    elseif print then
        print(tostring(message))
    end
end

function GRM335.Print(message)
    rawPrint("|cff79c5ffGRM335|r " .. tostring(message or ""))
end

function GRM335.Error(message)
    rawPrint("|cffff4d4dGRM335|r " .. tostring(message or ""))
end

function GRM335.Debug(message)
    if GRM335DB and GRM335DB.settings and GRM335DB.settings.debug then
        rawPrint("|cffaaaaaaGRM335 debug:|r " .. tostring(message or ""))
    end
end

function GRM335.On(eventName, callback)
    if type(eventName) ~= "string" or type(callback) ~= "function" then
        return
    end
    local handlers = GRM335.Handlers[eventName]
    if not handlers then
        handlers = {}
        GRM335.Handlers[eventName] = handlers
    end
    handlers[#handlers + 1] = callback
end

function GRM335.Emit(eventName, ...)
    local handlers = GRM335.Handlers[eventName]
    if not handlers then
        return
    end
    for index = 1, #handlers do
        local ok, err = pcall(handlers[index], ...)
        if not ok then
            GRM335.Error("event " .. tostring(eventName) .. " failed: " .. tostring(err))
        end
    end
end
