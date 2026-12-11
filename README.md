# 별빛 소포선 — Starlight Parcel Ship (Godot 4, v1)

정거장 사이를 오가는 소포선 선장이 되어, **5분 안에 화물을 싣고 도킹하는 3D 우주 배달 게임**.
핵심 재미: *"이번엔 0.3배속으로 천천히, 완벽하게 도킹해 보자"*는 반복 욕구.

기획서: **별빛 소포선 기획서 v1** (Google Docs, `dwhavi@gmail.com`)
엔진: **Godot 4.8.stable.official** (`4.8.stable.official.6b1d9928d`), GDScript, 3D, GL Compatibility 렌더러

## 플레이 방법

### 데스크톱에서 실행 (권장)
1. [Godot 4.8](https://godotengine.org/download/)을 설치한다.
2. Godot 에디터에서 **Import** → 이 폴더(`starlight-parcel-ship`)를 선택해 프로젝트를 연다.
   - 또는 커맨드라인: `godot --path starlight-parcel-ship`
3. ▶ Run (F5) 또는 `godot --path starlight-parcel-ship --quit-after 0` 없이 그냥 실행.
   - 이 VM에서 검증한 헤드리스 명령: `Godot_v4.8-stable_linux.x86_64 --headless --path . --import`

### 웹(HTML5)에서 플레이
- export 템플릿이 설치된 상태에서: `Godot --headless --path . --export-release Web ../starlight-parcel-ship-web/index.html`
- export 프리셋은 `export_presets.cfg`의 `Web`에 있다. 빌드 결과는 `../starlight-parcel-ship-web/`에 나온다.
  웹 서버(정적 호스팅)에서 `index.html`을 열어야 한다. 파일로 직접 열면 브라우저 보안 정책 때문에 안 될 수 있다.
- GitHub에 push하면 `.github/workflows/web-build.yml`이 웹 빌드를 만들어 아티팩트로 올린다.
  (Pages 배포를 원하면 repo Settings > Pages > Source를 "GitHub Actions"로 바꾼다.)

## 조작법

| 키 | 동작 |
|---|---|
| W A S D / 방향키 | 이동 (카메라 기준) |
| 마우스 (드래그 / 캡처) | 카메라 궤도 회전 |
| Shift | 가속 (부스트) |
| Space | 정지 / 제동 |
| E | 상호작용 — 화물 적재 / 도킹 후 하역 |
| F | 산소 밸브 (산소 누출 사건 해결) |
| G | 비상 정지 (화물 흔들림 멈춤, 점수 -20) |
| P / Esc | 일시정지 |
| R | (완료/시간 초과 화면에서) 다시 하기 |

## 게임 루프 (v1)

1. **적재 (LOAD)** — 홈 패드에서 E 키로 화물을 2×3 격자에 싣는다.
   표준 미션: 상자(BOX) + 냉동 컨테이너(FROZEN) 2개.
   가벼운 미션: 화물 1개, 약 3분 루프.
2. **비행 (FLY)** — 목표 정거장(약 120m 앞)까지 비행. 소행성을 피한다.
   속도가 너무 빠르면 화물이 흔들리고, 심하게 흔들리면 화물이 파손된다(점수 하락).
3. **도킹 (DOCK)** — 도킹 포트 28m 안에 들어서면 **0.3배속 슬로모션 + 자석 가이드**가
   배를 도킹축으로 부드럽게 끌어당긴다. 도킹 포트에 천천히, 정확하게 들어가야 한다.
4. **하역 (UNLOAD)** — 도킹이 되면(거리 < 3m, 속도 < 2.5) E 키로 하역 → 미션 완료.
5. **타이머** — 5:00 안에 못 끝내면 "시간 초과"로 종료, 점수만 기록된다.

### 선원 사건 (무작위 3개, 약 27초·54초·81초에 발생)
- **산소 누출**: 산소가 줄어든다. F 키로 산소 밸브를 연다.
- **화물 흔들림**: 흔들림이 커진다. 속도를 줄이거나 G 비상 정지.
- **통신 두절**: 12초간 경고가 안 보인다.

### 비상 스위치 (2개)
- **F 산소 밸브**, **G 비상 정지**

### 정거장 내부 모듈 (3개)
- **조종실 / 화물칸 / 엔진실** — HUD 우하단에 상태가 표시되고, 사건이 나면
  해당 모듈에 경고가 뜬다. 정거장 외부에도 같은 3개 모듈이 보인다.

### 점수
`남은 시간 × 10 + 화물 온전도(%) + 도킹 정확도 × 100`
예: 헤드리스 테스트에서 완료 시 총점 3,182점, 도킹 정확도 0.93, 화물 온전도 100%.

## v1 범위 — 반드시 지킨 것 / 제외한 것

지킨 것: Godot 4, WASD/Shift/Space/마우스, 정거장 1개 + 내부 모듈 3개,
2×3 적재 격자, 화물 2종, 미션(적재→출발→도킹→하역), 5분 타이머,
선원 이벤트 3개, 비상 스위치 2개, 0.3배속 + 자석 가이드 도킹,
화물 흔들림 경고/파손, 점수(남은 시간 + 온전도 + 도킹 정확도).

제외한 것 (v1에서 추가하지 않음): 멀티플레이, 오픈월드, 전투, 상점/경제,
절차적 맵, 모바일 빌드.

## 에셋 — 무료만 사용, 라이선스 확인 완료

상세: [CREDITS.md](CREDITS.md). 요약:

| 에셋 | 원 출처 | 라이선스 (확인일 2026-12-12) | 용도 |
|---|---|---|---|
| Quaternius Spaceships | https://quaternius.com/packs/spaceships.html | 번들 동봉 CC0 1.0 / 현행 사이트 QAL v1.0 (무료, 상업 이용 가능, **단독 재배포 금지**) | 플레이어 우주선 (`Spaceship.obj`) |
| Kenney Sci-Fi Sounds | https://kenney.nl/assets/sci-fi-sounds | **CC0 1.0** | 효과음 7종 (엔진, 문, 자석, 충돌, 알림 등) |
| Godot Asset Radar | https://dwhavi.github.io/godot-asset-radar/ | 참고만 (파일 미사용) | 공식 Godot Asset Store 최근 에셋 확인용 |

- **유료 에셋 절대 사용 안 함.** Synty 유료, 유료 Godot Asset Store 에셋 미사용.
- **KayKit 보류** — 사용하지 않았다.
- **NC/ND/라이선스 불명확 팩 제외** — 카탈로그에 섞여 있는 NC/ND/불명확 팩은 모두 제외했다.
  이 프로젝트에 쓴 에셋은 위 2개뿐이다.
- **Quaternius 주의**: 번들 라이선스는 CC0 1.0이지만, 현행 사이트 라이선스는 QAL v1.0이다.
  QAL이 더 제한적이므로 QAL을 따른다 — 에셋 자체를 단독으로 재판매·재배포하지 말 것.
  완성된 게임에 포함해 배포·플레이하는 것은 허용된다.

## 절차적 스탠드인 (실제 다운로드 에셋이 아님 — 솔직히 기록)

- 정거장 본체·링·모듈·도킹 포트, 소행성, 행성, 성운, 별, 화물 상자, 비상용 우주선:
  `scripts/station.gd`, `scripts/main.gd`, `scripts/ship.gd`(폴백)에서 코드로 만든
  저폴리 모델이다. 라이선스 문제가 없는 자체 제작물이다.
- **Quaternius Modular Sci-Fi MegaKit은 미사용**: 기획서 1차 선정이었으나,
  카탈로그 미러의 분할 압축(z01–z04 + .zip)을 이 Linux 환경에서 깨끗하게
  복구·추출하지 못했다. 교체 방법은 `CREDITS.md`에 적어뒀다
  (`glTF/Walls/`, `Floors/`, `Doors/` 모듈을 `assets/models/modular_sci_fi_megakit/`에 넣고
  `station.gd`의 `_add_module()`을 교체). 사용 전 OGA 원본 라이선스를 다시 확인할 것.
- `Spaceship.obj` 로딩에 실패할 경우에만 절차적 우주선이 폴백으로 쓰인다.

## 프로젝트 구조

```
starlight-parcel-ship/
├── project.godot            # Godot 4.8 프로젝트 설정
├── main.tscn                # 메인 씬 (스크립트: scripts/main.gd)
├── export_presets.cfg       # Web / Linux export 프리셋
├── scripts/
│   ├── main.gd              # 게임 상태·타이머·점수·사건·UI·환경·카메라
│   ├── ship.gd              # 우주선 이동·부스트·제동·쓰러스터·뱅킹
│   ├── station.gd           # 정거장(절차적)·도킹 포트·자석 빔·링 회전
│   └── audio_manager.gd     # Kenney CC0 효과음 재생
├── assets/
│   ├── models/quaternius_spaceships/   # Spaceship*.obj + .mtl + License.txt (실제 에셋)
│   ├── audio/kenney_scifi_sounds/      # Kenney CC0 효과음 7종 + License.txt
│   └── megakit/                         # 비어 있음 — MegaKit 교체용 자리
├── test_game.gd             # 헤드리스 게임플레이 스모크 테스트 (아래 참조)
├── CREDITS.md               # 출처/라이선스 기록
└── .github/workflows/web-build.yml  # push 시 웹 빌드 아티팩트 생성
```

`_catalog/`(game-asset-catalog 클론, 참고용)와 `_downloads/`(원본 zip 캐시)는
로컬 참고용이며, 용량 때문에 git에는 올리지 않는다(`.gitignore` 참조).

## 검증 (이 환경에서 실제 실행)

- **Godot**: `Godot_v4.8-stable_linux.x86_64`, `4.8.stable.official.6b1d9928d`
- **Import**: `--headless --import` 통과. OBJ 임포트 경고만 있음
  ("Ambient light for material is ignored in PBR" — PBR에서 무시되는 머티리얼 속성, 게임에 영향 없음).
- **스크립트 검사**: `--check-only`로 `main.gd`, `ship.gd`, `station.gd`, `audio_manager.gd` 4개 모두 통과.
- **헤드리스 실행**: `--headless --quit-after 300` (300프레임) — 스크립트 오류 없음.
- **게임플레이 스모크 테스트** (`test_game.gd`, `--headless -s res://test_game.gd`):
  ```
  TEST: mission complete, score=3182 accuracy=0.93 intact=100
  TEST: timeout path OK
  TEST PASS: all gameplay checks passed
  ```
  시작 → 화물 2개 적재 → 도킹 범위 진입 시 0.3배속 확인 → 도킹 → 하역 → 완료,
  타이머 만료 시 시간 초과 경로까지 검증했다.
- **웹 export 빌드 성공**: Godot 4.8 export 템플릿으로 `--export-release Web` 실행,
  `starlight-parcel-ship-web/index.html` + `index.pck` (8.6 MB) + `index.wasm` (31 MB) 생성 확인.
  정적 호스팅에서 `index.html`을 열면 플레이할 수 있다.
- **아직 검증 안 된 것**: 실제 화면에서의 플레이(마우스 카메라, 그래픽 체감),
  실제 Godot 에디터에서의 실행, GitHub Pages 배포.

## GitHub에 올리기

`gh` 로그인이 이 환경에 없어서, 실제 repo 생성/push는 하지 않았다.
아래 명령으로 직접 올릴 수 있다 (repo 이름 예: `starlight-parcel-ship`):

```bash
cd starlight-parcel-ship
git init
git add .
git commit -m "Starlight Parcel Ship v1 — Godot 4.8, 5-minute 3D delivery game"
gh repo create dwhavi/starlight-parcel-ship --public --source=. --remote=origin --push
# gh가 없으면: GitHub에서 빈 repo를 만든 뒤
# git remote add origin https://github.com/dwhavi/starlight-parcel-ship.git
# git branch -M main && git push -u origin main
```

주의: Quaternius 에셋이 포함돼 있으므로, 이 repo를 공유할 때는
에셋 단독 재배포 금지(QAL)를 `CREDITS.md`와 함께 알릴 것.
