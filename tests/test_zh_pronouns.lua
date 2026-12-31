-- Run from the addon root with LuaJIT or Lua 5.1.
local function check(cond, label)
    if not cond then error("FAIL: "..label, 2) end
    print("ok   "..label)
end

config = {settings = {locale = "zh_hans"}}
local zh = {
    she = "她", her = "她的", him = "他", it = "它",
    ["Catch @himher@!"] = "抓住@himher@！",
    ["Remove @himher@!"] = "干掉@himher@！",
    ["Destroy @himher@!"] = "消灭@himher@！",
    ["Move along, nothing to see"] = "快走，没什么好看的",
}
function _t(s) return config.settings.locale == "zh_hans" and zh[s] or s end

-- Mirror engine/utils.lua and engine/Actor.lua. Use a sentinel to check
-- delegation of nil without depending on the engine's error message.
function string.him_her(actor)
    if not actor then return "nil delegated" end
    if actor.female then return _t"her" end
    return actor.neuter and _t"it" or _t"him"
end
function string.his_her(actor)
    if actor.female then return _t"her" end
    return actor.neuter and _t"its" or _t"his"
end
local Actor = {}
function Actor:him_her() return string.him_her(self) end
local male = setmetatable({}, {__index = Actor})
local female = setmetatable({female = true}, {__index = Actor})
local neuter = setmetatable({neuter = true}, {__index = Actor})

-- Load the real hooks, stubbing unrelated engine and addon modules.
package.loaded["engine.I18N"] = {loadLocale = function() end}
package.loaded["engine.class"] = {bindHook = function() end}
package.loaded["engine.i18nhelper"] = {}
engine = {ui = {Dialog = {}}}
local real_dofile = dofile
function dofile(path)
    if path == "/hooks/chn-mod/dynamic_desc_fixes.lua" then
        return real_dofile("hooks/dynamic_desc_fixes.lua")
    end
    return {install = function() end}
end
local load_hooks = assert(loadfile("hooks/load.lua"))
load_hooks()
local wrapped = string.him_her
load_hooks()
check(string.him_her == wrapped, "second load does not wrap him_her again")

local function objective(actor, expected)
    check(string.him_her(actor) == expected and actor:him_her() == expected,
        config.settings.locale.." string and actor: "..expected)
end
objective(male, "他")
objective(female, "她")
objective(neuter, "它")
check(string.him_her(nil) == "nil delegated", "nil passed to original")
check(string.his_her(female) == "她的" and _t"her" == "她的", "possessive unchanged")

function loadPrevious()
    return {doEmote = function(self, text, duration) return text, duration end}
end
local NPC = real_dofile("superload/mod/class/NPC.lua")
local guard = setmetatable({}, {__index = NPC})
local function shout(actor, expected)
    -- As in NPC:checkAngered, the substitution happens before doEmote.
    local text, duration = guard:doEmote(guard.anger_emote:gsub("@himher@", actor.female and _t"her" or _t"him"), 30)
    check(text == expected and duration == 30, "guard: "..expected)
end
for _, verb in ipairs{"Catch", "Remove", "Destroy"} do
    local template = _t(verb.." @himher@!")
    guard.anger_emote = template
    shout(female, (template:gsub("@himher@", "她")))
    shout(male, (template:gsub("@himher@", "他")))
    shout(female, (template:gsub("@himher@", "她")))
    check(guard.anger_emote == template, verb.." template unchanged")
end
local ordinary = "她的命令是抓住她的！"
check(guard:doEmote(ordinary) == ordinary, "no partial match in ordinary dialogue")
check(guard:doEmote("Move along, nothing to see") == "快走，没什么好看的", "bare literal translated")

config.settings.locale = "en_US"
objective(male, "him")
objective(female, "her")
objective(neuter, "it")
guard.anger_emote = "Catch @himher@!"
shout(female, "Catch her!")
shout(male, "Catch him!")
check(guard:doEmote("抓住她的！") == "抓住她的！", "Chinese text unchanged outside zh_hans")
print("all pronoun checks passed")
