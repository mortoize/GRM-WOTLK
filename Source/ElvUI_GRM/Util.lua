if not GRM335 or not GRM335.Enabled then return end

local Util = {}
GRM335.Util = Util
GRM335.Modules.Util = true

local timerFrame = CreateFrame("Frame", "GRM335TimerFrame")
local timers = {}
local timerId = 0
timerFrame:Hide()

function Util.Trim(value)
    return tostring(value or ""):match("^%s*(.-)%s*$") or ""
end

function Util.Lower(value)
    return string.lower(tostring(value or ""))
end

function Util.ShortName(name)
    return tostring(name or ""):match("^([^%-]+)") or tostring(name or "")
end

function Util.NormalizeName(name)
    return string.lower(Util.ShortName(Util.Trim(name)))
end

function Util.NormalizeRealm(realm)
    local value = tostring(realm or GetRealmName() or "")
    value = string.lower(value)
    value = string.gsub(value, "[%s%p]", "")
    return value
end

function Util.CharacterKey(name, realm)
    local normalizedName = Util.NormalizeName(name)
    if normalizedName == "" then return "" end
    return Util.NormalizeRealm(realm) .. ":" .. normalizedName
end

function Util.NormalizeCharacterKey(value, defaultRealm)
    local text = Util.Trim(value)
    if text == "" then return "" end
    local realmPart, namePart = string.match(text, "^([^:]+):(.+)$")
    if namePart then
        local normalizedName = Util.NormalizeName(namePart)
        if normalizedName == "" then return "" end
        return Util.NormalizeRealm(realmPart) .. ":" .. normalizedName
    end
    return Util.CharacterKey(Util.ShortName(text), defaultRealm)
end

function Util.GuildKey(guildName, realm)
    local normalizedGuild = string.lower(Util.Trim(guildName))
    normalizedGuild = string.gsub(normalizedGuild, "%s+", " ")
    return Util.NormalizeRealm(realm) .. ":" .. normalizedGuild
end

function Util.PlayerName()
    return UnitName("player") or "Unknown"
end

function Util.Now()
    if time then return time() end
    return 0
end

function Util.DeepCopy(source, seen)
    if type(source) ~= "table" then return source end
    seen = seen or {}
    if seen[source] then return seen[source] end
    local result = {}
    seen[source] = result
    for key, value in pairs(source) do
        result[Util.DeepCopy(key, seen)] = Util.DeepCopy(value, seen)
    end
    return result
end

function Util.Wipe(target)
    if type(target) ~= "table" then return target end
    for key in pairs(target) do target[key] = nil end
    return target
end

function Util.TableCount(value)
    local count = 0
    if type(value) == "table" then
        for _ in pairs(value) do count = count + 1 end
    end
    return count
end

function Util.ArrayContains(values, expected)
    if type(values) ~= "table" then return false end
    for index = 1, #values do
        if values[index] == expected then return true end
    end
    return false
end

