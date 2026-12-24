# 캠퍼스 미니 피드

Flutter와 Firebase로 만든 8조 캠퍼스 익명 커뮤니티 앱입니다. 게시글 조회·작성, 공감, 댓글과 신고 기능을 제공하며 Firebase 익명 인증으로 사용자를 구분합니다.

## 주요 기능

- 게시판 필터·최신순 피드·당겨서 새로고침·상세 화면 이동·상대 시간 표시
- 제목·본문 입력 검사, 게시글 저장, 등록 중·실패 안내와 초안 유지
- 공감 추가·취소·UID별 중복 방지, 댓글 작성·목록과 실시간 반영
- 신고 사유·선택 상세 내용 저장과 신고 데이터 접근 통제
- 실행 중 북마크, 체험 모드의 사진 첨부·게시판 생성, 지원 기기의 온디바이스 교정
- 사진 속 한국어·라틴 문자를 기기에서 읽어 본문에 넣는 글자 인식(ML Kit, Android)

기본 실행은 가상 데이터를 사용하는 체험 모드입니다. 서버에 연결하려면 Firebase 실행 옵션을 지정합니다. 체험 모드의 글·댓글·북마크는 앱을 다시 시작하면 초기화됩니다. Firebase 연결 모드는 글·댓글·공감·신고를 서버에 저장합니다. 사진의 서버 업로드, 서버 게시판 생성, 관리자 제재 화면은 현재 구현 범위에 포함되지 않습니다.

## 개발 환경

| 도구 | 버전·환경 |
| --- | --- |
| Flutter / Dart | 3.47.5 stable / 3.13.4 |
| Android 빌드 | Java 21 |
| Firebase 도구 | Node.js 24 |
| Android 검증 | Pixel 6 계열 Android 가상 기기 두 대 / API 37 / x86_64 / 16KB 페이지 |
| 기존 클라우드 동기화 캡처 | Pixel 9 / API 36, Pixel 9 (2) / API 37 |

Android에서 빌드와 실행을 확인했습니다. iOS·데스크톱 플랫폼 소스도 포함되어 있으며 해당 플랫폼의 실행은 별도 환경에서 확인해야 합니다. Firebase 패키지는 `firebase_core 5.1.0`, `firebase_auth 7.0.1`, `cloud_firestore 7.1.0`으로 잠가 Android 빌드를 확인했습니다.

## 실행 절차

모든 명령은 저장소 최상위에서 실행합니다. Android 기기를 먼저 준비하고 `flutter devices`에서 실제 기기 ID를 확인합니다.

`flutter --version`에서 Flutter 3.47.5 stable과 Dart 3.13.4를 확인합니다. Windows에서 패키지 설치 중 `Building with plugins requires symlink support`가 나오면 Windows 개발자 모드를 활성화한 뒤 `flutter pub get --enforce-lockfile`을 다시 실행합니다.

### 체험 모드

```powershell
flutter --version
flutter pub get --enforce-lockfile
flutter devices
flutter run -d emulator-5554
```

가상 데이터는 `lib/data/demo_repository.dart`의 게시판 4개와 게시글 10개입니다. 최초 패키지·빌드 도구 설치에는 인터넷이 필요합니다.

### 로컬 Firebase 연결

MP2·MP3를 검수하려면 Android 에뮬레이터 두 대를 켭니다. 기기 A와 B가 같은 PC의 Auth·Firestore Emulator에 연결됩니다. 터미널 1에서 서버를 시작한 후 `All emulators ready`를 확인하고 터미널을 열어 둡니다.

```powershell
flutter pub get --enforce-lockfile
npm.cmd ci
npx.cmd firebase emulators:start --only auth,firestore --project demo-team8-campus
```

터미널 2에서 가상 게시판과 글을 준비하고 첫 기기를 실행합니다.

```powershell
npm.cmd run seed
flutter run -d emulator-5554 --dart-define=USE_FIREBASE_EMULATORS=true
```

두 번째 기기는 다른 터미널에서 실행합니다.

```powershell
flutter run -d emulator-5556 --dart-define=USE_FIREBASE_EMULATORS=true
```

Android Emulator는 PC의 `10.0.2.2:9099`(Auth), `10.0.2.2:8080`(Firestore)에 연결합니다. 관리 화면은 `http://127.0.0.1:4000`입니다. Mac/Linux에서는 `npm.cmd`, `npx.cmd` 대신 `npm`, `npx`를 사용합니다.

