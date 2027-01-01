-- Rebuilds P.PROFILE_HISTORY in Profiles.lua: what the profile strings of past
-- releases held, as differences from the strings in Profiles.lua now. OakUI uses
-- it to tell a player's own changes apart on their first update from v2.7.16 or
-- older. Later versions record what they install, so none are added here.
--
-- Run it from the Retail folder each time a profile string in Profiles.lua changes:
--   lua build-profile-history.lua
-- It needs Lua 5.1, git with the release tags, and EllesmereUI next to OakUI.

local LAST = "v2.7.16"
local CLIENTS = {
    { key = "retail", first = "v2.6.9-EllesmereEdition", dps = "ELLESMERE_PROFILE", heals = "ELLESMERE_PROFILE_HEALS" },
    { key = "forever", first = "v2.7.3", dps = "ELLESMERE_PROFILE_FOREVER", heals = "ELLESMERE_PROFILE_FOREVER_HEALS" },
}
local REMOVED = "\1nil"

local function ReadFile(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

-- EllesmereUI's own string format.
local EUI = arg[1] or "../EllesmereUI/"
strmatch = string.match
local LibDeflate = assert(loadfile(EUI .. "Libs/LibDeflate/LibDeflate.lua"))() or LibDeflate
local source = ReadFile(EUI .. "EllesmereUI_Profiles.lua")
local first = assert(source:find("local Serializer = {}", 1, true))
local last = assert(source:find("EllesmereUI._Serializer = Serializer", first, true))
local Serializer = assert(loadstring(source:sub(first, last - 1) .. "\nreturn Serializer"))()

local function Decode(text)
    return Serializer.Deserialize(LibDeflate:DecompressDeflate(LibDeflate:DecodeForPrint(text:sub(6)))).data
end

-- The parts and player records the addon itself works with.
local import = ReadFile("EllesmereSelectiveImport.lua")
local function ReadList(name)
    local body = assert(import:match("\nlocal " .. name .. " = (%b{})"), name)
    return assert(loadstring("return " .. body))()
end
local PARTS, PLAYER_RECORDS = ReadList("PARTS"), ReadList("PLAYER_RECORDS")

-- Older strings also carried lists by character, with names and realms.
local function DropCharacters(source)
    for key, value in pairs(source) do
        if key == "characters" or key == "chars" or type(key) == "string" and (key:match("^%u[^%s%.]* ?%- ?%u%a+") or key:match("^Player%-%d")) then
            source[key] = nil
        elseif type(value) == "table" then
            DropCharacters(value)
        end
    end
end

-- Only what an update can touch, without anything from Oak's own play.
local function Trim(data)
    local trimmed = { addons = {}, fonts = data.fonts, euiAccent = data.euiAccent, cdmSpells = data.cdmSpells, unlockLayout = {} }
    for _, part in ipairs(PARTS) do trimmed.addons[part.key] = data.addons[part.key] end
    for folder, keys in pairs(PLAYER_RECORDS) do
        for _, key in ipairs(keys) do
            if trimmed.addons[folder] then trimmed.addons[folder][key] = nil end
        end
    end
    DropCharacters(trimmed)
    for _, key in ipairs({ "anchors", "widthMatch", "heightMatch" }) do
        trimmed.unlockLayout[key] = data.unlockLayout and data.unlockLayout[key]
    end
    return trimmed
end

-- What turns newer into older.
local function Difference(older, newer)
    local difference = {}
    for key, value in pairs(older) do
        local other = newer[key]
        if type(value) == "table" and type(other) == "table" then
            local inner = Difference(value, other)
            if next(inner) ~= nil then difference[key] = inner end
        elseif value ~= other then
            difference[key] = value
        end
    end
    for key in pairs(newer) do
        if older[key] == nil then difference[key] = REMOVED end
    end
    return difference
end

-- The same sum as Digest in EllesmereSelectiveImport.lua.
local function Digest(text)
    local hash = 5381
    text = "string" .. text
    for index = 1, #text do hash = (hash * 33 + text:byte(index)) % 4294967296 end
    return hash
end

local function FindString(text, name)
    return text:match("\nP%." .. name .. " *=[^\n]-(!EUI_[^\"%]%s]+)")
end

local function Run(command)
    local pipe = assert(io.popen(command))
    local text = pipe:read("*a")
    pipe:close()
    return text
end

local tags, sources = {}, {}
for tag in Run("git tag --sort=-creatordate"):gmatch("%S+") do tags[#tags + 1] = tag end

local profiles = ReadFile("Profiles.lua")
local lines = {}
for _, client in ipairs(CLIENTS) do
    local history = { base = {} }
    for _, role in ipairs({ "dps", "heals" }) do
        local current = assert(FindString(profiles, client[role]), client[role])
        history.base[role], history[role] = Digest(current), {}
        local newer, seen, isCovered = Trim(Decode(current)), nil, false
        for _, tag in ipairs(tags) do
            if tag == LAST then isCovered = true end
            if isCovered then
                sources[tag] = sources[tag] or Run("git show " .. tag .. ":Profiles.lua")
                local text = FindString(sources[tag], client[role])
                if text and text ~= seen then
                    seen = text
                    local older = Trim(Decode(text))
                    table.insert(history[role], { version = tag:match("^v([%d%.]+)"), difference = Difference(older, newer) })
                    newer = older
                end
            end
            if tag == client.first then break end
        end
    end
    local packed = Serializer.Serialize({ version = 3, data = { addons = {}, history = history } })
    local text = "!EUI_" .. LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(packed, { level = 9 }))
    lines[#lines + 1] = "    " .. client.key .. " = \"" .. text .. "\","
    print(client.key, #history.dps .. " + " .. #history.heals .. " strings", math.ceil(#text / 1024) .. " KB")
end

local isCRLF = profiles:find("\r\n", 1, true) ~= nil
local block = "-- PROFILE HISTORY: made by build-profile-history.lua\nP.PROFILE_HISTORY = {\n" .. table.concat(lines, "\n") .. "\n}\n-- END PROFILE HISTORY\n"
if isCRLF then block = block:gsub("\n", "\r\n") end
local from = profiles:find("-- PROFILE HISTORY: made by", 1, true)
local result
if from then
    local _, to = assert(profiles:find("-- END PROFILE HISTORY\r?\n", from))
    result = profiles:sub(1, from - 1) .. block .. profiles:sub(to + 1)
else
    local at = assert(profiles:find("-- Plain names for the settings an update changes", 1, true))
    result = profiles:sub(1, at - 1) .. block .. (isCRLF and "\r\n" or "\n") .. profiles:sub(at)
end
assert(loadstring(result))
local file = assert(io.open("Profiles.lua", "wb"))
file:write(result)
file:close()
