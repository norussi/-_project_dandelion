# 민들레 (Dandelion)

> 경험해 보지 못한 상황을, 게임으로 체험하다

**민들레**는 경험하기 어려운 상황을 게임으로 체험하고, 그 속에서 필요한 판단과 대처 방법을 배울 수 있도록 만든 오픈 소스 교육용 게임입니다. 플레이어는 재현된 상황 속에서 주변 환경을 살피고, 스스로 판단하고 행동합니다. 체험이 끝나면 결과 화면을 통해 자신의 행동을 돌아보고, 실제 상황에서 필요한 대처 방법을 정리할 수 있습니다. Godot 엔진으로 만들며, 체험을 하나씩 늘려 갑니다.

길가에 핀 민들레처럼, 사람들이 평소에 무관심하게 지나친 것들의 중요성을 배우자는 뜻을 담았습니다.

*Dandelion is an open-source Godot game of short experiences that let players feel situations they rarely face themselves — walking a city street with a white cane, and escaping a school on fire. The UI and documentation are currently in Korean.*

![민들레 메인 메뉴](docs/images/main_menu.jpg)

## 체험

### 1. 시각장애 보행 (약 10~15분)

늦은 밤, 병원에 계신 아버지가 깨어나 나를 찾으신다는 간호사의 전화를 받습니다. 몇 해 전부터 앞을 보지 못하는 주인공은 흰 지팡이와 휴대폰만 챙겨, 공사로 길이 바뀐 골목과 큰길을 지나 병원 5층 503호까지 혼자 걸어갑니다. 화면은 거의 검은색이고, 지팡이로 짚은 곳과 소리가 벽에 부딪혀 돌아오는 울림만 잠깐 윤곽으로 드러납니다.

![시각장애 보행 전체 지도](docs/images/visual_walk_map.jpg)

### 2. 화재 대피 (약 5~8분)

방과 후 3층 교실에서 깜빡 잠든 사이 학교에 불이 났습니다. 연기 때문에 바로 앞만 겨우 보이는 건물에서 자세를 낮추고 코와 입을 막은 채 비상벨로 불을 알리고, 유도등을 따라 비상계단을 내려갑니다. 하지만 1층 출구로 가는 계단에는 이미 불길이 번져 있어, 다시 4층으로 올라가 완강기로 탈출해야 합니다.

![화재 대피 전체 구조](docs/images/fire_escape_map.jpg)

1. 3층 교실에서 깨어남
2. 자세를 낮추고 소매로 코와 입 막기
3. 교실 앞 비상벨로 불을 알림 (엘리베이터는 타지 않기)
4. 유도등을 따라 비상계단으로 (손잡이가 뜨거운 문과 닫힌 2층 방화문은 피하기)
5. 1층 출구가 불길로 막혀 다시 4층으로
6. 4층 창가의 완강기를 순서대로 설치
7. 창밖으로 내려와 탈출, 결과 화면에서 대피를 돌아봄

두 체험은 공공기관의 행동 요령과 교육 자료를 바탕으로 만들었고, 시각장애 당사자의 설문 의견과 소방 직종 종사자의 자문을 반영했습니다.

## 내려받아 실행하기

[Releases](https://github.com/norussi/-_project_dandelion/releases/latest)에서 운영체제에 맞는 파일을 내려받습니다. Godot를 설치할 필요가 없습니다.

| 운영체제 | 파일 | 실행 방법 |
|---|---|---|
| Windows 10/11 (64비트) | `Dandelion-vX.Y.Z-windows.exe` | 더블클릭 |
| macOS 11 이상 | `Dandelion-vX.Y.Z-macos.zip` | 압축을 풀고 앱을 **응용 프로그램** 폴더로 옮긴 뒤 실행 |
| Linux (x86_64) | `Dandelion-vX.Y.Z-linux.tar.gz` | 압축을 풀고 `./Dandelion.x86_64` |

OpenGL 3.3을 지원하는 그래픽 장치가 필요합니다. 헤드폰 또는 이어폰을 권장합니다. 시각장애 보행은 소리의 방향으로 길을 찾습니다.

서명하지 않은 실행 파일이라 처음 실행할 때 경고 창이 뜰 수 있습니다. 경고 창 대처법과 조작, 설정은 [사용자 매뉴얼](docs/manual/민들레_사용자매뉴얼.pdf)에 그림과 함께 정리했습니다.

## 문서

- [사용자 매뉴얼](docs/manual/민들레_사용자매뉴얼.pdf) — 설치, 조작, 체험별 안내, 자주 묻는 질문
- [게임 상세 설명](Dandelion/README.md) — 체험별 규칙, 조작, 구현 메모, 새 체험 추가하는 법
- 참고 자료 — [시각장애 보행](docs/research/시각장애_보행.md) · [화재 대피](docs/research/화재_대피.md)
- 당사자·전문가 의견 — [화재 대피 자문](docs/survey/20261121_화재대피_자문.pdf) · [시각장애 보행 설문지](docs/survey/20261129_시각장애보행_설문지.pdf) · [설문 결과와 반영 내역](docs/survey/20261129_시각장애보행_설문결과.pdf)
- [변경 기록](CHANGELOG.md)

## 기여하기

버그 제보, 당사자·전문가 피드백, 새 체험 제안 모두 환영합니다. [CONTRIBUTING.md](CONTRIBUTING.md)에 Godot에서 여는 법, 저장소 구조, 릴리스 만드는 법을 정리했습니다. 이 프로젝트에 참여하는 모든 사람은 [행동 강령](CODE_OF_CONDUCT.md)을 따릅니다.

## 라이선스

[MIT License](LICENSE). 함께 들어 있는 외부 자료는 각자의 라이선스를 따릅니다.

- Godot 로고 — Andrea Calabró, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) ([출처](Dandelion/menu/godot/ATTRIBUTION.md))
- 시각장애 보행의 녹음된 소리 — "Oculus Audio Pack 01" by Oculus VR, LLC (CC BY 4.0), [wyzowl/sfx-kit](https://github.com/wyzowl/sfx-kit) (CC0 1.0) ([출처](Dandelion/sounds/visual_walk/CREDITS.md))
- 인물과 안내 목소리 — Supertone [Supertonic 3](https://huggingface.co/Supertone/supertonic-3)로 만든 합성 음성 (BigScience OpenRAIL-M) ([출처](Dandelion/sounds/voices/CREDITS.md))
- 글꼴 [Pretendard](https://github.com/orioncactus/pretendard) — SIL Open Font License 1.1 ([라이선스](Dandelion/fonts/Pretendard-OFL.txt))
