# 골목 오락실 Android 테스트 배포

## 적용 상태

- 최초 알림 지원 버전 0.7.9, Android 코드 34, 패키지 `com.nomad.golmokarcade`
- 0.7.8 이하 사용자에게는 0.7.9 이상을 한 번 직접 설치하도록 안내. 기존 앱 삭제 금지
- 기존 테스트용 서명 키 유지. 공개 서비스로 확대하기 전 별도 키 전환과 데이터 이전 계획 필요. 키 파일과 토큰은 저장소에 포함하지 않음
- 앱 시작 시 Vercel의 [Android 정보](https://my-game-ruby-two.vercel.app/android.json)를 한 번 조회. 웹용 version.json과 별도 관리
- 버전 코드가 높을 때 로비에 표시. 다음에 하기는 이번 실행에만 적용. 필수 업데이트는 응답을 정상 수신한 경우에만 적용. 오프라인이나 6초 초과 시 게임 계속
- 받기 버튼으로 외부 브라우저 실행. 사용자가 다운로드한 APK를 열고 설치 승인. 기기에 따라 브라우저의 외부 앱 설치 허용 필요
- 초기 web/android.json의 코드 0은 알림 비활성 상태. 앱 설치만으로 배포 서버가 갱신되지는 않음

## 다음 릴리스

1. 최신 main 동기화 후 project.godot의 config/version과 config/android_code, build_web/android.cfg의 version/name과 version/code를 함께 높임.
2. 별도 Android 빌드 폴더에 게임 파일만 복사하고 android.cfg를 export_presets.cfg로 사용. 아이콘은 res://golmok.svg, ETC2/ASTC 가져오기 활성화. Godot 4.8에서 Android release 내보내기 후 zipalign과 기존 키로 apksigner 서명. 파일명은 Golmok-버전.apk 사용.
3. 저장소 루트에서 아래 명령으로 서명, 패키지, 버전, 변경 문구를 먼저 확인. 기본 모드는 외부 요청 없음.

```powershell
python build_web/release_android.py ../Golmok-0.7.9.apk --tools ../../work/sdk/build-tools/36.1.0 --note "게임에서 최신 버전을 확인해요" --note "미니게임 9종에 소품을 추가했어요"
```

4. 배포 승인 후 해당 소스가 kmch86/my-game의 main에 반영됐는지 확인. 저장소 콘텐츠 쓰기 권한의 GH_TOKEN 환경 변수를 설정한 후 같은 명령에 `--publish` 추가. 필수 업데이트에만 `--force` 추가. 공개 APK이므로 학생 데이터와 비밀 파일 포함 금지.
5. 스크립트가 GitHub Release 초안 생성, 업로드, 공개 다운로드 해시 대조, web/android.json 갱신 커밋 순으로 진행. 공개된 동일 파일은 재사용. 도중에 실패한 초안이 남으면 GitHub에서 상태 확인.
6. Vercel 배포 후 android.json과 실제 다운로드 확인. 웹 빌드 전 main에서 최신 android.json을 받아야 이전 버전으로 돌아가지 않음. 테스트 기기에서 이전 버전의 기록 보존 확인.

## 검증 범위

- build_web/tests/android_update.gd로 선택·필수 알림, 비정상 응답, 타임아웃, 게임 중 표시 보류 검증
- 실제 공개 배포, 실기기 설치 및 HTTPS 통신은 별도 검증 필요
