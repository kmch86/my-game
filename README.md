# my-game

Godot로 만든 웹 게임 저장소예요. `web/` 폴더에 들어간 파일이 Vercel에 자동으로 올라가요.

## 게임 업데이트하는 법 (게임 만드는 분)

1. Godot에서 **프로젝트 → 내보내기 → Web** 을 고릅니다.
2. 옵션에서 **Thread Support(스레드 지원)는 끕니다.** (켜면 다른 사이트 안에서 게임이 안 뜰 수 있어요)
3. 내보낼 파일 이름은 **`web/index.html`** 로 합니다. → `index.html`, `index.js`, `index.wasm`, `index.pck` 등이 `web/` 에 생겨요.
4. 바뀐 파일을 이 저장소에 올리면(push) 1~2분 뒤 게임 주소에 새 버전이 나와요.

- Godot 프로젝트 파일(`project.godot`, `scenes/`, `scripts/`, `assets/`)은 저장소 맨 위에 두면 돼요.
- `.godot/` 폴더는 올리지 않아요(자동으로 빠짐).
- `web/vercel.json` 은 지우지 말아 주세요. 새 버전이 바로 보이게 하는 설정이에요.
