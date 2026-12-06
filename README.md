# 캠퍼스 미니 피드 — MP2 서버와 동기화하기

고급모바일프로그래밍 8조의 **2108 SNS형 앱 — 미니 피드 앱, 2단계** 제출물입니다. MP1과 같은 Flutter 앱에 Firebase 익명 인증과 Cloud Firestore 저장·조회를 연결했습니다.

앱 소스 기준: 팀 저장소 `feature/BaaS-Firebase` 브랜치, 커밋 `b9c25ee6ee4a4f7ef491b8d587e242438fc42e99`. Android에서 실행합니다. 저장소 루트가 제출 ZIP의 `app/`에 해당합니다. 제출용 폴더 구조 기준의 원본 안내는 [MP2 제출 README](docs/MP2_SUBMISSION.md)에서 확인할 수 있습니다. 실제 설정값과 프롬프트 기록은 제출 ZIP에 포함하지 않습니다.

## BaaS 선택

**Firebase Authentication + Cloud Firestore**를 사용했습니다.

1. Firebase Authentication의 익명 인증으로 이메일·전화번호·비밀번호를 받지 않고 기기별 사용자를 식별할 수 있습니다.
2. Firestore의 실시간 구독으로 같은 게시글 목록을 여러 기기에서 조회하고, 서버 타임스탬프로 작성 순서를 정할 수 있습니다.
3. Flutter용 SDK와 로컬 Emulator가 있어 저장·조회·보안 규칙·오류 흐름을 같은 앱에서 시험할 수 있습니다.

## 익명 인증

`lib/core/bootstrap.dart`에서 기존 사용자가 없으면 `signInAnonymously()`를 호출합니다. 기존 세션도 `isAnonymous`인지 확인하며, 익명 세션이 아니면 실행을 중단합니다. 사용자 입력 폼으로 이메일·전화번호·비밀번호를 수집하지 않습니다.

작성자 식별자는 Firebase의 익명 UID이고, 화면에는 `anonymousName()`으로 변환한 익명 닉네임을 표시합니다. 익명 인증은 식별자를 전혀 저장하지 않는다는 의미가 아니며, UID는 글의 작성자와 접근 권한을 확인하는 데 사용합니다.

## 백엔드 설정

### Firebase 콘솔 준비

1. Firebase 프로젝트에서 Android 앱을 등록합니다. 패키지 이름은 `com.team8.campus_mini_feed`입니다.
2. Authentication → 로그인 방법에서 **익명**을 활성화합니다.
3. Cloud Firestore의 기본 데이터베이스를 생성합니다.
4. `firestore.rules`와 `firestore.indexes.json`을 해당 프로젝트에 적용합니다. 게시글을 게시판별·작성 시각순으로 조회할 복합 인덱스가 필요합니다.
5. Firestore에 `boards/free` 문서를 만들고 문자열 필드 `name`을 `자유`, `description`을 `캠퍼스 이야기`로 지정합니다. 게시판이 하나 이상 있어야 글쓰기 버튼이 표시됩니다.

Firebase CLI를 사용할 경우 저장소 루트에서 다음 명령을 실행합니다. 프로젝트 ID는 검수용 프로젝트 값으로 바꿉니다.

```powershell
npm.cmd ci
npx.cmd firebase login
npx.cmd firebase deploy --only firestore --project YOUR_PROJECT_ID
```

실행 도구 기준은 Node.js 24 LTS / Java 21입니다. Mac/Linux에서는 `npm.cmd`, `npx.cmd` 대신 `npm`, `npx`를 사용합니다.

### 설정값 입력

저장소 루트의 `.env.example`에는 키 이름과 모드 선택값만 있고 실제 Firebase 설정값은 없습니다. 이 파일을 로컬의 `.env`로 복사한 뒤 실행할 Android 앱의 설정을 입력합니다.

| 설정 키 | 입력할 값 |
| --- | --- |
| `USE_FIREBASE_CLOUD` | 실제 Firebase 연결 모드: `true` |
| `FIREBASE_PROJECT_ID` | Firebase 프로젝트 ID |
| `FIREBASE_APP_ID` | 등록한 Android 앱의 Firebase 앱 ID |
| `FIREBASE_API_KEY` | 해당 Android 앱의 클라이언트 API 키 |
| `FIREBASE_MESSAGING_SENDER_ID` | Firebase 프로젝트 번호 |