function Util.Split(value, delimiter)
    local result = {}
    local text = tostring(value or "")
    delimiter = delimiter or ","
    if text == "" then return result end
    local position = 1
    while true do
        local first, last = string.find(text, delimiter, position, true)
        if not first then
            result[#result + 1] = string.sub(text, position)
            break
        end
        result[#result + 1] = string.sub(text, position, first - 1)
        position = last + 1
    end
    return result
end

function Util.Join(values, delimiter)
    return table.concat(values or {}, delimiter or ",")
end

function Util.SortedKeys(value)
    local keys = {}
    if type(value) == "table" then
        for key in pairs(value) do keys[#keys + 1] = key end
    end
    table.sort(keys, function(left, right)
        local lt, rt = type(left), type(right)
        if lt == rt then return tostring(left) < tostring(right) end
        return lt < rt
    end)
    return keys
end

function Util.Clamp(value, minimum, maximum)
    local number = tonumber(value) or minimum
    if number < minimum then return minimum end
    if number > maximum then return maximum end
    return number
end

function Util.SafeCall(callback, ...)
    if type(callback) ~= "function" then return false, "callback is not a function" end
    local ok, a, b, c, d = pcall(callback, ...)
    if not ok then
        GRM335.Error(a)
        return false, a
    end
    return true, a, b, c, d
end

function Util.Adler32(value)
    local text = tostring(value or "")
    local a, b = 1, 0
    local byte = string.byte
    local length, index = string.len(text), 1
    -- Eight successive Adler steps, with the same modulo at each group end.
    -- Intermediates are small exact integers: a<=67560 and b<=598860.
    while index + 7 <= length do
        local x1,x2,x3,x4,x5,x6,x7,x8 = byte(text,index,index+7)
        b = (b + 8*a + 8*x1 + 7*x2 + 6*x3 + 5*x4 + 4*x5 + 3*x6 + 2*x7 + x8) % 65521
        a = (a + x1 + x2 + x3 + x4 + x5 + x6 + x7 + x8) % 65521
        index = index + 8
    end
    for position = index, length do
        a = (a + byte(text,position)) % 65521
        b = (b + a) % 65521
    end
    return b * 65536 + a
end

function Util.HashHex(value)
    return string.format("%08X", Util.Adler32(value))
end

function Util.CompareRevision(left, right)
    if left == nil and right == nil then return 0 end
    if left == nil then return -1 end
    if right == nil then return 1 end
    local lc, rc = tonumber(left.c) or 0, tonumber(right.c) or 0
    if lc < rc then return -1 end
    if lc > rc then return 1 end
    local ln, rn = tostring(left.n or ""), tostring(right.n or "")
    if ln < rn then return -1 end
    if ln > rn then return 1 end
    return 0
end

function Util.RevisionText(revision)
    if not revision then return "0@unknown" end
    return tostring(revision.c or 0) .. "@" .. tostring(revision.n or "unknown")
end

function Util.FormatDate(epoch, includeTime)
    local value = tonumber(epoch)
    if not value or value <= 0 then return "-" end
    if includeTime then return date("%Y-%m-%d %H:%M", value) end
    return date("%Y-%m-%d", value)
end

function Util.FormatDuration(seconds)
    local value = math.max(0, math.floor(tonumber(seconds) or 0))
    local days = math.floor(value / 86400)
    value = value % 86400
    local hours = math.floor(value / 3600)
    value = value % 3600
    local minutes = math.floor(value / 60)
    if days > 0 then return tostring(days) .. "d " .. tostring(hours) .. "h" end
    if hours > 0 then return tostring(hours) .. "h " .. tostring(minutes) .. "m" end
    return tostring(minutes) .. "m"
end

function Util.ColorText(text, red, green, blue)
    local r = math.floor(Util.Clamp(red or 1, 0, 1) * 255)
    local g = math.floor(Util.Clamp(green or 1, 0, 1) * 255)
    local b = math.floor(Util.Clamp(blue or 1, 0, 1) * 255)
    return string.format("|cff%02x%02x%02x%s|r", r, g, b, tostring(text or ""))
end

function Util.ClassColor(classFile)
    local colors = RAID_CLASS_COLORS
    local color = colors and colors[classFile or ""]
    if color then return color.r, color.g, color.b end
    return 0.85, 0.85, 0.85
end

function Util.TokenizeQuery(query)
    local result = {}
    local text = Util.Trim(query)
    local buffer = {}
    local quote = nil
    local index = 1
    local length = string.len(text)

    local function flush()
        if #buffer == 0 then return end
        result[#result + 1] = table.concat(buffer)
        buffer = {}
    end

    while index <= length do
        local character = string.sub(text, index, index)
        if quote then
            if character == "\\" and index < length and string.sub(text, index + 1, index + 1) == quote then
                buffer[#buffer + 1] = quote
                index = index + 2
            elseif character == quote then
                quote = nil
                index = index + 1
            else
                buffer[#buffer + 1] = character
                index = index + 1
            end
        elseif character == '"' or character == "'" then
            quote = character
            index = index + 1
        elseif string.match(character, "%s") then
            flush()
            index = index + 1
        else
            buffer[#buffer + 1] = character
            index = index + 1
        end
    end
    flush()
    return result
end

function Util.GenerateId(prefix, seed)
    local player = Util.PlayerName()
    local material = tostring(seed or "") .. ":" .. player .. ":" .. tostring(Util.Now()) .. ":" .. tostring(GetTime and GetTime() or 0)
    return tostring(prefix or "ID") .. "-" .. Util.HashHex(material)
end

function Util.After(delay, callback)
    timerId = timerId + 1
    local handle = { id = timerId, cancelled = false }
    function handle:Cancel() self.cancelled = true end
    timers[#timers + 1] = {
        due = (GetTime and GetTime() or 0) + math.max(0, tonumber(delay) or 0),
        callback = callback,
        handle = handle,
    }
    timerFrame:Show()
    return handle
end

function Util.NewTicker(interval, callback)
    timerId = timerId + 1
    local normalized = math.max(0.05, tonumber(interval) or 1)
    local handle = { id = timerId, cancelled = false }
    function handle:Cancel() self.cancelled = true end
    timers[#timers + 1] = {
        due = (GetTime and GetTime() or 0) + normalized,
        callback = callback,
        handle = handle,
        interval = normalized,
    }
    timerFrame:Show()
    return handle
end

timerFrame.elapsed = 0
timerFrame:SetScript("OnUpdate", function(self, elapsed)
    -- Permanent maintenance timers used to make this frame scan the complete
    -- timer array on every rendered frame. WotLK is single-threaded, so even
    -- small background work shows up as frame pacing jitter when several addons
    -- do the same. A 50 ms scheduler quantum is more than precise enough for
    -- roster/UI/synchronization work and reduces idle timer overhead sharply.
    self.elapsed = (self.elapsed or 0) + (tonumber(elapsed) or 0)
    if self.elapsed < 0.05 then return end
    self.elapsed = 0

    local now = GetTime and GetTime() or 0
    local index = 1
    while index <= #timers do
        local item = timers[index]
        if item.handle.cancelled then
            table.remove(timers, index)
        elseif item.due <= now then
            table.remove(timers, index)
            Util.SafeCall(item.callback, item.handle)
            if item.interval and not item.handle.cancelled then
                item.due = now + item.interval
                timers[#timers + 1] = item
            end
        else
            index = index + 1
        end
    end
    if #timers == 0 then self:Hide() end
end)
