# 캠퍼스 미니 피드

Flutter와 Firebase로 만든 8조 캠퍼스 익명 커뮤니티 앱입니다. 게시글 조회·작성, 공감, 댓글과 신고 기능을 제공하며 Firebase 익명 인증으로 사용자를 구분합니다.

## 주요 기능

- 게시판 필터·최신순 피드·당겨서 새로고침·상세 화면 이동·상대 시간 표시
- 제목·본문 입력 검사, 게시글 저장, 등록 중·실패 안내와 초안 유지
- 공감 추가·취소·UID별 중복 방지, 댓글 작성·목록과 실시간 반영
- 신고 사유·선택 상세 내용 저장과 신고 데이터 접근 통제
- 실행 중 북마크, 체험 모드의 사진 첨부·게시판 생성, 지원 기기의 온디바이스 교정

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

### 체험 모드

```powershell
flutter --version
flutter pub get --enforce-lockfile
flutter devices
flutter run -d emulator-5554
```

가상 데이터는 `lib/data/demo_repository.dart`의 게시판 4개와 게시글 10개입니다. 최초 패키지·빌드 도구 설치에는 인터넷이 필요합니다.

### 로컬 Firebase 연결

터미널 1에서 Auth·Firestore Emulator를 시작합니다.

```powershell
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

| 확인할 기능 | 조작과 기대 결과 | 캡처 |
| --- | --- | --- |
| 피드·글쓰기·상세 | 목록에서 글을 열고 새 글을 작성하면 최신순 피드와 상세에 내용이 표시됩니다. | [피드](screenshots/feed.png), [글쓰기](screenshots/compose.png), [상세](screenshots/detail.png) |
| 게시글 동기화 | A에서 글을 등록하고 B에서 새로고침하면 같은 제목·본문이 보입니다. | [A 작성](screenshots/sync/write-a.png), [B 조회](screenshots/sync/received-b.png), [서버](screenshots/sync/posts-console.png) |
| 작성 실패 | 인증·게시판 조회 후 통신을 차단하고 등록하면 오류를 안내하고 초안을 유지합니다. | [실패 안내](screenshots/sync/write-error.png) |
| 공감·댓글 | 서로 다른 익명 계정으로 공감을 추가·취소하고 댓글을 작성하면 상대 기기에 반영됩니다. | [A 입력](screenshots/interactions/a-input.png), [B 반영](screenshots/interactions/b-received.png), [B 입력](screenshots/interactions/b-input.png), [A 반영](screenshots/interactions/a-received.png), [공감 취소](screenshots/interactions/a-unliked.png) |
| 신고 | 사유와 선택 상세 내용을 입력하면 접수 안내와 서버 기록을 확인할 수 있습니다. | [사유 선택](screenshots/interactions/report-form.png), [접수](screenshots/interactions/report-received.png), [서버 기록](screenshots/interactions/reports-console.png) |

서버 동기화 캡처는 기존 Firebase 클라우드 실행 결과입니다. 작성 실패 캡처는 로컬 Firestore SDK의 `disableNetwork()`로 재현했습니다. 공감·댓글·신고 캡처는 로컬 Firebase와 Android 기기 두 대에서 확인한 결과입니다. 입력한 제목·댓글·신고 사유는 모두 가상 시험 데이터입니다.

### MP3 서버 검증 기록 (JSON)

MP3 제출 ZIP과 동일한 로컬 Firebase Emulator 시험 기록입니다. 각 파일의 게시글 ID로 같은 글에서 두 기기가 상호작용했는지 확인할 수 있습니다.

- [서버 기록](evidence/mp3/server-records.json): 시험 종료 시 게시글, 공감 1건, 댓글 2건, 신고 1건
- 기기별 검증 결과: [A 첫 실행](evidence/mp3/phase-a.json), [B 실행](evidence/mp3/phase-b.json), [A 재확인](evidence/mp3/phase-a2.json)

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

실제 `.env`, 관리자 키, 개인 설정, 설치·빌드 폴더는 커밋하지 않습니다. 앱 입력과 캡처에는 실명·연락처·실제 인물 사진을 사용하지 않습니다.
