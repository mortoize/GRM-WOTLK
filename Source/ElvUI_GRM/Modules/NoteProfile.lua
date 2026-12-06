-- Read-only interpretation of informal roster notes. NoteSemantics owns write checks.
if not GRM335 or not GRM335.Enabled then return end

local G = GRM335
local P, M = G.Profile, G.SpecModel
local cache, cacheSize = {}, 0
local aliases = {
    SHAMAN = {cement="Enha", encha="Enha", spellhance="Enha", rshaman="Resto"},
    WARRIOR = {furry="Fury", fwarr="Fury", awarr="Arms"},
    DRUID = {boomie="Boomy", bumi="Boomy", bal="Boomy", balanc="Boomy",
        balnance="Boomy", maci="Bear", guardian="Bear", cica="Cat"},
    PRIEST = {dis="Disc", holly="Holy"},
    PALADIN = {hpal="Holy"},
    DEATHKNIGHT = {["blood tank"]="BDK"},
    HUNTER = {survi="SV"},
    ROGUE = {crog="Combat", cr="Combat"},
}

local tankSpecs = {PALADIN="Prot", WARRIOR="Prot", DRUID="Bear", DEATHKNIGHT="BDK"}

local function specToken(class, word)
    local namedSpec = word:match("^(.+)%s+tank$") or word:match("^tank%s+(.+)$")
    if namedSpec and M.Id(class, namedSpec) then return M.Normalize(class, namedSpec) end
    if word == "tank" then return tankSpecs[class] end
    local custom = aliases[class] and aliases[class][word]
    if custom then return custom end
    if M.Id(class, word) then return M.Normalize(class, word) end
end

local function readScore(text, first, word, class)
    if not word:match("^%d") then return end
    local tail = text:sub(first)
    local value = tail:match("^%d+[.,]%d+k?") or tail:match("^%d+[.,]k")
        or tail:match("^%d+k") or tail:match("^%d+")
    if not value then return end
    local last = first + #value - 1
    local attached = text:sub(last+1):match("^%a+")
    if attached and not specToken(class, attached) then
        -- The leading k can be part of an unrelated word rather than a suffix.
        return
    end
    if text:sub(last+1,last+1):match("[%d%.]") then return end
    local numeric = tonumber((value:gsub("k$", ""):gsub(",", ".")))
    if not numeric then return end
    local hasSuffix = value:sub(-1) == "k"
    local decimal = value:find("[.,]") ~= nil
    local prefix = text:sub(1, first-1)
    local suffix = text:sub(last+1)
    local explicit = hasSuffix or prefix:match("%f[%a]gs%s*[:=]?%s*$")
        or prefix:match("%f[%a]gearscore%s*[:=]?%s*$")
        or suffix:match("^%s*gs%f[^%a]")
    local before = prefix:match("(%a+)%s*$")
    local after = suffix:match("^%s*(%a+)")
    local nearSpec = (before and specToken(class,before)) or (after and specToken(class,after))
    local score = numeric
    if numeric < 10 and (hasSuffix or decimal or nearSpec) then score = numeric * 1000
    elseif hasSuffix and not (nearSpec and numeric >= 1000) then return end
    if score < 1000 or score > 9999 then return end
    if not explicit and not decimal and not nearSpec and not text:match("^%s*%d+%s*$") then return end
    return math.floor(score+0.5), last
end

local function parse(note, class)
    if note == "" or G.OfficerNote.Parse(note).provider then return {} end
    local text = note:lower():gsub("%b()", " ")
    local specs, scores = {}, {}
    local position = 1
    while position <= #text do
        local first, last, word = text:find("([%w]+)", position)
        if not first then break end
        local score, ending = readScore(text, first, word, class)
        if score then
            scores[#scores+1] = {value=score, first=first, last=ending}
            last = ending
        else
            local phrase = text:sub(first):match("^%a+[%s%-]+%a+[%s%-]+%a+")
            local spec = phrase and specToken(class,phrase)
            if not spec then
                phrase = text:sub(first):match("^%a+[%s%-]+%a+")
                spec = phrase and specToken(class,phrase)
            end
            if spec then last=first+#phrase-1 else spec=specToken(class,word) end
            if spec then
                specs[#specs+1] = {value=spec, first=first, last=last}
            end
        end
        position = last+1
    end

    local result = {}
    if #specs > 2 or #scores > 2 then return result end
    for index, spec in ipairs(specs) do result[index] = {spec=spec.value} end
    if #specs == #scores or #specs == 0 then
        for index, score in ipairs(scores) do
            result[index] = result[index] or {}
            result[index].score = score.value
        end
    elseif #specs == 1 and #scores == 2 then
        local spec, match = specs[1]
        for index, score in ipairs(scores) do
            local between = spec.last < score.first and text:sub(spec.last+1,score.first-1)
                or text:sub(score.last+1,spec.first-1)
            if between:match("^%s*$") then
                if match then return result end
                match = index
            end
        end
        if match then result[1].score = scores[match].value end
    elseif #scores == 1 then
        local score = scores[1]
        local match
        for index, spec in ipairs(specs) do
            local between = spec.last < score.first and text:sub(spec.last+1,score.first-1)
                or text:sub(score.last+1,spec.first-1)
            if between:match("^%s*$") then
                if match then return result end
                match = index
            end
        end
        if match then result[match].score=score.value end
    end
    return result
end

function P.ReadNoteBuilds(note, class)
    note, class = tostring(note or ""), tostring(class or ""):upper()
    if note == "" then return nil end
    local key = class .. "\0" .. note
    local builds = cache[key]
    if not builds then
        if cacheSize >= 128 then cache, cacheSize = {}, 0 end
        builds = parse(note, class)
        cache[key], cacheSize = builds, cacheSize+1
    end
    return builds
end

function P.GetNoteBuild(record, index, expectedSpec)
    if not record then return end
    local function fromNote(note)
        local builds = P.ReadNoteBuilds(note,record.classFile)
        if not builds then return end
        if not expectedSpec or expectedSpec == "" then return builds[index] end
        local id = M.Id(record.classFile,expectedSpec)
        if not id then return end
        local match
        for _, build in ipairs(builds) do
            if M.Id(record.classFile,build.spec) == id then
                if match then return end
                match = build
            end
        end
        return match
    end
    local build = fromNote(record.publicNote)
    if build and build.score and build.spec then return build,"Guild Note" end
    if G.Roster.CanViewOfficerNotes() then
        local officer = fromNote(record.officerNote)
        if officer and (not build or (not build.score and officer.score and
            (not build.spec or build.spec == officer.spec))) then return officer,"Officer Note" end
    end
    if build then return build,"Guild Note" end
end
