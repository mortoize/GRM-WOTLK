if not GRM335 or not GRM335.Enabled then return end

local Util = GRM335.Util
local Json = { Null = {} }
GRM335.Json = Json
GRM335.Modules.Json = true

local escapes = {
    ['"'] = '\\"',
    ['\\'] = '\\\\',
    ['\b'] = '\\b',
    ['\f'] = '\\f',
    ['\n'] = '\\n',
    ['\r'] = '\\r',
    ['\t'] = '\\t',
}

local function encodeString(value)
    return '"' .. string.gsub(value, '[%z\1-\31\\"]', function(character)
        return escapes[character] or string.format('\\u%04x', string.byte(character))
    end) .. '"'
end

local function isArray(value)
    local count, maximum = 0, 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key ~= math.floor(key) then return false, 0 end
        count = count + 1
        if key > maximum then maximum = key end
    end
    return maximum == count, maximum
end

local function encodeValue(value, stack)
    local valueType = type(value)
    if value == Json.Null or valueType == "nil" then return "null" end
    if valueType == "boolean" then return value and "true" or "false" end
    if valueType == "number" then
        if value ~= value or value == math.huge or value == -math.huge then return "null" end
        return tostring(value)
    end
    if valueType == "string" then return encodeString(value) end
    if valueType ~= "table" then error("cannot JSON encode " .. valueType, 2) end
    if stack[value] then error("cannot JSON encode cyclic table", 2) end
    stack[value] = true
    local array, length = isArray(value)
    local result = {}
    if array then
        for index = 1, length do result[#result + 1] = encodeValue(value[index], stack) end
        stack[value] = nil
        return "[" .. table.concat(result, ",") .. "]"
    end
    local keys = Util.SortedKeys(value)
    for index = 1, #keys do
        local key = keys[index]
        if type(key) == "string" or type(key) == "number" then
            result[#result + 1] = encodeString(tostring(key)) .. ":" .. encodeValue(value[key], stack)
        end
    end
    stack[value] = nil
    return "{" .. table.concat(result, ",") .. "}"
end

-- Optional built-in LuaJIT buffer; original data format and Lua 5.1 path.
local newTextBuffer
do
    if type(jit)=="table" and type(require)=="function" then
        local ok,module=pcall(require,"string.buffer")
        if ok and type(module)=="table" and type(module.new)=="function" then newTextBuffer=module.new end
    end
end
-- Native buffer writes a single stream instead of child JSON strings.
local function writeString(out,value,suffix)
    out:put('"', (string.gsub(value, '[%z\1-\31\\"]', function(character)
        return escapes[character] or string.format('\\u%04x', string.byte(character))
    end)), suffix)
end
local function writeBuffered(value,stack,out)
    local kind=type(value)
    if value==Json.Null or kind=="nil"then out:put("null");return end
    if kind=="boolean"then out:put(value and "true"or "false");return end
    if kind=="number"then out:put((value~=value or value==math.huge or value==-math.huge)and "null"or tostring(value));return end
    if kind=="string"then writeString(out,value,'"');return end
    if kind~="table"then error("cannot JSON encode "..kind,2)end
    if stack[value]then error("cannot JSON encode cyclic table",2)end
    stack[value]=true
    local array,length=isArray(value)
    if array then
        out:put("[")
        for i=1,length do if i>1 then out:put(",")end;writeBuffered(value[i],stack,out)end
        out:put("]")
    else
        out:put("{");local keys=Util.SortedKeys(value);local first=true
        for i=1,#keys do local key=keys[i]
            if type(key)=="string"or type(key)=="number"then
                if not first then out:put(",")end;first=false
                writeString(out,tostring(key),'":');writeBuffered(value[key],stack,out)
            end
        end
        out:put("}")
    end
    stack[value]=nil
end
function Json.Encode(value)
    if not newTextBuffer then return encodeValue(value,{})end
    local buffer=newTextBuffer();writeBuffered(value,{},buffer);return buffer:get()
end

local function decodeError(text, index, message)
    error("JSON decode error at byte " .. tostring(index) .. ": " .. tostring(message) .. " near '" .. string.sub(text, index, index + 24) .. "'", 0)
end

local function skipWhitespace(state)
    local text, length = state.text, state.length
    while state.index <= length and string.sub(text, state.index, state.index):match("%s") do
        state.index = state.index + 1
    end
end

local function parseString(state)
    local text = state.text
    state.index = state.index + 1
    local result = {}
    while state.index <= state.length do
        local character = string.sub(text, state.index, state.index)
        if character == '"' then
            state.index = state.index + 1
            return table.concat(result)
        end
        if character == "\\" then
            local escape = string.sub(text, state.index + 1, state.index + 1)
            local map = { ['"']='"', ['\\']='\\', ['/']='/', b='\b', f='\f', n='\n', r='\r', t='\t' }
            if map[escape] then
                result[#result + 1] = map[escape]
                state.index = state.index + 2
            elseif escape == "u" then
                local hex = string.sub(text, state.index + 2, state.index + 5)
                local code = tonumber(hex, 16)
                if not code then decodeError(text, state.index, "invalid unicode escape") end
                if code < 128 then
                    result[#result + 1] = string.char(code)
                elseif code < 2048 then
                    result[#result + 1] = string.char(192 + math.floor(code / 64), 128 + (code % 64))
                else
                    result[#result + 1] = string.char(224 + math.floor(code / 4096), 128 + (math.floor(code / 64) % 64), 128 + (code % 64))
                end
                state.index = state.index + 6
            else
                decodeError(text, state.index, "invalid escape")
            end
        else
            result[#result + 1] = character
            state.index = state.index + 1
        end
    end
    decodeError(text, state.index, "unterminated string")
end

local parseValue

local function parseArray(state)
    local result = {}
    state.index = state.index + 1
    skipWhitespace(state)
    if string.sub(state.text, state.index, state.index) == "]" then
        state.index = state.index + 1
        return result
    end
    while true do
        result[#result + 1] = parseValue(state)
        skipWhitespace(state)
        local character = string.sub(state.text, state.index, state.index)
        if character == "]" then
            state.index = state.index + 1
            return result
        end
        if character ~= "," then decodeError(state.text, state.index, "expected ',' or ']'") end
        state.index = state.index + 1
        skipWhitespace(state)
    end
end

local function parseObject(state)
    local result = {}
    state.index = state.index + 1
    skipWhitespace(state)
    if string.sub(state.text, state.index, state.index) == "}" then
        state.index = state.index + 1
        return result
    end
    while true do
        if string.sub(state.text, state.index, state.index) ~= '"' then decodeError(state.text, state.index, "expected object key") end
        local key = parseString(state)
        skipWhitespace(state)
        if string.sub(state.text, state.index, state.index) ~= ":" then decodeError(state.text, state.index, "expected ':'") end
        state.index = state.index + 1
        skipWhitespace(state)
        result[key] = parseValue(state)
        skipWhitespace(state)
        local character = string.sub(state.text, state.index, state.index)
        if character == "}" then
            state.index = state.index + 1
            return result
        end
        if character ~= "," then decodeError(state.text, state.index, "expected ',' or '}'") end
        state.index = state.index + 1
        skipWhitespace(state)
    end
end

local function parseNumber(state)
    local remaining = string.sub(state.text, state.index)
    local numberText = remaining:match("^-?%d+%.?%d*[eE]?[+-]?%d*")
    if not numberText or numberText == "" then decodeError(state.text, state.index, "invalid number") end
    local value = tonumber(numberText)
    if not value then decodeError(state.text, state.index, "invalid number") end
    state.index = state.index + string.len(numberText)
    return value
end

parseValue = function(state)
    skipWhitespace(state)
    local character = string.sub(state.text, state.index, state.index)
    if character == '"' then return parseString(state) end
    if character == "{" or character == "[" then
        state.depth=(state.depth or 0)+1
        if state.depth>24 then decodeError(state.text,state.index,"maximum nesting depth exceeded") end
        local value=character=="{" and parseObject(state) or parseArray(state)
        state.depth=state.depth-1
        return value
    end
    if character == "-" or character:match("%d") then return parseNumber(state) end
    local tail = string.sub(state.text, state.index)
    if string.sub(tail, 1, 4) == "true" then state.index = state.index + 4; return true end
    if string.sub(tail, 1, 5) == "false" then state.index = state.index + 5; return false end
    if string.sub(tail, 1, 4) == "null" then state.index = state.index + 4; return Json.Null end
    decodeError(state.text, state.index, "unexpected token")
end

function Json.Decode(text)
    if type(text) ~= "string" then return nil, "input must be a string" end
    local state = { text = text, length = string.len(text), index = 1 }
    local ok, value = pcall(parseValue, state)
    if not ok then return nil, value end
    skipWhitespace(state)
    if state.index <= state.length then return nil, "trailing JSON content at byte " .. tostring(state.index) end
    return value, nil
end
