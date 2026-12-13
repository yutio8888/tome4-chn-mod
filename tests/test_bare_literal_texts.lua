-- Regression test for the bare-literal fixes in hooks/load.lua and
-- data/chn_supplement.lua (LuaJIT / Lua 5.1).
--
-- Loads the real data/chn_supplement.lua and hooks/load.lua; only the engine
-- modules they touch are stubbed. Checks:
--   * every new supplement entry is present and keeps its source exactly;
--   * Clarity's appended English sentence is replaced, and the text is left
--     untouched when the sentence is absent or untranslated;
--   * Entity:loadList translates use_simple.name and leaves unknown names,
--     non-string names and other fields alone.
--
-- Run: luajit tests/test_bare_literal_texts.lua   (from the addon root)

local function check(cond, label)
    if not cond then error("FAIL: "..label, 2) end
    print("ok   "..label)
end

-- translation table filled from the real supplement file
local T = {}
_G._t = function(s) return s ~= nil and T[s] or s end
do
    local chunk = assert(loadfile("data/chn_supplement.lua"))
    setfenv(chunk, setmetatable({
        locale = function() end,
        section = function() end,
        t = function(src, dst) T[src] = dst end,
    }, {__index = _G}))
    chunk()
end

local TAIL = " Exceptional focus on this talent can suppress your solipsism threshold."
local expected = {
    "Allows you to have an energy pool. Energy is used to perform psionic manipulations.",
    "Allows you to have a Feedback pool. Feedback is used to power feedback and discharge talents.",
    "Allows you to have a mana pool. Mana is used to cast all spells.",
    "Allows you to have a soul pool. Souls are used to cast necrotic spells.",
    "Allows you to have a vim pool. Vim is used by corruptions.",
    "Allows you to have a stamina pool. Stamina is used to activate special combat attacks.",
    "Allows you to have an equilibrium pool. Equilibrium is used to measure your balance with nature and the use of wild gifts.",
    "Allows you to have a positive energy pool.",
    "Allows you to have a negative energy pool.",
    "Allows you to have a hate pool.",
    "Allows you to have a paradox pool.",
    "Yeti SMASH!",
    "Move along, nothing to see",
    "This should not be shown, oops.",
    TAIL,
    "quaff the elixir",
}
for _, s in ipairs(expected) do
    check(type(T[s]) == "string" and T[s] ~= s and not T[s]:find("%a%a%a"), "supplement: "..s:sub(1, 40))
end

-- engine stubs used by hooks/load.lua
local hooks = {}
local clarity_body = "对唯我论的掌握让你的思维更加清晰。"
local clarity = {info = function() return clarity_body..TAIL end}
local modules = {
    ["engine.I18N"] = {loadLocale = function() end},
    ["engine.class"] = {bindHook = function(_, name, f) hooks[name] = f end},
    ["engine.i18nhelper"] = {},
    ["engine.interface.ActorTemporaryEffects"] = {tempeffect_def = {}},
    ["engine.interface.ActorTalents"] = {talents_def = {T_CLARITY = clarity}},
    ["engine.Birther"] = {birth_descriptor_def = {}},
}
local real_require = require
_G.require = function(name)
    if modules[name] then return modules[name] end
    if name == "engine.interface.ActorResource" then error("not stubbed") end
    return real_require(name)
end
_G.dofile = function()
    return {install = function() end, fixTooltip = function() end, installPredator = function() end}
end
_G.engine = {ui = {Dialog = {listPopup = function() end}}}

assert(loadfile("hooks/load.lua"))()
check(type(hooks["ToME:load"]) == "function" and type(hooks["Entity:loadList"]) == "function", "hooks bound")

-- Clarity
hooks["ToME:load"](nil, {})
check(clarity.info() == clarity_body..T[TAIL], "Clarity: appended sentence translated")
check(clarity.__chn_clarity == true, "Clarity: marked as patched")
local wrapped = clarity.info
hooks["ToME:load"](nil, {})
check(clarity.info == wrapped, "Clarity: second ToME:load does not wrap again")
local saved = T[TAIL]
T[TAIL] = nil
check(clarity.info() == clarity_body..TAIL, "Clarity: untranslated sentence left as is")
T[TAIL] = saved
clarity.__chn_clarity, clarity.info = nil, function() return "低等级时没有附加句。" end
hooks["ToME:load"](nil, {})
check(clarity.info() == "低等级时没有附加句。", "Clarity: text without the sentence unchanged")

-- Entity:loadList
local fn = function() end
local elixir = {name = "Potion of Martial Prowess", use_simple = {name = "quaff the elixir", use = fn}}
local other = {use_simple = {name = "do something unknown"}}
local computed = {use_simple = {name = fn}}
local plain = {name = "plain"}
local res = {elixir, other, computed, plain, POTION = elixir}
hooks["Entity:loadList"](nil, {file = "/data/zones/infinite-dungeon/objects.lua", res = res})
check(elixir.use_simple.name == T["quaff the elixir"], "loadList: use_simple.name translated")
check(elixir.use_simple.use == fn and elixir.name == "Potion of Martial Prowess", "loadList: other fields untouched")
check(other.use_simple.name == "do something unknown", "loadList: unknown name unchanged")
check(computed.use_simple.name == fn, "loadList: function name untouched")
check(plain.use_simple == nil, "loadList: entities without use_simple untouched")
hooks["Entity:loadList"](nil, {file = "x.lua", res = nil})
check(true, "loadList: missing res tolerated")

print("all bare-literal checks passed")
