# 토키젤 (Tokizel)

Claude, ChatGPT, Gemini, Grok을 얼마나 썼는지 한눈에 보여주는 안드로이드 앱이에요. 무료이고 광고가 없어요.

<p>
  <img src="docs/home.png" width="240" alt="서비스를 고르고 로그인하는 첫 화면">
  <img src="docs/usage.png" width="240" alt="5시간 한도와 주간 한도를 보여주는 화면 (예시 숫자)">
</p>

사진 속 숫자는 예시예요.

## 설치

1. [다운로드 페이지](https://github.com/ai-easyguy/tokizel/releases/latest)에서 `tokizel.apk`를 받아요.
2. 받은 파일을 눌러 설치해요. "알 수 없는 앱" 안내가 나오면 같은 페이지의 `tokizel-guide.pdf` 2쪽을 보세요.
3. 앱에서 쓰는 서비스를 고르고 평소처럼 로그인해요.

안드로이드 7.0 이상, 64비트(arm64) 폰에서 돼요. 아이폰용은 아직 없어요.

## 할 수 있는 것

- 5시간·주간 한도를 몇 % 썼는지, 언제 초기화되는지 보기 (Grok은 남은 질문 수로 계산)
- 지금 속도로 쓰면 어떻게 될지 예상 보기
- 한도에 가까워지거나 초기화되면 알림 받기
- 알림창에 사용량 띄우기, 홈 화면 위젯 (위젯은 Claude와 ChatGPT만)
- 로그인 없이 예시 숫자로 둘러보기

Gemini와 Grok은 앱을 열었을 때만 새로고침돼요.

## 개인정보

- 개발자 서버가 없어요. 분석 도구나 광고도 없어요.
- 로그인은 각 서비스의 공식 로그인 페이지에서 해요. 앱은 아이디와 비밀번호를 읽거나 저장하지 않아요.
- Claude와 ChatGPT의 로그인 상태는 암호화해서 폰에만 저장하고, Gemini와 Grok은 앱 안 웹 화면에만 남아요. 백업에는 들어가지 않아요.
- 사용량과 요금제만 조회하고 대화 내용은 읽지 않아요.

## 알아두세요

토키젤은 개인이 만든 **비공식 앱**이에요. Anthropic, OpenAI, Google, xAI와 관계가 없고, 이 회사들이 보증하지 않아요. 각 서비스의 웹사이트가 내부적으로 쓰는 정보를 읽기 때문에, 서비스가 바뀌면 작동을 멈출 수 있어요. 각 서비스의 약관을 확인하고 쓰세요. 서비스 이름과 상표는 각 회사의 것이에요.

## 직접 빌드하기

Flutter 3.50.3과 Android SDK 36이 필요해요.

```sh
flutter pub get
flutter test
flutter build apk --release --split-per-abi
```

`android/key.properties`가 없으면 디버그 키로 서명돼요. 직접 빌드한 앱은 서명이 달라서, 다운로드한 앱 위에 덮어 설치할 수 없어요.

코드 주석의 PRD, TRD, HANDOFF는 공개하지 않은 기획 문서를 가리켜요. 아이폰용 코드는 빌드까지만 확인했어요.

## English

Tokizel is a free, ad-free Android app that shows how much of your Claude, ChatGPT, Gemini and Grok usage limits you have used. There is no developer server and no tracking. You sign in on each service's own page, and conversations are never read. It is an unofficial app, not affiliated with Anthropic, OpenAI, Google or xAI, and may stop working when those services change. Download the APK from [Releases](https://github.com/ai-easyguy/tokizel/releases/latest).

## 라이선스

[MIT](LICENSE)
