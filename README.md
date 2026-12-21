# 골목 오락실

## 도장 랭킹

0.7.6부터 수련 수첩에서 **랭킹**을 눌러 게임별·모드별 순위를 확인할 수 있습니다. [수첩 서버 연결, 데모와 테스트 안내](build_web/rank/README.md)를 참고하세요.

Godot 4.8 stable에서 project.godot을 엽니다. Main.tscn과 루트의 스크립트, games, models, fonts 디렉터리는 원본 리소스 경로를 유지합니다.

## 수련 수첩

학생별 기록, 도장 띠, 등급 카드의 연동 방식과 테스트 절차는 [수련 수첩 연동 안내](JM_LINK.md)를 참고하세요. 가상 학생으로 확인하려면 `python build_web/demo/demo.py`를 실행합니다.

## 웹 배포

Vercel에서 main 브랜치의 web 폴더를 정적 사이트 루트로 지정합니다. 별도 빌드 명령은 필요 없습니다. index.html이 index.js, index.wasm, index.pck와 오디오 스크립트를 상대 경로로 불러옵니다. 라이선스 파일도 함께 배포합니다.

## 게임 업데이트

Godot 4.8 stable 웹 내보내기 템플릿과 Python 3.10 이상이 필요합니다. 저장소 루트에서 실행합니다.

    python build_web/build.py --godot godot

Godot이 PATH에 없으면 마지막 godot을 따옴표로 감싼 콘솔 실행 파일 경로로 바꿉니다. 스크립트가 조작 안내와 전체 화면 기능을 포함해 web 폴더를 갱신합니다. 오프라인 HTML과 배포 ZIP은 상위 폴더의 Golmok-dist에 저장됩니다.

    python -m http.server 8080 --bind 127.0.0.1 --directory web

브라우저에서 http://127.0.0.1:8080/ 실행을 확인한 뒤 Ctrl+C로 서버를 종료합니다. 변경 파일을 확인하고 소스와 web을 함께 커밋합니다.

    git status --short
    git add -A
    git diff --cached --stat
    git commit -m "Update Golmok and web build"
    git push origin main

## 이 저장소에 올리기 (2026-12-20)

- 게임은 **kmch86/my-game** 의 main 에 올리면 Vercel이 자동으로 배포하고, 수련 수첩의 게임 창에도 바로 반영됩니다.
- `web/vercel.json` 은 지우지 말아 주세요. 새 버전이 바로 보이게 하는 설정입니다.
