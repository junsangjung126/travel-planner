# 여행 플래너 (가족 공유 웹앱)

가족이 함께 쓰는 여행 계획 웹앱. **빌드 도구 없는 단일 HTML 파일**이다.

- 배포: https://camping-basecamp.andrewjung126.workers.dev/travel/ (Cloudflare, 캠핑 앱과 함께 쓰는 가족 허브의 `/travel/` 경로)
- **실제로 배포되는 코드는 `junsangjung126/camping-basecamp` 저장소의 `travel/index.html` 이다.** 그 저장소 `main` 에 push 하면 자동 배포된다.
- 이 저장소(`travel-planner`)는 허브로 옮기기 전의 원본이다. 여기만 고치면 배포되지 않으니, 고친 `index.html` 을 허브의 `travel/index.html` 에 그대로 복사해 push 할 것. (예전 Netlify 주소 https://js-travel-planner.netlify.app/ 는 더 이상 쓰지 않음)

## 파일 구성

| 파일 | 역할 |
|---|---|
| `index.html` | 앱 전체 (HTML + CSS + JS, 약 2,100줄). 허브의 `travel/index.html` 과 같은 파일로 유지 |
| `여행플래너_실행.bat` | 로컬 실행용 (`python -m http.server 5500`) |

빌드 단계도, `package.json` 도, 의존성 설치도 없다. Firebase SDK 와 Pretendard 폰트는 CDN 에서 직접 불러온다.

## 구조

`index.html` 안의 `<script type="module">` 하나가 전부다.

- **인증**: Firebase Auth Google 로그인 (`signInWithPopup`). `ALLOWED_EMAILS`(L872) 허용목록에 있는 계정만 통과.
  - 리다이렉트 방식은 크롬 서드파티 쿠키 정책 때문에 모바일에서 실패한다. **`signInWithPopup` 에서 되돌리지 말 것.**
  - 클라이언트 이메일 검사는 UX 용이고, 진짜 경계는 **Firestore 보안 규칙**(Firebase 콘솔에서 관리, 이 저장소에 없음)이다.
- **데이터**: Firestore `trips` 컬렉션. **여행 1개 = 문서 1개.** `onSnapshot` 으로 가족 간 실시간 동기화.
- **localStorage 에 남는 것 2가지뿐**: 마지막으로 본 여행 탭(`ACTIVE_KEY`), Anthropic API 키(`API_KEY_STORAGE`). 둘 다 기기별 값이라 동기화하지 않는다.

### 섹션 (렌더 순서는 `renderAll()` L1642)

01 기본 정보 · 02 일정표 · 03 예약 정보함 · 04 체크리스트 · 05 일자별 지출 기록 · 06 쇼핑리스트 · 07 기타

각 섹션은 `render*(t)` 함수가 HTML 문자열을 만들고, `bindEvents(t)`(L1664)가 이벤트를 건다.

## 고칠 때 반드시 지킬 것

**1. 전체 재렌더 구조다.** `renderAll()` 이 `#app` 의 `innerHTML` 을 통째로 갈아끼운다. 그래서:
- 입력 중에 재렌더되면 포커스가 날아간다. 원격 변경이 도착해도 `isEditingField()`(L994)가 true 면 `pendingRemoteUpdate` 로 보류했다가 입력이 끝난 뒤 반영한다. **이 장치를 우회하지 말 것.**
- 새 입력란을 만들 때는 `renderAll()` 을 부르는 핸들러를 `input` 이 아니라 `change` 에 붙인다.

**2. 사용자 입력은 `esc()`(L1497)로 escape 한다.** 제품명에 `<M>` 같은 게 들어와도 렌더가 깨지지 않아야 한다.

**3. 이미지는 반드시 `compressImage()`(L1023)를 거친다.** Firestore 문서 1개 한도가 1MB 인데 이미지를 그 문서 안에 base64 로 넣기 때문이다. 현재 설정: 영수증 `(900, 0.65)`, 쇼핑 사진 `(500, 0.55)`.
   - 사진이 많이 쌓이면 Firebase Storage 로 옮겨야 한다 (아직 안 함).

**4. API 키를 코드에 넣지 말 것.** Anthropic 키는 사용자가 설정 모달에서 직접 입력해 그 브라우저의 localStorage 에만 저장되고, `api.anthropic.com` 으로만 전송된다. `firebaseConfig` 는 공개돼도 되는 값이지만(보안 규칙이 막는다), 그 외 키는 절대 커밋 금지.

**5. 새 필드를 추가하면 `normalizeTrip()`(L989)에 기본값을 넣는다.** 기존 문서에는 그 필드가 없어서 `undefined` 로 터진다.

**6. 반응형.** PC·모바일 양쪽에서 깨지지 않아야 한다. 탑승권(`.bp-*`) 레이아웃은 flexbox `min-width:0` 과 `flex:0 0 118px` 에 의존하고 `@media (max-width:380px)` 보정이 있다. 좁은 화면에서 확인할 것.

## 검증 방법

**로그인 게이트 때문에 그냥 열어서는 테스트할 수 없다.** 또 `type="module"` 안의 함수들은 전역에 없어서 외부 JS 로 호출도 안 된다.

따라서 UI 를 확인하려면 **인증을 우회한 복사본**을 만들어 쓴다: `index.html` 을 복사해 Firebase import 와 호출을 걷어내고, `authGate` 의 `open` 클래스를 떼고, 테스트용 `trips` 데이터를 넣은 뒤 로컬 서버로 연다. 확인이 끝나면 그 복사본은 **반드시 지운다** (커밋 금지).

실제 Firestore 동기화·로그인은 배포 후 실제 기기에서만 확인된다.

## 작업 흐름

사용자는 "수정해줘" 라고만 말해도 **커밋과 push 까지 자동으로 진행하길 원한다** — 이 저장소 `main` 과 허브(`camping-basecamp`)의 `travel/index.html` 양쪽 모두. 허브 쪽 push 가 실제 배포다. 매번 다시 묻지 말 것.
