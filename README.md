# 민들레 (Dandelion)

> 경험해 보지 못한 상황을, 게임으로 체험하다

**민들레**는 직접 경험할 기회는 적지만 그 특성과 어려움, 판단의 중요성을 이해할 필요가 있는 상황을 게임으로 체험하는 오픈 소스 교육 게임입니다. 일상생활의 제약이나 재난 같은 비상 상황을 조사해 게임 규칙으로 바꾸고, 플레이어가 직접 판단하고 행동하며 그 상황을 이해하도록 만듭니다. Godot 엔진으로 만들며, 체험을 하나씩 늘려 갑니다.

길가에 핀 민들레처럼, 사람들이 평소에 무관심하게 지나친 것들의 중요성을 배우자는 뜻을 담았습니다.

*Dandelion is an open-source Godot game of short experiences that let players feel situations they rarely face themselves — walking a city street with a white cane, and escaping a school on fire. The UI and documentation are currently in Korean.*

![민들레 메인 메뉴](docs/images/main_menu.jpg)

## 체험

### 1. 시각장애 보행

밤 11시 47분, 아버지가 깨어나셨다는 병원의 전화를 받고 흰 지팡이와 소리에 의지해 병원 5층 503호까지 걸어갑니다. 화면은 거의 검은색이고, 지팡이로 짚은 곳만 잠시 윤곽으로 드러납니다. 공사 중인 골목, 신호등 없는 찻길, 음향신호기가 고장 난 횡단보도, 문을 놓아 버리는 사람, 점자를 더듬어 누르는 엘리베이터를 차례로 지나갑니다.

![시각장애 보행 지도](docs/images/visual_walk_map.jpg)

시각장애 당사자 11명의 설문·인터뷰 의견을 반영했습니다.

### 2. 화재 대피

교실에서 깜빡 잠든 사이 학교에 불이 났습니다. 연기로 가득 찬 4층 건물에서 자세를 낮추고 코와 입을 막은 채 유도등을 따라 내려가고, 뜨거운 문과 닫힌 방화문을 피해, 불길로 막힌 1층 출구 대신 4층 완강기로 탈출합니다.

![화재 대피 지도](docs/images/fire_escape_map.jpg)

현직 소방관의 자문을 반영했습니다.

두 체험 모두 엔딩에서 이번 플레이에서 한 일을 돌아보고, 실제 상황에서 할 일을 정리합니다.

## 내려받아 실행하기

[Releases](https://github.com/norussi/-_project_dandelion/releases/latest)에서 운영체제에 맞는 파일을 내려받습니다. Godot를 설치할 필요가 없습니다.

| 운영체제 | 파일 | 실행 방법 |
|---|---|---|
| Windows 10/11 (64비트) | `Dandelion-vX.Y.Z-windows.exe` | 더블클릭 |
| macOS 11 이상 | `Dandelion-vX.Y.Z-macos.zip` | 압축을 풀고 앱을 **응용 프로그램** 폴더로 옮긴 뒤 실행 |
| Linux (x86_64) | `Dandelion-vX.Y.Z-linux.tar.gz` | 압축을 풀고 `./Dandelion.x86_64` |

서명하지 않은 실행 파일이라 처음 실행할 때 경고 창이 뜹니다. 경고 창 대처법과 조작, 설정은 [사용자 매뉴얼](docs/manual/민들레_사용자매뉴얼.pdf)에 그림과 함께 정리했습니다. 헤드폰을 권장합니다.

## 문서

- [사용자 매뉴얼](docs/manual/민들레_사용자매뉴얼.pdf) — 설치, 조작, 체험별 안내, 자주 묻는 질문
- [게임 상세 설명](Dandelion/README.md) — 체험별 규칙, 조작, 구현 메모, 새 체험 추가하는 법
- 참고 자료 — [시각장애 보행](docs/research/시각장애_보행.md) · [화재 대피](docs/research/화재_대피.md)
- 당사자·전문가 의견 — [화재 대피 소방관 자문](docs/survey/20261121_화재대피_자문.pdf) · [시각장애 보행 설문지](docs/survey/20261129_시각장애보행_설문지.pdf) · [설문 결과와 반영 내역](docs/survey/20261129_시각장애보행_설문결과.pdf)
- [변경 기록](CHANGELOG.md)

## 이 체험이 아닌 것

- 실제 장애나 보행 훈련, 화재 대피 훈련을 정확히 재현하지 않습니다. 수치는 체험을 위해 단순화한 값입니다.
- 흰 윤곽선은 촉각과 청각 정보를 화면으로 옮긴 허구적 시각화입니다. 시각장애인이 세상을 이렇게 '본다'는 뜻이 아닙니다.
- 게임 속 점자는 「한국 점자 규정」과 대조해 확인했지만, 점역·교정 전문가의 검수를 받지는 않았습니다.
- 게임 속 완강기 사용 순서는 실제 순서를 따르지만, 이 게임만으로 완강기를 쓸 수 있게 되지는 않습니다. 실제 사용법은 소방 교육으로 익혀 주세요.
- 화면에 시각장애인 캐릭터가 나오는 것과 시각장애인이 플레이할 수 있는 게임인 것은 다릅니다. 키 설정은 바꿀 수 있지만, 스크린리더 연동은 아직 없습니다.

실제와 다르거나 오해를 부를 수 있는 부분을 발견하면 꼭 알려 주세요.

## 기여하기

버그 제보, 당사자·전문가 피드백, 새 체험 제안 모두 환영합니다. [CONTRIBUTING.md](CONTRIBUTING.md)에 Godot에서 여는 법, 저장소 구조, 릴리스 만드는 법을 정리했습니다. 이 프로젝트에 참여하는 모든 사람은 [행동 강령](CODE_OF_CONDUCT.md)을 따릅니다.

## 라이선스

[MIT License](LICENSE). 함께 들어 있는 외부 자료는 각자의 라이선스를 따릅니다.

- Godot 로고 — Andrea Calabró, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) ([출처](Dandelion/menu/godot/ATTRIBUTION.md))
- 시각장애 보행의 녹음된 소리 — "Oculus Audio Pack 01" by Oculus VR, LLC (CC BY 4.0), [wyzowl/sfx-kit](https://github.com/wyzowl/sfx-kit) (CC0 1.0) ([출처](Dandelion/sounds/visual_walk/CREDITS.md))
- 인물과 안내 목소리 — Supertone [Supertonic 3](https://huggingface.co/Supertone/supertonic-3)로 만든 합성 음성 (BigScience OpenRAIL-M) ([출처](Dandelion/sounds/voices/CREDITS.md))
- 글꼴 [Pretendard](https://github.com/orioncactus/pretendard) — SIL Open Font License 1.1 ([라이선스](Dandelion/fonts/Pretendard-OFL.txt))