설정은 `String.fromEnvironment()`로 받아 `FirebaseOptions`에 전달합니다. 앱은 `.env`를 직접 읽지 않으므로 반드시 `--dart-define-from-file=.env`로 실행합니다. 두 기기는 같은 Firebase 프로젝트와 각 기기에서 실행하는 동일 Android 앱의 설정을 사용합니다. 관리자 서비스 계정이나 서버 비밀 키를 앱에 넣지 않습니다.

### 데이터 구조와 접근 규칙

- `boards/{boardId}`: `name`, `description`. 인증 사용자는 조회만 가능하며 게시판 초기 생성은 콘솔에서 합니다.
- `posts/{postId}`: `boardId`, `authorId`, `title`, `content`, `createdAt`. 작성 시간은 서버 타임스탬프이고, 최신순으로 최대 50개를 조회합니다.
- 글 생성 시 인증 UID와 `authorId`가 같아야 하며, 게시판 존재·필드 목록·제목/본문 길이를 규칙에서 검사합니다.
- 모델: `lib/core/models.dart`. 서버 저장·조회: `lib/data/firebase_repository.dart`.

댓글·공감·신고 코드도 같은 앱 소스에 있으나 이번 MP2 확인의 중심은 글 작성·기기 간 조회·실패 안내입니다.

## 실행 절차

**Flutter 3.47.5 stable / Dart 3.13.4**를 사용합니다. 잠금 파일 `pubspec.lock`과 `android/gradle/wrapper/gradle-wrapper.properties`를 함께 제출합니다.

기존 동기화 증빙은 **기기 A: Pixel 9 / Android API 36**, **기기 B: Pixel 9 (2) / Android API 37** 에뮬레이터입니다. 오프라인 오류 확인에 사용한 기기는 **Pixel_6 / Android API 37**입니다. 실행 기기 ID는 PC마다 달라집니다. 이 제출물은 Android 실행에 필요한 플랫폼 소스를 포함합니다.

### 두 기기에서 실제 Firebase로 실행

저장소를 내려받고 Android 에뮬레이터 두 개를 실행합니다. 저장소 루트에서 다음을 실행합니다. 제출 ZIP을 사용하면 `app/` 폴더가 실행 위치이며, ZIP 최상위의 `.env.example`을 그 폴더로 복사합니다.

```powershell
Copy-Item .env.example .env
flutter --version
flutter pub get
flutter devices
```

`.env`의 빈 설정값을 채운 뒤 두 터미널에서 각각 실행합니다. 아래 ID는 예시이며 `flutter devices`에 표시된 실제 ID로 바꿉니다.

```powershell
# 터미널 A, 저장소 루트
flutter run -d emulator-5554 --dart-define-from-file=.env
```

```powershell
# 터미널 B, 저장소 루트
flutter run -d emulator-5556 --dart-define-from-file=.env
```

플래그 없이 `flutter run`만 실행하면 메모리 기반 체험 모드가 열리므로 MP2 서버 동기화를 확인할 수 없습니다. 두 기기는 게시판과 필터를 동일하게 맞춰 확인합니다.

### 로컬 검수 실행 방식

실제 설정값을 제공받지 않은 검수자는 Firebase Emulator로 익명 인증과 저장·조회·실패 흐름을 재현할 수 있습니다. 이 실행 방식은 실제 클라우드 두 기기 동기화 증빙과 구분합니다.

```powershell
# 터미널 A, 저장소 루트
npm.cmd ci
npx.cmd firebase emulators:start --only auth,firestore --project demo-team8-campus
```

```powershell
# 터미널 B, 저장소 루트
npm.cmd run seed
flutter run -d emulator-5554 --dart-define=USE_FIREBASE_EMULATORS=true
```

Android 에뮬레이터는 호스트 PC의 `10.0.2.2:9099`(인증), `10.0.2.2:8080`(Firestore)에 연결합니다. 로컬 콘솔은 `http://127.0.0.1:4000`입니다. 시드 스크립트는 로컬 `demo-team8-campus`에만 가상 게시판과 글을 씁니다. 클라우드·Emulator 모드를 동시에 활성화하지 않습니다.

## 확인 방법

기준별로 아래 조작과 기대 결과를 확인합니다. 스크린샷 01~03은 팀원이 저장소에 올린 실제 Firebase 동기화 증빙입니다. 스크린샷 04는 별도의 로컬 Emulator 실행에서 **Firestore SDK 네트워크를 차단해** 재현한 오프라인 작성 실패 화면입니다. 04는 Android 비행기 모드 아이콘을 촬영한 사진은 아닙니다.

### 두 기기 동기화

