# WifiNudge

> 약한 Wi-Fi에 붙어 있으면, 더 센 네트워크로 바꾸라고 알려주는 macOS 앱
> A macOS utility that nudges you to switch when you're stuck on a weak Wi-Fi network.

macOS는 지금 연결이 거의 끊길 정도가 되어야 다른 Wi-Fi를 찾아요. 그래서 바로 옆에 훨씬 센 네트워크가 있어도 약한 네트워크를 계속 붙잡고 있는 경우가 많아요. 이름이 서로 다른 공유기를 여러 대 쓰는 집이나 연구실, 사무실에서 특히 자주 생겨요.

WifiNudge는 30초마다 신호를 확인해요. 지정한 네트워크들 사이에서 **지금 연결은 약하고 다른 쪽이 훨씬 세면** 선택 창을 띄워요. 버튼 하나로 전환할 수 있어요.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/picker-dark.png">
  <img src="docs/picker.png" width="460" alt="선택 창: 추천 네트워크가 강조되고, 다른 후보와 신호 세기가 함께 표시됨">
</picture>

## 기능

- 추천 네트워크 강조와 신호 세기 표시, 다른 후보도 선택 가능
- 집중 모드가 켜져 있어도 보이는 창 (Return 키로 전환, Esc 키로 무시, 90초 후 자동으로 닫힘)
- 기준값 조절: 기본은 "-55 dBm보다 약하고 다른 네트워크가 15 dB 이상 셀 때"
- **2.4GHz 보정**: 2.4GHz는 간섭이 많아서 같은 세기라도 5 dB 낮게 쳐서 판단해요
- **응답 시간도 확인**: 공유기 응답이 100ms 이상이거나 손실이 15% 이상인 게 두 번 연속이면, 신호가 세더라도 알려줘요
- macOS에 이미 저장된 Wi-Fi 비밀번호를 가져오기 (직접 입력할 필요 없음)
- 학교/회사 계정 로그인 네트워크(eduroam 등)에서 빠져나오는 전환 지원
- 같은 이름의 **암호 없는 가짜 Wi-Fi에는 연결하지 않음**

## 설치

**Homebrew**
```sh
brew install --cask wifinudge
```

**직접 다운로드**: [Releases](../../releases)에서 `WifiNudge-x.y.z.zip`을 받아 압축을 풀고 `응용 프로그램` 폴더로 옮기세요.

macOS 13 (Ventura) 이상, Apple Silicon과 Intel 모두 지원해요.

## 처음 설정

앱을 열면 설정 창이 나와요. 순서대로 진행하면 돼요.

1. **위치 권한**: macOS는 위치 권한이 있는 앱에만 Wi-Fi 이름을 보여줘요. WifiNudge는 위치 자체를 쓰거나 저장하지 않아요.
2. **관리할 네트워크**: 서로 바꿔 탈 네트워크를 2개 이상 골라요.
3. **비밀번호 가져오기**: macOS에 저장된 Wi-Fi 비밀번호를 가져와요. 네트워크마다 Mac 로그인 비밀번호를 한 번씩 물어봐요.
4. **백그라운드 확인 켜기**: 로그인 항목으로 등록돼요. *시스템 설정 → 일반 → 로그인 항목*에서도 확인할 수 있어요.

설정을 바꾸려면 앱을 다시 열면 돼요.

## 보안 / 개인정보

- 가져온 Wi-Fi 비밀번호는 로그인 키체인에 **WifiNudge만 접근할 수 있는 항목**으로 저장돼요. 다른 프로그램이 읽으려 하면 macOS가 확인 창을 띄워요.
- 비밀번호는 명령 인자로 넘기지 않아요. 프로세스 목록에 노출되지 않아요.
- 전환하기 전에 대상 네트워크가 WPA/WPA2/WPA3 개인용 보안을 쓰는지 확인해요. 같은 이름의 공개 Wi-Fi(사칭 가능성)에는 연결하지 않아요.
- 응답 시간 측정은 연결된 **공유기(게이트웨이)**에 ping을 보내는 방식이에요. 공유기가 ping에 응답하지 않을 때만 `1.1.1.1`로 대신 재요. 그 외에 외부로 나가는 통신은 없어요. 설정과 로그는 `~/Library/Application Support/WifiNudge/`에만 남아요.

## 제거

설정 창 아래쪽의 **WifiNudge 제거…**를 누르면 돼요. 로그인 항목, 저장된 비밀번호 사본, 설정을 모두 지우고 앱을 휴지통으로 옮겨요. macOS에 원래 저장된 Wi-Fi 정보는 그대로 남아요.

## 빌드

```sh
scripts/build.sh                      # 개발용 (ad-hoc 서명) → build/WifiNudge.app
SIGN_ID="Developer ID Application: …" NOTARY_PROFILE=… scripts/release.sh   # 서명 + 공증 → dist/
```

Xcode 명령줄 도구(Swift 5.9+)만 있으면 돼요.

## 제한 사항

- 학교/회사 계정(802.1X) 네트워크로 **들어가는** 전환은 아직 지원하지 않아요.
- UI는 현재 한국어만 있어요.

## License

MIT