처음 검수할 때는 앱을 설치한 적 없는 시험용 Android 에뮬레이터를 사용하면 익명 세션을 새로 시작할 수 있습니다. 초기화된 Firebase Emulator 서버에 이전 시험 기기를 연결했을 때 로딩이 멈추거나 로그에 `INVALID_REFRESH_TOKEN`이 나오면, 검수 전용 기기의 **설정 → 앱 → 캠퍼스 미니 피드 → 저장공간 → 저장공간 지우기**에서 기존 세션을 초기화한 뒤 같은 `flutter run` 명령으로 다시 시작합니다. 두 기기 동기화를 확인하는 동안에는 같은 Firebase Emulator 서버를 유지합니다.

### Firebase 클라우드 연결

1. Firebase에 Android 앱 `com.team8.campus_mini_feed`를 등록합니다.
2. 익명 인증을 활성화하고 Firestore 데이터베이스를 생성합니다.
3. `firestore.rules`, `firestore.indexes.json`을 적용합니다.
4. 콘솔에서 `boards/free` 문서를 만들고 문자열 `name=자유`, `description=캠퍼스 이야기`를 입력합니다.
5. 실제 설정값은 로컬 `.env`에만 입력합니다.

```powershell
Copy-Item .env.example .env
# .env의 빈 설정값을 채운 뒤 실행합니다.
flutter run -d emulator-5554 --dart-define-from-file=.env
```

필요한 설정은 `USE_FIREBASE_CLOUD=true`, `FIREBASE_PROJECT_ID`, `FIREBASE_APP_ID`, `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID`입니다. 두 기기는 같은 프로젝트에 연결합니다. 클라우드와 Emulator 모드를 동시에 활성화하지 않습니다.

규칙과 인덱스는 Firebase CLI로 배포할 수 있습니다.

```powershell
npx.cmd firebase login
npx.cmd firebase deploy --only firestore --project YOUR_PROJECT_ID
```

## 코드와 데이터 구조

| 위치 | 역할 |
| --- | --- |
| `lib/main.dart`, `lib/core/bootstrap.dart` | 앱 시작, 실행 모드 선택, 익명 인증 |
| `lib/features/feed/` | 피드·카드·필터·탭 |
| `lib/features/posts/` | 글쓰기·상세·댓글·신고 화면 |
| `lib/data/community_repository.dart` | 화면과 데이터 계층의 공통 인터페이스 |
| `lib/data/demo_repository.dart` | 메모리 기반 체험 데이터 |
| `lib/data/firebase_repository.dart` | 서버 저장·조회·실시간 구독·공감 트랜잭션 |
| `lib/core/models.dart`, `lib/core/validation.dart` | 모델·상대 시간·입력 제한 |
| `firestore.rules`, `firestore.indexes.json` | 접근 통제와 인덱스 |
| `test/`, `integration_test/`, `test_driver/` | 단위·화면·Android 통합 검증 |

| Firestore 경로 | 주요 필드 |
| --- | --- |
| `boards/{boardId}` | `name`, `description` |
| `posts/{postId}` | `boardId`, `authorId`, `title`, `content`, `createdAt` |
| `posts/{postId}/comments/{commentId}` | `authorId`, `content`, `createdAt` |
| `posts/{postId}/likes/{uid}` | `userId`, `createdAt` |
| `posts/{postId}/reports/{uid}` | `reporterId`, `reason`, `details`(선택), `createdAt` |

익명 UID를 작성 권한 검사에 사용하고 화면에는 가상 닉네임을 표시합니다. 공감은 UID별 문서 한 건을 트랜잭션으로 생성·삭제합니다. 댓글은 작성 순서대로 최대 100개를 조회합니다. 신고는 같은 사용자가 같은 글에 한 번 접수할 수 있고 일반 클라이언트의 읽기·수정·삭제를 금지합니다. 제목·본문·댓글은 각각 50·500·200 Unicode 코드 포인트로 제한합니다.

금지 콘텐츠, 신고 처리 원칙, 데이터 공개 범위와 이유는 [커뮤니티 가이드라인](GUIDELINES.md)에 있습니다.

## 동작 확인

