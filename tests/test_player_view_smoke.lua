-- Run from the addon root: luajit tests/test_player_view_smoke.lua
-- Stand in for the engine's identified item and generated monster, then use
-- the addon's real GameState/Object wrappers and both naming hooks.
local real_dofile = dofile
function dofile(path)
	path = path:gsub("^/data%-chn%-mod/", "data/"):gsub("^/hooks/chn%-mod/", "hooks/")
	return real_dofile(path)
end

config = { settings = { locale = "zh_hans" } }
package.loaded["engine.DamageType"] = { FIRE = "FIRE" }
local translations = {
	["orc archer"] = "兽人弓箭手",
	["skeleton warrior"] = "骷髅战士",
	["fire wyrm"] = "火焰巨龙",
}
function _t(s) return translations[s] or s end
function string.tformat(fmt, personal, base)
	assert(fmt == "%s the %s")
	return base .. " " .. personal
end

local Object = {}
function Object:isIdentified() return true end
function Object:getName() return _t(self.name, "entity name") end
loadPrevious = function() return Object end
dofile("superload/mod/class/Object.lua")

local state = {}
game = { state = state }
function state:generateRandart(obj) return obj end
function state:createRandomBoss(base, data)
	local name = data.name_scheme and data.name_scheme:gsub("#rng#", data.personal)
		or ("%s the %s"):tformat(data.personal, _t(base.name))
	return {
		randboss = true, rank = data.rank, name = name, unique = name,
		define_as = "RND_BOSS_" .. name:upper():gsub("[^A-Z]", "_"),
	}
end
loadPrevious = function() return state end
dofile("superload/mod/class/GameState.lua")

local count = 0
local function show(label, name)
	count = count + 1
	print(("[%02d] %s  %s"):format(count, label, name))
end

-- Lua 5.1 patterns operate on bytes. All Chinese name pools use U+4E00–U+9FFF.
local function chinese(s)
	return s and s ~= "" and s:gsub("[\228-\233][\128-\191][\128-\191]", "") == ""
end

local function item(kind, subtype, tier, short, name)
	return setmetatable({
		type = kind, subtype = subtype, material_level = tier, short_name = short,
		randart = true, name = name, unique = name, define_as = name:upper():gsub("[^A-Z]", "_"),
	}, { __index = Object })
end

local function check_item(label, obj, head, expected_title)
	local name = obj:getName()
	local title = name:match("^" .. head .. "「(.-)」$")
	if expected_title then
		assert(title == expected_title, ("%s 期望 %s「%s」，实际 %s"):format(label, head, expected_title, name))
	else
		assert(chinese(title), ("%s 期望 %s「中文名」，实际 %s"):format(label, head, name))
	end
	assert(obj:getName() == name, label .. " 重复查看时名称改变")
	show(label, name)
end

-- Independent of the hook's material and base tables. Jewelry uses copper
-- and gold at T1 and T3, where weapons and armor use iron and dwarven-steel.
local metals = {
	{"iron", "铁"}, {"steel", "钢"}, {"d.steel", "矮人钢"}, {"stralite", "蓝锆石"}, {"voratun", "沃瑞钽"},
}
local jewelry = { [1] = {"copper", "铜"}, [3] = {"gold", "金"} }

local function fresh(tier, material, kind, subtype, base)
	local short, prefix = unpack(material)
	local obj = item(kind, subtype, tier, short, short .. " " .. subtype .. " of Dawn")
	if kind == "weapon" then obj.combat = { element = "FIRE" } end
	state:generateRandart(obj)
	check_item("T" .. tier .. " " .. base, obj, prefix .. base)
end

for tier, metal in ipairs(metals) do
	fresh(tier, metal, "weapon", "longsword", "长剑")
	fresh(tier, metal, "armor", "heavy", "重甲")
	fresh(tier, jewelry[tier] or metal, "jewelry", "ring", "戒指")
end

-- Cults applies a mutation after generation and retains its own proper name.
local mutated = state:generateRandart(item("weapon", "longsword", 5, "voratun", "Nightfall"))
mutated.ego_list = { { { name = "mutation-voidweapon", fake_ego = true }, "object", true } }
mutated.name = "枯萎之子 Voidbane"
check_item("Cults 变异", mutated, "沃瑞钽长剑", "枯萎之子·Voidbane")

-- Load existing metadata directly. V2 also exercises missing short_name.
local function saved(version, obj, title, prefix)
	local text = "长剑「" .. title .. "」"
	obj.__chn_randart_name = {
		version = version, issued = version == 2, text = text,
		original = obj.name, unique = obj.unique, define_as = obj.define_as,
	}
	check_item("旧存档 V" .. version, obj, prefix .. "长剑", title)
	assert(obj.__chn_randart_name.text == text, "补显材质改写了存档名")
end
saved(1, item("weapon", "longsword", 3, "d.steel", "Wayfarer"), "旅人的信物", "矮人钢")
saved(2, item("weapon", "longsword", 5, nil, "Old Edge"), "古旧之锋芒", "沃瑞钽")

local function monster(label, base, data, prefix, epic)
	local actor = state:createRandomBoss(base, data)
	local name = _t(actor.name, "entity name")
	assert(name:sub(1, #prefix) == prefix, label .. " 称号异常 " .. name)
	local personal = name:sub(#prefix + 1)
	if epic then
		local first, last = personal:match("^(.+)·(.+)$")
		assert(chinese(first) and chinese(last), label .. " 姓名异常 " .. name)
	else
		assert(chinese(personal), label .. " 名字异常 " .. name)
	end
	show(label, name)
end
monster("稀有", { name = "orc archer", type = "humanoid", subtype = "orc" },
	{ rank = 3.2, personal = "GorKal" }, "兽人弓箭手 ", false)
monster("史诗", { name = "skeleton warrior", type = "undead", subtype = "skeleton" },
	{ rank = 3.5, personal = "MorFen" }, "骷髅战士 ", true)
monster("首领", { name = "fire wyrm", type = "dragon", subtype = "fire" },
	{ rank = 4, personal = "DarTor", name_scheme = "烈焰灾星#rng#" }, "烈焰灾星", true)

assert(count == 21)
print(("[PASS] 玩家视角渲染冒烟测试，共 %d 例"):format(count))
