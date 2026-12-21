# 골목 오락실 0.7.6 도장 랭킹

수련 수첩에서 게임을 열고 상단 **랭킹**을 누르면 같은 도장의 상위 20명과 자신의 순위가 표시됩니다. 게임 결과에서 열면 해당 종목과 현재 모드를 먼저 보여 줍니다. 플레이 중에는 일시 정지합니다. 다른 관원의 새 기록은 창을 다시 열거나 새로고침하면 반영됩니다. 단독 HTML이나 일반 앱에서는 도장 랭킹을 표시하지 않습니다.

## 로컬 데모

데모 ZIP을 모두 풀고 Windows에서 Start.cmd를 실행합니다. Python 3.10 이상이 필요합니다. 서버는 이 PC의 127.0.0.1에서만 동작합니다. 학생 A로 무한 러너를 끝낸 후 상단 랭킹에서 자신의 행을 확인하세요. 학생 B로 전환해 같은 기록이 보이는지, 기기 2와 학생 A를 선택하면 다시 내 순위가 표시되는지 확인하세요. 트위스티 퍼즐 1회와 3회, 승부차기에도 가상 기록이 있습니다.

데모 서버는 시작 시 가상 관원 4명의 기록을 넣습니다. 데모의 학생 선택 기능과 /demo-rank 경로는 시험 전용입니다. 서버를 닫으면 공유 순위가 초기화됩니다. 실제 학생 정보는 사용하지 마세요.

## 운영 수첩에 연결하는 방법

게임의 web 폴더는 정적 파일입니다. 실제 수첩에 아래 처리가 추가되어야 합니다. 기존 수첩에서는 요청 후 6초 동안 응답이 없으면 기기 기록만 표시하며 저장과 게임은 유지됩니다.

1. 수첩 서버에 Python 표준 라이브러리용 standings.py 및 boards.json을 함께 둡니다. 영구 SQLite 저장소에서 초기화 시 한 번 setup(db)를 호출합니다. 다른 DB라면 동일한 키와 비교 규칙으로 이식합니다. 요청마다 사라지는 임시 디스크는 운영에 적합하지 않습니다.
2. 인증한 수첩 세션에서 소속 도장과 내부 회원 키를 결정합니다. 요청자가 해당 도장의 활성 회원인지 확인합니다. iframe이 보내는 kid는 회원 인증 수단이 아닙니다.
3. 기존 jm-save 저장을 승인할 때 record(db, club, member, data)를 트랜잭션 안에서 호출하고 완료 후 jm-save-ok를 보냅니다. data는 전체 게임 저장 객체입니다. rec.best는 모드와 보조 기록을 생략하므로 사용하지 않습니다. 기존 회원은 보관 중인 승인된 저장마다 같은 함수를 한 번 호출하면 됩니다. 반복해도 최고 기록만 남습니다. 회원 탈퇴나 도장 이동 시 remove(db, club, member)를 호출하세요.
4. 수첩에서 인증을 거친 GET /api/golmok/rank?board=runner%2F2 경로를 연결합니다. 응답은 standings(db, club, member, board)의 JSON이며 캐시는 private, no-store로 설정합니다. 잘못된 board는 400, 미인증이나 다른 도장 접근은 거부합니다. 이름, 학생 번호, 원본 저장, 계정별 식별자를 결과에 추가하지 마세요.
5. 수첩 부모 페이지에 parent.js를 로드합니다. 아래 예시에서 gameFrame과 currentKid는 수첩이 이미 연 게임 창과 학생 번호입니다. 학생 전환이나 닫기 직전 dispose()를 호출합니다.

```js
const dispose = connectGolmokRanks(gameFrame, 'https://my-game-ruby-two.vercel.app', currentKid,
  async board => {
    const response = await fetch('/api/golmok/rank?board=' + encodeURIComponent(board),
      { credentials: 'same-origin', cache: 'no-store' });
    if (!response.ok) throw Error('Rank unavailable');
    return response.json();
  });
```

## 메시지와 판정

- 게임은 허용된 수첩 부모 창에만 jm-rank-get 메시지를 보냅니다. 기존 v1과 kid에 조회 번호 request 및 기록 키 board가 추가됩니다. 부모 응답은 jm-rank-result이며 네 필드를 그대로 반환합니다. 요청과 일치하지 않는 응답은 무시합니다.
- 응답 본문 예시는 아래와 같습니다. alias는 도장별로 새로 배정하는 무작위 번호입니다. 게임에서는 별 12345로 보입니다. me는 미참가일 때 null입니다. 오류 시 error를 true로 보냅니다.

```json
{"total":1,"rows":[{"place":1,"alias":12345,"values":[210,2010]}],"me":{"place":1,"alias":12345,"values":[210,2010]}}
```

- boards.json에는 40종 54개 모드의 기존 키가 들어 있습니다. 비교 순서는 units 배열 순서입니다. 앞에 마이너스가 있으면 낮은 값 우선입니다. 시간은 정수 밀리초로 비교합니다. 승부차기는 패배 0, 무승부 1, 승리 2 다음에 득실과 선방을 비교합니다.
- 모든 값이 같으면 공동 순위를 부여합니다. 1, 2, 2, 4 순입니다. 동점 안에서는 별 번호로 표시 순서만 고정합니다. 공동 순위가 경계에 걸려도 목록은 20행이고 내 순위는 따로 반환합니다.
- 게임용 점수만 다루며 도장 등급 및 출석은 바뀌지 않습니다. 저장 형식과 값의 범위를 검사하지만 클라이언트가 제출한 점수만으로 실제 플레이를 입증하지는 못합니다. 운영자가 보상이나 대회에 사용할 경우 별도 플레이 판정과 검토 절차가 필요합니다.
- 실제 수첩의 인증, 영구 DB 연결과 기존 회원 기록 반영은 운영 환경에서 별도로 확인해야 합니다.

## 개발 검증

프로젝트 루트에서 Godot 4.8, Python 3.10 이상, Node.js와 Playwright, Chrome을 사용합니다. 규칙이 바뀌면 catalog.py를 실행하고 변경 사항을 확인한 뒤 웹을 다시 내보냅니다.

```
python build_web/tests/test_rank.py godot
node build_web/tests/notebook.cjs web
node build_web/tests/ranking.cjs python
```
