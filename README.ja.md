<h1 align="center"><img src="docs/images/hero.gif" width="100%" alt="pd-ime：英語で dragon と入力して B ボタンで消し、ピンインで「龙」、注音で「龍」、かなとクランクで「竜」を入力したあと、カーソルを先頭に移して韓国語の「용」を挿入する画面"></h1>

[English](README.md) | [简体中文](README.zh-Hans.md) | [繁體中文](README.zh-Hant.md) | 日本語 | [한국어](README.ko.md)

Playdate 用の文字入力ライブラリです。日本語・中国語・韓国語の入力方式、フォント、多言語 UI が揃っていて、Lua で作ったゲームにそのまま組み込めます。

プレイヤーは十字ボタンと A・B ボタンだけで文字を入力できます。1つの名前に複数の言語を混ぜることもできます。

## 特長

- **すぐに使える**：展開して import するだけです。設定や `pdc` の追加オプションは要りません。
- **入力中の言語切り替え**：ゲームに入れた言語が自動で一覧に並びます。いつ切り替えても、入力済みの文字はそのまま残ります。
- **使い慣れたキー配列**：ピンイン・ローマ字・英語は QWERTY 配列、注音と韓国語はそれぞれの標準配列、かなは五十音順です。
- **必要な言語だけ**：全言語を入れても、フォント込みで 749 KB です。
- **安定した動作**：Playdate 実機で 30 fps を維持します。
- **カスタマイズ**：フォント、枠、UI の文言、文字数をゲームに合わせて変えられます。
- **レスポンシブ**：400 × 240 の画面を基準に設計し、より大きなウィンドウにも対応します。
- **LÖVE にも対応**：[LÖVE のゲーム](docs/love.md)でのゲームパッド入力を標準でサポートし、どのプラットフォームでも同じ使い心地です。

## 対応言語

| 言語 | 入力方式 | 追加サイズ | ダウンロード |
| --- | --- | --- | --- |
| 中国語（簡体字） | ピンイン | 202 KB | [pd-ime-zh-hans.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip) |
| 中国語（繁体字） | 注音、ピンイン | 316 KB | [pd-ime-zh-hant.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hant.zip) |
| 日本語 | 五十音、ローマ字 | 263 KB | [pd-ime-ja.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ja.zip) |
| 韓国語 | 2ボル式 | 117 KB | [pd-ime-ko.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ko.zip) |
| 英語 | アルファベット | 50 KB | [pd-ime-en.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-en.zip) |
| **すべての言語** | | 749 KB | [pd-ime-all.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-all.zip) |

キーボードの UI は英語、簡体字中国語、繁体字中国語、日本語、韓国語に対応しています。日本語入力で変換できるのはカタカナと漢字1文字ずつで、単語単位の変換にはまだ対応していません。

## スクリーンショット

| ピンイン | 注音 |
| --- | --- |
| ![ピンイン](docs/images/pinyin.png) | ![注音](docs/images/zhuyin.png) |
| **五十音** | **ローマ字** |
| ![五十音](docs/images/kana.png) | ![ローマ字](docs/images/romaji.png) |
| **韓国語** | **入力方式の一覧** |
| ![韓国語](docs/images/korean.png) | ![入力方式の一覧](docs/images/methods.png) |

## クイックスタート

1. 使う言語の zip を、ゲームの source フォルダーに展開します。

	```sh
	curl -LO https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ja.zip
	unzip pd-ime-ja.zip -d source
	```

2. A ボタンでキーボードを開き、入力が終わったら名前を表示します。

	```lua
	import "pd-ime/ja-kana"
	import "pd-ime/fonts/ja"

	local name, keyboard = "", nil

	function playdate.update()
		if keyboard then
			keyboard:update()
		elseif playdate.buttonJustPressed(playdate.kButtonA) then
			keyboard = PdIme.new({
				title = "名前",
				onDone = function(text)
					name = text or name -- キャンセルされると text は nil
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

まず試してみたい場合は、[サンプルゲーム](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-example.pdx.zip)をシミュレーターか実機で動かしてください。すべての言語が入っています。

## ドキュメント

以下はすべて英語です。

- [インストール](docs/installation.md)：複数言語、サイズの削減、git submodule、更新
- [API リファレンス](docs/api.md)：すべてのオプションと関数
- [カスタマイズ](docs/customization.md)：入力方式、文言、フォント、枠、文字数
- [テスト](docs/testing.md)：ゲーム内のキーボードをスクリプトで確認
- [コントリビュート](docs/contributing.md)：入力方式や言語の追加
- [AGENTS.md](AGENTS.md)：AI コーディングエージェント向け

## ライセンス

コードは [MIT ライセンス](LICENSE)です。データとフォントは他のプロジェクトのもので、[それぞれのライセンス](licenses)に従います。ライセンス文はダウンロードに含まれ、ゲームにもそのまま同梱されます。

Playdate は Panic の商標です。pd-ime は Panic の公式プロジェクトではありません。
