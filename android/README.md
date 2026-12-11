# 영진전문대학교 Android 앱

웹페이지(`../index.html`, `../board.html`)를 WebView로 감싼 안드로이드 앱입니다.
로그인(토큰 방식)과 게시판이 웹과 동일하게 동작하며, Supabase에 직접 연결됩니다.

## 빌드 방법 (Android Studio)
1. Android Studio 최신 버전을 설치합니다 (JDK 17 포함).
2. `File > Open` 에서 이 `android` 폴더를 엽니다.
3. Gradle 동기화가 끝나면 `Build > Build App Bundle(s) / APK(s) > Build APK(s)` 를 실행합니다.
4. 생성된 `app/build/outputs/apk/debug/app-debug.apk` 를 안드로이드 폰에 설치합니다.

빌드할 때 `copyWebAssets` 작업이 `../index.html`, `../board.html` 을 앱 에셋으로 자동 복사합니다.
웹 파일을 수정한 뒤 다시 빌드하면 앱에도 반영됩니다.

## 구조
- `MainActivity.kt`: WebView 설정, 뒤로가기, 외부 링크 처리
- `WebViewAssetLoader`: 앱 안의 HTML을 `https://appassets.androidplatform.net/assets/` 주소로 제공
- 로그인 상태는 WebView의 localStorage에 저장됩니다 (앱을 껐다 켜도 유지).

## 배포 전 확인
- 앱 아이콘은 기본값입니다. `res/mipmap` 을 교체하세요.
- 릴리스 배포에는 서명된 AAB가 필요합니다 (Play 스토어 등록 시).
- Supabase 키는 공개 키(publishable)만 사용하므로 앱에 포함돼도 안전합니다.
