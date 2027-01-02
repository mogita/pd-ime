<h1 align="center"><img src="docs/images/hero.gif" width="100%" alt="pd-ime: 영어로 dragon을 입력해 B 버튼으로 지우고, 병음으로 龙, 주음으로 龍, 가나와 크랭크로 竜을 입력한 다음, 커서를 맨 앞으로 옮겨 한국어로 용을 넣는 화면"></h1>

[English](README.md) | [简体中文](README.zh-Hans.md) | [繁體中文](README.zh-Hant.md) | [日本語](README.ja.md) | 한국어

Playdate용 한국어·중국어·일본어 입력 라이브러리입니다. 입력 방식과 글꼴, 다국어 UI가 모두 들어 있어 Lua로 만든 게임에 바로 넣어 쓸 수 있습니다.

플레이어는 십자 키와 A, B 버튼으로 글자를 입력하며, 한 이름에 여러 언어를 섞어 쓸 수도 있습니다.

## 특징

- **바로 사용**: 압축을 풀고 import하면 끝입니다. 별도 설정이나 `pdc` 옵션이 필요 없습니다.
- **입력 중 언어 전환**: 게임에 넣은 언어가 목록에 자동으로 표시됩니다. 언제 바꿔도 입력한 내용은 그대로 남습니다.
- **익숙한 자판**: 병음·로마자·영어는 QWERTY, 주음과 한국어는 각각의 표준 자판, 가나는 오십음도 순서입니다.
- **필요한 언어만**: 모든 언어를 넣어도 글꼴까지 포함해 749 KB입니다.
- **안정적인 성능**: 실제 Playdate에서 30 fps를 유지합니다.
- **커스터마이징**: 글꼴, 테두리, UI 문구, 글자 수를 게임에 맞게 바꿀 수 있습니다.
- **반응형 레이아웃**: 400 × 240 화면을 기준으로 만들었고, 더 큰 창에도 맞춰집니다.
- **LÖVE 지원**: 파일 하나만 더 넣으면 [LÖVE 게임](docs/love.md)에서도 같은 키보드를 게임패드로 쓸 수 있습니다.

## 지원 언어

| 언어 | 입력 방식 | 추가 용량 | 다운로드 |
| --- | --- | --- | --- |
| 중국어 간체 | 한어 병음 | 202 KB | [pd-ime-zh-hans.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip) |
| 중국어 번체 | 주음 부호, 한어 병음 | 316 KB | [pd-ime-zh-hant.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hant.zip) |
| 일본어 | 가나 표, 로마자 | 263 KB | [pd-ime-ja.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ja.zip) |
| 한국어 | 두벌식 | 117 KB | [pd-ime-ko.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ko.zip) |
| 영어 | 알파벳 | 50 KB | [pd-ime-en.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-en.zip) |
| **모든 언어** | | 749 KB | [pd-ime-all.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-all.zip) |

키보드 UI는 영어, 중국어 간체, 중국어 번체, 일본어, 한국어를 지원합니다. 일본어 입력은 가타카나와 한자 한 글자 변환을 지원하며, 단어 변환은 아직 지원하지 않습니다.

## 스크린샷

| 병음 | 주음 |
| --- | --- |
| ![병음](docs/images/pinyin.png) | ![주음](docs/images/zhuyin.png) |
| **가나** | **로마자** |
| ![가나](docs/images/kana.png) | ![로마자](docs/images/romaji.png) |
| **한국어** | **입력 방식 목록** |
| ![한국어](docs/images/korean.png) | ![입력 방식 목록](docs/images/methods.png) |

## 빠른 시작

1. 필요한 언어의 zip 파일을 게임의 source 폴더에 풉니다.

	```sh
	curl -LO https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ko.zip
	unzip pd-ime-ko.zip -d source
	```

2. A 버튼을 누르면 키보드를 열고, 입력이 끝나면 이름을 표시합니다.

	```lua
	import "pd-ime/ko-2set"
	import "pd-ime/fonts/ko"

	local name, keyboard = "", nil

	function playdate.update()
		if keyboard then
			keyboard:update()
		elseif playdate.buttonJustPressed(playdate.kButtonA) then
			keyboard = PdIme.new({
				title = "이름",
				onDone = function(text)
					name = text or name -- 플레이어가 취소하면 text는 nil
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

먼저 써 보고 싶다면 [예제 게임](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-example.pdx.zip)을 시뮬레이터나 Playdate에서 실행해 보세요. 모든 언어가 들어 있습니다.

## 문서

아래 문서는 영어로 되어 있습니다.

- [설치](docs/installation.md): 여러 언어 조합, 용량 줄이기, git 서브모듈, 업데이트
- [API 레퍼런스](docs/api.md): 모든 옵션과 함수
- [커스터마이징](docs/customization.md): 입력 방식, UI 문구, 글꼴, 테두리, 글자 수
- [테스트](docs/testing.md): 스크립트로 게임 속 키보드 확인하기
- [기여하기](docs/contributing.md): 입력 방식이나 UI 언어 추가하기
- [AGENTS.md](AGENTS.md): AI 코딩 에이전트용 안내

## 라이선스

코드는 [MIT 라이선스](LICENSE)를 따릅니다. 데이터와 글꼴은 다른 오픈 소스 프로젝트에서 가져온 것으로, [각각의 라이선스](licenses)가 적용됩니다. 라이선스 파일은 다운로드에 포함되어 있으며 게임에도 함께 들어갑니다.

Playdate는 Panic의 상표이며, pd-ime은 Panic의 공식 프로젝트가 아닙니다.
