# 별빛 소포선 — Starlight Parcel Ship (Godot 4, v2 M1)

우주 변두리 소포선의 도킹 장인이 되는 **코지 아케이드 딜리버리 게임**.
핵심 재미: 등급(S+~C)과 콤보를 갈아치우는 도킹 마스터리 + 기체 언락.

기획서: **별빛 소포선 기획서 v2** (Google Docs, 프로젝트md/별빛 소포선/)
엔진: **Godot 4.8.stable**, GDScript, 3D, GL Compatibility 렌더러
라이브: https://dwhavi.github.io/starlight-parcel-ship/

## v2 M1 범위
- 구역 1: 스타 포스트 본부 → 테라노바/루나링 정거장, 의뢰 10개 (튜토리얼 3 포함)
- 도킹 등급 S+/S/A/B/C + 퍼펙트 보너스 + 콤보 배율
- 상점 v1: 엔진/적재랙/도킹보조 업그레이드, 기체 스킨
- 저장 v1: 크레딧, 업그레이드, 구간별 최고 기록, 최고 콤보 (localStorage)
- 커스텀 UI 테마 (Galmuri 폰트, STAR POST 아이덴티티)
- BGM + 효과음

## 조작법
| 키 | 동작 |
|---|---|
| W / S | 전진 추력 / 감속 |
| A / D | 기수 회전 |
| 마우스 드래그 | 카메라 회전 |
| Shift | 부스트 추력 |
| Space | 제동(감쇠) |
| G | 비상 제동 (콤보 초기화, 쿨다운) |
| P / Esc | 일시정지 |

## 플레이 흐름
게시판에서 의뢰 수락 → 화물 적재 → 비행(관성 모델) → 도킹권 정밀 모드 → 도킹(0.3배속+자석 가이드) → 등급 정산 → 크레딧으로 업그레이드 → 다음 의뢰.

## 에셋 크레딧 (CREDITS.md 참조)
- Quaternius Spaceships (CC0)
- Kenney Ultimate Modular Sci-Fi (CC0)
- Galmuri 폰트 (SIL OFL 1.1, quiple)
- Kenney UI/Digital/Impact/Sci-Fi Audio (CC0)
- MyVeryOwnDeadShip BGM (CC0, qubodup)
