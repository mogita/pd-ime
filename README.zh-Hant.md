# pd-ime

[English](README.md) | [简体中文](README.zh-Hans.md) | 繁體中文 | [日本語](README.ja.md) | [한국어](README.ko.md)

開箱即用的 Playdate 輸入法元件，內建中文（繁體、簡體）、日文和韓文輸入法、多語言介面與字型，可嵌入以 Lua 開發的 Playdate 遊戲或應用程式。

玩家用十字鍵和 A、B 鍵輸入文字、選擇候選字，支援多種語言混合輸入。

<p align="center"><img src="docs/images/demo.gif" width="400" alt="用拼音輸入「李」，切換到韓文，再輸入「한」"></p>

## 特色

- **開箱即用**：解壓縮、匯入就能呼叫，不需要額外設定或 `pdc` 編譯參數。
- **動態輸入法清單**：自動列出遊戲打包的語言，玩家可以隨時切換，已輸入的內容會保留。
- **按需打包**：只打包需要的語言。全部語言共 749 KB，含字型。
- **效能穩定**：在 Playdate 實機測試中維持 30 fps。
- **可自訂**：字型、外框、介面文字和輸入長度都能依遊戲需求調整。
- **響應式版面**：以 400 × 240 螢幕為基準設計，可自動適應更大的視窗。

## 支援的語言

| 語言 | 輸入方式 | 遊戲體積 | 下載 |
| --- | --- | --- | --- |
| 簡體中文 | 漢語拼音 | 201 KB | [pd-ime-zh-hans.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip) |
| 繁體中文 | 注音、漢語拼音 | 315 KB | [pd-ime-zh-hant.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hant.zip) |
| 日文 | 五十音、羅馬字 | 263 KB | [pd-ime-ja.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ja.zip) |
| 韓文 | 標準鍵盤（두벌식） | 116 KB | [pd-ime-ko.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ko.zip) |
| 英文 | 字母 | 49 KB | [pd-ime-en.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-en.zip) |
| **全部語言** | | 749 KB | [pd-ime-all.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-all.zip) |

輸入法介面支援英文、簡體中文、繁體中文、日文和韓文。日文輸入支援片假名和單一漢字，尚不支援整詞轉換。

## 畫面範例

| 拼音 | 注音 |
| --- | --- |
| ![拼音](docs/images/pinyin.png) | ![注音](docs/images/zhuyin.png) |
| **五十音** | **羅馬字** |
| ![五十音](docs/images/kana.png) | ![羅馬字](docs/images/romaji.png) |
| **韓文** | **輸入法清單** |
| ![韓文](docs/images/korean.png) | ![輸入法清單](docs/images/methods.png) |

## 快速開始

1. 將所需語言的 zip 檔解壓縮到遊戲的 source 資料夾：

	```sh
	curl -LO https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hant.zip
	unzip pd-ime-zh-hant.zip -d source
	```

2. 按 A 鍵呼叫輸入法，完成後顯示名字：

	```lua
	import "pd-ime/zh-hant-zhuyin"
	import "pd-ime/fonts/zh-hant"

	local name, keyboard = "", nil

	function playdate.update()
		if keyboard then
			keyboard:update()
		elseif playdate.buttonJustPressed(playdate.kButtonA) then
			keyboard = PdIme.new({
				title = "名字",
				onDone = function(text)
					name = text or name -- 玩家取消時，text 的值為 nil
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

也可以先下載[範例遊戲](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-example.pdx.zip)，在模擬器或實機上體驗全部輸入法。

## 文件

以下文件為英文。

- [安裝](docs/installation.md)：多語言組合、縮減體積、git 子模組、升級
- [API 參考](docs/api.md)：所有選項與函式
- [自訂](docs/customization.md)：輸入法、介面文字、字型、外框、輸入長度
- [測試](docs/testing.md)：用腳本驗證遊戲中的輸入法
- [參與貢獻](docs/contributing.md)：新增輸入法或介面語言
- [AGENTS.md](AGENTS.md)：供 AI 程式助理使用

## 授權

程式碼採用 [MIT 授權](LICENSE)。資料和字型來自其他開源專案，保留[各自的授權](licenses)，已包含在下載檔中，會隨遊戲一起打包。

Playdate 是 Panic 的商標，pd-ime 並非 Panic 的官方專案。