- 조작: 같은 프로젝트에 연결한 기기 A에서 게시판 `자유`, 제목 `hello everyone`, 본문 `It's free`를 등록한다. 기기 B에서 `전체` 또는 `자유`를 선택하고 목록을 아래로 당겨 새로고침한다. Firebase 콘솔의 `posts`도 확인한다.
- 기대 결과: A에서 등록한 제목·본문이 B에 표시되고, 콘솔에도 같은 제목·본문·작성자 UID·서버 작성 시각이 저장된다.
- 스크린샷: 01_write_a.png, 02_sync_b.png, 03_backend_console.png

### 익명 인증

- 조작: 앱 데이터가 없는 검수용 기기에서 클라우드 모드로 실행하고 글을 등록한다. Firebase Authentication에서 익명 사용자 생성 여부와 글의 작성자 UID를 확인한다.
- 기대 결과: 이메일·전화번호 입력 없이 피드에 진입하고 글을 작성한다. 익명 계정의 UID가 작성자로 저장되고 화면에는 익명 닉네임이 표시된다.
- 스크린샷: 01_write_a.png, 02_sync_b.png, 03_backend_console.png

### 작성 실패 안내

- 조작: 온라인 상태에서 익명 인증과 게시판 로딩을 마친 뒤 글쓰기로 이동한다. 제목 `MP2 오프라인 확인`, 본문 `네트워크가 끊겨도 작성한 내용은 유지됩니다.`를 입력하고 네트워크를 끊은 상태에서 등록한다. 약 15초 후의 화면을 확인한다.
- 기대 결과: 앱이 종료되지 않고 `글을 등록하지 못했어요. 작성한 내용은 그대로 남아 있어요.` 안내와 `다시 등록하기` 버튼이 표시된다. 입력한 제목과 본문은 유지된다.
- 스크린샷: 04_offline_error.png

Firestore 쓰기는 화면의 15초 제한시간이 지나도 대기열에 남을 수 있습니다. 연결을 복구하면 늦게 서버에 반영될 수 있으며, 같은 화면의 같은 초안으로 재시도할 때는 진행 중인 저장 요청을 재사용합니다. ‘실패 안내’가 서버 요청 취소를 뜻하지는 않습니다.

### 설정 키 분리

- 조작: ZIP의 `.env.example`과 `lib/core/bootstrap.dart`를 확인하고, 로컬에서 설정값을 채운 `.env`를 실행 플래그로 전달한다.
- 기대 결과: 실제 설정값이 제출물에 없고, 클라우드 설정은 외부 입력을 통해서만 연결된다. 필수 설정이 비어 있으면 연결을 시작하지 않고 오류를 처리한다.

### README 필수 절

- 조작: 이 문서의 BaaS 선택·익명 인증·백엔드 설정·확인 방법·실행 절차 절을 확인하고 위 절차대로 실행한다.
- 기대 결과: 선택 이유, 인증 방식, 백엔드 준비, 실행 명령과 SDK·기기 정보, 기준별 확인 절차를 찾을 수 있다.

시험 데이터: 기존 동기화 증빙은 제목 `hello everyone`, 본문 `It's free`, 게시판 `free`. 오프라인 확인은 위의 가상 한글 제목·본문. 로컬 시드 위치는 `scripts/seed-emulator.mjs`이다. 모두 실명·연락처·실제 인물 사진을 입력하지 않는다.

네트워크 조건: 클라우드 두 기기 동기화는 두 기기 모두 온라인. 오프라인 실패 확인은 인증·게시판 로딩 이후 통신을 차단한다. 04번 증빙은 로컬 Firestore SDK의 `disableNetwork()`로 차단했으며, Android 비행기 모드에서의 별도 실행 결과와 구분한다.

## 검증 명령

아래 명령은 저장소 루트에서 실행합니다. Firebase 규칙 테스트는 로컬 데이터를 초기화하므로 수동 확인과 별도 세션에서 실행합니다.

```powershell
flutter analyze
flutter test
npm.cmd ci
npm.cmd run test:emulators
```

현재 제출 자료는 소스와 README, 실제 값이 없는 `.env.example`, 필수 스크린샷 4장으로 구성합니다. 설치·빌드 산출물과 프롬프트 기록은 포함하지 않습니다.

## MP2 제출 증빙

- [기기 A 작성](screenshots/01_write_a.png)
- [기기 B 동기화](screenshots/02_sync_b.png)
- [백엔드 콘솔](screenshots/03_backend_console.png)
- [오프라인 작성 실패](screenshots/04_offline_error.png)
