<h1 align="center"><img src="docs/images/hero.gif" width="100%" alt="pd-ime：先用英文输入 dragon，按 B 键删除，再依次用拼音输入「龙」、用注音输入「龍」、用五十音和摇把选出「竜」，最后把光标移到最前面，用韩语插入「용」"></h1>

[English](README.md) | 简体中文 | [繁體中文](README.zh-Hant.md) | [日本語](README.ja.md) | [한국어](README.ko.md)

开箱即用的 Playdate 输入法组件，内置中文（简繁体）、日语和韩语输入法、多语言 UI 及字体，可嵌入到基于 Lua 开发的 Playdate 游戏/应用中。

玩家通过十字键和 A、B 键输入文字、确认候选字，支持多种语言混合输入。

## 特性

- **开箱即用**：解压、导入即可调用，无需额外设置或 `pdc` 编译参数。
- **动态输入法列表**：自动列出游戏打包的语言，玩家可随时切换，已输入的内容会保留。
- **通用键盘布局**：拼音、罗马字和英文使用 QWERTY 布局，注音和韩语使用各自的标准键盘，假名按五十音表排列。
- **按需打包**：只打包需要的语言。全部语言共 749 KB，含字体。
- **性能稳定**：Playdate 实机测试保持 30 fps。
- **可定制**：字体、边框、界面文字和输入长度都可以按游戏需要调整。
- **响应式布局**：默认按照 400 × 240 屏幕设计，可自动适应更大的窗口。
- **支持 LÖVE**：额外加入一个文件，即可在 [LÖVE 游戏](docs/love.md)中用手柄输入，界面与 Playdate 上一致。

## 支持的语言

| 语言 | 输入方式 | 游戏体积 | 下载 |
| --- | --- | --- | --- |
| 简体中文 | 全拼 | 202 KB | [pd-ime-zh-hans.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip) |
| 繁体中文 | 注音、全拼 | 316 KB | [pd-ime-zh-hant.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hant.zip) |
| 日语 | 五十音、罗马字 | 263 KB | [pd-ime-ja.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ja.zip) |
| 韩语 | 标准键盘（두벌식） | 117 KB | [pd-ime-ko.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ko.zip) |
| 英语 | 字母 | 50 KB | [pd-ime-en.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-en.zip) |
| **全部语言** | | 749 KB | [pd-ime-all.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-all.zip) |

输入法界面支持英语、简体中文、繁体中文、日语和韩语。日语输入支持片假名和单个汉字，暂不支持整词转换。

## 界面示例

| 拼音 | 注音 |
| --- | --- |
| ![拼音](docs/images/pinyin.png) | ![注音](docs/images/zhuyin.png) |
| **五十音** | **罗马字** |
| ![五十音](docs/images/kana.png) | ![罗马字](docs/images/romaji.png) |
| **韩语** | **输入法列表** |
| ![韩语](docs/images/korean.png) | ![输入法列表](docs/images/methods.png) |

## 快速开始

1. 把所需语言的 zip 包解压到游戏的 source 文件夹：

	```sh
	curl -LO https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip
	unzip pd-ime-zh-hans.zip -d source
	```

2. 按 A 键调用输入法，完成后显示名字：

	```lua
	import "pd-ime/zh-hans-pinyin"
	import "pd-ime/fonts/zh-hans"

	local name, keyboard = "", nil

	function playdate.update()
		if keyboard then
			keyboard:update()
		elseif playdate.buttonJustPressed(playdate.kButtonA) then
			keyboard = PdIme.new({
				title = "名字",
				onDone = function(text)
					name = text or name -- 玩家取消时 text 的值为 nil
					keyboard = nil
				end,
			})
		end

		if keyboard then
			keyboard:draw()
		else
			playdate.graphics.clear()
			PdIme.drawText(name, 20, 20)
		end
	end
	```

也可以先下载[示例游戏](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-example.pdx.zip)，在模拟器或实机上体验全部输入法。

## 文档

以下文档为英文。

- [安装](docs/installation.md)：多语言组合、精简体积、git 子模块、升级
- [API 参考](docs/api.md)：全部选项和函数
- [定制](docs/customization.md)：输入法、界面文字、字体、边框、输入长度
- [测试](docs/testing.md)：用脚本验证游戏中的输入法
- [参与贡献](docs/contributing.md)：添加输入法或界面语言
- [AGENTS.md](AGENTS.md)：供 AI 编程助手使用

## 许可证

代码采用 [MIT 许可证](LICENSE)。数据和字体来自其他开源项目，保留[各自的许可证](licenses)，已包含在下载包中，会随游戏一起打包。

Playdate 是 Panic 的商标，pd-ime 并非 Panic 的官方项目。
