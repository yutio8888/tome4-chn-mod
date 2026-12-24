# chn-mod — ToME4 汉化补充插件

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)

《ToME4 - Tales of Maj'Eyal》1.7.6 的中文本地化补充插件（Modified Chinese Translation）。

## 内容

| 部分 | 说明 |
|---|---|
| 核心 tome 译文 | 8,931 条覆盖/新增条目（相对官方中文 locale） |
| 引擎译文 | 228 条与官方中文 engine locale 不同的条目（游戏内对话框、日志、日期等；启动菜单仍为官方译文） |
| 官方 DLC 译文 | Ashes of Urh'Rok 743、Cults of Entropy 1,569、Embers of Rage 3,149、Possessors 208，共 5,669 条 |
| Nullpackreloaded 支持 | 443 条译文 + 特殊物品运行时挂钩 |
| 随机怪物/随机神器中文命名与游戏内「汉化」选项页 | 按种族文化分组的随机稀有/史诗/Boss 怪物中文命名、按材质与元素主题叙事词池生成的随机神器中文命名，以及游戏选项新增「汉化」设置页（两条独立实时开关，关闭即回退原名、重开还原中文名，不污染存档与随机数）（`data/chn_*.lua` + `hooks/random_boss_names.lua` + `hooks/random_artifact_names.lua` + `hooks/chn_options.lua`） |
| 运行时挂钩 | 角色面板、技能、出生描述、游戏选项等文本翻译注入；商店标题、按键分组、成就分类、自动探索中断原因、使用技能窗口、生物子类型「光」等硬编码文本的翻译与显示修正，以及 Embers 血流与自动修复系统的动态说明数值修正（`data/chn_supplement.lua` + `superload/` + `hooks/dynamic_desc_fixes.lua`） |

译文由 `tome4-chinese-translation` 工具链确定性构建（`tools/i18n publish`），
每次发布同步此仓库的 `data/locales/zh_hans.lua`。

## 安装

1. 从 [Release](https://github.com/yutio8888/tome4-chn-mod/releases) 下载 `tome-chn-mod.teaa`
2. 将它放入游戏 `game/addons/` 目录，不需要解压
   （也可以直接使用源码：把本仓库放到 `game/addons/tome-chn-mod/`；游戏只识别以 `tome-` 开头的插件名）
3. 同一插件只保留一份：升级前删除旧的 `tome-chn-mod.teaa` 或 `tome-chn-mod/` 目录，否则游戏会报 Duplicate Addon
4. 启动游戏，在 addons 菜单勾选 chn-mod
5. 游戏语言需选择简体中文（zh_hans）

## 许可

本插件是 ToME4 及其官方 DLC（Copyright (C) 2009-2019 Nicolas Casalini "DarkGod"，
GPL v3 or later）的中文本地化衍生作品，按 **GNU GPL v3（或任何更新版本）** 发布，
详见 `init.lua` 头部声明。译文版权归各自译者所有，按相同许可授权。