MP1은 [체험 모드](#체험-모드), MP2·MP3는 [로컬 Firebase 연결](#로컬-firebase-연결)의 실행 명령을 사용합니다. 로컬 검수에는 클라우드 프로젝트 키가 필요하지 않습니다. MP2부터 두 앱의 피드가 보이는 상태에서 시작합니다.

## 확인 방법

### MP1 — 게시글 카드·스크롤, 새 글 최상단 반영·상세 이동

- 조작: 체험 모드 최신 홈을 스크롤합니다. `글쓰기`를 눌러 `개발자 광장`과 제목 `MP1 검수 글`, 본문 `상세 화면 확인용 시험 글입니다.`를 입력하고 `등록하기`를 누릅니다. 피드 첫 카드를 누릅니다.
- 기대 결과: 게시글 카드가 스크롤에 따라 나타납니다. 등록 후 피드 맨 위에 새 글이 `방금 전`으로 표시되고, 상세 화면에 입력한 제목과 본문이 보입니다. 기본 예시 글에서는 분·시간 단위의 상대 시간이 표시됩니다.
- 스크린샷: [피드](screenshots/feed.png), [글쓰기](screenshots/compose.png), [상세](screenshots/detail.png)

시험 데이터는 `lib/data/demo_repository.dart`의 가상 게시글과 위 입력값입니다. 체험 모드 앱 조작은 서버 연결 없이 진행합니다. 하루 이상 지난 시각의 `1일 전` 표기는 `flutter test test/core_test.dart`로 확인할 수 있습니다.

### MP2 — 두 기기 동기화·익명 인증

- 조작: 기기 A가 로그인 폼 없이 피드에 들어오는지 확인합니다. A에서 `자유` 게시판에 제목 `MP2 검수 A 게시글`, 본문 `A에서 작성한 가상 검수용 게시글입니다.`를 등록합니다. B의 최신 홈에서 `전체`를 선택하고 목록을 당겨 새로고침한 후 글을 엽니다. B에서도 `MP2 검수 B 게시글`과 `B에서 작성한 가상 검수용 게시글입니다.`를 등록하고, A에서 새로고침하여 같은 글을 엽니다.
- 기대 결과: 두 기기에서 상대 기기의 제목과 본문을 확인합니다. [로컬 관리 화면](http://127.0.0.1:4000)에서 Authentication의 익명 시험 계정과 Firestore `posts`의 작성자 UID를 비교할 수 있습니다.
- 스크린샷: 기존 클라우드 검증 [A 작성](screenshots/sync/write-a.png), [B 조회](screenshots/sync/received-b.png), [서버 기록](screenshots/sync/posts-console.png). 로컬 재검증 [B에서 A의 글 확인](screenshots/review/05_b_reads_a.png), [A에서 B의 글 확인](screenshots/review/06_a_reads_b.png).

### MP2 — 작성 실패 안내

- 조작: A가 온라인 상태에서 피드에 진입하면 글쓰기에서 `자유`와 제목 `MP2 검수 오프라인`, 본문 `연결을 끊어도 작성한 시험 문장은 남습니다.`를 입력합니다. A의 비행기 모드를 켜고 Wi-Fi와 모바일 데이터가 꺼졌는지 확인한 뒤 `등록하기`를 누릅니다. 약 15초 후 화면을 확인하고 네트워크를 복구합니다.
- 기대 결과: 앱이 종료되지 않고 실패 안내와 `다시 등록하기` 버튼이 나타납니다. 제목과 본문이 입력창에 남습니다. 네트워크를 복구하면 Firestore SDK가 대기 중이던 쓰기를 반영할 수 있습니다.
- 스크린샷: [비행기 모드에서 실패 안내·초안 유지](screenshots/review/07_airplane_write_error.png)와 [Android 네트워크 상태 기록](evidence/review/airplane-mode.txt). [기존 실패 안내](screenshots/sync/write-error.png)는 Firestore SDK의 `disableNetwork()`로 재현했습니다.

MP2 동기화 시험은 두 기기 모두 온라인에서 진행하고, 작성 실패 시험에서는 A의 연결만 끊습니다. 제목과 본문에는 위의 가상 입력값을 사용합니다.

### MP3 — 좋아요 동기화·중복 방지, 댓글 작성·목록

- 조작: 두 기기에서 공감과 댓글이 없는 같은 글을 엽니다. A에서 공감과 댓글 `기기 A 검수용 댓글입니다.`을 남깁니다. B에서 둘을 확인하고 공감 버튼을 누름 → 취소 → 다시 누름 순으로 조작합니다. B에서 `기기 B 검수용 댓글입니다.`를 등록한 뒤 A에서 확인하고, A의 공감을 취소합니다.
- 기대 결과: B의 조작에 따라 공감 수가 2→1→2로 바뀌고, A가 취소하면 B의 공감 1건이 남습니다. 두 기기에서 댓글 두 개를 확인할 수 있습니다.
- 스크린샷: [A 입력](screenshots/interactions/a-input.png), [B 반영](screenshots/interactions/b-received.png), [B 입력](screenshots/interactions/b-input.png), [A 반영](screenshots/interactions/a-received.png), [공감 취소](screenshots/interactions/a-unliked.png)

### MP3 — 신고 사유 서버 기록·가이드라인 일치

- 조작: A에서 같은 글의 메뉴를 열고 `신고하기` → `기타`를 선택합니다. `신고 서버 저장 확인을 위한 가상 사유입니다.`를 입력하고 접수합니다. [로컬 Firestore 관리 화면](http://127.0.0.1:4000/firestore)에서 해당 글의 `reports` 하위 컬렉션을 엽니다. 신고 데이터 접근 범위를 [가이드라인](GUIDELINES.md)과 [보안 규칙](firestore.rules)에서 확인합니다.
- 기대 결과: 앱에 접수 안내가 나오고 서버에 `reason=other`, 시험 사유, 신고자 테스트 UID, 서버 시각이 남습니다. Firestore 규칙은 일반 앱 사용자의 신고 문서 조회를 차단합니다.
- 스크린샷: [사유 선택](screenshots/interactions/report-form.png), [접수 화면](screenshots/interactions/report-received.png), [서버 기록](screenshots/interactions/reports-console.png)

MP3는 두 기기 모두 온라인이고 같은 로컬 Firebase Emulator에 연결된 상태에서 진행합니다. MP2의 가상 게시글을 재사용할 수 있습니다. 캡처와 JSON은 기존 로컬 검증에서 얻었습니다.

### MP3 서버 검증 기록 (JSON)

MP3 제출 ZIP과 동일한 로컬 Firebase Emulator 시험 기록입니다. 각 파일의 게시글 ID로 같은 글에서 두 기기가 상호작용했는지 확인할 수 있습니다.

- [서버 기록](evidence/mp3/server-records.json): 시험 종료 시 게시글, 공감 1건, 댓글 2건, 신고 1건
- 기기별 검증 결과: [A 첫 실행](evidence/mp3/phase-a.json), [B 실행](evidence/mp3/phase-b.json), [A 재확인](evidence/mp3/phase-a2.json)
- 최종 재검증: [로컬 서버 검증 요약](evidence/review/readme-review-summary.json)

## 검사 명령과 확인 범위

```powershell
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
flutter build apk --debug
```

Firebase 규칙 검사는 수동 확인용 Emulator 서버를 종료한 뒤 실행합니다. 로컬 시험 데이터가 초기화됩니다.

```powershell
npm.cmd ci
npm.cmd run test:emulators
```

2026년 12월 11일에 Android debug 빌드, Flutter 단위·화면 테스트 69개, Firestore 규칙 테스트 14개를 확인했습니다. 공감·댓글·신고는 A→B→A 세 단계의 두 기기 통합 검증을 수행했습니다. 비행기 모드와 운영 클라우드의 상호작용 기능 검증은 이 캡처 범위에 포함되지 않습니다.

README 절차를 보완하며 Android에서 체험 모드 글 등록·상세 이동, 같은 로컬 Firebase Emulator에 연결된 두 기기의 양방향 게시글 동기화, 공감 토글·댓글·신고 저장을 다시 확인했습니다. 실제 Android 비행기 모드에서 Wi-Fi와 모바일 데이터를 끄고 등록을 시도했을 때 실패 안내와 제목·본문 유지도 확인했습니다.

실제 `.env`, 관리자 키, 개인 설정, 설치·빌드 폴더는 커밋하지 않습니다. 앱 입력과 캡처에는 실명·연락처·실제 인물 사진을 사용하지 않습니다.
