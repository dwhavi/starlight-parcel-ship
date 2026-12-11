# CREDITS — 출처 / 라이선스 기록

개인 프로젝트이지만, 모든 에셋의 원 출처 라이선스를 확인하고 무료인 것만 사용했다.
유료 에셋은 사용하지 않았다. 라이선스가 불명확하거나 NC/ND인 팩은 제외했다.

## 사용한 에셋 (무료만)

### 1. Quaternius — Spaceships (플레이어 우주선)
- 원 출처: https://quaternius.com/packs/spaceships.html
- 카탈로그: `game-asset-catalog` — `catalog.csv` 행 `Spaceships`, repo `assets-3d-lowpoly`, 파일 `releases/download/v4.0/quaternius-spaceships.zip`
- 사용한 파일: `assets/models/quaternius_spaceships/Spaceship.obj` (+ `Spaceship2.obj` ~ `Spaceship5.obj` 동봉, `Spaceship.mtl` 등)
- 라이선스 확인 (2026-12-12):
  - 번들 동봉 `License.txt`: **CC0 1.0 Universal** (Public Domain Dedication)
  - 현행 원 사이트 라이선스 페이지 https://quaternius.com/license.html : **Quaternius Asset License (QAL) v1.0** (최종 업데이트 2026-08-28)
    - 요약: 개인·교육·상업 게임 및 기타 프로젝트에 무료로 사용 가능, 크레딧 불필요.
    - 제한: 에셋 자체를 단독으로 재판매·재배포할 수 없음. 완성된 게임(제품)에 포함해 배포·판매하는 것은 허용됨.
  - 두 표기가 다르므로, 이 프로젝트에서는 더 제한적인 쪽(QAL)을 따른다:
    이 게임에 포함된 Quaternius 모델을 단독 에셋으로 추출·재판매·재배포하지 말 것.
    게임 자체를 배포·플레이하는 것은 허용된다.
- 귀속 표기: 불필요 (QAL/CC0 모두). 출처는 이 파일에 기록한다.

### 2. Kenney — Sci-Fi Sounds (효과음)
- 원 출처: https://kenney.nl/assets/sci-fi-sounds
- 카탈로그: `game-asset-catalog` — `catalog.csv` 행 `Sci-Fi Sounds`, repo `assets-audio`, 파일 `releases/download/sci-fi-sounds/kenney_scifisounds.zip`
- 사용한 파일: `assets/audio/kenney_scifi_sounds/` — `engineCircular_000.ogg`, `doorOpen_000.ogg`, `doorClose_000.ogg`, `forceField_000.ogg`, `impactMetal_000.ogg`, `computerNoise_000.ogg`, `explosionCrunch_000.ogg` (+ 동봉 `License.txt`)
- 라이선스 확인 (2026-12-12, 동봉 License.txt): **CC0 1.0 Universal**
  - 개인·교육·상업 프로젝트에 무료 사용 가능. 크레딧은 권장되나 필수는 아님.
- 귀속 표기: Kenney (www.kenney.nl) — 권장 표기.

### 3. Godot Asset Radar (참고만, 에셋 파일 미사용)
- https://dwhavi.github.io/godot-asset-radar/
- 공식 Godot Asset Store의 최근 에셋을 모아보는 비공식 카탈로그. 이 프로젝트에서는
  여기서 파일을 직접 가져오지 않았다. 가격은 바뀔 수 있으므로, 여기서 고른 에셋은
  사용 전 원본 스토어 페이지에서 라이선스·가격을 다시 확인해야 한다.

## 절차적 스탠드인 (실제 다운로드 에셋이 아님)

- 정거장 본체·링·모듈·도킹 포트, 소행성, 행성, 성운, 별, 화물 상자, 비상용 우주선:
  `scripts/station.gd`, `scripts/main.gd`, `scripts/ship.gd`(_build_procedural_ship, 폴백용)에서
  코드로 만든 저폴리 모델이다. 라이선스 문제가 없는 자체 제작물이다.
- `assets/models/quaternius_spaceships/Spaceship.obj` 로딩에 실패할 경우에만
  절차적 우주선이 폴백으로 쓰인다.

## 시도했으나 사용하지 않은 에셋

### Quaternius — Modular Sci-Fi MegaKit (정거장 내부 모듈 1차 선정, 미사용)
- 원 출처: https://opengameart.org/content/modular-sci-fi-megakit
- 카탈로그: `catalog.csv` 행 `Modular Sci-Fi MegaKit`, CC0 표기, 동봉 `License_Standard.txt` (CC0).
- 미사용 이유: 카탈로그 미러의 분할 압축(z01–z04 + .zip)을 이 Linux 환경에서
  깨끗하게 복구·추출하지 못했다 (`zip -FF`가 멈춤). 원본 파일이 손상된 것은 아니고,
  이 환경의 추출 문제이다.
- 교체 방법: `Modular SciFi MegaKit[Standard]/glTF/` 아래의 벽/바닥/문/기둥 모듈
  (예: `Walls/`, `Floors/`, `Doors/`)을 받아 `assets/models/modular_sci_fi_megakit/`에
  넣고, `scripts/station.gd`의 `_add_module()`이 해당 glTF를 로드하도록 바꾸면 된다.
  사용 전 OGA 원본 페이지와 동봉 라이선스를 다시 확인하고, 이 파일에 기록할 것.

## 제외한 것 (사용하지 않음)

- **KayKit**: 기획서에서 보류로 지정 — 사용하지 않았다.
- **유료 Synty 에셋**: 기획서에서 제외 — 사용하지 않았다.
- **NC(비영리 한정) / ND(변경 금지) / 라이선스 불명확(알 수 없음) 팩**: 카탈로그에
  10건가량 섞여 있으나, 모두 제외했다. 이 프로젝트에 쓴 에셋은 위 1·2번뿐이다.
- **유료 Godot Asset Store 에셋**: 사용하지 않았다. Radar는 참고만 했다.

## 게임 자체

- 코드·기획·절차적 모델: 이 프로젝트의 자체 제작물.
- Quaternius/Kenney 에셋은 위 라이선스 조건 하에 게임 안에 포함된 형태이다.
  에셋 단독 재배포는 금지(QAL)되므로, 이 저장소를 공유할 때는 에셋을
  단독으로 뽑아 다른 에셋 팩으로 쓰지 말 것.
