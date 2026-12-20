# 기여 안내

민들레에 관심을 가져 주셔서 고맙습니다. 코드뿐 아니라 체험해 본 느낌, 당사자의 경험, 전문 지식도 중요한 기여입니다.

## 이런 기여를 기다립니다

- **당사자·전문가 피드백**: 실제 경험과 다르거나 고정관념을 강화할 수 있는 부분, 그 분야의 지식으로 본 교정
- **버그 제보**: 실행 오류, 소리·화면 문제, 진행이 막히는 지점
- **체험 개선**: 소리 크기와 방향감, 조작감, 접근성(스크린리더 등)
- **새 체험 제안**: 어떤 상황을 담고 싶은지, 무엇을 참고했는지

## 이슈 남기기

GitHub Issues에 남겨 주세요. 버그라면 다음을 적어 주면 도움이 됩니다.

- 게임 버전(메인 메뉴 왼쪽 아래)과 운영체제
- 무엇을 했고, 무엇을 기대했고, 실제로 무엇이 일어났는지
- 콘솔 오류 메시지나 화면 캡처(가능하면)

## Godot에서 열기

**필요한 것:** [Godot 4.7 이상](https://godotengine.org/download) (표준 버전, .NET 불필요). 플러그인이나 인터넷 연결은 필요하지 않습니다. Godot 3에서는 열리지 않습니다.

1. 저장소를 내려받습니다.
   ```bash
   git clone https://github.com/norussi/-_project_dandelion.git
   ```
   또는 GitHub의 **Code → Download ZIP**으로 받아 압축을 풉니다.
2. Godot 프로젝트 관리자에서 **가져오기(Import)** → `Dandelion/project.godot`을 선택합니다.
3. **F5**로 실행합니다.

## 저장소 구조

```
.
├── Dandelion/                    # Godot 4 프로젝트
│   ├── project.godot             # 시작 씬: 시작 화면(Godot 로고) → 메인 메뉴
│   ├── core/                     # 설정·키 설정(Settings), 체험 목록과 화면 전환(Game), 메뉴 테마
│   ├── menu/                     # 시작 화면, 메인 메뉴, 길가 민들레 배경, 체험 선택, 설정 화면
│   ├── stages/
│   │   ├── visual_walk/          # 체험 1: 시각장애 보행
│   │   └── fire_escape/          # 체험 2: 화재 대피를 민들레에 연결하는 씬
│   ├── main.tscn, map.tscn       # 체험 2 본체: 게임 씬과 학교 맵
│   ├── scripts/, parts/          # 체험 2 본체: 진행·플레이어·효과음, 문·유도등·완강기 등 부품
│   ├── materials/, shaders/      # 체험 2 재질과 화면 효과
│   ├── sounds/, fonts/           # 녹음된 소리와 목소리, Pretendard 글꼴
│   └── README.md                 # 게임 상세 설명
├── docs/                         # 사용자 매뉴얼, 참고 자료, 당사자·전문가 의견 (docs/README.md)
└── .github/workflows/release.yml # 자동 빌드와 릴리스
```

체험 2(화재 대피)는 따로 만든 게임을 합친 것이라, 본체 파일의 경로가 `res://` 바로 아래로 고정되어 있어 `Dandelion/` 바로 아래에 있습니다. 새 체험은 `Dandelion/stages/<이름>/` 안에 만듭니다. 자세한 구조는 [`Dandelion/README.md`](Dandelion/README.md#파일-구조)를 보세요.

## 코드 기여 절차

1. 저장소를 포크하거나 브랜치를 만듭니다. (`feature/설명`, `fix/설명`)
2. Godot 4.7 이상에서 `Dandelion/project.godot`을 열어 작업합니다.
3. 변경 후 바꾼 체험을 처음부터 엔딩까지 한 번 완주해 오류가 없는지 확인합니다.
4. Pull Request에 무엇을 왜 바꿨는지, 어떻게 확인했는지 적어 주세요.

### 작업 규칙

- Godot 4.7 이상과 **Compatibility 렌더러**에서 동작해야 합니다.
- 플러그인이나 인터넷 연결 없이 실행되는 구조를 유지합니다. 소리, 글꼴 같은 에셋을 추가하면 출처와 라이선스를 함께 적어 주세요.
- `.godot/` 폴더는 커밋하지 않습니다. (`.gitignore`에 포함)
- `.uid` 파일은 함께 커밋합니다. Godot가 리소스를 찾는 데 사용합니다.
- 새 체험은 `Dandelion/stages/<이름>/`에 만들고 `Dandelion/core/game.gd`의 `STAGES`에 등록합니다. 키 입력이 필요하면 `Dandelion/core/settings.gd`의 `ACTIONS`에 추가해 키 설정 화면에 나오게 합니다. 자세한 방법은 [새 체험 추가하는 법](Dandelion/README.md#새-체험-추가하는-법)을 보세요.
- 참고 자료와 설문·자문 결과는 [`docs/README.md`](docs/README.md)의 문서 관리 규칙에 맞게 함께 정리합니다.
- 코드 주석과 문서는 한국어를 기본으로 합니다.
- 감각 범위, 속도 같은 수치를 바꿀 때는 근거나 의도를 PR에 남겨 주세요.

## 릴리스 만들기

릴리스는 GitHub Actions가 자동으로 만듭니다 (`.github/workflows/release.yml`).

1. `Dandelion/project.godot`의 `config/version`과 `Dandelion/core/game.gd`의 `VERSION`을 같이 올립니다. (둘이 다르면 빌드가 멈춥니다)
2. `CHANGELOG.md`에 `## [X.Y.Z] - 날짜` 항목을 씁니다. 릴리스 설명은 이 항목에서 가져옵니다.
3. PR을 main에 병합하면 Windows, Linux, macOS 실행 파일을 빌드해 릴리스 `vX.Y.Z`와 태그를 만듭니다. 이미 같은 버전의 릴리스가 있으면 건너뜁니다.

main으로 가는 PR에서는 3개 플랫폼 빌드만 해 보고, 결과 파일을 Actions 실행 화면의 **Artifacts**에서 14일 동안 받을 수 있습니다. Actions 탭의 **Run workflow**로 직접 실행할 수도 있습니다.

### 직접 내보내기

`Dandelion/export_presets.cfg`의 Windows, Linux, macOS 내보내기 설정을 씁니다.

1. Godot 에디터와 **같은 버전의 내보내기 템플릿**을 설치합니다. (에디터 메뉴 **편집기 → 내보내기 템플릿 관리 → 다운로드 및 설치**)
2. **프로젝트 → 내보내기** → `Windows Desktop` → **프로젝트 내보내기**. 결과는 저장소 루트의 `build/windows/Dandelion.exe`에 생깁니다.

명령줄로 내보낼 수도 있습니다: `godot --headless --path Dandelion --export-release "Windows Desktop" ../build/windows/Dandelion.exe`

`build/` 폴더는 `.gitignore`에 들어 있습니다. 실행 파일은 GitHub의 파일 크기 제한(100MB)보다 크므로 저장소에 넣지 말고 **Releases**에 첨부해 배포합니다.

## 표현에 대한 원칙

이 프로젝트는 누군가의 일상이나 위급한 순간을 다룹니다. 장애나 약자를 불쌍하거나 극복해야 할 대상으로 그리기보다, 길과 환경이 만드는 불편을 드러내는 방향을 지향합니다. 확실하지 않은 부분은 '체험용 단순화'라고 분명히 밝혀 주세요.

## 라이선스

기여한 내용은 이 프로젝트의 [MIT License](LICENSE)로 배포되는 데 동의한 것으로 봅니다.
