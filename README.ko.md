<p align="center"><img src="assets/icon.png" width="128" alt="Quadrant 아이콘"></p>

# Quadrant

[English](README.md) · **한국어**

할 일을 **긴급도와 중요도**로 나눈 네 영역에 적어 두고, 바탕화면 위젯과 잠금화면에서 늘 보이게 하는 macOS 메뉴 막대 앱입니다.

![네 영역으로 나뉜 Quadrant 보드](assets/board.ko.png)

## 무엇을 하나

| 영역 | 뜻 |
| --- | --- |
| **Tackle First** | 급하고 중요한 일. 먼저 한다 |
| **Plan Ahead** | 급하지 않지만 중요한 일. 시간을 잡아 둔다 |
| **Respond as Needed** | 급하지만 덜 중요한 일. 필요할 때 처리한다 |
| **Do Later** | 급하지도 중요하지도 않은 일. 나중에 한다 |

- **빠른 입력**: 어디서든 `⌥⇧Space`를 누르면 메뉴 막대 아이콘 아래에 입력 창이 뜹니다. 적고, `Tab`으로 영역을 고르고, `Enter`로 추가합니다. 단축키는 설정에서 바꿀 수 있습니다.
- **바탕화면 위젯**: macOS 기본 위젯으로 등록됩니다. 네 영역을 한 번에 보는 위젯과 영역 하나만 보는 위젯이 있고, 위젯의 ○를 눌러 바로 완료할 수 있습니다. 모니터가 여러 대면 원하는 모니터에 모아 둘 수 있습니다.
- **잠금화면 표시**: 화면이 잠겨 있는 동안 보드를 보여 줍니다. 모니터(주 화면, 특정 모니터, 모든 화면)와 크기를 고를 수 있습니다. 기본은 꺼짐입니다.
- **보드 창**: 네 영역을 한 화면에서 보고, 옮기고, 완료한 일을 되돌립니다.
- 화면은 영어와 한국어를 지원합니다. 기본은 macOS 설정을 따르고, 설정 > 언어에서 바꿀 수 있습니다.
- 할 일은 이 Mac 안의 파일 하나(`~/Library/Application Support/Quadrant/state.json`)에만 저장됩니다. 계정도, 서버도, 네트워크 통신도 없습니다.

## 사용 조건

- macOS 15 이상, Apple Silicon 또는 Intel (개발과 확인은 macOS 27에서 했습니다)

## 설치

**[Quadrant.dmg 내려받기](https://github.com/terius-yun/quadrant/releases/latest/download/Quadrant.dmg)** (Apple Silicon, Intel 공용)

1. DMG를 열어 Quadrant를 Applications로 끌어다 놓습니다.
2. Quadrant를 엽니다. Apple 개발자 인증서로 서명되지 않은 앱이라 처음에는 macOS가 막습니다.
3. 시스템 설정 > 개인정보 보호 및 보안에서 아래쪽의 "Quadrant가 차단되었습니다" 옆 **그래도 열기**를 누릅니다. 처음 한 번만 필요합니다.

서명되지 않은 파일을 받아 실행하기가 꺼려지면 직접 빌드하세요. Xcode가 설치돼 있어야 합니다.

```sh
git clone https://github.com/terius-yun/quadrant.git
cd quadrant
scripts/build-app.sh        # build/Quadrant.app
scripts/build-dmg.sh        # build/Quadrant.dmg (선택)
open build/Quadrant.app
```

## 쓰는 법

| 하려는 일 | 방법 |
| --- | --- |
| 할 일 적기 | `⌥⇧Space` 또는 메뉴 막대 아이콘 클릭 |
| 영역 바꾸기 | 입력 중 `Tab` (`Shift-Tab`은 반대 방향) |
| 보드·설정 열기, 종료 | 메뉴 막대 아이콘 우클릭 |
| 위젯 놓기 | 바탕화면 빈 곳 우클릭 → 위젯 편집 → Quadrant 검색 |
| 잠금화면에 보이기 | 설정 → 잠금화면 → "잠금화면에 할 일 보여주기" |

## 알아 둘 점

- **잠금화면 표시는 macOS의 비공개 API(SkyLight)를 씁니다.** macOS에는 잠금화면에 무언가를 올리는 공개된 방법이 없기 때문입니다. macOS가 업데이트되면 이 기능이 동작하지 않을 수 있고, 같은 이유로 App Store에는 올릴 수 없습니다. 필요한 함수가 없는 macOS에서는 이 기능만 꺼집니다.
- **잠긴 화면은 누구나 볼 수 있습니다.** 잠금화면 표시를 켜면 할 일이 암호 없이 보입니다.
- 위젯은 앱이 바꾼 내용을 바로 반영하지만, macOS 사정에 따라 몇 초 늦을 수 있습니다.

## 개발

Xcode 프로젝트 없이 Swift Package Manager로 빌드합니다.

```sh
scripts/test.sh             # 테스트
scripts/build-app.sh        # build/Quadrant.app
scripts/build-dmg.sh        # build/Quadrant.dmg
swift scripts/make-icon.swift   # 앱 아이콘 다시 그리기
```

| 폴더 | 내용 |
| --- | --- |
| `Sources/QuadrantModel` | 보드, 설정, 저장 파일. 앱과 위젯이 함께 씁니다 |
| `Sources/QuadrantCore` | 저장소, 잠금화면 배치와 그리기 |
| `Sources/Quadrant` | 메뉴 막대 앱 (SwiftUI + AppKit) |
| `Sources/QuadrantWidget` | WidgetKit 위젯 확장 |
| `Tests` | Swift Testing 테스트 |
| `Resources` | 앱 아이콘, 한국어 번역(`ko.lproj`) |

앱의 문구는 코드에 영어로 적혀 있고, 한국어는 `Resources/ko.lproj/Localizable.strings`에 있습니다. SwiftUI 뷰 밖의 문구는 `L(...)`을 거쳐 설정에서 고른 언어를 따릅니다.

## 라이선스

[MIT](LICENSE)
