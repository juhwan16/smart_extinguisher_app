# Smart Extinguisher App

Flutter로 만든 **소화기 관리 앱 프로토타입**입니다.

## What is in this repository

- 로그인 상태 확인과 토큰 기반 앱 진입
- 로그인 화면과 메인 내비게이션 화면 구조
- HTTP 통신, 로컬 토큰 저장, Bluetooth, 권한 요청, 이미지 선택 패키지 구성
- 함께 보관된 Node.js / Express 서버 코드

## Tech stack

- Flutter / Dart
- shared_preferences
- HTTP
- flutter_blue_plus
- permission_handler
- image_picker
- Node.js / Express / MongoDB (server snapshot)

## Run locally

```bash
flutter pub get
flutter run
```

If the server is used, install its Node.js dependencies separately and supply database/JWT values through a local `.env` file.

## Repository relationship

This is a UI-focused iteration in the smart-extinguisher project history.

- [Fire_Extinguisher_Project](https://github.com/juhwan16/Fire_Extinguisher_Project) — early integrated baseline
- [forApk](https://github.com/juhwan16/forApk) — mobile packaging-oriented snapshot
- [fire-extinguisher-server](https://github.com/juhwan16/fire-extinguisher-server) — standalone backend prototype

## Status

Prototype / learning project. It should not be treated as a deployed fire-safety system.
