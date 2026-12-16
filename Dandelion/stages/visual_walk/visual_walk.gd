extends Node3D

# 민들레(Dandelion) — 모드 1: 시각장애인 보행 체험. Godot 4.3+, no external assets.
# 민들레 프로젝트 · 모드 1: 시각장애인 보행 체험
#
# 감각 규칙
#  - 지팡이(긴 지팡이, 1.2m)는 몸 중앙 배꼽 높이에서 잡는다. 마우스 왼쪽 클릭으로 바라보는 곳을 짚는다.
#  - 지팡이 끝이 닿을 수 있는 곳만 짚을 수 있다: 손에서 1.2m 이내, 몸 앞쪽.
#    더 먼 곳을 겨누면 같은 방향의 가장 먼 바닥(발 앞 약 1m)을 짚는다.
#  - 알 수 있는 것: 지팡이 끝이 닿은 곳(반경 수십 cm)과, 두드린 소리가 넓은 면에 반사되는 희미한 울림(약 2m).

const SPEED := 1.15
const SPRINT_MULT := 1.35
const STEP_LENGTH := 0.62
const SENSITIVITY := 0.0022
const DOOR_POS := Vector3(0, 0, -62)         # 병원 현관 (음향 유도기, GPS 목적지)

const CANE_LENGTH := 1.20
const HAND_LOCAL := Vector3(0.10, 0.95, -0.28)   # 배꼽 높이, 몸 중앙에서 약간 오른쪽
const TAP_MIN := 0.40           # 몸에서 지팡이 끝까지 최소 수평거리 (너무 가까우면 짚을 수 없음)
const TAP_MAX_HEIGHT := 1.30    # 지팡이 끝이 닿는 최대 높이
const TAP_COOLDOWN := 0.42

const TOUCH_RADIUS := 0.38
const ECHO_TAP := 2.0
const OBSTACLE_TOUCH := 0.65
const HEAD_TOUCH := 0.75
const PULSES := 6

# v0.3.0: 걸음에 맞춘 자동 좌우 짚기 (v0.1.0의 이점 촉타법)
const SWEEP_ANGLE := 0.47       # 좌우 호 반각 (rad). 끝이 좌우 약 ±0.33m
const TIP_LIFT := 0.035         # 호 가운데에서 지팡이 끝이 뜨는 높이
const ECHO_WALK := 1.6          # 걸으며 가볍게 짚은 소리의 반향 거리
# 웅크리기
const STAND_HEIGHT := 1.7
const CROUCH_HEIGHT := 1.15
const STAND_EYE := 1.6
const CROUCH_EYE := 1.0
const CROUCH_SPEED := 0.55
# 연습(튜토리얼) 구간: 아파트 1층 복도 (x = -60에 따로 있음)
const TUT_X := -60.0
const TUT_BEAM_Z := -9.5
const MAIN_START := Vector3(0, 0.05, 3)
# 도와주는 사람: 병원 밖에서 이 시간 동안 점자블록을 못 찾으면 다가온다
const HELP_DELAY := 60.0

const NOISE_POS := Vector3(6.4, 0.5, -29.5)
const UP_X := 60.0              # 2~5층 공용 공간이 놓인 x 오프셋 (엘리베이터로 순간 이동)
const ROAD_Z0 := -47.0
const ROAD_Z1 := -55.0
const LANES := [-49.0, -53.0]   # 0차로: +x 방향, 1차로: -x 방향
const CAR_SPEED := 9.0
const CAR_HALF := 2.1
const SIGNAL_POLE := Vector3(1.6, 0, -46.6)
const SIGNAL_FAR := Vector3(-1.6, 0, -55.4)
const PED_GREEN := 15.0
const PED_RED := 60.0
const TARGET_FLOOR := 5
const TARGET_ROOM := 3

# v0.4.3 (시각장애 당사자 설문 반영)
# 신호등 없는 골목 찻길: 골목을 가로지르는 좁은 일방 찻길 (z -33 ~ -36.5)
const SIDE_Z0 := -33.0
const SIDE_Z1 := -36.5
const SIDE_LANE := -34.75
const SIDE_HALF_X := 20.0
const SIDE_CAR_SPEED := 4.5
# 지팡이가 위로 넘어가는 낮은 장애물(볼라드)의 충돌 층. 걸으며 좌우로 짚을 때는 걸리지 않고,
# 직접 짚을 때(클릭, 발 앞 짚기)와 몸에는 닿는다.
const LOW_LAYER := 2
const HOSP_DOOR_Z := -62.1
# 발전기 소음 크기: 평소 / 골목 찻길 근처 (dB)
const NOISE_DB := 5.0
const BEACON_RANGE := 18.0                     # 병원 현관 안내음이 들리는 거리 (v0.4.7)
const NOISE_DB_SIDE := -7.0

const BRAILLE_DIGITS := ["⠚", "⠁", "⠃", "⠉", "⠙", "⠑", "⠋", "⠛", "⠓", "⠊"]
const BRAILLE_NUM := "⠼"
const BR_ELEVATOR := "⠝⠂⠐⠕⠘⠝⠕⠓⠎"   # 엘리베이터
const BR_FLOOR := "⠰⠪⠶"               # 층
const BR_OPEN := "⠳⠐⠕⠢"               # 열림
const BR_CLOSE := "⠊⠔⠚⠕⠢"             # 닫힘
const BR_ALARM := "⠘⠕⠇⠶"              # 비상
const BR_UP := "⠍⠗"                   # 위
const BR_DOWN := "⠣⠐⠗"                # 아래
const BR_HO := "⠚⠥"                   # 호

var player: CharacterBody3D
var camera: Camera3D
var edge_material: ShaderMaterial
var black_material: StandardMaterial3D
var pulse_index := 0
var clock := 0.0
var elapsed := 0.0
var beacon_clock := 0.0
var playing := false
var finished := false
var paused := false
var story_page := 0
var flags := {}
var pitch := -0.55
var message_ttl := 0.0
var status: Label
var message: Label
var sub_box: PanelContainer      # 자막 바탕 (v0.4.6: 어두운 반투명 상자)
var speaker_label: Label         # 말하는 사람 (지나가던 사람, 휴대폰 음성 안내 …)
var message_low := false         # 지금 자막이 지팡이 접촉 같은 가벼운 안내인지
var _shown_text := ""
var aim: Label
var panel: PanelContainer
var title: Label
var body: Label
var action: Button
var hud: Control
var flash: ColorRect
var ui_font: Font
var line_vertices := PackedVector3Array()
var line_colors := PackedColorArray()

var sound_tap: AudioStream
var sound_step: AudioStream
var sound_beacon: AudioStream
var sound_knock: AudioStream
var sound_thud: AudioStream
var sound_paving: AudioStream
var sound_noise: AudioStream
var sound_locator: AudioStream
var sound_guide: AudioStream
var sound_engine: AudioStream
var sound_horn: AudioStream
var sound_ding: AudioStream
var sound_click: AudioStream
var noise_player: AudioStreamPlayer3D

# 지팡이
var cane: MeshInstance3D
var marker: MeshInstance3D
var marker_material: StandardMaterial3D
var tap_t := -1.0
var tap_info := {}
var tap_impacted := false
var tap_cooldown := 0.0
var aim_info := {}
var clamp_msg := false
var step_dist := 0.0
var step_left := true
var last_label_time := {}
var touch_marks: Array[MeshInstance3D] = []
var touch_mark_age: Array[float] = []
var mark_index := 0

# 불편함 요소
var paving_rects: Array[Rect2] = []
var warning_rects: Array[Rect2] = []
var on_paving_msg := false
var paving_lost_msg := false
var was_on_paving := false
var off_paving_taps := 0
var head_cooldown := 0.0
var bump_cooldown := 0.0
var stun := 0.0
var shake := 0.0
var echo_gain := 1.0
var gps_error := Vector2.ZERO
var gps_clock := 0.0
var gps_cooldown := 0.0
var count_contacts := 0
var count_head := 0
var count_honk := 0
var tts_voice := ""
var settings_button: Button
var menu_button: Button
var settings_open := false
var skip_button: Button
var fade: ColorRect

# 자동 좌우 짚기
var step_phase := 0.0
var sweep := 1.0
var sweep_over_paving := false
var sweep_contact := false
var sweep_contact_label := ""
var sweep_refresh := 0.0
# 웅크리기
var crouching := false
var crouch_t := 0.0
var player_shape: CapsuleShape3D
var player_collider: CollisionShape3D
# 연습 구간
var tutorial_active := false
var tut_step := 0
var tut_walked := 0.0
var tut_touched_paving := false
var tut_ducked := false
var tut_door_nodes: Array[Node] = []
var tut_exit_open := false
# 도와주는 사람
var no_paving_time := 0.0
var last_paving_pos := Vector3(0, 0.05, 3.2)
var helping := false
var count_help := 0
var count_refused := 0
var help_choice: Control
var help_choice_open := false
signal help_answered(accept: bool)

# v0.4.3: 골목 찻길, 낮은 장애물, 병원 유리문, 다시보기 화면
var side_cars: Array[Dictionary] = []
var side_timer := 3.0
var side_last_in_lane := -100.0
var count_close := 0
var count_knee := 0
var count_door := 0
var hosp_door_nodes: Array[Node] = []
var hosp_door_open := false
var hosp_hinge: Node3D
var hosp_door_shape: CollisionShape3D
var door_event_done := false
var shop_clock := 0.0
var noise_duck := 0.0
var replay := false
var reveal_on := false
var reveal_visuals: Array = []        # [MeshInstance3D, label]
var reveal_root: Node3D
var reveal_light: DirectionalLight3D
var reveal_mats := {}
var world_env: Environment
var sound_chime: AudioStream
var sound_door: AudioStream
# v0.4.7: 녹음된 소리 (sounds/visual_walk, 출처는 CREDITS.md)
var step_sounds: Array[AudioStream] = []
var sound_glass_open: AudioStream
var sound_glass_close: AudioStream
var sound_slide_open: AudioStream
var sound_slide_close: AudioStream
var sound_door_knock: AudioStream
var sound_whoosh: AudioStream
var sound_brake: AudioStream
var sound_ring: AudioStream
var city_player: AudioStreamPlayer       # 밤거리 배경음 (밖)
var room_player: AudioStreamPlayer       # 병원 안 공조기 소리
var hum_player: AudioStreamPlayer3D      # 엘리베이터가 움직이는 소리

# v0.4.7: 대화형 이야기
signal dlg_step
var dlg: Control
var dlg_bg: ColorRect
var dlg_box: PanelContainer
var dlg_name: Label
var dlg_text: Label
var dlg_hint: Label
var dlg_running := false
var dlg_skip := false
var dlg_typing: Tween
var seq_queue: Array = []        # 이어서 한 줄씩 보여 줄 자막 [글, 시간]
var chapter := -1
var objective: Label            # 화면 위 가운데: 지금 목표
var use_prompt: Label           # 손이 닿는 것 [E]
var voice_player: AudioStreamPlayer
var spoken_msg := false         # 지금 자막을 소리로도 읽는 중인지
var voice_seq_id := 0
var nav_parts: Array = []        # 마지막 길안내 문장의 조각 (녹음 조각 잇기용)
var goal_box: PanelContainer
var goal_on := false   # 목표 띠를 보여야 하는지 (일시정지 창이 열려 있으면 잠시 숨긴다)
var goal_tag: Label
var dlg_portrait: Control
var dlg_left: VBoxContainer
var dlg_choices: VBoxContainer
var dlg_prev: Button
var dlg_next: Button
var dlg_end: Button
var dlg_choice := -1
var dlg_can_skip := true
signal dlg_chosen
var card: VBoxContainer
var card_title: Label
var card_sub: Label

# 신호등과 차량
var ped_green := false
var sig_clock := 7.0
var sig_requested := false
var sig_warned := false
var locator_clock := 0.0
var guide_clock := 0.0
var road_side := 1          # 1: 골목 쪽(이쪽), -1: 병원 쪽(건너편). 차도에 들어서기 직전 서 있던 쪽
var in_road := false
var red_returning := false
var was_in_car := false
var cars: Array[Dictionary] = []
var lane_timer: Array[float] = [1.0, 2.5]
var side_enter_time := -100.0
var side_scare := false

# 엘리베이터
var player_floor := 1
var car_floor := 4
var car_queue: Array[int] = []
var car_state := "idle"          # idle, opening, open, closing, moving
var car_timer := 0.0
var car_dir := 0
var door_t := 0.0
var riding := false
var lobby_doors: Array[AnimatableBody3D] = []
var upper_doors: Array[AnimatableBody3D] = []

# 손으로 더듬기 (버튼, 명패)
var interactables: Array[Dictionary] = []
var near_item := {}
var touch_view: Control
var touch_open := false
var touch_kind := ""
var touch_items: Array[Dictionary] = []
var touch_hover := -1
var touch_dwell := 0.0
var touch_title := ""

func _ready() -> void:
	_setup_inputs()
	_setup_materials()
	_build_world()
	_build_player()
	_build_ui()
	sound_tap = _make_sound(1300.0, 0.20, 0)
	sound_step = _make_sound(150.0, 0.10, 1)
	sound_beacon = _make_sound(680.0, 0.55, 2)
	sound_paving = _make_sound(900.0, 0.22, 3)
	sound_knock = _make_sound(420.0, 0.18, 4)
	sound_thud = _make_sound(90.0, 0.35, 5)
	sound_noise = _make_sound(60.0, 1.0, 6)
	sound_locator = _make_sound(1900.0, 0.06, 7)
	sound_guide = _make_sound(1050.0, 0.36, 8)
	sound_engine = _make_sound(42.0, 1.0, 9)
	sound_horn = _make_sound(420.0, 0.6, 10)
	sound_ding = _make_sound(1320.0, 1.2, 11)
	sound_click = _make_sound(2400.0, 0.04, 12)
	sound_chime = _make_sound(1175.0, 1.1, 13)
	sound_door = _make_sound(180.0, 0.5, 14)
	sound_brake = _make_sound(2300.0, 1.3, 15)
	sound_ring = _make_sound(1400.0, 2.0, 16)
	_load_sounds()
	replay = Game.visual_walk_replay
	_start_noise()
	_start_ambience()
	_reroll_gps()
	_find_tts_voice()
	_intro_sequence()


## 녹음된 소리를 불러온다. 파일이 없으면 합성한 소리를 그대로 쓴다.
func _snd(name: String, loop := false) -> AudioStream:
	var path := "res://sounds/visual_walk/%s.ogg" % name
	if not ResourceLoader.exists(path):
		return null
	var st: AudioStream = load(path)
	if loop and st is AudioStreamOggVorbis:
		st = st.duplicate()
		st.loop = true
	return st


func _load_sounds() -> void:
	for i in range(1, 6):
		var st := _snd("step_%d" % i)
		if st:
			step_sounds.append(st)
	sound_engine = _snd("car_engine", true) if _snd("car_engine") else sound_engine
	sound_noise = _snd("generator", true) if _snd("generator") else sound_noise
	sound_chime = _snd("store_chime") if _snd("store_chime") else sound_chime
	sound_glass_open = _snd("glass_door_open") if _snd("glass_door_open") else sound_door
	sound_glass_close = _snd("glass_door_close") if _snd("glass_door_close") else sound_door
	sound_slide_open = _snd("sliding_door_open") if _snd("sliding_door_open") else sound_click
	sound_slide_close = _snd("sliding_door_close") if _snd("sliding_door_close") else sound_click
	sound_door_knock = _snd("knock") if _snd("knock") else sound_knock
	sound_whoosh = _snd("whoosh")


func _step_sound() -> AudioStream:
	return step_sounds.pick_random() if not step_sounds.is_empty() else sound_step


## 밤거리 배경음과 병원 안 공조기 소리. 위치 없이 깔리고, 안팎에 따라 서로 바뀐다.
func _start_ambience() -> void:
	city_player = AudioStreamPlayer.new()
	city_player.stream = _snd("city_night", true)
	city_player.volume_db = -60.0
	add_child(city_player)
	room_player = AudioStreamPlayer.new()
	room_player.stream = _snd("lobby_hvac", true)
	room_player.volume_db = -60.0
	add_child(room_player)
	if city_player.stream:
		city_player.play()
	if room_player.stream:
		room_player.play()
	hum_player = AudioStreamPlayer3D.new()
	hum_player.stream = _snd("elevator_hum", true)
	hum_player.unit_size = 3.0
	hum_player.max_distance = 18.0
	hum_player.volume_db = -10.0
	add_child(hum_player)


func _update_ambience(delta: float) -> void:
	var p := player.global_position
	var outside := p.z > -62.6 and p.x < 40.0 and not tutorial_active
	var city_db := -27.0 if outside else (-40.0 if tutorial_active else -60.0)
	var room_db := -30.0 if not outside and not tutorial_active else -60.0
	if finished or not playing:
		city_db = -60.0 if finished else -42.0
		room_db = -60.0
	city_player.volume_db = move_toward(city_player.volume_db, city_db, delta * 12.0)
	room_player.volume_db = move_toward(room_player.volume_db, room_db, delta * 12.0)

func _setup_inputs() -> void:
	# 키 설정은 Settings(자동 로드)가 InputMap에 등록한다. 설정 화면에서 바꾸면 바로 반영된다.
	Settings.changed.connect(_apply_settings)


# 키 이름 (설정에서 바꾼 키가 안내 문구에도 나오도록)
func _k(action: String) -> String:
	return Settings.key(action)


func _apply_settings() -> void:
	if camera:
		camera.fov = Settings.fov
	if hud and hud.theme:
		hud.theme.default_font_size = Settings.font_size(19)
		status.add_theme_font_size_override("font_size", Settings.font_size(16))
		title.add_theme_font_size_override("font_size", Settings.font_size(32))
		body.add_theme_font_size_override("font_size", Settings.font_size(18))
	if paused and not finished:
		_show_pause_text()

func _setup_materials() -> void:
	black_material = StandardMaterial3D.new()
	black_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black_material.albedo_color = Color.BLACK
	edge_material = ShaderMaterial.new()
	edge_material.shader = load("res://stages/visual_walk/echo.gdshader")
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.environment = environment
	world_env = environment
	add_child(env)

# ================================================================ world

func _build_world() -> void:
	_box(Vector3(20,-0.25,-30), Vector3(140,0.5,100), "", 0.0, false)

	# --- 골목 (z 7 ~ -47)
	# 골목 양쪽 벽 (z -33 ~ -36.5는 골목을 가로지르는 찻길로 트여 있다)
	for sx in [-1.0, 1.0]:
		_box(Vector3(8*sx,2.5,-13), Vector3(1,5,40), "wall", 1.0)
		_box(Vector3(8*sx,2.5,-41.75), Vector3(1,5,10.5), "wall", 1.0)
	_box(Vector3(0,2.5,7), Vector3(17,5,1), "wall", 1.0)
	_box(Vector3(-2.0,1.1,-12), Vector3(11,2.2,1.0), "barrier", 1.0)
	_box(Vector3(2.0,1.1,-25), Vector3(11,2.2,1.0), "barrier", 1.0)
	_box(Vector3(-2.0,1.1,-38), Vector3(11,2.2,1.0), "barrier", 1.0)
	for z in [0.0,-7.0,-18.0,-32.0,-44.0]:
		_box(Vector3(-6.7,0.65,z), Vector3(1.1,1.3,1.8), "box", 0.4)
		if z == -32.0:
			continue          # 이 자리는 골목 찻길이다
		_box(Vector3(6.9,1.6,z-2), Vector3(0.18,3.2,0.18), "pole", 0.0)
		_box(Vector3(6.5,3.15,z-2), Vector3(0.9,0.18,0.4), "", 0.0)
	for z in [-4.0,-20.0,-43.0]:
		_box(Vector3(5.9,0.32,z), Vector3(1.8,0.64,0.6), "bench", 0.3)
		_box(Vector3(6.4,0.95,z), Vector3(0.18,0.65,0.6), "bench", 0.0)
	# 머리 높이 돌출물
	_box(Vector3(-5.85,1.68,-22.0), Vector3(3.3,0.45,0.08), "overhang_sign", 0.0, true, true, true)
	_box(Vector3(5.7,1.56,-41.0), Vector3(3.6,0.10,0.10), "overhang_pipe", 0.0, true, true, true)
	_box(Vector3(5.7,1.56,-41.35), Vector3(3.6,0.10,0.10), "overhang_pipe", 0.0, true, true, true)
	# 점자블록 위 킥보드, 발전기
	_box(Vector3(4.6,0.09,-10.5), Vector3(1.1,0.18,0.22), "scooter", 0.0)
	_box(Vector3(4.1,0.65,-10.5), Vector3(0.05,1.0,0.05), "scooter", 0.0)
	_box(Vector3(4.1,1.13,-10.5), Vector3(0.05,0.04,0.5), "scooter", 0.0)
	_box(NOISE_POS, Vector3(1.2,1.0,0.8), "generator", 0.5)
	# 편의점과 가게 앞 진열대 (점자블록 위까지 나와 있다)
	_box(Vector3(7.3,1.3,-15.0), Vector3(0.4,2.6,3.2), "shop", 0.6)
	_box(Vector3(5.6,0.45,-15.0), Vector3(2.6,0.9,0.7), "display", 0.3)
	# 낮은 볼라드: 지팡이가 위로 넘어가 정강이·무릎에 부딪힌다
	for b in [Vector3(1.6,0,-5.8), Vector3(3.4,0,-32.6), Vector3(5.8,0,-32.6), Vector3(-1.2,0,-45.9), Vector3(1.2,0,-45.9), Vector3(-1.2,0,-56.2), Vector3(1.2,0,-56.2)]:
		_box(b + Vector3(0,0.225,0), Vector3(0.2,0.45,0.2), "bollard", 0.0, true, true, false, LOW_LAYER)

	# --- 신호등 없는 골목 찻길 (z -33 ~ -36.5, 골목을 가로지른다)
	for sx in [-1.0, 1.0]:
		_box(Vector3(14.25*sx,2.5,-32.75), Vector3(11.5,5,0.5), "wall", 1.0)
		_box(Vector3(14.25*sx,2.5,-36.75), Vector3(11.5,5,0.5), "wall", 1.0)
		_box(Vector3(20.25*sx,2.5,-34.75), Vector3(0.5,5,4.5), "wall", 1.0)
	for cz in [SIDE_Z0, SIDE_Z1]:
		var inner: float = cz + (0.12 if cz == SIDE_Z0 else -0.12)
		_segment(Vector3(-7.5,0.03,cz), Vector3(7.5,0.03,cz))
		_segment(Vector3(-7.5,0.03,inner), Vector3(7.5,0.03,inner))
	# --- 차도와 횡단보도 (z -47 ~ -55, x -30 ~ 30)
	for sx in [-1.0, 1.0]:
		_box(Vector3(19.25*sx,2.5,-46.5), Vector3(21.5,5,1), "wall", 1.0)
		_box(Vector3(19.25*sx,2.5,-55.5), Vector3(21.5,5,1), "wall", 1.0)
		_box(Vector3(30.5*sx,2.5,-51), Vector3(1,5,10), "wall", 1.0)
	# 연석 (손끝으로 느껴지는 턱). 횡단보도의 흰 칠은 지팡이로 알 수 없으므로 그리지 않는다.
	for cz in [ROAD_Z0, ROAD_Z1]:
		var inner: float = cz + (0.15 if cz == ROAD_Z0 else -0.15)
		_segment(Vector3(-30,0.03,cz), Vector3(30,0.03,cz))
		_segment(Vector3(-30,0.03,inner), Vector3(30,0.03,inner))
	# 음향신호기 기둥 (이쪽 / 건너편)
	for p in [SIGNAL_POLE, SIGNAL_FAR]:
		_box(p + Vector3(0,1.6,0), Vector3(0.12,3.2,0.12), "signal_pole", 0.0)
		_box(p + Vector3(0,3.1,0), Vector3(0.3,0.6,0.25), "", 0.0, true, false)
	_box(SIGNAL_POLE + Vector3(0,1.1,0.12), Vector3(0.18,0.26,0.12), "", 0.0, true, false)
	_box(SIGNAL_FAR + Vector3(0,1.1,-0.12), Vector3(0.18,0.26,0.12), "", 0.0, true, false)
	interactables.append({"pos": SIGNAL_POLE + Vector3(0,0,0.15), "r": 1.3, "kind": "signal", "hint": "음향신호기 버튼 누르기"})
	interactables.append({"pos": SIGNAL_FAR + Vector3(0,0,-0.15), "r": 1.3, "kind": "signal", "hint": "음향신호기 버튼 누르기"})

	# --- 병원 앞 보도 (z -55 ~ -62)와 로비 (z -63 ~ -75)
	_box(Vector3(-8,2.5,-65.5), Vector3(1,5,21), "wall", 1.0)
	_box(Vector3(8,2.5,-65.5), Vector3(1,5,21), "wall", 1.0)
	_box(Vector3(-4.5,2.5,-62.5), Vector3(6,5,1), "facade", 1.0)
	_box(Vector3(4.5,2.5,-62.5), Vector3(6,5,1), "facade", 1.0)
	_box(Vector3(0,3.75,-62.5), Vector3(3,2.5,1), "facade", 1.0)
	_box(Vector3(-1.45,1.25,-62.0), Vector3(0.12,2.5,0.12), "door", 0.2)
	_box(Vector3(1.45,1.25,-62.0), Vector3(0.12,2.5,0.12), "door", 0.2)
	_box(Vector3(0,4.4,-61.9), Vector3(0.3,1.4,0.2), "", 0.0, true, false)
	_box(Vector3(0,4.4,-61.9), Vector3(1.3,0.3,0.2), "", 0.0, true, false)
	# 인도 위 불법 주차 차량 (점자블록 위까지 걸쳐 있다)
	_box(Vector3(1.8,0.55,-58.5), Vector3(4.2,0.8,1.8), "parked_car", 0.8)
	_box(Vector3(1.5,1.25,-58.5), Vector3(2.2,0.6,1.6), "parked_car", 0.8)
	# 병원 현관 유리문: 밤이라 자동문이 꺼져 있어 손으로 밀어야 한다.
	# v0.4.4: 왼쪽 문설주에 경첩을 달아 실제로 열리고 닫힌다 (안쪽으로 밀어서 연다).
	hosp_hinge = Node3D.new()
	hosp_hinge.position = Vector3(-1.39, 0, HOSP_DOOR_Z)
	add_child(hosp_hinge)
	var hdoor := AnimatableBody3D.new()
	hdoor.sync_to_physics = false
	hdoor.position = Vector3(1.39, 1.25, 0)
	hdoor.set_meta("label", "hosp_door")
	hdoor.set_meta("overhang", false)
	var hshape_node := CollisionShape3D.new()
	var hshape := BoxShape3D.new()
	hshape.size = Vector3(2.78, 2.5, 0.08)
	hshape_node.shape = hshape
	hdoor.add_child(hshape_node)
	hosp_door_shape = hshape_node
	var hvis := MeshInstance3D.new()
	var hbm := BoxMesh.new()
	hbm.size = Vector3(2.78, 2.5, 0.08)
	hvis.mesh = hbm
	hvis.material_override = black_material
	hdoor.add_child(hvis)
	reveal_visuals.append([hvis, "hosp_door"])
	var handle := MeshInstance3D.new()
	var handle_mesh := BoxMesh.new()
	handle_mesh.size = Vector3(0.04, 0.5, 0.06)
	handle.mesh = handle_mesh
	handle.position = Vector3(1.15, 0.0, 0.08)
	handle.material_override = black_material
	hdoor.add_child(handle)
	reveal_visuals.append([handle, "door"])
	hdoor.add_child(_outline_mesh([[Vector3.ZERO, Vector3(2.78, 2.5, 0.08)], [Vector3(1.15, 0.0, 0.08), Vector3(0.04, 0.5, 0.06)]], 0.85))
	hosp_hinge.add_child(hdoor)
	hosp_door_nodes.append(hosp_hinge)
	interactables.append({"pos": Vector3(0, 0, -61.35), "r": 1.4, "kind": "hosp_door", "hint": "유리문 손잡이를 더듬어 밀기"})
	_box(Vector3(-4.5,0.55,-68.0), Vector3(2.4,1.1,0.8), "desk", 0.5)
	_box(Vector3(5.5,0.23,-66.0), Vector3(2.0,0.46,0.6), "bench", 0.3)
	_build_elevator_hall(0.0, true)

	# --- 2~5층 복도 (모든 위층이 같은 구조, x = UP_X)
	_box(Vector3(UP_X-2.5,2.5,-67), Vector3(1,5,17), "wall", 1.0)
	_box(Vector3(UP_X+2.5,2.5,-67), Vector3(1,5,17), "wall", 1.0)
	_box(Vector3(UP_X,2.5,-58.5), Vector3(6,5,1), "wall", 1.0)
	_box(Vector3(UP_X-1.95,0.9,-67.5), Vector3(0.06,0.06,13.0), "rail", 0.0)
	_build_elevator_hall(UP_X, false)
	_room_door(Vector3(UP_X-1.97,1.05,-70.0), true, 1, Vector3(UP_X-1.95,1.45,-69.2))
	_room_door(Vector3(UP_X+1.97,1.05,-66.0), true, 2, Vector3(UP_X+1.95,1.45,-65.2))
	_room_door(Vector3(UP_X,1.05,-59.03), false, 3, Vector3(UP_X+0.85,1.45,-59.05))

	_build_tutorial()

	# --- 점자블록
	var path: Array[Vector2] = [Vector2(0,4.5), Vector2(0,-7), Vector2(4.6,-7), Vector2(4.6,-18.5), Vector2(-5.2,-18.5), Vector2(-5.2,-31.5), Vector2(4.6,-31.5), Vector2(4.6,-44.5), Vector2(0,-44.5), Vector2(0,-46.35)]
	for i in range(path.size() - 1):
		_paving_segment(path[i], path[i+1], i)
	_warning_block(Rect2(-0.6, -46.95, 1.2, 0.6))     # 횡단보도 앞 (이쪽)
	_warning_block(Rect2(-0.6, -55.65, 1.2, 0.6))     # 횡단보도 앞 (건너편)
	_paving_rect(Rect2(-0.15, -61.3, 0.3, 5.65), true)
	_warning_block(Rect2(-0.6, -61.9, 1.2, 0.6))      # 현관 앞
	_paving_rect(Rect2(-0.15, -74.25, 0.3, 11.1), true)
	_warning_block(Rect2(-0.6, -74.85, 1.2, 0.6))     # 엘리베이터 앞

	# --- 바닥 줄눈 (촉각 전용). 차도 아스팔트에는 줄눈이 없다.
	_grid(-7.5, 7.5, 6.5, SIDE_Z0, 0.5)
	_grid(-7.5, 7.5, SIDE_Z1, -47.0, 0.5)
	_grid(-7.5, 7.5, -55.0, -62.0, 0.5)
	_grid(-7.5, 7.5, -63.0, -75.0, 0.6)
	_grid(UP_X-2.0, UP_X+2.0, -59.0, -75.0, 0.6)

	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, edge_material)
	for i in range(line_vertices.size()):
		mesh.surface_set_color(line_colors[i])
		mesh.surface_add_vertex(line_vertices[i])
	mesh.surface_end()
	var outlines := MeshInstance3D.new()
	outlines.mesh = mesh
	outlines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(outlines)

	# 조준 표시: 지팡이 끝이 실제로 닿을 자리
	marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.06
	ring.outer_radius = 0.08
	ring.rings = 24
	ring.ring_segments = 6
	marker.mesh = ring
	marker_material = StandardMaterial3D.new()
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.albedo_color = Color(0.55,0.55,0.55)
	marker.material_override = marker_material
	marker.visible = false
	add_child(marker)

	for i in range(8):
		var mark := MeshInstance3D.new()
		var r := TorusMesh.new()
		r.inner_radius = 0.03
		r.outer_radius = 0.045
		r.rings = 20
		r.ring_segments = 6
		mark.mesh = r
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1,1,1,0)
		mark.material_override = mat
		mark.visible = false
		add_child(mark)
		touch_marks.append(mark)
		touch_mark_age.append(99.0)

# 엘리베이터 홀: 뒷벽(문 개구부), 엘리베이터 칸, 미닫이 문 2짝, 호출 버튼, 칸 안 버튼판
func _build_elevator_hall(ox: float, lobby: bool) -> void:
	var half := 8.0 if lobby else 3.0
	var piece := half - 1.1
	_box(Vector3(ox - 1.1 - piece * 0.5,2.5,-75.5), Vector3(piece,5,1), "wall", 1.0)
	_box(Vector3(ox + 1.1 + piece * 0.5,2.5,-75.5), Vector3(piece,5,1), "wall", 1.0)
	_box(Vector3(ox,3.7,-75.5), Vector3(2.2,2.6,1), "wall", 1.0)
	# 칸 내부
	_box(Vector3(ox-1.2,1.2,-76.65), Vector3(0.1,2.4,3.3), "elev_wall", 0.8)
	_box(Vector3(ox+1.2,1.2,-76.65), Vector3(0.1,2.4,3.3), "elev_wall", 0.8)
	_box(Vector3(ox,1.2,-78.35), Vector3(2.5,2.4,0.1), "elev_wall", 0.8)
	_box(Vector3(ox,0.9,-78.27), Vector3(1.8,0.05,0.05), "", 0.0, true, false)     # 손잡이
	_box(Vector3(ox+1.12,1.1,-76.35), Vector3(0.06,0.7,0.36), "elev_panel", 0.6, true, true) # 칸 안 버튼판 (문틀 바로 안쪽 오른쪽 벽)
	_car_grid(ox)
	_box(Vector3(ox+1.6,1.1,-74.98), Vector3(0.22,0.34,0.04), "", 0.0, true, false) # 호출 버튼
	_grid(ox-1.1, ox+1.1, -75.0, -78.3, 0.3)
	for side in [-1.0, 1.0]:
		var door := AnimatableBody3D.new()
		door.sync_to_physics = false
		door.set_meta("label", "elev_door")
		door.set_meta("overhang", false)
		door.set_meta("side", side)
		door.set_meta("ox", ox)
		door.position = Vector3(ox + side * 0.55, 1.1, -75.03)
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.1, 2.2, 0.06)
		shape_node.shape = shape
		door.add_child(shape_node)
		var vis := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.1, 2.2, 0.06)
		vis.mesh = bm
		vis.material_override = black_material
		door.add_child(vis)
		reveal_visuals.append([vis, "elev_door"])
		door.add_child(_outline_mesh([[Vector3.ZERO, Vector3(1.1,2.2,0.06)]], 0.8))
		add_child(door)
		if lobby:
			lobby_doors.append(door)
		else:
			upper_doors.append(door)
	var tag := "lobby" if lobby else "upper"
	interactables.append({"pos": Vector3(ox+1.6,0,-74.8), "r": 1.35, "kind": "call_" + tag, "hint": "엘리베이터 호출 버튼 더듬기"})
	# 칸 안 어디에 서 있든 버튼판을 더듬을 수 있다 (칸 안에 있을 때만)
	interactables.append({"pos": Vector3(ox+0.8,0,-76.35), "r": 2.6, "kind": "car_" + tag, "hint": "엘리베이터 버튼판 더듬기 (문 쪽 오른쪽 벽)", "inside": ox})

# 엘리베이터 칸 벽의 격자무늬와 버튼판 테두리. 지팡이로 짚으면 칸의 크기와 버튼판 위치가 드러난다.
func _car_grid(ox: float) -> void:
	var step := 0.3
	var r := 0.9
	for sx in [-1.0, 1.0]:
		var x: float = ox + sx * 1.145
		var z := -75.0
		while z >= -78.3:
			_segment(Vector3(x, 0.0, z), Vector3(x, 2.4, z), r)
			z -= step
		var y := 0.3
		while y <= 2.4:
			_segment(Vector3(x, y, -75.0), Vector3(x, y, -78.3), r)
			y += step
	var bx := ox - 1.15
	while bx <= ox + 1.151:
		_segment(Vector3(bx, 0.0, -78.295), Vector3(bx, 2.4, -78.295), r)
		bx += step
	var by := 0.3
	while by <= 2.4:
		_segment(Vector3(ox - 1.15, by, -78.295), Vector3(ox + 1.15, by, -78.295), r)
		by += step
	# 버튼판: 두꺼운 테두리 + 버튼 줄
	var px := ox + 1.085
	for k in 3:
		var e := 0.02 * k
		var y0 := 0.75 - e
		var y1 := 1.45 + e
		var z0 := -76.17 + e
		var z1 := -76.53 - e
		_segment(Vector3(px, y0, z0), Vector3(px, y1, z0), 1.0)
		_segment(Vector3(px, y0, z1), Vector3(px, y1, z1), 1.0)
		_segment(Vector3(px, y0, z0), Vector3(px, y0, z1), 1.0)
		_segment(Vector3(px, y1, z0), Vector3(px, y1, z1), 1.0)
	for row in 5:
		var yy := 0.85 + row * 0.13
		_segment(Vector3(px, yy, -76.22), Vector3(px, yy, -76.48), 1.0)

func _room_door(center: Vector3, on_side_wall: bool, room: int, plate: Vector3) -> void:
	var size := Vector3(0.06, 2.1, 1.0) if on_side_wall else Vector3(1.0, 2.1, 0.06)
	_box(center, size, "room_door", 0.3)
	_box(plate, Vector3(0.03,0.12,0.22) if on_side_wall else Vector3(0.22,0.12,0.03), "", 0.0, true, false)
	interactables.append({"pos": Vector3(plate.x, 0, plate.z), "r": 1.35, "kind": "plate", "room": room, "hint": "문 옆 명패 더듬기"})

func _grid(x0: float, x1: float, z0: float, z1: float, step: float) -> void:
	var x := x0
	while x <= x1 + 0.001:
		_segment(Vector3(x,0.012,z0), Vector3(x,0.012,z1))
		x += step
	var z := z0
	while z >= z1 - 0.001:
		_segment(Vector3(x0,0.012,z), Vector3(x1,0.012,z))
		z -= step

func _segment(a: Vector3, b: Vector3, reflect: float = 0.0) -> void:
	var c := Color(reflect, 0, 0, 1)
	line_vertices.append(a)
	line_vertices.append(b)
	line_colors.append(c)
	line_colors.append(c)

func _box_edges(center: Vector3, size: Vector3, reflect: float, verts: PackedVector3Array, colors: PackedColorArray, hatch: bool) -> void:
	var c := Color(reflect, 0, 0, 1)
	var half := size * 0.5 + Vector3.ONE * 0.012
	var corners: Array[Vector3] = []
	for i in range(8):
		corners.append(center + Vector3(half.x if i & 1 else -half.x, half.y if i & 2 else -half.y, half.z if i & 4 else -half.z))
	for i in range(8):
		for bit in [1,2,4]:
			if (i & bit) == 0:
				verts.append(corners[i])
				verts.append(corners[i | bit])
				colors.append(c)
				colors.append(c)
	# 넓은 면에는 세로 줄 — 반향이 닿은 '면'의 범위가 드러나게 한다.
	if hatch:
		var lo := center - half
		var hi := center + half
		if size.x >= size.z:
			var px := lo.x + 0.5
			while px < hi.x:
				for zz in [lo.z, hi.z]:
					verts.append(Vector3(px, lo.y, zz))
					verts.append(Vector3(px, hi.y, zz))
					colors.append(c)
					colors.append(c)
				px += 0.5
		else:
			var pz := lo.z + 0.5
			while pz < hi.z:
				for xx in [lo.x, hi.x]:
					verts.append(Vector3(xx, lo.y, pz))
					verts.append(Vector3(xx, hi.y, pz))
					colors.append(c)
					colors.append(c)
				pz += 0.5

func _outline_mesh(boxes: Array, reflect: float) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	for b in boxes:
		_box_edges(b[0], b[1], reflect, verts, colors, false)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, edge_material)
	for i in range(verts.size()):
		mesh.surface_set_color(colors[i])
		mesh.surface_add_vertex(verts[i])
	mesh.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _box(center: Vector3, size: Vector3, label: String = "", reflect: float = 0.0, outline: bool = true, collision: bool = true, overhang: bool = false, layer: int = 1) -> void:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = black_material
	visual.position = center
	add_child(visual)
	reveal_visuals.append([visual, label if label != "" else ("ground" if center.y < 0.0 else "")])
	if collision:
		var solid := StaticBody3D.new()
		solid.collision_layer = layer
		solid.position = center
		solid.set_meta("label", label)
		solid.set_meta("overhang", overhang)
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		solid.add_child(shape_node)
		add_child(solid)
	if outline:
		_box_edges(center, size, reflect, line_vertices, line_colors, reflect >= 0.9)

func _paving_segment(a: Vector2, b: Vector2, index: int) -> void:
	var w := 0.15
	var rect: Rect2
	if is_equal_approx(a.x, b.x):
		rect = Rect2(a.x - w, minf(a.y, b.y), w * 2, absf(a.y - b.y))
	else:
		rect = Rect2(minf(a.x, b.x), a.y - w, absf(a.x - b.x), w * 2)
	if index == 4:
		# 공사로 뜯겨 나간 구간
		var cut_from := -27.0
		var cut_to := -30.5
		_paving_rect(Rect2(rect.position.x, cut_from, rect.size.x, rect.end.y - cut_from), true)
		_paving_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, cut_to - rect.position.y), true)
	elif index == 6:
		# 골목 찻길에서 끊기고, 양쪽 연석 앞에 점형블록
		_paving_rect(Rect2(rect.position.x, SIDE_Z0 + 0.6, rect.size.x, rect.end.y - (SIDE_Z0 + 0.6)), true)
		_warning_block(Rect2(a.x - 0.6, SIDE_Z0, 1.2, 0.6))
		_warning_block(Rect2(a.x - 0.6, SIDE_Z1 - 0.6, 1.2, 0.6))
		_paving_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, (SIDE_Z1 - 0.6) - rect.position.y), true)
	else:
		_paving_rect(rect, is_equal_approx(a.x, b.x))
	if index > 0:
		_warning_block(Rect2(a.x - w, a.y - w, w * 2, w * 2))

func _paving_rect(rect: Rect2, along_z: bool) -> void:
	paving_rects.append(rect)
	var y := 0.022
	var x0 := rect.position.x
	var x1 := rect.end.x
	var z0 := rect.position.y
	var z1 := rect.end.y
	_segment(Vector3(x0,y,z0), Vector3(x1,y,z0))
	_segment(Vector3(x0,y,z1), Vector3(x1,y,z1))
	_segment(Vector3(x0,y,z0), Vector3(x0,y,z1))
	_segment(Vector3(x1,y,z0), Vector3(x1,y,z1))
	for k in range(4):
		var f := (k + 0.5) / 4.0
		if along_z:
			var bx := lerpf(x0, x1, f)
			_segment(Vector3(bx,y+0.01,z0), Vector3(bx,y+0.01,z1))
		else:
			var bz := lerpf(z0, z1, f)
			_segment(Vector3(x0,y+0.01,bz), Vector3(x1,y+0.01,bz))

func _warning_block(rect: Rect2) -> void:
	warning_rects.append(rect)
	var y := 0.03
	var n := int(rect.size.x / 0.075)
	var m := int(rect.size.y / 0.075)
	for i in range(n):
		for j in range(m):
			var cx := rect.position.x + (i + 0.5) * rect.size.x / n
			var cz := rect.position.y + (j + 0.5) * rect.size.y / m
			_segment(Vector3(cx-0.018,y,cz), Vector3(cx+0.018,y,cz))
			_segment(Vector3(cx,y,cz-0.018), Vector3(cx,y,cz+0.018))

# ================================================================ player & UI

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0,0.05,3)
	player.collision_mask = 1 | LOW_LAYER      # 몸은 낮은 볼라드에도 부딪힌다
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = STAND_HEIGHT
	collider.shape = capsule
	collider.position.y = STAND_HEIGHT * 0.5
	player.add_child(collider)
	player_shape = capsule
	player_collider = collider
	add_child(player)
	camera = Camera3D.new()
	camera.position.y = 1.6
	camera.fov = Settings.fov
	camera.near = 0.05
	camera.rotation.x = pitch
	player.add_child(camera)
	camera.current = true
	cane = MeshInstance3D.new()
	var cane_mesh := CylinderMesh.new()
	cane_mesh.top_radius = 0.011
	cane_mesh.bottom_radius = 0.009
	cane_mesh.height = 1.0
	cane_mesh.radial_segments = 8
	cane_mesh.rings = 1
	cane.mesh = cane_mesh
	var cane_material := StandardMaterial3D.new()
	cane_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cane_material.albedo_color = Color(0.62,0.62,0.62)
	cane.material_override = cane_material
	cane.visible = false
	add_child(cane)

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(hud)
	var theme := Theme.new()
	var font := UiTheme.font()   # Pretendard (v0.4.7)
	theme.default_font = font
	theme.default_font_size = Settings.font_size(19)
	hud.theme = theme
	ui_font = font
	flash = ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1,1,1,0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	fade = ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fade)
	# 자주 쓰는 키: 왼쪽 아래에 작게 (목표 띠와 겹치지 않게)
	status = Label.new()
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	status.offset_left = 24
	status.offset_bottom = -16
	status.add_theme_color_override("font_color", Color(0.6,0.6,0.6))
	status.add_theme_color_override("font_outline_color", Color(0,0,0))
	status.add_theme_constant_override("outline_size", 4)
	status.add_theme_font_size_override("font_size", Settings.font_size(16))
	hud.add_child(status)
	# 손이 닿는 것: 화면 가운데 아래에 [E] 버튼 모양으로
	use_prompt = Label.new()
	use_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	use_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	use_prompt.offset_left = -300
	use_prompt.offset_right = 300
	use_prompt.offset_top = 70
	use_prompt.offset_bottom = 110
	use_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	use_prompt.add_theme_font_override("font", UiTheme.bold_font())
	use_prompt.add_theme_font_size_override("font_size", Settings.font_size(20))
	use_prompt.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	use_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	use_prompt.add_theme_constant_override("outline_size", 6)
	hud.add_child(use_prompt)
	aim = Label.new()
	aim.text = "+"
	aim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aim.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	aim.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim.position -= Vector2(10,15)
	aim.size = Vector2(20,30)
	aim.visible = false
	hud.add_child(aim)
	# 자막: 화면 아래 가운데의 어두운 반투명 상자. 밝은 다시보기 화면이나 윤곽선 위에서도 읽히게
	# 글자를 키우고 테두리를 두르며, 말하는 사람은 따로 위에 작게 표시한다.
	sub_box = PanelContainer.new()
	sub_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	sub_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sub_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sub_box.offset_left = -480
	sub_box.offset_right = 480
	sub_box.offset_bottom = -30
	sub_box.offset_top = -30
	sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sub_style := StyleBoxFlat.new()
	sub_style.bg_color = Color(0.0, 0.0, 0.0, 0.82)
	sub_style.set_corner_radius_all(12)
	sub_style.content_margin_left = 26
	sub_style.content_margin_right = 26
	sub_style.content_margin_top = 12
	sub_style.content_margin_bottom = 14
	sub_box.add_theme_stylebox_override("panel", sub_style)
	sub_box.visible = false
	hud.add_child(sub_box)
	var sub_col := VBoxContainer.new()
	sub_col.add_theme_constant_override("separation", 2)
	sub_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_box.add_child(sub_col)
	speaker_label = Label.new()
	speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speaker_label.add_theme_font_size_override("font_size", Settings.font_size(16))
	speaker_label.add_theme_font_override("font", UiTheme.bold_font())
	speaker_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
	speaker_label.visible = false
	sub_col.add_child(speaker_label)
	message = Label.new()
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.x = 860
	message.add_theme_font_size_override("font_size", Settings.font_size(21))
	message.add_theme_color_override("font_color", Color(0.97, 0.97, 0.95))
	message.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	message.add_theme_constant_override("outline_size", 5)
	message.add_theme_constant_override("line_spacing", 4)
	sub_col.add_child(message)
	touch_view = Control.new()
	touch_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_view.mouse_filter = Control.MOUSE_FILTER_STOP
	touch_view.draw.connect(_draw_touch)
	touch_view.gui_input.connect(_on_touch_input)
	touch_view.visible = false
	hud.add_child(touch_view)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -410
	panel.offset_right = 410
	panel.offset_top = -315
	panel.offset_bottom = 315
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018,0.018,0.018,0.98)
	style.border_color = Color(0.3,0.3,0.3)
	style.set_border_width_all(1)
	style.content_margin_left = 36
	style.content_margin_right = 36
	style.content_margin_top = 28
	style.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", style)
	hud.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	title = Label.new()
	title.add_theme_font_size_override("font_size", Settings.font_size(32))
	title.add_theme_font_override("font", UiTheme.bold_font())
	column.add_child(title)
	var body_scroll := ScrollContainer.new()
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(body_scroll)
	body = Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", Settings.font_size(18))
	body.add_theme_constant_override("line_spacing", 6)
	body_scroll.add_child(body)
	# 아래 버튼 줄: [주 행동] [설정] [메인 메뉴]
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	action = Button.new()
	action.custom_minimum_size.y = 48
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.pressed.connect(_on_action)
	buttons.add_child(action)
	skip_button = Button.new()
	skip_button.text = "튜토리얼 건너뛰기"
	skip_button.custom_minimum_size = Vector2(140, 48)
	skip_button.pressed.connect(_on_skip)
	buttons.add_child(skip_button)
	settings_button = Button.new()
	settings_button.text = "설정"
	settings_button.custom_minimum_size = Vector2(110, 48)
	settings_button.pressed.connect(_open_settings)
	buttons.add_child(settings_button)
	menu_button = Button.new()
	menu_button.text = "메인 메뉴"
	menu_button.custom_minimum_size = Vector2(130, 48)
	menu_button.pressed.connect(func(): Game.goto_main_menu())
	buttons.add_child(menu_button)
	_build_story_ui()


# ================================================================ v0.4.7: 대화형 이야기

## 화면 오른쪽 위의 목표, 가운데의 장 제목 카드, 프롤로그·엔딩의 대화 상자
func _build_story_ui() -> void:
	# 지금 목표: 화면 위 가운데의 띠. 무엇을 해야 하는지 늘 여기에 있다.
	goal_box = PanelContainer.new()
	goal_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	goal_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	goal_box.offset_top = 16
	goal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gs := StyleBoxFlat.new()
	gs.bg_color = Color(0.0, 0.0, 0.0, 0.72)
	gs.border_color = Color(1.0, 0.84, 0.42, 0.85)
	gs.set_border_width_all(0)
	gs.border_width_left = 4
	gs.set_corner_radius_all(10)
	gs.content_margin_left = 18
	gs.content_margin_right = 22
	gs.content_margin_top = 9
	gs.content_margin_bottom = 10
	goal_box.add_theme_stylebox_override("panel", gs)
	goal_box.visible = false
	hud.add_child(goal_box)
	var grow := HBoxContainer.new()
	grow.add_theme_constant_override("separation", 12)
	grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_box.add_child(grow)
	goal_tag = Label.new()
	goal_tag.text = "목표"
	goal_tag.add_theme_font_override("font", UiTheme.bold_font())
	goal_tag.add_theme_font_size_override("font_size", Settings.font_size(16))
	goal_tag.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	goal_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grow.add_child(goal_tag)
	objective = Label.new()
	objective.add_theme_font_override("font", UiTheme.bold_font())
	objective.add_theme_font_size_override("font_size", Settings.font_size(22))
	objective.add_theme_color_override("font_color", Color(1, 1, 1))
	objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grow.add_child(objective)

	# 장 제목 카드
	card = VBoxContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.offset_left = -520
	card.offset_right = 520
	card.offset_top = -190
	card.offset_bottom = -70
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate.a = 0.0
	hud.add_child(card)
	card_title = Label.new()
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_title.add_theme_font_override("font", UiTheme.bold_font())
	card_title.add_theme_font_size_override("font_size", Settings.font_size(40))
	card_title.add_theme_color_override("font_color", Color(1, 1, 1))
	card_title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	card_title.add_theme_constant_override("outline_size", 8)
	card.add_child(card_title)
	card_sub = Label.new()
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_sub.add_theme_font_size_override("font_size", Settings.font_size(20))
	card_sub.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	card_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	card_sub.add_theme_constant_override("outline_size", 6)
	card.add_child(card_sub)

	# 대화창: 메이플스토리 NPC 대화처럼 화면 가운데의 밝은 창.
	# 왼쪽에 얼굴과 이름표, 오른쪽에 대사, 아래에 [대화 그만하기] [이전] [다음]. 고를 것이 있으면 파란 글씨 목록.
	dlg = Control.new()
	dlg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dlg.mouse_filter = Control.MOUSE_FILTER_STOP
	dlg.visible = false
	hud.add_child(dlg)
	dlg_bg = ColorRect.new()
	dlg_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dlg_bg.color = Color(0, 0, 0, 1)
	dlg_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg.add_child(dlg_bg)
	dlg_box = PanelContainer.new()
	dlg_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dlg_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dlg_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	dlg_box.offset_left = -360
	dlg_box.offset_right = 360
	dlg_box.offset_top = -40
	dlg_box.offset_bottom = 150
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color("fbfaf6")
	box_style.border_color = Color("6b7b8c")
	box_style.set_border_width_all(3)
	box_style.set_corner_radius_all(12)
	box_style.shadow_color = Color(0, 0, 0, 0.45)
	box_style.shadow_size = 10
	box_style.content_margin_left = 18
	box_style.content_margin_right = 18
	box_style.content_margin_top = 16
	box_style.content_margin_bottom = 12
	dlg_box.add_theme_stylebox_override("panel", box_style)
	dlg.add_child(dlg_box)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	dlg_box.add_child(outer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	outer.add_child(row)
	dlg_left = VBoxContainer.new()
	dlg_left.add_theme_constant_override("separation", 6)
	row.add_child(dlg_left)
	dlg_portrait = Control.new()
	dlg_portrait.custom_minimum_size = Vector2(128, 128)
	dlg_portrait.draw.connect(func(): _draw_portrait(dlg_portrait))
	dlg_left.add_child(dlg_portrait)
	var plate := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("3d4652")
	ps.set_corner_radius_all(6)
	ps.content_margin_top = 3
	ps.content_margin_bottom = 4
	plate.add_theme_stylebox_override("panel", ps)
	dlg_left.add_child(plate)
	dlg_name = Label.new()
	dlg_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_name.add_theme_font_override("font", UiTheme.bold_font())
	dlg_name.add_theme_font_size_override("font_size", Settings.font_size(15))
	dlg_name.add_theme_color_override("font_color", Color(1, 1, 1))
	plate.add_child(dlg_name)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	dlg_text = Label.new()
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.custom_minimum_size = Vector2(500, 96)
	dlg_text.add_theme_font_size_override("font_size", Settings.font_size(20))
	dlg_text.add_theme_constant_override("line_spacing", 6)
	dlg_text.add_theme_color_override("font_color", Color("23262b"))
	right.add_child(dlg_text)
	dlg_choices = VBoxContainer.new()
	dlg_choices.add_theme_constant_override("separation", 2)
	right.add_child(dlg_choices)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	outer.add_child(bar)
	dlg_end = _dlg_button("대화 그만하기")
	dlg_end.pressed.connect(func():
		dlg_skip = true
		dlg_step.emit())
	bar.add_child(dlg_end)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	dlg_hint = Label.new()
	dlg_hint.add_theme_font_size_override("font_size", Settings.font_size(13))
	dlg_hint.add_theme_color_override("font_color", Color("8a8f96"))
	dlg_hint.text = ""
	dlg_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(dlg_hint)
	dlg_prev = _dlg_button("◀ 이전")
	dlg_prev.pressed.connect(func():
		dlg_choice = -2
		dlg_step.emit())
	bar.add_child(dlg_prev)
	dlg_next = _dlg_button("다음 ▶", true)
	dlg_next.pressed.connect(func(): dlg_step.emit())
	bar.add_child(dlg_next)


func _dlg_button(text: String, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(96, 36)
	b.add_theme_font_override("font", UiTheme.bold_font())
	b.add_theme_font_size_override("font_size", Settings.font_size(15))
	for st_name in ["normal", "hover", "pressed"]:
		var st := StyleBoxFlat.new()
		var base := Color("f0a83c") if main else Color("e6e8eb")
		st.bg_color = base.lightened(0.12) if st_name == "hover" else (base.darkened(0.1) if st_name == "pressed" else base)
		st.border_color = base.darkened(0.25)
		st.set_border_width_all(1)
		st.set_corner_radius_all(7)
		st.content_margin_left = 12
		st.content_margin_right = 12
		b.add_theme_stylebox_override(st_name, st)
	b.add_theme_color_override("font_color", Color("3b2a12") if main else Color("3a3f46"))
	b.add_theme_color_override("font_hover_color", Color("3b2a12") if main else Color("3a3f46"))
	b.add_theme_color_override("font_pressed_color", Color("3b2a12") if main else Color("3a3f46"))
	return b


## 대화창 왼쪽의 얼굴 그림 (도형으로 그린다)
const PORTRAITS := {
	"간호사": {"bg": Color("cfe3f5"), "hair": Color("2b2420"), "top": Color("ffffff"), "cap": "nurse"},
	"아버지": {"bg": Color("e8dcc8"), "hair": Color("b9b6b0"), "top": Color("9fb4c9"), "cap": ""},
	"경비 아저씨": {"bg": Color("d6dde6"), "hair": Color("3a3430"), "top": Color("33415c"), "cap": "guard"},
	"지나가던 사람": {"bg": Color("e6eed9"), "hair": Color("4a3020"), "top": Color("7a9c5a"), "cap": ""},
	"나": {"bg": Color("f2e6cf"), "hair": Color("231c18"), "top": Color("5a5f6a"), "cap": "glasses"},
	"휴대폰": {"bg": Color("dfe7f2"), "phone": true},
}


func _draw_portrait(c: Control) -> void:
	var who: String = c.get_meta("who", "")
	var info: Dictionary = PORTRAITS.get(who, {"bg": Color("e4e4e4"), "hair": Color("555555"), "top": Color("888888"), "cap": ""})
	var sz := c.size
	var ctr := sz * 0.5
	c.draw_rect(Rect2(Vector2.ZERO, sz), info["bg"])
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color("b8c0ca"), false, 2.0)
	if info.get("phone", false):
		c.draw_rect(Rect2(ctr + Vector2(-26, -44), Vector2(52, 88)), Color("2d3138"))
		c.draw_rect(Rect2(ctr + Vector2(-21, -36), Vector2(42, 66)), Color("8fd0ff"))
		c.draw_arc(ctr + Vector2(0, -6), 9, PI * 1.15, PI * 1.85, 12, Color(1, 1, 1), 2.5)
		c.draw_arc(ctr + Vector2(0, -6), 15, PI * 1.2, PI * 1.8, 12, Color(1, 1, 1), 2.5)
		c.draw_circle(ctr + Vector2(0, 2), 3, Color(1, 1, 1))
		return
	var skin := Color("f1cfae")
	# 몸
	c.draw_colored_polygon(PackedVector2Array([ctr + Vector2(-44, 64), ctr + Vector2(-34, 26), ctr + Vector2(34, 26), ctr + Vector2(44, 64)]), info["top"])
	c.draw_rect(Rect2(ctr + Vector2(-8, 16), Vector2(16, 14)), skin)
	# 머리
	c.draw_circle(ctr + Vector2(0, -8), 28, info["hair"])
	c.draw_circle(ctr + Vector2(0, -2), 25, skin)
	c.draw_rect(Rect2(ctr + Vector2(-25, -30), Vector2(50, 14)), info["hair"])
	# 눈과 입
	if info["cap"] == "glasses":
		c.draw_rect(Rect2(ctr + Vector2(-20, -6), Vector2(17, 9)), Color("1b1d21"))
		c.draw_rect(Rect2(ctr + Vector2(3, -6), Vector2(17, 9)), Color("1b1d21"))
		c.draw_line(ctr + Vector2(-3, -3), ctr + Vector2(3, -3), Color("1b1d21"), 2.0)
	else:
		c.draw_circle(ctr + Vector2(-9, -2), 2.6, Color("2a2a2a"))
		c.draw_circle(ctr + Vector2(9, -2), 2.6, Color("2a2a2a"))
	c.draw_arc(ctr + Vector2(0, 7), 7, 0.25, PI - 0.25, 10, Color("9a5b4a"), 2.0)
	match info["cap"]:
		"nurse":
			c.draw_rect(Rect2(ctr + Vector2(-20, -40), Vector2(40, 13)), Color(1, 1, 1))
			c.draw_rect(Rect2(ctr + Vector2(-3, -38), Vector2(6, 9)), Color("e05252"))
			c.draw_rect(Rect2(ctr + Vector2(-5, -36), Vector2(10, 5)), Color("e05252"))
		"guard":
			c.draw_rect(Rect2(ctr + Vector2(-28, -38), Vector2(56, 14)), Color("2a3550"))
			c.draw_rect(Rect2(ctr + Vector2(-30, -26), Vector2(60, 5)), Color("1d2438"))
			c.draw_circle(ctr + Vector2(0, -31), 4, Color("e8c45a"))


## 대사를 한 줄씩 대화창에 보여 준다. 줄: [말하는 사람, 대사]. ""는 지문, "#sfx"는 소리.
## 다음: Enter·Space·[다음], 이전: [이전], Esc·[대화 그만하기]: 남은 대사 건너뛰기.
## dark가 true면 뒤를 검게 가리고(프롤로그·엔딩), false면 게임 화면 위에 띄운다.
func _run_script(lines: Array, dark := true, can_skip := true) -> void:
	dlg_running = true
	dlg_skip = false
	dlg_can_skip = can_skip
	dlg_end.visible = can_skip
	dlg.visible = true
	dlg_bg.color = Color(0, 0, 0, 1.0 if dark else 0.45)
	_dlg_fade_in(dark)
	panel.hide()
	sub_box.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var shown: Array[int] = []      # 대사 줄 번호 (이전으로 돌아가기용)
	var i := 0
	while i < lines.size() and not dlg_skip:
		var line: Array = lines[i]
		var who: String = line[0]
		if who == "#sfx":
			_script_sound(line[1])
			i += 1
			continue
		shown.append(i)
		_dlg_show(who, line[1], [])
		dlg_prev.disabled = shown.size() <= 1
		dlg_choice = -1
		await dlg_step
		_stop_voice()       # 다음·이전으로 넘기면 읽던 말도 바로 멈춘다
		if dlg_choice == -2 and shown.size() > 1:
			shown.pop_back()
			i = shown.pop_back()
			continue
		i += 1
	_stop_voice()
	dlg.visible = false
	dlg_running = false


## 고르는 대화. 고른 번호(0부터)를 돌려준다. 숫자 키 1, 2 … 로도 고를 수 있다.
func _npc_choice(who: String, text: String, options: Array) -> int:
	dlg_running = true
	dlg_skip = false
	dlg_can_skip = true
	dlg_end.visible = true
	dlg.visible = true
	dlg_bg.color = Color(0, 0, 0, 0.45)
	_dlg_fade_in(false)
	sub_box.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_dlg_show(who, text, options)
	dlg_prev.disabled = true
	dlg_next.disabled = true
	dlg_choice = -1
	while dlg_choice < 0:
		await dlg_step
		if dlg_skip and dlg_choice < 0:
			dlg_choice = options.size() - 1     # 대화 그만하기 = 마지막 답
	var chosen := dlg_choice
	dlg_next.disabled = false
	for b in dlg_choices.get_children():
		b.queue_free()
	_stop_voice()
	dlg.visible = false
	dlg_running = false
	return chosen


## 대화창이 한 번에 뜨지 않고 서서히: 뒤가 먼저 어두워지고, 창이 살짝 올라오며 나타난다
func _dlg_fade_in(dark: bool) -> void:
	var target_bg := dlg_bg.color.a
	dlg_bg.color.a = target_bg if dark else 0.0
	dlg_box.modulate.a = 0.0
	dlg_box.pivot_offset = Vector2(360, 95)
	dlg_box.scale = Vector2(0.96, 0.96)
	var tw := create_tween().set_parallel(true)
	if not dark:
		tw.tween_property(dlg_bg, "color:a", target_bg, 0.7)
	tw.tween_property(dlg_box, "modulate:a", 1.0, 0.6).set_delay(0.15 if dark else 0.35)
	tw.tween_property(dlg_box, "scale", Vector2.ONE, 0.6).set_delay(0.15 if dark else 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _dlg_show(who: String, text: String, options: Array) -> void:
	var narration := who == ""
	dlg_left.visible = not narration
	dlg_name.text = who
	dlg_portrait.set_meta("who", who)
	dlg_portrait.queue_redraw()
	dlg_text.text = text
	dlg_text.add_theme_color_override("font_color", Color("5b6169") if narration else Color("23262b"))
	for b in dlg_choices.get_children():
		b.queue_free()
	for k in options.size():
		var b := Button.new()
		b.text = "%d. %s" % [k + 1, options[k]]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", Settings.font_size(19))
		b.add_theme_color_override("font_color", Color("2f62c8"))
		b.add_theme_color_override("font_hover_color", Color("e08a1e"))
		var idx := k
		b.pressed.connect(func():
			dlg_choice = idx
			dlg_step.emit())
		dlg_choices.add_child(b)
	dlg_hint.text = "숫자 키로 고르기" if options.size() > 0 else ""
	if not narration and who != "나":
		_speak(text.replace("“", "").replace("”", "").replace("…", ", ").lstrip(", "), VOICE_OF.get(who, "female"))


func _script_sound(name: String) -> void:
	var st: AudioStream = {"ring": sound_ring, "knock": sound_door_knock, "door": sound_slide_open}.get(name)
	if st:
		var sp := AudioStreamPlayer.new()
		sp.stream = st
		sp.volume_db = -6.0
		add_child(sp)
		sp.finished.connect(sp.queue_free)
		sp.play()


const PROLOGUE := [
	["#sfx", "ring"],
	["", "밤 11시 47분. 휴대폰이 울린다."],
	["간호사", "여보세요, 민들레병원입니다. 아버님 보호자분 맞으시죠?"],
	["나", "네, 맞아요. 아버지께 무슨 일 있나요?"],
	["간호사", "방금 깨어나셨어요. 5층 503호에서 계속 찾으세요."],
	["나", "지금 바로 갈게요."],
	["간호사", "밤이라 길이 어두워요. 천천히, 조심해서 오세요."],
	["", "나는 몇 해 전부터 앞을 보지 못한다."],
	["", "병원은 골목 끝, 큰길 건너편. 평소라면 걸어서 10분 거리다."],
	["", "그런데 요즘 골목은 공사 중이라 길이 바뀌었다고 했다."],
	["나", "흰 지팡이, 휴대폰… 됐다. 가자."],
]

const ENDING := [
	["", "명패의 점자를 손끝으로 한 번 더 확인하고, 문을 두드렸다."],
	["아버지", "…들어오너라."],
	["", "소독약 냄새 사이로 익숙한 목소리가 들린다. 손을 뻗자, 거칠고 따뜻한 손이 잡힌다."],
	["아버지", "왔니? 이 밤에 혼자 어떻게 왔어."],
	["나", "응. 나 왔어. 길이 좀… 바뀌었더라."],
	["아버지", "그래. 고생했다."],
	["", "오는 길에 하고 싶던 말은 많았는데, 그 짧은 대답이면 충분했다."],
]

const CHAPTERS := [
	["튜토리얼", "집 앞 복도에서 지팡이 쓰는 법 익히기"],
	["① 공사 중인 골목", "점자블록을 따라 골목 끝까지"],
	["② 신호등 없는 찻길", "차 소리가 멀어지면 건너기"],
	["③ 큰길 횡단보도", "녹색 신호에 건너기"],
	["④ 병원", "엘리베이터를 타고 5층으로"],
	["⑤ 5층 503호", "503호를 찾아 문 두드리기"],
]


## 장이 바뀌면 화면 가운데에 제목을 잠깐 띄우고, 오른쪽 위 목표를 바꾼다.
func _set_chapter(n: int) -> void:
	if n <= chapter or finished:
		return
	chapter = n
	card_title.text = CHAPTERS[n][0]
	card_sub.text = CHAPTERS[n][1]
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.5)
	tw.tween_interval(2.4)
	tw.tween_property(card, "modulate:a", 0.0, 0.8)


## 지금 목표를 화면 위 가운데에 띄운다. tag는 앞의 작은 글씨 (튜토리얼 2/5 등).
func _set_goal(text: String, tag := "") -> void:
	if text == "":
		goal_on = false
		goal_box.visible = false
		return
	goal_on = true
	goal_tag.text = tag if tag != "" else ("튜토리얼" if tutorial_active else (CHAPTERS[chapter][0] if chapter >= 1 else "목표"))
	objective.text = text
	if not goal_box.visible or objective.get_meta("last", "") != text:
		goal_box.visible = true
		goal_box.modulate.a = 0.0
		create_tween().tween_property(goal_box, "modulate:a", 1.0, 0.35)
		goal_box.reset_size()
		goal_box.offset_left = -goal_box.get_combined_minimum_size().x * 0.5
		goal_box.offset_right = goal_box.get_combined_minimum_size().x * 0.5
	objective.set_meta("last", text)
	_sync_goal()


## 일시정지·설정·엔딩 창이 열려 있으면 목표 띠가 창 위에 겹치지 않게 숨긴다.
func _sync_goal() -> void:
	goal_box.visible = goal_on and not panel.visible


func _intro_sequence() -> void:
	if not replay and not Game.visual_walk_story_seen:
		panel.hide()
		await _run_script(PROLOGUE)
		Game.visual_walk_story_seen = true
	# 처음 하는 사람은 고르지 않고 바로 튜토리얼로
	if not replay and not bool(Settings.get_value("visual_walk_tutorial_cleared")):
		_begin(true)
		return
	panel.show()
	_show_intro()

func _show_intro() -> void:
	if replay:
		title.text = "다시보기"
		body.text = ("같은 길을 다시 걷습니다.\n%s 키로 실제 거리 모습을 켜고 끌 수 있어요.\n\n" % _k("toggle_view")
			+ "실제 감각의 재현이 아닌 허구적 시각화입니다.")
		action.text = "골목에서 출발"
		skip_button.text = "튜토리얼부터"
		skip_button.visible = true
		settings_button.visible = true
		menu_button.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	title.text = "오늘 가야 할 길"
	body.text = ("병원 5층 503호, 아버지에게.\n\n"
		+ "① 공사 중인 골목\n② 신호등 없는 찻길\n③ 큰길 횡단보도\n④ 병원\n⑤ 5층 503호\n\n"
		+ "헤드폰을 권장합니다.")
	action.text = "출발"
	skip_button.text = "튜토리얼부터"
	skip_button.visible = true
	settings_button.visible = true
	menu_button.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _controls_line() -> String:
	return ("%s/%s 걷기 · %s/%s 옆걸음 · 마우스 몸 돌리기/숙이기 · %s 서두르기 · %s 웅크리기\n" % [_k("forward"), _k("back"), _k("left"), _k("right"), _k("sprint"), _k("crouch")]
		+ "%s 짚기 · %s 발 앞 짚기 · %s 손으로 더듬기 · %s 휴대폰 안내 · %s 일시정지" % [_k("cane_tap"), _k("tap"), _k("interact"), _k("phone"), _k("pause_game")])


func _show_pause_text() -> void:
	title.text = "일시정지"
	body.text = (("지금 목표   %s\n\n" % objective.text if goal_on else "")
		+ "%s / %s   걷기 · 뒤로        %s / %s   옆걸음\n" % [_k("forward"), _k("back"), _k("left"), _k("right")]
		+ "마우스   몸 돌리기        %s   서두르기\n" % _k("sprint")
		+ "%s   지팡이로 짚기        %s   발 앞 짚기\n" % [_k("cane_tap"), _k("tap")]
		+ "%s   몸 낮추기 (누르고 있기)\n" % _k("crouch")
		+ "%s   손으로 더듬기 (버튼·손잡이·명패)\n" % _k("interact")
		+ "%s   휴대폰 길안내\n" % _k("phone")
		+ ("%s   화면 보기 켜고 끄기\n" % _k("toggle_view") if replay else "")
		+ "\n%s   처음부터 다시" % _k("restart_game"))
	action.text = "계속하기"
	skip_button.text = "튜토리얼 건너뛰기"
	skip_button.visible = tutorial_active and bool(Settings.get_value("visual_walk_tutorial_cleared"))
	settings_button.visible = true
	menu_button.visible = true


func _open_settings() -> void:
	if settings_open:
		return
	settings_open = true
	panel.hide()
	goal_box.visible = false
	var menu: Control = preload("res://menu/settings_menu.gd").new()
	menu.closed.connect(func():
		settings_open = false
		panel.show()
		_sync_goal()
		if paused and not finished:
			_show_pause_text()
		elif not playing:
			_show_intro())
	hud.add_child(menu)


func _on_action() -> void:
	if finished:
		story_page += 1
		if story_page >= 2:
			Game.visual_walk_replay = false
			get_tree().reload_current_scene()
		else:
			_show_ending_page()
		return
	if playing:
		_resume()
		return
	_begin(false)


func _resume() -> void:
	paused = false
	panel.hide()
	_sync_goal()
	message.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if help_choice_open else Input.MOUSE_MODE_CAPTURED
	if help_choice:
		help_choice.visible = help_choice_open


func _begin(with_tutorial: bool) -> void:
	playing = true
	paused = false
	panel.hide()
	_sync_goal()
	message.visible = true
	cane.visible = true
	aim.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if with_tutorial:
		_start_tutorial()
	else:
		_start_main(false)


func _on_skip() -> void:
	if finished:
		# 엔딩 마지막 쪽: 화면 보기를 켤 수 있는 다시보기로 처음부터
		Game.visual_walk_replay = true
		get_tree().reload_current_scene()
		return
	if not playing:
		_begin(true)
	elif tutorial_active and bool(Settings.get_value("visual_walk_tutorial_cleared")):
		_resume()
		_start_main(false)

func _unhandled_input(event: InputEvent) -> void:
	if dlg_running:
		if event.is_action_pressed("pause_game"):
			if dlg_can_skip:
				dlg_skip = true
				dlg_step.emit()
		elif dlg_choices.get_child_count() > 0:
			if event is InputEventKey and event.pressed and not event.echo:
				var n: int = event.physical_keycode - KEY_1
				if n >= 0 and n < dlg_choices.get_child_count():
					dlg_choice = n
					dlg_step.emit()
		elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			dlg_step.emit()
		get_viewport().set_input_as_handled()
		return
	if settings_open:
		return
	if event.is_action_pressed("restart_game") and (paused or finished):
		get_tree().reload_current_scene()
		return
	if touch_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("pause_game"):
			_close_touch()
		return
	if help_choice_open and not paused and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_1:
			_answer_help(true)
			return
		if event.physical_keycode == KEY_2:
			_answer_help(false)
			return
	if event.is_action_pressed("toggle_view") and replay and playing and not paused and not finished:
		_set_reveal(not reveal_on)
		return
	if event.is_action_pressed("pause_game") and playing and not finished:
		paused = not paused
		panel.visible = paused
		_sync_goal()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if (paused or help_choice_open) else Input.MOUSE_MODE_CAPTURED
		if help_choice:
			help_choice.visible = help_choice_open and not paused
		# 일시정지 중에는 하단 안내 문구를 숨겨 패널 뒤로 겹치지 않게 한다
		message.visible = not paused
		if paused:
			_show_pause_text()
		return
	if not playing or paused or finished:
		return
	if event is InputEventMouseMotion and not help_choice_open:
		var sens := Settings.mouse_sensitivity
		var dy: float = -event.relative.y if Settings.invert_y else event.relative.y
		player.rotation.y -= event.relative.x * sens
		pitch = clampf(pitch - dy * sens, -1.35, 0.35)
		camera.rotation.x = pitch
	if helping:
		return
	if event.is_action_pressed("cane_tap"):
		_start_tap(aim_info)
	if event.is_action_pressed("tap"):
		_start_tap(_cane_target(true))
	if event.is_action_pressed("phone"):
		_phone_guide()
	if event.is_action_pressed("interact"):
		_interact()

# ================================================================ frame

func _physics_process(delta: float) -> void:
	if not playing or paused or finished:
		return
	clock += delta
	elapsed += delta
	tap_cooldown = maxf(tap_cooldown - delta, 0)
	head_cooldown = maxf(head_cooldown - delta, 0)
	bump_cooldown = maxf(bump_cooldown - delta, 0)
	gps_cooldown = maxf(gps_cooldown - delta, 0)
	stun = maxf(stun - delta, 0)
	edge_material.set_shader_parameter("clock", clock)
	message_ttl -= delta
	if message_ttl <= 0 and spoken_msg and _speaking() and message.text != "":
		message_ttl = 0.05          # 말이 끝날 때까지 자막을 그대로 둔다
	elif message_ttl <= 0:
		if not seq_queue.is_empty():
			var nxt: Array = seq_queue.pop_front()
			_show_line(nxt[0], nxt[1])
		else:
			message.text = ""

	_update_crouch(delta)
	var input := Input.get_vector("left", "right", "forward", "back")
	if stun > 0 or touch_open or helping or dlg_running:
		input = Vector2.ZERO
	var direction := player.transform.basis * Vector3(input.x, 0, input.y)
	var speed := SPEED * (SPRINT_MULT if Input.is_action_pressed("sprint") and crouch_t < 0.5 else 1.0)
	speed *= lerpf(1.0, CROUCH_SPEED, crouch_t)
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if not player.is_on_floor():
		player.velocity.y -= 20 * delta
	else:
		player.velocity.y = 0
	var before := player.global_position
	player.move_and_slide()
	_check_collisions()
	var moved := Vector2(player.global_position.x - before.x, player.global_position.z - before.z).length()
	# 걸음 위상: 실제로 이동한 거리만큼 진행한다. 한 걸음 = 지팡이 짚기 한 번 (이점 촉타법)
	var old_phase := step_phase
	if moved > 0.0005:
		step_phase += moved / STEP_LENGTH
	elif step_phase - floorf(step_phase) > 0.001:
		step_phase = minf(step_phase + delta * 1.4, ceilf(step_phase))  # 멈추면 끝까지 마저 내려놓는다
	var touchdown := floorf(step_phase) > floorf(old_phase)
	if touchdown and moved > 0.0005:
		# in-step: 지팡이 끝 반대쪽 발이 디딘다
		var cane_right := cos(floorf(step_phase) * PI) > 0.0
		_play_sound(_step_sound(), player.global_position + player.global_transform.basis.x * (-0.12 if cane_right else 0.12), -19)
	if tutorial_active:
		tut_walked += moved
	var eye := lerpf(STAND_EYE, CROUCH_EYE, crouch_t)
	camera.position.y = eye - absf(sin(step_phase * PI)) * 0.016 * minf(moved * 60.0, 1.0)

	_update_cane(delta, touchdown)
	if shake > 0:
		shake = maxf(shake - delta, 0)
		var fx := 1.0 if Settings.screen_effects else 0.0
		camera.position.x = randf_range(-1, 1) * shake * 0.06 * fx
		camera.rotation.z = randf_range(-1, 1) * shake * 0.05 * fx
	else:
		camera.position.x = 0
		camera.rotation.z = 0
	flash.color.a = maxf(flash.color.a - delta * 1.8, 0)
	if not Settings.screen_effects:
		flash.color.a = 0.0
	aim.modulate.a = 1.0 if Settings.show_aim else 0.0
	_update_marks(delta)

	_signal_process(delta)
	_cars_process(delta)
	_side_cars_process(delta)
	_elevator_process(delta)
	_door_event_check()
	_shop_chime(delta)
	_update_near_item()

	# 소음(발전기, 지나가는 차)이 반향을 덮는다.
	var noise_distance := Vector2(player.global_position.x - NOISE_POS.x, player.global_position.z - NOISE_POS.z).length()
	echo_gain = clampf((noise_distance - 3.0) / 6.5, 0.0, 1.0)
	# 신호등 없는 골목 찻길 근처에서는 발전기 소음을 낮춘다. 차 소리만으로 건너야 하는 곳이라
	# 소음이 차 소리를 덮으면 판단할 단서가 사라진다. (v0.4.3)
	var pp := player.global_position
	var near_side := pp.z < SIDE_Z0 + 2.0 and pp.z > SIDE_Z1 - 2.0 and absf(pp.x) < SIDE_HALF_X
	noise_duck = move_toward(noise_duck, 1.0 if near_side else 0.0, delta * 0.8)
	if noise_player:
		noise_player.volume_db = lerpf(NOISE_DB, NOISE_DB_SIDE, noise_duck)
	echo_gain = lerpf(echo_gain, maxf(echo_gain, 0.8), noise_duck)
	for car in cars + side_cars:
		var cb: AnimatableBody3D = car["body"]
		var cd := Vector2(player.global_position.x - cb.position.x, player.global_position.z - cb.position.z).length()
		echo_gain = minf(echo_gain, clampf((cd - 2.5) / 6.0, 0.0, 1.0))
	edge_material.set_shader_parameter("echo_gain", echo_gain)

	use_prompt.text = "[%s]  %s" % [_k("interact"), near_item["hint"]] if not near_item.is_empty() and playing and not finished and not paused and not touch_open and not dlg_running else ""
	status.text = "%s 짚기 · %s 웅크리기 · %s 휴대폰 길안내 · %s 일시정지·조작" % [_k("cane_tap"), _k("crouch"), _k("phone"), _k("pause_game")]
	if replay:
		status.text += " · %s 화면 %s" % [_k("toggle_view"), "끄기" if reveal_on else "보기"]

	var outside := player.global_position.z > -62.5 and player.global_position.x < 40.0 and not tutorial_active
	beacon_clock += delta
	if beacon_clock > 4.5 and outside and player.global_position.distance_to(DOOR_POS) < BEACON_RANGE:
		beacon_clock = 0
		_play_sound(sound_beacon, DOOR_POS + Vector3(0,2.4,0), lerpf(-30.0, -8.0, echo_gain), BEACON_RANGE)
	_update_ambience(delta)
	gps_clock += delta
	if gps_clock > 15.0:
		_reroll_gps()
	_story_checkpoints(noise_distance)
	if tutorial_active:
		_tutorial_process()
	else:
		_help_process(delta)

func _story_checkpoints(noise_distance: float) -> void:
	var p := player.global_position
	var now_in_car := _player_in_car()
	if now_in_car and not was_in_car and not finished:
		_notify("엘리베이터 안이다. 버튼판은 오른쪽 벽에 있다.", 4)
		if player_floor != TARGET_FLOOR:
			_set_goal("버튼판에서 5층 누르기 (%s)" % _k("interact"))
	was_in_car = now_in_car
	if p.x > 40.0 or tutorial_active:
		return
	if _once("gate1", p.z < -13):
		_notify("나: 첫 가림막을 지났다. 점자블록이 이어지나?", 4)
	elif _once("gate2", p.z < -26):
		_notify("나: 전화 속 말이 떠오른다. ‘천천히, 조심해서 오세요.’", 4)
	elif _once("noise", noise_distance < 7.0):
		_notify("발전기 소리 때문에 다른 소리가 들리지 않는다.\n나: 지팡이 끝에만 집중하자.", 6)
	elif _once("side_road", p.z < -31.9 and p.z > -33.6 and absf(p.x) < 7.5):
		_set_chapter(2)
		_set_goal("차 소리가 멀어지면 곧게 건너기")
		_notify("신호등 없는 찻길이다. 차 소리를 잘 듣자.", 5)
	elif _once("side_crossed", p.z < SIDE_Z1 - 0.7 and p.z > -40.0 and absf(p.x) < 7.5):
		_set_goal("점자블록을 따라 큰길까지 가기")
		_notify("나: 건넜다.", 2.5)
	elif _once("road", p.z < -43.0):
		_set_chapter(3)
		_set_goal("오른쪽 신호기 기둥의 버튼 누르기 (%s)" % _k("interact"))
		_notify("큰길이다. 차가 양쪽에서 빠르게 지나간다.", 4)
	elif _once("crossed", p.z < -55.6):
		_set_chapter(4)
		_set_goal("‘띵—동’ 소리 쪽으로 가서 병원 현관 찾기")
		_notify("나: 건넜다! 앞에서 병원 안내음이 들린다.", 4)
	elif _once("lobby", p.z < -63.2):
		_set_goal("점자블록을 따라 엘리베이터 앞으로 가기")
		_notify("병원 로비다. 밤이라 안내 데스크가 비어 있다.", 4)
	elif _once("elev_hall", p.z < -73.6 and player_floor == 1):
		_set_goal("오른쪽 벽의 호출 버튼 누르기 (%s)" % _k("interact"))

func _once(key: String, condition: bool) -> bool:
	if condition and not flags.has(key):
		flags[key] = true
		return true
	return false

# ================================================================ cane

func _hand() -> Vector3:
	# 웅크리면 손(배꼽) 높이도 내려간다
	return player.global_transform * Vector3(HAND_LOCAL.x, lerpf(HAND_LOCAL.y, 0.62, crouch_t), HAND_LOCAL.z)

# 지팡이 끝이 닿을 곳: 조준점이 지팡이 길이 안이면 그곳, 아니면 같은 방향의 가장 먼 바닥.
func _cane_target(straight_ahead: bool) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var hand := _hand()
	var floor_y := player.global_position.y
	var forward := -player.global_transform.basis.z
	var flat := Vector3(forward.x, 0, forward.z).normalized()
	var reach_h := sqrt(maxf(CANE_LENGTH * CANE_LENGTH - (hand.y - floor_y) * (hand.y - floor_y), 0.01))
	var point := Vector3.ZERO
	var exact := false
	if not straight_ahead:
		var from := camera.global_position
		var fwd := -camera.global_transform.basis.z
		var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 4.0, 1 | LOW_LAYER, [player.get_rid()])
		var r := space.intersect_ray(q)
		var want_h := reach_h
		if not r.is_empty():
			var hit: Vector3 = r["position"]
			var local := player.global_transform.affine_inverse() * hit
			if hit.distance_to(hand) <= CANE_LENGTH and -local.z >= TAP_MIN and hit.y <= TAP_MAX_HEIGHT:
				point = hit
				exact = true
			else:
				want_h = Vector2(hit.x - hand.x, hit.z - hand.z).length()
		if not exact:
			var h := clampf(want_h, TAP_MIN - absf(HAND_LOCAL.z), reach_h)
			point = Vector3(hand.x, floor_y, hand.z) + flat * h
	else:
		point = Vector3(hand.x, floor_y, hand.z) + flat * reach_h * 0.92
		exact = true
	# 손에서 지팡이 끝까지 사이에 무언가 있으면 거기에 걸린다.
	var dir := (point - hand).normalized()
	var q2 := PhysicsRayQueryParameters3D.create(hand, point + dir * 0.05, 1 | LOW_LAYER, [player.get_rid()])
	q2.hit_from_inside = true
	var r2 := space.intersect_ray(q2)
	var collider: Object = null
	var normal := Vector3.UP
	if not r2.is_empty():
		point = r2["position"]
		normal = r2["normal"]
		collider = r2["collider"]
	return {"point": point, "exact": exact, "collider": collider, "normal": normal}

func _start_tap(info: Dictionary) -> void:
	if info.is_empty() or tap_cooldown > 0 or touch_open:
		return
	tap_cooldown = TAP_COOLDOWN
	tap_info = info
	tap_t = 0.0
	tap_impacted = false
	if not info["exact"] and not clamp_msg:
		clamp_msg = true
		_notify("지팡이(1.2m)가 닿지 않는 곳이다. 지팡이 끝은 발 앞 약 1m까지만 닿는다.", 4)

func _rest_tip(hand: Vector3) -> Vector3:
	var target := player.global_transform * Vector3(HAND_LOCAL.x + 0.08, 0.05, HAND_LOCAL.z - 0.66)
	target.y = player.global_position.y + 0.05
	var dir := (target - hand).normalized()
	var q := PhysicsRayQueryParameters3D.create(hand, target + dir * 0.03, 1, [player.get_rid()])
	q.hit_from_inside = true
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		return r["position"]
	return target

func _update_cane(delta: float, touchdown: bool) -> void:
	var hand := _hand()
	# 걸을 때는 걸음에 맞춰 좌우를 짚고(자동), 클릭하면 그 동작 위에 직접 짚기가 끼어든다.
	var rest := _sweep_tip(hand, touchdown, delta) if Settings.auto_sweep else _rest_tip(hand)
	aim_info = {} if (touch_open or helping) else _cane_target(false)
	marker.visible = not aim_info.is_empty() and tap_t < 0
	if marker.visible:
		var mp: Vector3 = aim_info["point"]
		var n: Vector3 = aim_info["normal"]
		marker.position = mp + n * 0.02
		if absf(n.y) > 0.7 or n.length_squared() < 0.25:
			marker.rotation = Vector3.ZERO
		else:
			marker.look_at(mp + n * 2.0, Vector3.UP)
			marker.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		marker_material.albedo_color = Color(0.75,0.75,0.75) if aim_info["exact"] else Color(0.35,0.35,0.35)
		aim.modulate = Color.WHITE if aim_info["exact"] else Color(0.4,0.4,0.4)
	var tip := rest
	if tap_t >= 0.0:
		tap_t += delta
		var out_t := 0.11
		var hold_t := 0.08
		var back_t := 0.24
		var target: Vector3 = tap_info["point"]
		if tap_t < out_t:
			tip = rest.lerp(target, smoothstep(0.0, 1.0, tap_t / out_t))
		elif tap_t < out_t + hold_t:
			tip = target
		elif tap_t < out_t + hold_t + back_t:
			tip = target.lerp(rest, smoothstep(0.0, 1.0, (tap_t - out_t - hold_t) / back_t))
		else:
			tap_t = -1.0
		if not tap_impacted and tap_t >= out_t:
			tap_impacted = true
			_cane_impact(tap_info)
	_place_cane(hand, tip)

func _cane_impact(info: Dictionary) -> void:
	var p: Vector3 = info["point"]
	var n: Vector3 = info["normal"]
	var collider: Object = info["collider"]
	var label := ""
	if collider and collider.has_meta("label"):
		label = str(collider.get_meta("label"))
	_mark(p)
	if n.y > 0.7 and p.y < 0.06:
		_pulse(p, TOUCH_RADIUS, ECHO_TAP)
		var surface := _surface_at(p)
		if surface != "":
			_play_sound(sound_paving, p, -10)
			_touched_paving(p)
		else:
			_play_sound(sound_tap, p + Vector3(0,0.05,0), -9)
		_paving_feedback(surface)
		if surface == "" and p.z < ROAD_Z0 + 0.05 and p.z > ROAD_Z1 - 0.05 and absf(p.x) < 30.0:
			_quiet_once_notify("asphalt", "매끈한 아스팔트. 횡단보도의 흰 칠은 지팡이로 느낄 수 없다.\n방향은 신호기 소리로 잡아야 한다.", 5)
	else:
		count_contacts += 1
		_pulse(p, OBSTACLE_TOUCH, ECHO_TAP * 0.7)
		_play_sound(sound_knock, p, -8)
		shake = maxf(shake, 0.08)
		_describe_contact(label, "")

func _place_cane(hand: Vector3, tip: Vector3) -> void:
	var axis := tip - hand
	var length := axis.length()
	if length < 0.01:
		return
	var y := axis / length
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	cane.global_transform = Transform3D(Basis(x, y * length, z), (hand + tip) * 0.5)

# 몸으로 부딪힘: 머리 높이 돌출물, 또는 짚지 않고 걸어서 몸에 닿은 물체
func _check_collisions() -> void:
	for i in range(player.get_slide_collision_count()):
		var c := player.get_slide_collision(i)
		var collider := c.get_collider()
		if collider == null or not collider.has_meta("label"):
			continue
		var label := str(collider.get_meta("label"))
		var p := c.get_position()
		if collider.get_meta("overhang"):
			if head_cooldown > 0:
				return
			head_cooldown = 1.6
			stun = 0.9
			shake = 0.45
			flash.color = Color(1,1,1,0.55)
			count_head += 1
			_pulse(p, HEAD_TOUCH, 0.0)
			_play_sound(sound_thud, p, -2)
			var back := -player.global_transform.basis.z
			player.global_position -= Vector3(back.x, 0, back.z) * 0.12
			var text := "쿵— 이마를 무언가에 부딪혔다.\n"
			if label == "overhang_sign":
				text += "벽에서 튀어나온 간판이다. 머리 높이의 돌출물은 지팡이로 알 수 없다.\n%s를 누른 채 몸을 낮추면 아래로 지나갈 수 있다." % _k("crouch")
			elif label == "tut_beam":
				text += "복도 천장에서 내려온 배관이다. %s를 누른 채 몸을 낮춰 지나가 보자." % _k("crouch")
			else:
				text += "공사용 파이프가 머리 높이로 튀어나와 있다. %s를 누른 채 몸을 낮추거나 돌아가야 한다." % _k("crouch")
			_notify(text, 6)
			return
		if label == "bollard":
			if bump_cooldown > 0:
				return
			bump_cooldown = 1.6
			stun = 0.7
			shake = 0.4
			flash.color = Color(1,1,1,0.35)
			count_knee += 1
			_pulse(p, OBSTACLE_TOUCH, 0.0)
			_play_sound(sound_thud, p, -4)
			var away := player.global_position - p
			away.y = 0
			if away.length() > 0.01:
				player.global_position += away.normalized() * 0.1
			_notify("윽— 낮은 볼라드에 정강이를 부딪혔다.\n지팡이가 그 위로 넘어갔다. 의심되면 %s로 발 앞을 짚자." % _k("tap"), 6)
			return
		if label != "" and absf(c.get_normal().y) < 0.5 and bump_cooldown <= 0:
			bump_cooldown = 1.4
			shake = maxf(shake, 0.2)
			_pulse(p, OBSTACLE_TOUCH, 0.0)
			_play_sound(sound_thud, p, -14)
			_describe_contact(label, "몸에 부딪혔다 — ")
			return

func _surface_at(p: Vector3) -> String:
	var q := Vector2(p.x, p.z)
	for r in warning_rects:
		if r.grow(0.04).has_point(q):
			return "warning"
	for r in paving_rects:
		if r.grow(0.04).has_point(q):
			return "linear"
	return ""

func _paving_feedback(surface: String) -> void:
	var p := player.global_position
	if surface != "":
		off_paving_taps = 0
		if not on_paving_msg:
			on_paving_msg = true
			_notify("줄무늬가 느껴진다. 점자블록이다!", 3)
		elif surface == "warning":
			if p.z < -45.5 and p.z > -47.5:
				_notify("오돌토돌한 점형블록 — 여기서 길이 끝난다. 앞은 차도다.", 4, true)
			elif p.z < -73.0:
				_notify("점형블록 — 엘리베이터 앞이다. 문 오른쪽 벽에 호출 버튼이 있다.", 4, true)
			else:
				_notify("오돌토돌한 점형블록 — 방향이 바뀌거나 무언가 앞에 있다는 표시다.", 4, true)
		was_on_paving = true
		return
	if was_on_paving:
		off_paving_taps += 1
		if off_paving_taps >= 3:
			was_on_paving = false
			if p.z < -26.5 and p.z > -31.5 and not paving_lost_msg:
				paving_lost_msg = true
				_notify("점자블록이 끊겼다. 공사로 뜯어낸 것 같다.\n어디로 가야 하지? (%s: 휴대폰 길안내)" % _k("phone"), 6)
			elif p.z > -46.0:
				_notify("점자블록을 놓쳤다. 좌우를 짚으며 다시 찾아보자.", 3.5, true)

func _describe_contact(label: String, prefix: String) -> void:
	var last: float = last_label_time.get(label, -100.0)
	if clock - last < 6.0:
		return
	last_label_time[label] = clock
	var texts := {
		"barrier": "탁— 넓고 단단한 면이 앞을 막는다. 공사 가림막이다.\n가림막을 따라 옆으로 짚어 가며 빈틈을 찾자.",
		"wall": "건물 벽이다. 벽을 따라가면 방향을 잃지 않는다.",
		"box": "허리 높이의 묵직한 상자다.",
		"pole": "가느다란 기둥. 조금만 옆이었으면 그냥 지나쳤을 것이다.",
		"bench": "낮고 긴 물체 — 벤치인 것 같다.",
		"scooter": "점자블록 위에 무언가 서 있다… 전동 킥보드다.\n누군가 점자블록 한가운데에 세워 두고 갔다. 돌아가야 한다.",
		"generator": "덜덜 떨리는 쇳덩이. 소리의 정체, 발전기다.",
		"door": "매끈한 기둥. 출입문 틀이다.",
		"facade": "병원 건물 외벽이다. 입구는 가운데에 있다.",
		"car": "매끈하고 차가운 철판 — 자동차다! 지금 차도 위에 서 있다.",
		"side_car": "지팡이 끝이 둥글고 물렁한 것에 걸렸다 — 자동차 바퀴다!\n조금만 늦었으면 지팡이가 바퀴에 깔렸을 것이다. 차가 지나갈 때까지 물러서 있자.",
		"parked_car": "인도 한가운데에 매끈한 철판 — 차다. 인도 위에, 점자블록까지 걸쳐 불법 주차되어 있다.\n차 옆을 따라 돌아가야 한다. 사이드미러에 부딪히지 않게 조심하자.",
		"bollard": "무릎 높이의 짧고 단단한 기둥 — 낮은 볼라드다. 걸을 때는 지팡이가 위로 넘어가 버리기 쉽다.",
		"shop": "차가운 유리창. 안에서 냉장고가 웅웅거린다. 편의점 앞이다.",
		"display": "허리 높이의 선반에 상자와 봉지가 잔뜩 놓여 있다. 가게 앞에 내놓은 진열대다.\n점자블록 위까지 나와 있다. 왼쪽으로 돌아가야 한다.",
		"hosp_door": "매끈하고 차가운 유리 — 병원 현관 유리문이다. 밤이라 자동문이 꺼져 있다.\n손잡이를 더듬어 밀고 들어가자. (%s)" % _k("interact"),
		"signal_pole": "가느다란 금속 기둥, 허리 높이에 상자가 달려 있다. 음향신호기다. (%s: 버튼 누르기)" % _k("interact"),
		"desk": "높은 탁자 — 안내 데스크. 밤이라 아무도 없다.",
		"elev_wall": "매끈한 금속 벽. 엘리베이터 안이다. 문 쪽 오른쪽 벽에 버튼판이 있다. (%s)" % _k("interact"),
		"elev_panel": "벽에서 살짝 튀어나온 판 — 엘리베이터 버튼판이다. (%s: 손끝으로 더듬기)" % _k("interact"),
		"elev_door": "가운데가 갈라진 금속 문 — 엘리베이터 문이다. 문 오른쪽 벽에 호출 버튼이 있다.",
		"room_door": "문이다. 문 옆 명패에 점자가 있을지도 모른다. (%s)" % _k("interact"),
		"rail": "벽을 따라 이어진 손잡이. 따라가면 복도 끝까지 갈 수 있다.",
		"home_door": "우리 집 현관문이다. 이제 출발이다.",
		"tut_door": "유리문 — 공동현관이다. 오른쪽 벽에 열림 버튼이 있다. (%s)" % _k("interact"),
	}
	if texts.has(label):
		_notify(prefix + str(texts[label]), 4.5, prefix == "")
	elif prefix != "":
		_notify(prefix + "무언가 단단한 것.", 2.5)

# 더 중요한 안내가 떠 있는 동안에는 덮어쓰지 않고 다음 기회로 미룬다
func _quiet_once_notify(key: String, text: String, duration: float) -> void:
	if message_ttl > 0.5:
		return
	_once_notify(key, text, duration)

func _once_notify(key: String, text: String, duration: float) -> void:
	if not flags.has(key):
		flags[key] = true
		_notify(text, duration)

# ================================================================ traffic signal & cars

# 플레이어가 서 있는(또는 건너기 시작한) 쪽의 기둥과 건너편 기둥
func _my_pole() -> Vector3:
	return SIGNAL_POLE if road_side > 0 else SIGNAL_FAR

func _other_pole() -> Vector3:
	return SIGNAL_FAR if road_side > 0 else SIGNAL_POLE

# v0.4.3: 골목 쪽(이쪽) 음향신호기는 고장이다. 버튼을 눌러도 음성 안내도, 위치 알림음도 나오지 않는다.
# 건너편(병원 쪽) 신호기는 정상이라 녹색 신호 동안 유도음이 난다.
func _pole_works(pole: Vector3) -> bool:
	return not pole.is_equal_approx(SIGNAL_POLE)

func _signal_process(delta: float) -> void:
	var p := player.global_position
	var near_road := p.x < 40.0 and p.z < -38.0 and p.z > -62.0
	var road_now := near_road and p.z < ROAD_Z0 - 0.05 and p.z > ROAD_Z1 + 0.05 and absf(p.x) < 30.0
	if not road_now and near_road:
		road_side = 1 if p.z > (ROAD_Z0 + ROAD_Z1) * 0.5 else -1
	# 3. 빨간불에 차도에 들어서면: 경적, 차가 멈추고, 건너기 전 자리로 돌아간다.
	if road_now and not in_road and not ped_green and not red_returning and not helping:
		_red_light_entry()
	in_road = road_now
	sig_clock -= delta
	if sig_clock <= 0.0:
		ped_green = not ped_green
		sig_clock = PED_GREEN if ped_green else PED_RED
		sig_warned = false
		if ped_green and near_road:
			if _pole_works(_my_pole()):
				if sig_requested or p.distance_to(_my_pole()) < 6.0:
					_say("녹색 신호입니다. 건너가십시오.", 5)
			elif p.distance_to(_my_pole()) < 7.0 and not road_now:
				if flags.has("broken_green"):
					_notify("양쪽 차 소리가 멎었다. 건너편에서 ‘뚜르르’ 유도음 — 녹색 신호다.", 4)
				else:
					flags["broken_green"] = true
					_notify("차들이 멈췄다. 건너편에서 ‘뚜르르’ — 녹색 신호다!\n소리 쪽으로 곧게 건너자.", 6)
			sig_requested = false
		elif not ped_green and road_now:
			_notify("신호가 바뀌었다! 차들이 출발한다.", 4)
	if ped_green and not sig_warned and sig_clock < 5.0 and near_road:
		sig_warned = true
		if (p.distance_to(_my_pole()) < 6.0 or road_now) and (_pole_works(_my_pole()) or (road_now and _pole_works(_other_pole()))):
			_say("신호가 곧 바뀝니다.", 3)
	# 위치 알림음: 기둥을 찾을 수 있도록 일정하게 '딱, 딱' (양쪽 기둥 모두)
	locator_clock += delta
	if locator_clock > 1.3 and near_road and not road_now:
		locator_clock = 0.0
		if _pole_works(_my_pole()):
			_play_sound(sound_locator, _my_pole() + Vector3(0,1.2,0), -10, 20)
	# 녹색 동안 건너편 기둥에서 유도음
	guide_clock += delta
	if ped_green and near_road and guide_clock > 0.75:
		guide_clock = 0.0
		if _pole_works(_other_pole()):
			_play_sound(sound_guide, _other_pole() + Vector3(0,1.4,0), -6, 30)

func _press_signal() -> void:
	var p := player.global_position
	var pole := SIGNAL_POLE if p.distance_to(SIGNAL_POLE) < p.distance_to(SIGNAL_FAR) else SIGNAL_FAR
	_play_sound(sound_click, pole + Vector3(0,1.1,0), -6)
	if not _pole_works(pole):
		_play_sound(sound_knock, pole + Vector3(0,1.1,0), -22)
		_set_goal("차들이 멈추고 ‘뚜르르’ 소리가 나면 건너기")
		if flags.has("broken_known"):
			_notify("딸깍… 역시 안내가 없다. 고장이다.", 3)
		else:
			flags["broken_known"] = true
			_notify("딸깍… 버튼을 눌러도 아무 안내가 없다. 신호기가 고장 났다.\n차들이 멈추고 건너편에서 ‘뚜르르’ 소리가 나면 녹색이다.", 8)
		return
	if ped_green:
		_say("녹색 신호입니다. 남은 시간 %d초. 건너가십시오." % int(sig_clock), 5)
	else:
		sig_requested = true
		_say("빨간 신호입니다. 잠시 기다려 주십시오. 신호가 바뀌면 안내해 드리겠습니다.", 6)
	_once_notify("arrow", "버튼 상자 윗면의 튀어나온 화살표가 건너는 방향(앞)을 가리킨다.", 4)

# 빨간불 진입: 가장 가까운 차가 급정거하며 경적을 울리고, 잠시 뒤 건너기 전 자리로 돌아간다.
func _red_light_entry() -> void:
	red_returning = true
	helping = true            # 연출이 끝날 때까지 이동·입력을 막는다
	var p := player.global_position
	var lane_z := -49.0 if road_side > 0 else -53.0   # 처음 들어서는 차로
	var horn_at := Vector3(p.x - 5.0, 1.0, lane_z)
	var best := 99.0
	for car in cars:
		var b: AnimatableBody3D = car["body"]
		var d := b.position.distance_to(p)
		if d < best:
			best = d
			horn_at = b.position + Vector3(0, 1, 0)
	count_honk += 1
	_play_sound(sound_brake, horn_at + Vector3(0, -0.6, 0), 6, 45)
	_play_sound(sound_horn, horn_at, 2)
	_play_sound(sound_horn, horn_at, 0)
	shake = maxf(shake, 0.35)
	_notify("빠아앙—! 끼이익! 차가 바로 앞에서 급히 멈췄다.\n빨간 신호였다.", 3.5)
	await _wait(2.6)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.85, 0.6)
	await tw.finished
	if road_side > 0:
		player.global_position = Vector3(0.6, 0.05, -46.0)
		player.rotation.y = 0.0
	else:
		player.global_position = Vector3(-0.6, 0.05, -56.0)
		player.rotation.y = PI
	player.velocity = Vector3.ZERO
	in_road = false
	step_phase = 0.0
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.6)
	await tw2.finished
	if road_side > 0:
		_notify("빨간 신호였다. 횡단보도 앞으로 물러섰다.\n차들이 멈추고 ‘뚜르르’ 소리가 날 때까지 기다리자.", 7)
	else:
		_notify("빨간 신호였다. 횡단보도 앞으로 물러섰다.\n기둥의 버튼(%s)을 누르고 녹색 안내를 기다리자." % _k("interact"), 7)
	helping = false
	red_returning = false

func _cars_process(delta: float) -> void:
	# 차량 신호(= 보행자 빨간불)일 때 양쪽 차로에서 차가 온다.
	for lane in range(2):
		lane_timer[lane] -= delta
		if lane_timer[lane] <= 0.0:
			lane_timer[lane] = randf_range(2.6, 5.5)
			if not ped_green and sig_clock > 4.0 and cars.size() < 8:
				_spawn_car(lane)
	var p := player.global_position
	for car in cars.duplicate():
		var b: AnimatableBody3D = car["body"]
		var dir: float = car["dir"]
		var lane_z: float = car["lane"]
		var front_s := b.position.x * dir + CAR_HALF
		var limit_s := 1000.0
		var stop_s := -3.0      # 횡단보도(x -2~2) 앞 정지선
		# 보행 녹색 3초 전부터(황색) 정지선 앞의 차는 멈춘다 — 녹색이 되면 교차로가 비어 있도록.
		var must_stop := ped_green or sig_clock < 3.0
		if must_stop and front_s <= stop_s + 0.05:
			limit_s = minf(limit_s, stop_s)
		# 앞차와 간격
		for other in cars:
			if other == car or float(other["lane"]) != lane_z:
				continue
			var ob: AnimatableBody3D = other["body"]
			var other_rear: float = ob.position.x * dir - CAR_HALF
			if other_rear > front_s - 0.1:
				limit_s = minf(limit_s, other_rear - 1.5)
		# 차로 위의 사람: 달리던 차가 사람 때문에 급히 멈출 때만 경적을 울린다.
		var in_lane := absf(p.z - lane_z) < 1.4 and p.x < 40.0
		var player_s := p.x * dir
		var honk_now := false
		if in_lane and player_s - front_s > -1.0 and player_s - front_s < 7.0:
			if limit_s > front_s + 0.3:
				honk_now = true
			limit_s = minf(limit_s, player_s - 1.8)
		var new_front := minf(front_s + CAR_SPEED * delta, maxf(limit_s, front_s))
		b.position.x = (new_front - CAR_HALF) * dir
		var engine: AudioStreamPlayer3D = car["engine"]
		var was_moving: bool = car.get("moving", true)
		car["moving"] = new_front - front_s > 0.001
		engine.volume_db = -4.0 if car["moving"] else -14.0
		if honk_now and not car["honked"] and was_moving and not red_returning:
			car["honked"] = true
			count_honk += 1
			_play_sound(sound_horn, b.position + Vector3(0,1,0), 2)
			shake = maxf(shake, 0.3)
			_notify("빠앙—! 바로 옆에서 차가 급히 멈췄다.\n" + ("신호를 기다리지 않고 건넜다." if not ped_green else "차가 정지선을 넘어 들어와 있었다."), 5)
		elif not honk_now:
			car["honked"] = false
		if b.position.x * dir > 34.0:
			b.queue_free()
			cars.erase(car)

func _spawn_car(lane: int) -> void:
	var dir := 1.0 if lane == 0 else -1.0
	var lane_z: float = LANES[lane]
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.set_meta("label", "car")
	b.set_meta("overhang", false)
	b.position = Vector3(-34.0 * dir, 0, lane_z)
	var parts := [[Vector3(0,0.55,0), Vector3(4.2,0.8,1.8)], [Vector3(-0.3*dir,1.25,0), Vector3(2.2,0.6,1.6)]]
	var paint := "car%d" % (randi() % 4)
	for part in parts:
		var vis := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		vis.mesh = bm
		vis.position = part[0]
		vis.material_override = _reveal_mat(paint) if reveal_on else black_material
		b.add_child(vis)
		reveal_visuals.append([vis, paint])
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.2, 1.5, 1.8)
	shape_node.shape = shape
	shape_node.position.y = 0.75
	b.add_child(shape_node)
	b.add_child(_outline_mesh(parts, 0.8))
	var engine := AudioStreamPlayer3D.new()
	engine.stream = sound_engine
	engine.volume_db = -7.0
	engine.pitch_scale = randf_range(0.9, 1.1)
	engine.unit_size = 4.0
	engine.max_distance = 40.0
	engine.position.y = 0.6
	b.add_child(engine)
	add_child(b)
	engine.play()
	cars.append({"body": b, "dir": dir, "lane": lane_z, "honked": false, "engine": engine})

# ================================================================ elevator

func _car_location_x(floor_no: int) -> float:
	return 0.0 if floor_no == 1 else UP_X

func _player_in_car() -> bool:
	var ox := _car_location_x(player_floor)
	var p := player.global_position
	return absf(p.x - ox) < 1.15 and p.z < -75.25 and p.z > -78.3

func _in_doorway() -> bool:
	if car_floor != player_floor:
		return false
	var ox := _car_location_x(player_floor)
	var p := player.global_position
	return absf(p.x - ox) < 0.85 and p.z < -74.4 and p.z > -75.7

func _elevator_process(delta: float) -> void:
	match car_state:
		"idle":
			if car_queue.size() > 0:
				if car_queue[0] == car_floor:
					car_queue.pop_front()
					_open_doors(false)
				else:
					_depart()
		"opening":
			door_t = minf(door_t + delta / 0.9, 1.0)
			if door_t >= 1.0:
				car_state = "open"
				car_timer = 5.0
		"open":
			car_timer -= delta
			if _in_doorway():
				car_timer = maxf(car_timer, 2.0)
			if car_timer <= 0.0:
				car_state = "closing"
				if car_floor == player_floor:
					_play_sound(sound_slide_close, Vector3(_car_location_x(car_floor), 1.2, -75.2), -10)
				if _player_in_car():
					_say("문이 닫힙니다.", 2)
		"closing":
			if _in_doorway():
				car_state = "opening"
			else:
				door_t = maxf(door_t - delta / 0.9, 0.0)
				if door_t <= 0.0:
					car_state = "idle"
		"moving":
			car_timer -= delta
			if car_timer <= 0.0:
				car_floor += car_dir
				if car_queue.size() > 0 and car_floor == car_queue[0]:
					_arrive()
				else:
					car_timer = 2.0
	_update_doors()
	# 엘리베이터가 움직이는 동안: 안에서는 가까이, 밖에서는 승강로 너머로 웅— 하고 들린다
	if hum_player and hum_player.stream:
		var moving := car_state == "moving"
		hum_player.position = Vector3(_car_location_x(player_floor), 1.5, -76.4)
		hum_player.volume_db = -8.0 if riding else -16.0
		if moving and not hum_player.playing:
			hum_player.play()
		elif not moving and hum_player.playing:
			hum_player.stop()

func _depart() -> void:
	var target := car_queue[0]
	car_dir = 1 if target > car_floor else -1
	riding = _player_in_car() and car_floor == player_floor
	car_state = "moving"
	car_timer = 2.0
	if riding:
		_say("올라갑니다." if car_dir > 0 else "내려갑니다.", 2.5)

func _arrive() -> void:
	car_queue.pop_front()
	var announce := riding
	if riding:
		var from_x := _car_location_x(player_floor)
		player_floor = car_floor
		var to_x := _car_location_x(player_floor)
		player.global_position.x += to_x - from_x
		riding = false
	_open_doors(announce)

func _open_doors(announce: bool) -> void:
	car_state = "opening"
	if car_floor != player_floor:
		return
	var at := Vector3(_car_location_x(car_floor), 2.2, -75.2)
	# 올라가는 칸은 한 번, 내려가는 칸은 두 번 울린다.
	_play_sound(sound_ding, at, -6)
	get_tree().create_timer(0.5).timeout.connect(func(): _play_sound(sound_slide_open, at + Vector3(0, -1.0, 0), -10))
	if car_dir < 0:
		get_tree().create_timer(0.4).timeout.connect(func(): _play_sound(sound_ding, at, -6))
	if announce or _player_in_car():
		_say("%d층입니다. 문이 열립니다." % car_floor, 3.5)
	else:
		_notify("띵— 엘리베이터 문이 열리는 소리.", 3)
	if announce and car_floor == TARGET_FLOOR:
		get_tree().create_timer(3.2).timeout.connect(func():
			_set_chapter(5)
			_set_goal("문 옆 명패를 더듬어 503호 찾기 (%s)" % _k("interact"))
			_notify("5층이다. 문마다 옆에 점자 명패가 있다.", 4))

func _update_doors() -> void:
	var open_lobby := door_t if car_floor == 1 and car_state != "moving" else 0.0
	var open_upper := door_t if car_floor == player_floor and player_floor > 1 and car_state != "moving" else 0.0
	for d in lobby_doors:
		_set_door(d, open_lobby)
	for d in upper_doors:
		_set_door(d, open_upper)

func _set_door(d: AnimatableBody3D, amount: float) -> void:
	var side: float = d.get_meta("side")
	var ox: float = d.get_meta("ox")
	d.position.x = ox + side * (0.55 + 1.05 * amount)

func _call_elevator(going_up: bool) -> void:
	_play_sound(sound_click, Vector3(_car_location_x(player_floor) + 1.6, 1.1, -75.0), -6)
	if car_floor == player_floor and car_state != "moving":
		if car_state == "idle" or car_state == "closing":
			car_dir = 1 if going_up else -1
			_open_doors(false)
		else:
			car_timer = maxf(car_timer, 4.0)
		return
	if not car_queue.has(player_floor):
		car_queue.append(player_floor)
	_notify("버튼을 눌렀다. 엘리베이터가 오는 소리를 기다린다…", 3)
	_set_goal("문이 열리면 엘리베이터 타기")

func _car_button(id: String) -> void:
	_play_sound(sound_click, player.global_position + Vector3(0.5, 1.1, 0), -8)
	if id.begins_with("floor"):
		var n := int(id.substr(5))
		if n == car_floor and car_state != "moving":
			if car_state == "closing" or car_state == "idle":
				_open_doors(false)
		elif not car_queue.has(n):
			car_queue.append(n)
		if n == TARGET_FLOOR:
			_set_goal("5층에 도착할 때까지 기다리기")
	elif id == "open":
		if car_state == "closing" or (car_state == "idle" and car_floor == player_floor):
			car_state = "opening"
		elif car_state == "open":
			car_timer = maxf(car_timer, 5.0)
	elif id == "close":
		if car_state == "open":
			car_timer = 0.0
	elif id == "alarm":
		_notify("관리실: “관리실입니다. 무슨 일이신가요? …괜찮으시면 원하는 층 버튼을 눌러 주세요.”", 5)
		_speak("관리실입니다. 무슨 일이신가요? 괜찮으시면 원하는 층 버튼을 눌러 주세요.", "elder")

# ================================================================ hands: buttons & plates

func _update_near_item() -> void:
	near_item = {}
	var p := player.global_position
	var best := 99.0
	for item in interactables:
		var ip: Vector3 = item["pos"]
		var d := Vector2(p.x - ip.x, p.z - ip.z).length()
		if d > float(item["r"]) or d > best:
			continue
		if item.has("inside"):
			if not _player_in_car() or absf(_car_location_x(player_floor) - float(item["inside"])) > 1.0:
				continue
		elif str(item["kind"]).begins_with("call") and _player_in_car():
			continue
		elif item["kind"] == "hosp_door" and (hosp_door_open or player.global_position.z < HOSP_DOOR_Z):
			continue
		best = d
		near_item = item

func _interact() -> void:
	if near_item.is_empty():
		_notify("손을 뻗어 보지만 아무것도 닿지 않는다.", 2)
		return
	var kind := str(near_item["kind"])
	if kind == "tut_door":
		if tut_exit_open:
			return
		if tutorial_active and tut_step < 4:
			_tut_press_door()
		else:
			_open_touch("tut", near_item)
	elif kind == "hosp_door":
		_push_hosp_door()
	elif kind == "signal":
		_press_signal()
	elif kind.begins_with("call"):
		_open_touch("call", near_item)
	elif kind.begins_with("car"):
		_open_touch("car", near_item)
	elif kind == "plate":
		_open_touch("plate", near_item)

func _num_braille(n: int) -> String:
	var s := BRAILLE_NUM
	for ch in str(n):
		s += BRAILLE_DIGITS[int(ch)]
	return s

func _open_touch(kind: String, item: Dictionary) -> void:
	touch_open = true
	if goal_on:
		objective.set_meta("before_touch", [objective.text, goal_tag.text])
	_set_goal("마우스로 천천히 훑어 점자 읽기 · 클릭으로 누르기", "손끝")
	touch_kind = kind
	touch_items.clear()
	touch_hover = -1
	touch_dwell = 0.0
	var c := Vector2(640, 350)
	if kind == "tut":
		touch_title = "공동현관 버튼판"
		touch_items.append({"pos": c + Vector2(-70, -20), "braille": BR_OPEN, "text": "열림", "id": "open", "button": true})
		touch_items.append({"pos": c + Vector2(70, -20), "braille": BR_CLOSE, "text": "닫힘", "id": "close", "button": true})
	elif kind == "call":
		touch_title = "엘리베이터 호출 버튼"
		touch_items.append({"pos": c + Vector2(-90, -150), "braille": BR_ELEVATOR, "text": "엘리베이터", "id": ""})
		touch_items.append({"pos": c + Vector2(-40, -105), "braille": _num_braille(player_floor) + BR_FLOOR, "text": "%d층" % player_floor, "id": ""})
		if player_floor < 5:
			touch_items.append({"pos": c + Vector2(0, -10), "braille": BR_UP, "text": "위 (올라가기) ▲", "id": "up", "button": true})
		if player_floor > 1:
			touch_items.append({"pos": c + Vector2(0, 110), "braille": BR_DOWN, "text": "아래 (내려가기) ▼", "id": "down", "button": true})
	elif kind == "car":
		touch_title = "엘리베이터 안 버튼판"
		var floors := [[5, Vector2(-55, -160)], [3, Vector2(-55, -78)], [4, Vector2(55, -78)], [1, Vector2(-55, 4)], [2, Vector2(55, 4)]]
		for f in floors:
			touch_items.append({"pos": c + f[1], "braille": _num_braille(f[0]), "text": "%d층" % f[0], "id": "floor%d" % f[0], "button": true})
		touch_items.append({"pos": c + Vector2(-55, 86), "braille": BR_OPEN, "text": "열림 ◀▶", "id": "open", "button": true})
		touch_items.append({"pos": c + Vector2(55, 86), "braille": BR_CLOSE, "text": "닫힘 ▶◀", "id": "close", "button": true})
		touch_items.append({"pos": c + Vector2(0, 166), "braille": BR_ALARM, "text": "비상 호출 (관리실 연결)", "id": "alarm", "button": true})
	elif kind == "plate":
		var room: int = item["room"]
		var number := player_floor * 100 + room
		touch_title = "문 옆 명패"
		# 숫자 뒤에 ‘ㅎ’으로 시작하는 글자가 오면 숫자 0(⠚)과 헷갈리지 않도록 띄어 쓴다.
		touch_items.append({"pos": c + Vector2(0, -60), "braille": _num_braille(number) + "⠀" + BR_HO, "text": "%d호" % number, "id": "plate", "room": room})
		touch_items.append({"pos": c + Vector2(0, 90), "braille": "", "text": "문 두드리기", "id": "knock", "button": true, "room": room})
	touch_view.visible = true
	message.text = ""
	aim.visible = false
	marker.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	touch_view.queue_redraw()

func _close_touch() -> void:
	touch_open = false
	if objective.has_meta("before_touch"):
		var prev: Array = objective.get_meta("before_touch")
		objective.remove_meta("before_touch")
		if objective.text == "마우스로 천천히 훑어 점자 읽기 · 클릭으로 누르기":
			_set_goal(prev[0], prev[1])
	touch_view.visible = false
	aim.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _item_rect(item: Dictionary) -> Rect2:
	var pos: Vector2 = item["pos"]
	var w := maxf(str(item["braille"]).length() * 22.0, 60.0)
	if item.get("button", false):
		var bw := maxf(w, 80.0)
		return Rect2(pos - Vector2(bw * 0.5, 66), Vector2(bw, 96))
	return Rect2(pos - Vector2(w * 0.5, 22), Vector2(w, 44))

func _hover_at(pos: Vector2) -> void:
	var hover := -1
	for i in range(touch_items.size()):
		if _item_rect(touch_items[i]).has_point(pos):
			hover = i
	if hover != touch_hover:
		touch_hover = hover
		touch_dwell = 0.0
		if hover >= 0:
			_play_sound(sound_click, player.global_position + Vector3(0, 1.1, -0.4), -30)

func _press_touch() -> void:
	if touch_hover < 0:
		return
	var item: Dictionary = touch_items[touch_hover]
	if not item.get("button", false):
		return
	var id := str(item["id"])
	if touch_kind == "tut":
		_play_sound(sound_click, player.global_position + Vector3(0.5, 1.1, -0.4), -6)
		if id == "open":
			_close_touch()
			_tut_press_door()
		else:
			_notify("‘닫힘’ 버튼이다. 옆의 ‘열림’을 찾아보자.", 3)
	elif touch_kind == "call":
		_call_elevator(id == "up")
		_close_touch()
	elif touch_kind == "car":
		_car_button(id)
	elif touch_kind == "plate":
		_knock(int(item["room"]))

func _on_touch_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_hover_at(event.position)
		_press_touch()

func _process(delta: float) -> void:
	_sync_subtitle()
	if touch_open:
		touch_dwell += delta
		touch_view.queue_redraw()

func _draw_braille(origin: Vector2, text: String, alpha: float) -> void:
	var x := origin.x
	for i in range(text.length()):
		var code := text.unicode_at(i) - 0x2800
		for dot in range(6):
			var col := 0 if dot < 3 else 1
			var row := dot % 3
			var pos := Vector2(x + col * 8.0, origin.y + row * 8.0)
			if code >= 0 and code < 256 and (code >> dot) & 1:
				touch_view.draw_circle(pos, 2.9, Color(1, 1, 1, alpha))
			else:
				touch_view.draw_circle(pos, 1.2, Color(1, 1, 1, alpha * 0.18))
		x += 22.0

func _draw_touch() -> void:
	var c := Vector2(640, 350)
	touch_view.draw_rect(Rect2(c - Vector2(230, 270), Vector2(460, 520)), Color(0.02, 0.02, 0.02, 0.93))
	touch_view.draw_rect(Rect2(c - Vector2(230, 270), Vector2(460, 520)), Color(0.25, 0.25, 0.25), false, 1.0)
	touch_view.draw_string(ui_font, c + Vector2(-210, -244), "손끝으로 더듬기 — " + touch_title, HORIZONTAL_ALIGNMENT_LEFT, 420, 18, Color(0.6, 0.6, 0.6))
	for i in range(touch_items.size()):
		var item: Dictionary = touch_items[i]
		var pos: Vector2 = item["pos"]
		var hovered := i == touch_hover
		var br := str(item["braille"])
		var bw := br.length() * 22.0 - 14.0
		var is_button: bool = item.get("button", false)
		var braille_y := pos.y - 56.0 if is_button else pos.y - 8.0
		if br != "":
			_draw_braille(Vector2(pos.x - bw * 0.5, braille_y), br, 1.0 if hovered else 0.10)
		if is_button:
			touch_view.draw_circle(pos, 26.0, Color(0.12, 0.12, 0.12) if hovered else Color(0.06, 0.06, 0.06))
			touch_view.draw_arc(pos, 26.0, 0, TAU, 32, Color(0.8, 0.8, 0.8) if hovered else Color(0.22, 0.22, 0.22), 1.5)
	if touch_hover >= 0:
		var item: Dictionary = touch_items[touch_hover]
		var reading := "손끝이 점자를 읽는 중…"
		if touch_dwell > 0.45 or str(item["braille"]) == "":
			if str(item["braille"]) != "":
				reading = "점자 " + str(item["braille"]) + "   →   " + str(item["text"])
			else:
				reading = str(item["text"])
		touch_view.draw_string(ui_font, c + Vector2(-210, 226), reading, HORIZONTAL_ALIGNMENT_CENTER, 420, 20, Color(1, 1, 1))
	touch_view.draw_string(ui_font, c + Vector2(-210, -224), "마우스로 천천히 훑어 점자 읽기 · 클릭: 누르기 · %s / %s: 손 떼기" % [_k("interact"), _k("pause_game")], HORIZONTAL_ALIGNMENT_LEFT, 420, 13, Color(0.42, 0.42, 0.42))

func _knock(room: int) -> void:
	_play_sound(sound_door_knock, player.global_position + Vector3(0, 1.3, -0.6), -2)
	if player_floor == TARGET_FLOOR and room == TARGET_ROOM:
		_close_touch()
		get_tree().create_timer(0.8).timeout.connect(_finish)
	else:
		_notify("똑, 똑… 대답이 없다. %d호. 여기가 아니다." % (player_floor * 100 + room), 3.5)

# ================================================================ feedback helpers

func _pulse(pos: Vector3, touch_r: float, echo_r: float) -> void:
	edge_material.set_shader_parameter("pulse%d" % pulse_index, Vector4(pos.x, pos.y, pos.z, clock))
	edge_material.set_shader_parameter("shape%d" % pulse_index, Vector2(touch_r, echo_r))
	pulse_index = (pulse_index + 1) % PULSES

func _mark(pos: Vector3) -> void:
	var m := touch_marks[mark_index]
	m.position = Vector3(pos.x, maxf(pos.y, 0.0) + 0.02, pos.z)
	m.visible = true
	touch_mark_age[mark_index] = 0.0
	mark_index = (mark_index + 1) % touch_marks.size()

func _update_marks(delta: float) -> void:
	for i in range(touch_marks.size()):
		touch_mark_age[i] += delta
		var a := clampf(1.0 - touch_mark_age[i] / 1.2, 0.0, 1.0)
		var mat := touch_marks[i].material_override as StandardMaterial3D
		mat.albedo_color.a = a * 0.8
		touch_marks[i].visible = a > 0.0

func _reroll_gps() -> void:
	gps_clock = 0.0
	var angle := randf() * TAU
	gps_error = Vector2(cos(angle), sin(angle)) * randf_range(1.0, 3.0)

## 휴대폰 길안내 (v0.4.7): 실제 보행 내비처럼 "약 10미터 앞에서 우회전입니다"처럼 다음 할 일을 알려 준다.
## 경로는 점자블록이 깔린 길. 밖에서는 위치 오차(1~3m)가 섞인다.
const ROUTE_MAIN := [Vector2(0, 4.5), Vector2(0, -7), Vector2(4.6, -7), Vector2(4.6, -18.5), Vector2(-5.2, -18.5),
	Vector2(-5.2, -31.5), Vector2(4.6, -31.5), Vector2(4.6, -44.5), Vector2(0, -44.5), Vector2(0, -62.0)]
const ROUTE_EVENTS_MAIN := [[Vector2(4.6, -33.0), "신호등 없는 찻길입니다. 차 소리를 확인하고 건너세요"],
	[Vector2(0, -46.3), "횡단보도입니다"]]


func _route_tutorial() -> Array:
	var x := TUT_X
	return [Vector2(x - 1, 4.2), Vector2(x - 1, -2.5), Vector2(x + 1, -2.5), Vector2(x + 1, -14.0), Vector2(x, -14.0), Vector2(x, -15.6)]


func _nav_line(pos: Vector2, facing: Vector2, route: Array, events: Array, dest: String) -> String:
	# 1. 경로 위에서 가장 가까운 곳과, 출발점부터 그곳까지 거리
	var best_d := INF
	var best_s := 0.0
	var best_seg := 0
	var best_pt := Vector2.ZERO
	var acc := 0.0
	var cum: Array[float] = [0.0]
	for i in range(route.size() - 1):
		var a: Vector2 = route[i]
		var b: Vector2 = route[i + 1]
		var ab := b - a
		var t := clampf((pos - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var pt := a + ab * t
		var d := pos.distance_to(pt)
		if d < best_d - 0.01:
			best_d = d
			best_s = acc + ab.length() * t
			best_seg = i
			best_pt = pt
		acc += ab.length()
		cum.append(acc)
	if best_d > 4.0:
		var to := best_pt - pos
		var om := mini(maxi(int(round(to.length())), 5), 30)
		nav_parts = ["경로를 벗어났습니다.", "%d시 방향" % _clock(facing, to), "약 %d미터에 경로가 있습니다." % om]
		return "경로를 벗어났습니다. %d시 방향 약 %d미터에 경로가 있습니다." % [_clock(facing, to), om]
	# 2. 앞으로 할 일: 꺾는 곳, 찻길·횡단보도, 목적지
	var acts: Array = []
	for i in range(1, route.size() - 1):
		var din: Vector2 = route[i] - route[i - 1]
		var dout: Vector2 = route[i + 1] - route[i]
		var cross := din.x * dout.y - din.y * dout.x
		acts.append([cum[i], "우회전입니다" if cross > 0 else "좌회전입니다"])
	for e in events:
		acts.append([_route_s(e[0], route, cum), e[1]])
	acts.append([acc, dest])
	acts.sort_custom(func(x, y): return x[0] < y[0])
	var nxt: Array = acts[-1]
	for act in acts:
		if act[0] > best_s + 0.8:
			nxt = act
			break
	var dist: float = nxt[0] - best_s
	var seg_dir: Vector2 = (route[best_seg + 1] - route[best_seg]).normalized()
	var lead := ""
	var hour := _clock(facing, seg_dir)
	if hour != 12:
		lead = "%d시 방향으로 " % hour
	nav_parts = [] if lead == "" else [lead.strip_edges()]
	if dist < 4.5:
		nav_parts += ["잠시 후", "%s." % nxt[1]]
		return "%s잠시 후 %s." % [lead, nxt[1]]
	var m := int(round(dist)) if dist < 10.0 else mini(int(round(dist / 5.0) * 5), 80)
	nav_parts += ["약 %d미터 직진 후" % m, "%s." % nxt[1]]
	return "%s약 %d미터 직진 후 %s." % [lead, m, nxt[1]]


func _route_s(p: Vector2, route: Array, cum: Array) -> float:
	var best := INF
	var s_at := 0.0
	for i in range(route.size() - 1):
		var a: Vector2 = route[i]
		var ab: Vector2 = route[i + 1] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			s_at = cum[i] + ab.length() * t
	return s_at


## 바라보는 방향 기준 시계 방향 (12시 = 앞)
func _clock(facing: Vector2, to: Vector2) -> int:
	var ang := rad_to_deg(facing.angle_to(to))
	var hour := int(round(ang / 30.0))
	if hour <= 0:
		hour += 12
	return hour


func _phone_guide() -> void:
	if gps_cooldown > 0 and not (tutorial_active and tut_step == 3):
		return
	gps_cooldown = 3.0
	var f3 := -player.global_transform.basis.z
	var facing := Vector2(f3.x, f3.z).normalized()
	var pos := Vector2(player.global_position.x, player.global_position.z)
	var line := ""
	if tutorial_active:
		line = _nav_line(pos, facing, _route_tutorial(), [], "공동현관입니다")
		if tut_step == 3:
			get_tree().create_timer(2.5).timeout.connect(func(): _tut_advance(4))
	elif player.global_position.z < -62.5 or player.global_position.x > 40.0:
		_notify("휴대폰 음성 안내: “실내에서는 길안내를 할 수 없습니다.”", 3)
		_speak("실내에서는 길안내를 할 수 없습니다.", "nav")
		return
	else:
		line = _nav_line(pos + gps_error, facing, ROUTE_MAIN, ROUTE_EVENTS_MAIN, "목적지인 민들레병원 입구입니다")
	_notify("휴대폰 음성 안내: “%s”" % line, 5)
	_speak_parts(nav_parts, "nav", line)

func _say(line: String, duration: float) -> void:
	_notify("(음성 안내) “%s”" % line, duration)
	_speak(line, "announce")

## 말하기. 녹음해 둔 목소리 파일(sounds/voices/<md5>.ogg)이 있으면 그것을, 없으면 운영체제 TTS를 역할에 맞게.
func _speak(line: String, role := "announce") -> void:
	spoken_msg = true
	voice_seq_id += 1
	var key := ("%s|%s" % [role, line]).md5_text()
	var path := "res://sounds/voices/%s.ogg" % key
	if ResourceLoader.exists(path):
		if voice_player == null:
			voice_player = AudioStreamPlayer.new()
			add_child(voice_player)
		DisplayServer.tts_stop()
		voice_player.stream = load(path)
		voice_player.volume_db = linear_to_db(float(Settings.get_value("tts_volume")) / 100.0) + 4.0
		voice_player.play()
		return
	Settings.speak_as(line, role)


func _stop_voice() -> void:
	voice_seq_id += 1
	DisplayServer.tts_stop()
	if voice_player:
		voice_player.stop()


func _speaking() -> bool:
	return (voice_player != null and voice_player.playing) or DisplayServer.tts_is_speaking()


const VOICE_OF := {"간호사": "female", "아버지": "elder", "경비 아저씨": "guard", "지나가던 사람": "male", "휴대폰": "nav"}


## 조각을 이어서 말한다 (길안내처럼 숫자가 바뀌는 문장). 조각 녹음이 하나라도 없으면 운영체제 TTS로 통째로.
func _speak_parts(parts: Array, role: String, whole: String) -> void:
	var streams: Array[AudioStream] = []
	for part in parts:
		var path := "res://sounds/voices/%s.ogg" % ("%s|%s" % [role, part]).md5_text()
		if not ResourceLoader.exists(path):
			_speak(whole, role)
			return
		streams.append(load(path))
	spoken_msg = true
	DisplayServer.tts_stop()
	if voice_player == null:
		voice_player = AudioStreamPlayer.new()
		add_child(voice_player)
	voice_seq_id += 1
	var my_id := voice_seq_id
	voice_player.volume_db = linear_to_db(float(Settings.get_value("tts_volume")) / 100.0) + 4.0
	for st in streams:
		if my_id != voice_seq_id:
			return
		voice_player.stream = st
		voice_player.play()
		await voice_player.finished

func _find_tts_voice() -> void:
	tts_voice = Settings.tts_voice

## 자막을 띄운다. low: 지팡이 접촉처럼 가벼운 안내 — 더 중요한 안내가 떠 있으면 덮지 않는다.
## 여러 줄짜리 안내는 한 번에 띄우지 않고 한 줄씩 이어서 보여 준다 (v0.4.7, 대화형).
## 계속 떠 있어야 하는 안내(연습 단계, 도움 묻기 등 60초 이상)는 그대로 한 번에.
func _notify(text: String, duration: float, low := false) -> void:
	if low and (not seq_queue.is_empty() or (not message_low and message_ttl > 1.2 and message.text != "")):
		return
	if not low and spoken_msg and _speaking() and duration < 60.0 and message.text != "":
		# 앞의 말이 아직 나오는 중: 끊지 않고 뒤에 잇는다
		for part in text.split("\n", false):
			seq_queue.append([part, maxf(2.6, duration / maxf(text.count("\n") + 1, 1))])
		return
	seq_queue.clear()
	var parts := text.split("\n", false)
	if parts.size() > 1 and duration < 60.0 and not low:
		var total := 0
		for part in parts:
			total += part.length()
		for i in range(1, parts.size()):
			seq_queue.append([parts[i], maxf(2.6, duration * parts[i].length() / float(total) + 0.8)])
		_show_line(parts[0], maxf(2.6, duration * parts[0].length() / float(total) + 0.8), low)
	else:
		_show_line(text, duration, low)


const SPEAKERS := [["지나가던 사람: ", "지나가던 사람"], ["나: ", "나"], ["관리실: ", "관리실"], ["간호사: ", "간호사"], ["경비 아저씨: ", "경비 아저씨"],
	["휴대폰 음성 안내: ", "휴대폰 음성 안내"], ["(음성 안내) ", "음성 안내"]]


func _show_line(text: String, duration: float, low := false) -> void:
	message_low = low
	spoken_msg = false
	var body_text := text
	speaker_label.visible = false
	for pre in SPEAKERS:
		if text.begins_with(pre[0]):
			speaker_label.text = pre[1]
			speaker_label.visible = true
			body_text = text.substr(str(pre[0]).length())
			break
	if speaker_label.visible and speaker_label.text in ["간호사", "경비 아저씨"]:
		_speak(body_text.replace("“", "").replace("”", ""), VOICE_OF[speaker_label.text])
	if message.text != body_text:
		message.visible_ratio = 0.0
		create_tween().tween_property(message, "visible_ratio", 1.0, clampf(body_text.length() / 55.0, 0.15, 0.9))
	message.text = body_text
	message_ttl = duration


func _sync_subtitle() -> void:
	var show := message.visible and message.text != ""
	if not show:
		speaker_label.visible = false
	sub_box.visible = show
	if show and message.text != _shown_text:
		sub_box.modulate.a = 0.0
		create_tween().tween_property(sub_box, "modulate:a", 1.0, 0.15)
	_shown_text = message.text if show else ""

func _finish() -> void:
	if finished:
		return
	finished = true
	cane.hide()
	aim.hide()
	marker.hide()
	status.hide()
	message.hide()
	touch_view.hide()
	touch_open = false
	panel.show()
	if noise_player:
		noise_player.stop()
	for car in cars + side_cars:
		var e: AudioStreamPlayer3D = car["engine"]
		e.stop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	objective.hide()
	_set_goal("")
	seq_queue.clear()
	if hum_player:
		hum_player.stop()
	panel.hide()
	await _run_script(ENDING)
	panel.show()
	story_page = 0
	_show_ending_page()

func _show_ending_page() -> void:
	var titles := ["오늘 걸어온 길", "함께 걷는 법"]
	var record := "걸린 시간  %d분 %02d초\n지팡이에 걸린 장애물  %d번 · 머리를 부딪힌 횟수  %d번 · 다리를 부딪힌 횟수  %d번\n경적  %d번 · 차가 바짝 다가온 순간  %d번 · 닫히는 문에 부딪힌 횟수  %d번\n도움을 받은 횟수  %d번 · 도움을 사양한 횟수  %d번" % [int(elapsed)/60, int(elapsed)%60, count_contacts, count_head, count_knee, count_honk, count_close, count_door, count_help, count_refused]
	var pages := [
		("보이지 않는 길에도, 돌아갈 곳은 있었다.\n\n" + record + "\n\n"
			+ "오늘 겪은 불편은 눈이 아니라 길이 만든 것이었습니다."),
		("길 위에서\n"
			+ "· 점자블록 위에 물건을 두지 않기\n"
			+ "· 고장 난 음향신호기, 머리 높이 장애물은 신고하기\n\n"
			+ "마주쳤을 때\n"
			+ "· 문은 다 지나갈 때까지 잡아 주기\n"
			+ "· 안내견은 만지거나 부르지 않기\n\n"
			+ "도움을 드릴 때\n"
			+ "· “도와드릴까요?” 먼저 묻기\n"
			+ "· 팔꿈치를 내어 주고 반 걸음 앞에서 걷기\n"
			+ "· “오른쪽으로 다섯 걸음”처럼 구체적으로 말하기\n"
			+ "· 떠날 때는 말하고 떠나기\n\n"
			+ "실제 감각의 재현이 아닌 허구적 시각화이며, 실제 경험은 사람마다 다릅니다."),
	]
	title.text = titles[story_page]
	body.text = pages[story_page]
	action.text = "처음부터 다시 걷기" if story_page == 1 else "계속"
	# 마지막 쪽에서만: 실제 거리 화면을 켜고 끌 수 있는 다시보기
	skip_button.text = "다시보기 (화면 보기)"
	skip_button.visible = story_page == 1
	settings_button.visible = false
	menu_button.visible = story_page == 1

# ================================================================ audio

func _start_noise() -> void:
	noise_player = AudioStreamPlayer3D.new()
	noise_player.stream = sound_noise
	noise_player.position = NOISE_POS + Vector3(0, 0.5, 0)
	noise_player.volume_db = NOISE_DB
	noise_player.unit_size = 3.0
	noise_player.max_distance = 26.0
	add_child(noise_player)
	noise_player.play()

func _play_sound(stream: AudioStream, point: Vector3, volume: float, max_range: float = 25.0) -> void:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = stream
	speaker.position = point
	speaker.volume_db = volume
	speaker.max_distance = max_range
	speaker.unit_size = 6
	add_child(speaker)
	speaker.finished.connect(speaker.queue_free)
	speaker.play()

# kind: 0 지팡이 · 1 발걸음 · 2 현관 유도음 · 3 점자블록 · 4 물체 · 5 부딪힘 · 6 발전기(반복)
#       7 신호기 위치 알림음 · 8 횡단 유도음 · 9 엔진(반복) · 10 경적 · 11 엘리베이터 차임 · 12 버튼
#       13 가게 출입문 차임 · 14 문
func _make_sound(frequency: float, duration: float, kind: int) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71 + kind
	var low := 0.0
	for i in range(count):
		var t := float(i) / rate
		var envelope := exp(-t * 30.0)
		var wave := sin(TAU * frequency * t)
		match kind:
			0:
				wave = wave * 0.5 + sin(TAU * frequency * 2.7 * t) * 0.2 + rng.randf_range(-1,1) * 0.3
			1:
				wave = rng.randf_range(-1,1) * 0.7 + wave * 0.3
			2:
				var f := frequency if t < 0.25 else frequency * 0.8
				var lt := t if t < 0.25 else t - 0.25
				wave = sin(TAU * f * lt)
				envelope = exp(-lt * 8.0) * minf(lt * 90, 1)
			3:
				var click := fmod(t, 0.028) < 0.006
				wave = rng.randf_range(-1,1) * (0.9 if click else 0.15) + sin(TAU * frequency * t) * 0.2
				envelope = exp(-t * 9.0)
			4:
				wave = sin(TAU * frequency * t) * 0.6 + sin(TAU * frequency * 1.6 * t) * 0.3 + rng.randf_range(-1,1) * 0.25
				envelope = exp(-t * 22.0)
			5:
				low = low * 0.9 + rng.randf_range(-1,1) * 0.1
				wave = sin(TAU * frequency * t * (1.0 - t)) * 0.8 + low * 3.0
				envelope = exp(-t * 9.0)
			6:
				low = low * 0.97 + rng.randf_range(-1,1) * 0.03
				wave = sin(TAU * frequency * t) * 0.35 + sin(TAU * frequency * 2.0 * t) * 0.25 + sin(TAU * frequency * 3.0 * t) * 0.12 + low * 4.0 + rng.randf_range(-1,1) * 0.12
				envelope = 1.0
			7:
				wave = signf(sin(TAU * frequency * t)) * 0.6 + rng.randf_range(-1,1) * 0.2
				envelope = exp(-t * 70.0)
			8:
				# 뚜르르 — 빠르게 떨리는 유도음
				wave = sin(TAU * frequency * t) * (0.55 + 0.45 * signf(sin(TAU * 22.0 * t)))
				envelope = minf(t * 60.0, 1.0) * exp(-t * 3.0)
			9:
				low = low * 0.985 + rng.randf_range(-1,1) * 0.015
				wave = sin(TAU * frequency * t) * 0.3 + sin(TAU * frequency * 2.0 * t) * 0.2 + low * 6.0 + rng.randf_range(-1,1) * 0.05
				envelope = 1.0
			10:
				wave = signf(sin(TAU * frequency * t)) * 0.35 + signf(sin(TAU * frequency * 1.26 * t)) * 0.35
				envelope = minf(t * 40.0, 1.0) * minf((duration - t) * 20.0, 1.0)
			11:
				wave = sin(TAU * frequency * t) * 0.6 + sin(TAU * frequency * 2.0 * t) * 0.2 + sin(TAU * frequency * 3.01 * t) * 0.1
				envelope = minf(t * 200.0, 1.0) * exp(-t * 3.5)
			12:
				wave = rng.randf_range(-1,1) * 0.5 + sin(TAU * frequency * t) * 0.5
				envelope = exp(-t * 120.0)
			13:
				# 딩—동: 가게 출입문 차임 (두 음)
				var f2 := frequency if t < 0.45 else frequency * 0.8
				var t2 := t if t < 0.45 else t - 0.45
				wave = sin(TAU * f2 * t2) * 0.6 + sin(TAU * f2 * 2.0 * t2) * 0.15
				envelope = minf(t2 * 200.0, 1.0) * exp(-t2 * 4.0)
			14:
				# 문: 경첩 삐걱임 + 닫히는 둔탁한 소리
				low = low * 0.92 + rng.randf_range(-1,1) * 0.08
				wave = sin(TAU * (frequency + 140.0 * t) * t) * 0.35 + low * 2.5
				envelope = minf(t * 30.0, 1.0) * exp(-t * 5.0)
			15:
				# 끼익: 타이어가 미끄러지는 높은 마찰음 (떨리며 조금씩 낮아진다)
				var fb := frequency * (1.0 - 0.22 * t / duration) * (1.0 + 0.02 * sin(TAU * 23.0 * t) + 0.01 * sin(TAU * 61.0 * t))
				low = low * 0.5 + rng.randf_range(-1,1) * 0.5
				var rough := 0.75 + 0.25 * sin(TAU * 13.0 * t + rng.randf() * 0.3)
				wave = (sin(TAU * fb * t) * 0.55 + sin(TAU * fb * 2.0 * t) * 0.18 + sin(TAU * fb * 3.0 * t) * 0.08) * rough + low * 0.28
				envelope = minf(t * 30.0, 1.0) * clampf((duration - t) * 3.0, 0.0, 1.0) * 1.3
			16:
				# 휴대폰 벨소리: 마림바 같은 짧은 음 여덟 개
				var notes := [1047.0, 1319.0, 1568.0, 1319.0, 1047.0, 1319.0, 1568.0, 2093.0]
				var nt := fmod(t, 1.0)
				var idx := int(nt / 0.11)
				if idx < notes.size():
					var lt2 := nt - idx * 0.11
					var nf: float = notes[idx]
					wave = sin(TAU * nf * lt2) * 0.6 + sin(TAU * nf * 4.0 * lt2) * 0.08 * exp(-lt2 * 40.0)
					envelope = exp(-lt2 * 14.0)
				else:
					wave = 0.0
		var sample := int(clampf(wave * envelope * 0.65,-1,1) * 32767)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	if kind == 6 or kind == 9:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = count
	return stream


# ================================================================ v0.3.0: 자동 좌우 짚기

# 걸음 위상에 맞춰 지팡이 끝이 좌우 호를 그린다. 정수 위상에서 좌/우 끝을 짚고, 가운데에서는 살짝 뜬다.
func _sweep_tip(hand: Vector3, touchdown: bool, delta: float) -> Vector3:
	sweep = cos(step_phase * PI)
	var lift := TIP_LIFT * absf(sin(step_phase * PI))
	var floor_y := player.global_position.y
	var drop := (hand.y - floor_y) - lift
	var reach := sqrt(maxf(CANE_LENGTH * CANE_LENGTH - drop * drop, 0.01))
	var yaw := sweep * SWEEP_ANGLE
	var target := player.global_transform * Vector3(sin(yaw) * reach, 0.0, HAND_LOCAL.z - cos(yaw) * reach)
	target.y = floor_y + lift
	var dir := (target - hand).normalized()
	var q := PhysicsRayQueryParameters3D.create(hand, target + dir * 0.05, 1, [player.get_rid()])
	q.hit_from_inside = true
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var tip := target
	var contact := false
	var label := ""
	if not r.is_empty():
		var point: Vector3 = r["position"]
		var normal: Vector3 = r["normal"]
		tip = point
		if not (normal.y > 0.7 and point.y < 0.06):
			contact = true
			var col: Object = r["collider"]
			if col and col.has_meta("label"):
				label = str(col.get_meta("label"))
	sweep_refresh = maxf(sweep_refresh - delta, 0.0)
	if tap_t < 0.0 and not helping:
		if contact and (not sweep_contact or label != sweep_contact_label):
			# 지팡이가 물체에 걸림
			count_contacts += 1
			sweep_refresh = 0.45
			_pulse(tip, OBSTACLE_TOUCH, ECHO_WALK * 0.6)
			_mark(tip)
			_play_sound(sound_knock, tip, -9)
			shake = maxf(shake, 0.08)
			_describe_contact(label, "")
		elif contact and sweep_refresh <= 0.0:
			# 걸린 채 더듬으면 모양이 조금씩 드러난다
			sweep_refresh = 0.45
			_pulse(tip, OBSTACLE_TOUCH, 0.0)
		var over := ""
		if not contact and tip.y < floor_y + 0.06:
			over = _surface_at(tip)
		if over != "":
			_touched_paving(tip)
			if not sweep_over_paving:
				# 호를 그리는 지팡이 끝이 점자블록 돌기를 스친다 (드르륵)
				_pulse(tip, TOUCH_RADIUS, 0.0)
				_play_sound(sound_paving, tip, -12)
				_paving_feedback(over)
		sweep_over_paving = over != ""
		if touchdown and not contact:
			_pulse(tip, TOUCH_RADIUS, ECHO_WALK)
			_mark(tip)
			_play_sound(sound_tap, tip, -16)
			if over == "":
				_paving_feedback("")
				if tip.z < ROAD_Z0 + 0.05 and tip.z > ROAD_Z1 - 0.05 and absf(tip.x) < 30.0:
					_quiet_once_notify("asphalt", "매끈한 아스팔트. 횡단보도의 흰 칠은 지팡이로 느낄 수 없다.\n방향은 신호기 소리로 잡아야 한다.", 5)
	sweep_contact = contact
	sweep_contact_label = label if contact else ""
	return tip


# ================================================================ v0.3.0: 웅크리기

func _update_crouch(delta: float) -> void:
	var want := Input.is_action_pressed("crouch") and not touch_open and not helping
	if want:
		crouching = true
	elif crouching:
		if _can_stand():
			crouching = false
		else:
			_once_notify("cant_stand", "머리 위에 무언가 있어 일어설 수 없다. 몸을 낮춘 채 조금 더 지나가자.", 3.5)
	crouch_t = move_toward(crouch_t, 1.0 if crouching else 0.0, delta * 5.0)
	var h := lerpf(STAND_HEIGHT, CROUCH_HEIGHT, crouch_t)
	player_shape.height = h
	player_collider.position.y = h * 0.5
	# 몸을 낮춘 채 돌출물 아래를 지나가는 중
	if crouch_t > 0.9 and not _can_stand():
		if tutorial_active:
			tut_ducked = true
		var key := "duck_%d" % int(round(player.global_position.z))
		if not flags.has("duck_any") or (not flags.has(key) and player.global_position.z < -15.0):
			flags["duck_any"] = true
			flags[key] = true
			_notify("몸을 낮춘 채 머리 위 돌출물 아래를 지나간다.", 3)


# 서 있는 높이의 캡슐을 놓아 보고, 머리 위에 막힌 것이 없으면 일어설 수 있다.
func _can_stand() -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.25
	shape.height = STAND_HEIGHT - 0.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), player.global_position + Vector3(0, STAND_HEIGHT * 0.5 + 0.06, 0))
	q.exclude = [player.get_rid()]
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# ================================================================ v0.3.0: 연습 구간 (아파트 1층 복도 → 공동현관)

func _build_tutorial() -> void:
	var x := TUT_X
	_box(Vector3(x, -0.25, -6), Vector3(10, 0.5, 26), "", 0.0, false)          # 바닥
	_box(Vector3(x - 2.5, 2.5, -6), Vector3(1, 5, 22), "wall", 1.0)
	_box(Vector3(x + 2.5, 2.5, -6), Vector3(1, 5, 22), "wall", 1.0)
	_box(Vector3(x, 2.5, 5), Vector3(6, 5, 1), "home_door", 1.0)              # 우리 집 현관 쪽 벽
	# 공동현관: 가운데 1.6m 출입구, 유리문
	_box(Vector3(x - 1.65, 2.5, -16.5), Vector3(1.7, 5, 1), "wall", 1.0)
	_box(Vector3(x + 1.65, 2.5, -16.5), Vector3(1.7, 5, 1), "wall", 1.0)
	_box(Vector3(x, 3.75, -16.5), Vector3(1.6, 2.5, 1), "wall", 1.0)
	var door := StaticBody3D.new()
	door.position = Vector3(x, 1.25, -16.3)
	door.set_meta("label", "tut_door")
	door.set_meta("overhang", false)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 2.5, 0.08)
	shape_node.shape = shape
	door.add_child(shape_node)
	var vis := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 2.5, 0.08)
	vis.mesh = bm
	vis.material_override = black_material
	door.add_child(vis)
	reveal_visuals.append([vis, "tut_door"])
	door.add_child(_outline_mesh([[Vector3.ZERO, Vector3(1.6, 2.5, 0.08)]], 0.6))
	add_child(door)
	tut_door_nodes.append(door)
	# 열림 버튼 (문 오른쪽 벽)
	_box(Vector3(x + 1.97, 1.1, -15.6), Vector3(0.04, 0.22, 0.16), "", 0.0, true, false)
	interactables.append({"pos": Vector3(x + 1.3, 0, -15.3), "r": 1.5, "kind": "tut_door", "hint": "공동현관 버튼판 더듬기"})
	# 머리 높이 배관 (웅크리기 연습)
	_box(Vector3(x, 1.55, TUT_BEAM_Z), Vector3(4.0, 0.14, 0.14), "tut_beam", 0.0, true, true, true)
	# 점자블록: 집 앞 → 꺾임 → 복도 → 공동현관 앞 점형블록
	_paving_path([Vector2(x - 1, 4.2), Vector2(x - 1, -2.5), Vector2(x + 1, -2.5), Vector2(x + 1, -14.0), Vector2(x, -14.0), Vector2(x, -15.35)])
	_warning_block(Rect2(x - 0.6, -15.95, 1.2, 0.6))
	_grid(x - 2.0, x + 2.0, 4.5, -16.0, 0.5)


# 끊김 없는 점자블록 경로 (꺾이는 곳마다 점형블록)
func _paving_path(path: Array[Vector2]) -> void:
	var w := 0.15
	for i in range(path.size() - 1):
		var a := path[i]
		var b := path[i + 1]
		var along_z := is_equal_approx(a.x, b.x)
		var rect := Rect2(a.x - w, minf(a.y, b.y), w * 2, absf(a.y - b.y)) if along_z else Rect2(minf(a.x, b.x), a.y - w, absf(a.x - b.x), w * 2)
		_paving_rect(rect, along_z)
		if i > 0:
			_warning_block(Rect2(a.x - w, a.y - w, w * 2, w * 2))


func _start_tutorial() -> void:
	tutorial_active = true
	tut_step = 0
	tut_walked = 0.0
	player.global_position = Vector3(TUT_X - 1.0, 0.05, 3.4)
	player.rotation.y = 0.0
	step_phase = 0.0
	_set_goal("")
	# 처음 튜토리얼을 마치기 전에는 대화도 건너뛸 수 없다
	await _run_script(TUT_INTRO, false, bool(Settings.get_value("visual_walk_tutorial_cleared")))
	_set_chapter(0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_tut_prompt()


const TUT_INTRO := [
	["경비 아저씨", "어이구, 이 밤에 어디 가요?"],
	["나", "병원에요. 아버지가 깨어나셨대요."],
	["경비 아저씨", "요 앞 골목이 공사 중인데… 나가기 전에 여기 복도에서 한번 연습하고 가요. 내가 봐 줄게."],
	["", "화면은 앞이 보이지 않는 ‘나’의 세계다. 지팡이 끝이 닿은 곳과, 소리가 벽에 부딪혀 돌아온 곳만 잠깐 희미하게 드러난다."],
	["", "아래쪽 하얀 동그라미는 지팡이 끝이 닿는 자리, 가운데 + 는 몸이 향한 쪽이다."],
]

## 튜토리얼 단계: [목표 띠, 짧은 자막 한 줄]
const TUT_STEPS := [
	["%s 키로 앞으로 걷기", "걸으면 지팡이가 좌우를 번갈아 짚어요."],
	["발밑의 점자블록 따라가기", "줄무늬를 스치면 ‘드르륵’. 꺾이는 곳엔 오돌토돌한 점형블록이 있어요."],
	["%s 키를 누른 채 배관 아래 지나가기", "경비 아저씨: 앞에 배관이 낮아요! 머리 높이는 지팡이로 못 찾아요."],
	["%s 키로 휴대폰 길안내 듣기", "길을 모를 땐 휴대폰이 다음에 꺾을 곳을 알려 줘요."],
	["현관 오른쪽 벽의 버튼판에서 ‘열림’ 누르기 (%s)", "버튼판이 열리면 마우스로 천천히 훑어 점자를 읽고, ‘열림’을 클릭해요."],
]


func _tut_prompt() -> void:
	var st: Array = TUT_STEPS[tut_step]
	var goal: String = st[0]
	var tip: String = st[1]
	match tut_step:
		0: goal = goal % _k("forward")
		2: goal = goal % _k("crouch")
		3: goal = goal % _k("phone")
		4:
			goal = goal % _k("interact")
	_set_goal(goal, "튜토리얼 %d/5" % (tut_step + 1))
	_notify(tip, 6.0)


func _tut_advance(to_step: int) -> void:
	if not tutorial_active or tut_step >= to_step:
		return
	tut_step = to_step
	_tut_prompt()


func _tutorial_process() -> void:
	var p := player.global_position
	match tut_step:
		0:
			if tut_walked > 2.0:
				_tut_advance(1)
		1:
			if tut_touched_paving and p.z < -6.0:
				_tut_advance(2)
		2:
			if tut_ducked and p.z < TUT_BEAM_Z - 0.6:
				_tut_advance(3)
		4:
			if tut_exit_open and p.z < -16.9:
				_start_main(true)


func _tut_press_door() -> void:
	if tut_exit_open:
		return
	if tut_step < 4:
		_notify("열림 버튼이다. 위의 목표부터 해 보자.", 3)
		return
	tut_exit_open = true
	_play_sound(sound_click, Vector3(TUT_X + 1.97, 1.1, -15.6), -6)
	_play_sound(sound_slide_open, Vector3(TUT_X, 1.2, -16.2), -4)
	for n in tut_door_nodes:
		n.queue_free()
	tut_door_nodes.clear()
	_say("문이 열립니다.", 2.5)
	get_tree().create_timer(2.6).timeout.connect(func():
		if tutorial_active:
			_set_goal("열린 문으로 나가기", "튜토리얼 완료")
			_notify("경비 아저씨: 잘하네! 조심해서 다녀와요.", 4))


# 본 게임 시작: 골목 입구로 나간다. 연습에서의 기록은 지운다.
func _start_main(from_tutorial: bool) -> void:
	tutorial_active = false
	if from_tutorial and not bool(Settings.get_value("visual_walk_tutorial_cleared")):
		Settings.set_value("visual_walk_tutorial_cleared", true)
	if from_tutorial:
		fade.color.a = 1.0
		create_tween().tween_property(fade, "color:a", 0.0, 1.2)
	player.global_position = MAIN_START
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	pitch = -0.55
	camera.rotation.x = pitch
	step_phase = 0.0
	elapsed = 0.0
	count_contacts = 0
	count_head = 0
	count_honk = 0
	count_help = 0
	count_refused = 0
	count_knee = 0
	count_close = 0
	count_door = 0
	no_paving_time = 0.0
	last_paving_pos = Vector3(0, 0.05, 3.2)
	on_paving_msg = true if from_tutorial else on_paving_msg
	_set_chapter(1)
	_set_goal("점자블록을 따라 골목 끝까지 가기")
	_notify("나: 병원은 골목 끝, 큰길 건너편이다.", 4)


# ================================================================ v0.3.0: 도와주는 사람

func _touched_paving(p: Vector3) -> void:
	no_paving_time = 0.0
	if tutorial_active:
		tut_touched_paving = true
		return
	if p.z > -62.5 and p.x < 40.0:
		last_paving_pos = Vector3(p.x, 0.05, p.z)


func _help_process(delta: float) -> void:
	if helping or touch_open or finished:
		return
	var p := player.global_position
	if p.z < -62.5 or p.x > 40.0:
		no_paving_time = 0.0     # 병원 안에서는 도움 기능을 쓰지 않는다
		return
	if _surface_at(p) != "":
		no_paving_time = 0.0
		last_paving_pos = Vector3(p.x, 0.05, p.z)
		return
	if p.distance_to(SIGNAL_POLE) < 2.5 or p.distance_to(SIGNAL_FAR) < 2.5:
		return                   # 신호기 앞에서 신호를 기다리는 중
	no_paving_time += delta
	if no_paving_time >= HELP_DELAY:
		_start_help()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _helper_say(line: String, duration: float) -> void:
	_notify("지나가던 사람: “%s”" % line, duration)
	_speak(line, "male")
	await _wait(duration)
	var extra := 0.0
	while _speaking() and extra < 8.0:      # 말이 끝날 때까지 다음 말로 넘어가지 않는다
		await _wait(0.1)
		extra += 0.1


func _start_help() -> void:
	helping = true
	no_paving_time = 0.0
	var p := player.global_position
	var fwd := -player.global_transform.basis.z
	var side := player.global_transform.basis.x
	for i in 3:
		_play_sound(_step_sound(), p + fwd * (3.0 - i * 0.8) + side * 0.8, -16)
		await _wait(0.35)
	# 1. 먼저 묻는다. 사양하면 물러난다.
	var accept: bool = await _ask_help()
	if not accept:
		count_refused += 1
		_notify("나: “괜찮아요. 혼자 찾아볼게요.”", 2.5)
		await _wait(2.5)
		await _helper_say("네, 알겠어요. 혹시 필요하시면 불러 주세요. 조심히 가세요.", 4.0)
		for i in 4:
			_play_sound(_step_sound(), p + side * (1.0 + i * 0.9) - fwd * 0.5, -18 - i * 3)
			await _wait(0.4)
		_notify("발소리가 멀어진다. 그 사람은 더 따라오지 않았다.", 3.5)
		no_paving_time = -HELP_DELAY * 0.5     # 한동안은 다시 묻지 않는다
		helping = false
		return
	count_help += 1
	_notify("나: “네… 점자블록을 놓친 것 같아요.”", 2.5)
	await _wait(2.5)
	# 2. 잡아끌지 않고 팔꿈치를 내어 준다.
	await _helper_say("그럼 제 팔꿈치를 잡으세요. 손등에 제 팔을 살짝 대 드릴게요. 제가 반 걸음 앞에서 천천히 걸을게요.", 5.0)
	_notify("손등에 닿은 팔을 따라 올라가 팔꿈치 위를 가볍게 잡았다.\n그 사람의 몸이 움직이는 방향이 팔을 통해 전해진다.", 3.5)
	await _wait(3.5)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.85, 0.8)
	await tw.finished
	# 3. 함께 걸으며 주변 상황과 랜드마크를 말해 준다.
	var lines := _guide_lines(p, last_paving_pos)
	for line in lines:
		for i in 3:
			_play_sound(_step_sound(), player.global_position + side * (-0.12 if i % 2 == 0 else 0.12), -18)
			await _wait(0.45)
		await _helper_say(line, 3.4)
	player.global_position = last_paving_pos
	player.velocity = Vector3.ZERO
	step_phase = 0.0
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.8)
	await tw2.finished
	# 4. 떠날 때는 말로 알린다.
	await _helper_say("다 왔어요. 지금 발밑이 점자블록이에요. 저는 이제 가 볼게요. 조심히 가세요!", 4.5)
	_notify("나: “고맙습니다!”", 2.5)
	helping = false


# 함께 걸을 때 도우미가 들려주는 말: 방향, 그 구간의 랜드마크와 주의할 것, 발밑 턱
func _guide_lines(from: Vector3, to: Vector3) -> Array[String]:
	var lines: Array[String] = []
	var local := player.global_transform.basis.inverse() * (to - from)
	if local.z > 0.5 and absf(local.x) < absf(local.z):
		lines.append("뒤쪽으로 돌아서 갈게요. 제가 먼저 돌 테니 팔만 따라오세요.")
	elif local.x > 0.5:
		lines.append("오른쪽으로 조금 돌아서 갈게요.")
	elif local.x < -0.5:
		lines.append("왼쪽으로 조금 돌아서 갈게요.")
	else:
		lines.append("이대로 앞으로 몇 걸음 갈게요.")
	var z := to.z
	if z < -55.0:
		lines.append("오른쪽에 차가 인도 위에 올라와 서 있어요. 왼쪽으로 비켜서 갈게요.")
	elif z < -38.0:
		lines.append("이쯤 머리 높이에 공사 파이프가 튀어나와 있어요. 지나갈 때 말씀드릴게요.")
	elif z < -31.0:
		lines.append("앞이 신호등 없는 좁은 찻길이에요. 차 소리 들리는 동안은 기다렸다가 같이 건너요.")
	elif z < -19.0:
		lines.append("왼쪽에 공사 가림막이 있어요. 발전기 소리 나는 데가 공사 구간이에요.")
	elif z < -9.0:
		lines.append("오른쪽에 편의점이 있어요. 가게 앞에 진열대가 나와 있어서 살짝 돌아갈게요.")
	else:
		lines.append("왼쪽은 건물 벽이에요. 골목 입구 쪽이에요.")
	lines.append("앞에 낮은 턱 있어요. 발을 살짝 들어 주세요.")
	return lines


# 도와드릴까요? → [네, 부탁해요] [괜찮아요]. 마우스로 고르거나 1 / 2 키.
func _ask_help() -> bool:
	help_choice_open = true
	var r := await _npc_choice("지나가던 사람", "저기요, 혹시 길을 찾고 계세요? 도와드릴까요?", ["네, 부탁해요", "괜찮아요"])
	help_choice_open = false
	if not paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return r == 0


func _answer_help(accept: bool) -> void:
	if not help_choice_open or not dlg_running:
		return
	dlg_choice = 0 if accept else 1
	dlg_step.emit()


# ================================================================ v0.4.3: 신호등 없는 골목 찻길

func _side_cars_process(delta: float) -> void:
	side_timer -= delta
	if side_timer <= 0.0:
		side_timer = randf_range(9.0, 16.0)
		if side_cars.size() < 2:
			_spawn_side_car()
	var p := player.global_position
	var in_lane := p.z < SIDE_Z0 + 0.15 and p.z > SIDE_Z1 - 0.15 and absf(p.x) < SIDE_HALF_X
	if in_lane and clock - side_last_in_lane > 0.5:
		side_enter_time = clock          # 방금 찻길에 들어섰다
	if in_lane:
		side_last_in_lane = clock
	for car in side_cars.duplicate():
		var b: AnimatableBody3D = car["body"]
		var dir: float = car["dir"]
		var front_s := b.position.x * dir + CAR_HALF
		var limit_s := 1000.0
		var player_s := p.x * dir
		# 차가 가까이 다가오는 중인데 찻길에 들어서면: 급정거 + 경적, 보도로 물러난다 (v0.4.7)
		if in_lane and not side_scare and car["moving_prev"] and player_s - front_s > 0.0 and player_s - front_s < 9.0 and clock - side_enter_time < 1.2:
			_side_near_miss(car, p)
		# 찻길 위의 사람 앞에서는 멈춘다 (신호가 없으니 운전자가 알아서 서는 것뿐)
		if in_lane and player_s - front_s > -0.8 and player_s - front_s < 6.0:
			limit_s = player_s - 1.6
			if not car["warned"]:
				car["warned"] = true
				count_close += 1
				car["counted"] = true
				_play_sound(sound_brake, b.position + Vector3(0, 0.4, 0), 4, 40)
				_notify("끼익— 바로 옆에서 차가 멈췄다! 서둘러 건너자.", 4)
		var new_front := minf(front_s + SIDE_CAR_SPEED * delta, maxf(limit_s, front_s))
		b.position.x = (new_front - CAR_HALF) * dir
		var moving := new_front - front_s > 0.001
		car["moving_prev"] = moving
		var engine: AudioStreamPlayer3D = car["engine"]
		engine.volume_db = -8.0 if moving else -16.0
		engine.pitch_scale = 1.0 if moving else 0.8
		# 건너자마자 등 뒤로 바짝 지나가는 차
		if moving and not in_lane and not car["passed"] and clock - side_last_in_lane < 4.0:
			if absf(p.x - b.position.x) < CAR_HALF + 0.8 and absf(p.z - SIDE_LANE) < 3.0:
				car["passed"] = true
				if not car["counted"]:
					car["counted"] = true
					count_close += 1
				shake = maxf(shake, 0.2)
				if sound_whoosh:
					_play_sound(sound_whoosh, p + Vector3(0, 1.0, 0.8), -2)
				_notify("부우웅— 등 뒤로 차가 바짝 지나갔다.", 4)
		if b.position.x * dir > SIDE_HALF_X + 3.0:
			b.queue_free()
			side_cars.erase(car)


func _side_near_miss(car: Dictionary, p: Vector3) -> void:
	side_scare = true
	helping = true
	var b: AnimatableBody3D = car["body"]
	car["warned"] = true
	car["counted"] = true
	count_close += 1
	count_honk += 1
	_play_sound(sound_brake, b.position + Vector3(0, 0.4, 0), 6, 40)
	_play_sound(sound_horn, b.position + Vector3(0, 1.0, 0), 2)
	shake = maxf(shake, 0.4)
	_notify("끼이익— 빠앙! 다가오던 차가 바로 앞에서 급히 멈췄다.", 3.0)
	await _wait(2.4)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.85, 0.5)
	await tw.finished
	player.global_position = Vector3(p.x, 0.05, SIDE_Z0 + 0.9 if p.z > SIDE_LANE else SIDE_Z1 - 0.9)
	player.velocity = Vector3.ZERO
	step_phase = 0.0
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.5)
	await tw2.finished
	_notify("차 소리가 가까워질 때 들어서면 위험하다.\n소리가 멀어지고 조용해진 뒤에 건너자.", 6)
	helping = false
	await _wait(6.0)
	side_scare = false


func _spawn_side_car() -> void:
	var dir := 1.0 if randf() < 0.5 else -1.0
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.set_meta("label", "side_car")
	b.set_meta("overhang", false)
	b.position = Vector3(-(SIDE_HALF_X + 2.5) * dir, 0, SIDE_LANE)
	var parts := [[Vector3(0,0.5,0), Vector3(3.9,0.75,1.7)], [Vector3(-0.25*dir,1.15,0), Vector3(2.0,0.55,1.5)]]
	for part in parts:
		var vis := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		vis.mesh = bm
		vis.position = part[0]
		vis.material_override = _reveal_mat("side_car") if reveal_on else black_material
		b.add_child(vis)
		reveal_visuals.append([vis, "side_car"])
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.9, 1.4, 1.7)
	shape_node.shape = shape
	shape_node.position.y = 0.7
	b.add_child(shape_node)
	b.add_child(_outline_mesh(parts, 0.8))
	var engine := AudioStreamPlayer3D.new()
	engine.stream = sound_engine
	engine.volume_db = -5.0
	engine.unit_size = 4.0
	engine.max_distance = 32.0
	engine.position.y = 0.5
	b.add_child(engine)
	add_child(b)
	engine.play()
	side_cars.append({"body": b, "dir": dir, "engine": engine, "warned": false, "passed": false, "counted": false, "moving_prev": true})


# ================================================================ v0.4.3: 병원 현관 — 문을 놓아 버리는 사람

func _door_event_check() -> void:
	if door_event_done or hosp_door_open or helping or tutorial_active:
		return
	var p := player.global_position
	if p.z < -59.6 and p.z > HOSP_DOOR_Z and absf(p.x) < 2.2:
		_door_event()


func _door_event() -> void:
	# v0.4.4: 앞사람이 실제로 문을 열고 들어가고, 손을 놓은 문이 천천히 닫히며 나에게 부딪힌다.
	# 검은 화면에서도 무슨 일인지 알 수 있도록 발소리·문 소리마다 짧은 울림(윤곽)을 낸다.
	door_event_done = true
	helping = true
	var p := player.global_position
	var person := _make_person()
	# 내 왼쪽 뒤에서 나타난다 (불법 주차 차량 안에서 나오지 않게)
	var start := Vector3(p.x - 0.65, 0, p.z + 1.6)
	if start.x > -0.5 and start.z > -59.6:
		start.x = -0.7
	person.position = start
	add_child(person)
	# 1) 뒤에서 바쁜 걸음으로 왼쪽 옆을 지나, 내 앞을 가로질러 문 앞까지
	var at_door := Vector3(0.25, 0, HOSP_DOOR_Z + 0.45)
	_notify("뒤에서 바쁜 발소리가 다가온다. 누군가 옆을 지나 앞질러 간다.", 3.0)
	await _walk_person(person, Vector3(start.x, 0, at_door.z + 1.0), 1.5)
	await _walk_person(person, at_door, 1.5)
	# 2) 유리문을 밀어 연다
	_play_sound(sound_glass_open, Vector3(0, 1.2, HOSP_DOOR_Z), -3)
	_pulse(Vector3(0, 1.2, HOSP_DOOR_Z), 0.0, ECHO_TAP)
	var tw_open := create_tween()
	tw_open.tween_property(hosp_hinge, "rotation:y", deg_to_rad(80.0), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_notify("앞사람이 유리문을 밀어 연다. 따라 들어가자.", 3.0)
	for k in 3:
		await _wait(0.23)
		_pulse(_hosp_door_center(), 0.0, 2.4)
	if tw_open.is_running():
		await tw_open.finished
	# 3) 앞사람이 들어가고, 나는 따라간다
	_person_exit(person)
	await _wait(0.45)
	var target := Vector3(clampf(p.x, -0.9, 0.9), p.y, HOSP_DOOR_Z + 0.36)
	var tw_me := create_tween()
	tw_me.tween_property(player, "global_position", target, 1.2).set_trans(Tween.TRANS_SINE)
	await _wait(0.35)
	# 4) 손을 놓은 문이 천천히, 점점 빠르게 되돌아온다
	var tw_close := create_tween()
	tw_close.tween_property(hosp_hinge, "rotation:y", 0.0, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for k in 4:
		await _wait(0.3)
		_pulse(_hosp_door_center(), 0.0, 2.4)
	if tw_close.is_running():          # 이미 끝난 트윈을 기다리면 영영 멈춘다
		await tw_close.finished
	# 5) 쾅
	_play_sound(sound_glass_close, Vector3(0, 1.2, HOSP_DOOR_Z), 1)
	_play_sound(sound_thud, target + Vector3(0, 1.3, -0.3), -2)
	count_door += 1
	stun = 0.9
	shake = 0.45
	flash.color = Color(1, 1, 1, 0.5)
	_pulse(Vector3(target.x, 1.3, HOSP_DOOR_Z), HEAD_TOUCH, ECHO_TAP)
	player.global_position = target + Vector3(0, 0, 0.35)
	_notify("쾅— 앞사람이 문을 놓아 버렸다. 닫히는 유리문에 부딪혔다.", 5)
	_set_goal("유리문 손잡이를 더듬어 밀고 들어가기 (%s)" % _k("interact"))
	await _wait(0.9)
	helping = false
	await _wait(1.5)
	if is_instance_valid(person):
		person.queue_free()


func _push_hosp_door() -> void:
	if hosp_door_open:
		return
	if not door_event_done:
		_door_event()
		return
	if helping:
		return            # 문이 아직 닫히는 중
	hosp_door_open = true
	_play_sound(sound_glass_open, Vector3(0, 1.2, HOSP_DOOR_Z), -3)
	_pulse(Vector3(0, 1.2, HOSP_DOOR_Z), 0.0, ECHO_TAP)
	hosp_door_shape.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(hosp_hinge, "rotation:y", deg_to_rad(80.0), 0.9).set_trans(Tween.TRANS_SINE)
	_notify("유리문을 밀었다. 문을 붙잡은 채 천천히 지나간다.", 4)
	_set_goal("점자블록을 따라 엘리베이터 앞으로 가기")


# 움직이는 유리문 가운데의 월드 좌표 (울림을 문 위치에 낸다)
func _hosp_door_center() -> Vector3:
	return hosp_hinge.global_transform * Vector3(1.39, 1.25, 0)


# 문을 지나 오른쪽 안쪽으로 비켜 걷는다 (닫히는 문이 사람을 통과해 보이지 않게, 문이 쓸고 지나가는 범위 밖으로)
func _person_exit(person: Node3D) -> void:
	await _walk_person(person, Vector3(0.35, 0, HOSP_DOOR_Z - 1.1), 1.6)
	await _walk_person(person, Vector3(2.0, 0, HOSP_DOOR_Z - 1.9), 1.6)
	await _walk_person(person, Vector3(2.8, 0, HOSP_DOOR_Z - 4.2), 1.4)


# 지나가는 사람: 다리·몸·팔·머리를 상자로 만든 단순한 사람 형상 (충돌 없음)
func _make_person() -> Node3D:
	var root := Node3D.new()
	var parts := [
		[Vector3(-0.1, 0.42, 0), Vector3(0.15, 0.84, 0.18), "person_leg"],
		[Vector3(0.1, 0.42, 0), Vector3(0.15, 0.84, 0.18), "person_leg"],
		[Vector3(0, 1.14, 0), Vector3(0.44, 0.62, 0.26), "person_top"],
		[Vector3(-0.29, 1.1, 0), Vector3(0.11, 0.58, 0.13), "person_top"],
		[Vector3(0.29, 1.1, 0), Vector3(0.11, 0.58, 0.13), "person_top"],
		[Vector3(0, 1.6, 0), Vector3(0.22, 0.26, 0.24), "person_head"],
	]
	var boxes := []
	for part in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		mi.mesh = bm
		mi.position = part[0]
		mi.material_override = _reveal_mat(part[2]) if reveal_on else black_material
		mi.set_meta("leg", part[2] == "person_leg")
		root.add_child(mi)
		reveal_visuals.append([mi, part[2]])
		boxes.append([part[0], part[1]])
	root.add_child(_outline_mesh(boxes, 0.7))
	return root


# 사람 형상을 걸어서 옮긴다: 발소리마다 짧은 울림, 다리를 번갈아 흔든다
func _walk_person(person: Node3D, to: Vector3, speed: float) -> void:
	var from := person.position
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	if flat.length() < 0.01:
		return
	person.rotation.y = atan2(-flat.x, -flat.z)
	var dur := flat.length() / speed
	var t := 0.0
	var step_t := 0.0
	var leg_sign := 1.0
	while t < dur and is_instance_valid(person):
		var dt := get_physics_process_delta_time()
		t = minf(t + dt, dur)
		step_t += dt
		person.position = from.lerp(to, t / dur)
		person.position.y = absf(sin(t * speed * PI / 0.7)) * 0.03
		var swing := sin(t * speed * PI / 0.7) * 0.35
		for c in person.get_children():
			if c is MeshInstance3D and c.get_meta("leg", false):
				c.rotation.x = swing * (1.0 if c.position.x < 0 else -1.0)
		if step_t >= 0.36:
			step_t = 0.0
			leg_sign = -leg_sign
			_play_sound(_step_sound(), person.position, -12)
			_pulse(person.position + Vector3(0, 0.9, 0), 0.0, 1.5)
		await get_tree().physics_frame


# 편의점 출입문 차임: 지나가는 손님이 문을 열 때마다 '딩동'. 길을 기억하는 소리 단서가 된다.
func _shop_chime(delta: float) -> void:
	shop_clock -= delta
	if shop_clock > 0.0:
		return
	shop_clock = randf_range(9.0, 15.0)
	var p := player.global_position
	if p.x < 40.0 and p.z > -30.0 and p.z < 6.0 and not tutorial_active:
		_play_sound(sound_chime, Vector3(7.0, 2.1, -15.0), -16, 22)


# ================================================================ v0.4.3: 다시보기 — 화면 보기

func _reveal_mat(label: String) -> StandardMaterial3D:
	if reveal_mats.has(label):
		return reveal_mats[label]
	var colors := {
		"ground": Color(0.46, 0.46, 0.47), "wall": Color(0.62, 0.52, 0.44), "facade": Color(0.82, 0.82, 0.8),
		"barrier": Color(0.92, 0.92, 0.9), "box": Color(0.6, 0.45, 0.28), "pole": Color(0.55, 0.56, 0.58),
		"bench": Color(0.5, 0.33, 0.2), "overhang_sign": Color(0.85, 0.22, 0.2), "overhang_pipe": Color(0.75, 0.75, 0.78),
		"scooter": Color(0.15, 0.62, 0.38), "generator": Color(0.95, 0.62, 0.12), "signal_pole": Color(0.45, 0.47, 0.5),
		"door": Color(0.3, 0.3, 0.32), "desk": Color(0.55, 0.4, 0.28), "elev_wall": Color(0.72, 0.74, 0.77),
		"elev_panel": Color(0.18, 0.18, 0.2), "elev_door": Color(0.66, 0.68, 0.71), "room_door": Color(0.58, 0.43, 0.3),
		"rail": Color(0.75, 0.75, 0.75), "home_door": Color(0.62, 0.56, 0.5), "tut_beam": Color(0.6, 0.6, 0.62),
		"tut_door": Color(0.55, 0.75, 0.85), "hosp_door": Color(0.55, 0.75, 0.85), "bollard": Color(0.95, 0.78, 0.12),
		"shop": Color(0.25, 0.55, 0.8), "display": Color(0.35, 0.6, 0.32), "parked_car": Color(0.9, 0.9, 0.93),
		"side_car": Color(0.22, 0.32, 0.72), "car0": Color(0.75, 0.12, 0.12), "car1": Color(0.85, 0.85, 0.88),
		"car2": Color(0.15, 0.15, 0.17), "car3": Color(0.25, 0.45, 0.7), "asphalt": Color(0.2, 0.2, 0.22),
		"paint": Color(0.95, 0.95, 0.95), "paving": Color(0.98, 0.8, 0.1),
		"person_top": Color(0.78, 0.32, 0.22), "person_leg": Color(0.2, 0.22, 0.3), "person_head": Color(0.85, 0.68, 0.55),
	}
	var m := StandardMaterial3D.new()
	m.albedo_color = colors.get(label, Color(0.4, 0.4, 0.42))
	m.roughness = 0.85
	if label in ["tut_door", "hosp_door", "shop"]:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.55
	reveal_mats[label] = m
	return m


func _flat(rect: Rect2, y: float, label: String) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(rect.size.x, 0.01, rect.size.y)
	mi.mesh = bm
	mi.position = Vector3(rect.position.x + rect.size.x * 0.5, y, rect.position.y + rect.size.y * 0.5)
	mi.material_override = _reveal_mat(label)
	reveal_root.add_child(mi)


# 화면 보기에서만 보이는 것: 차도 아스팔트, 횡단보도 흰 칠, 노란 점자블록, 조명
func _build_reveal() -> void:
	reveal_root = Node3D.new()
	add_child(reveal_root)
	_flat(Rect2(-30, ROAD_Z1, 60, ROAD_Z0 - ROAD_Z1), 0.004, "asphalt")
	_flat(Rect2(-SIDE_HALF_X, SIDE_Z1, SIDE_HALF_X * 2, SIDE_Z0 - SIDE_Z1), 0.004, "asphalt")
	# 횡단보도 흰 줄: 차가 다니는 방향(x)으로 긴 막대를 건너는 방향(z)으로 띄엄띄엄 놓는다
	var z := ROAD_Z0 - 0.55
	while z > ROAD_Z1 + 0.3:
		_flat(Rect2(-2.0, z - 0.45, 4.0, 0.45), 0.008, "paint")
		z -= 0.9
	z = SIDE_Z0 - 0.45
	while z > SIDE_Z1 + 0.25:
		_flat(Rect2(3.6, z - 0.4, 2.2, 0.4), 0.008, "paint")
		z -= 0.8
	for r in paving_rects:
		_flat(r, 0.012, "paving")
	for r in warning_rects:
		_flat(r, 0.014, "paving")
	reveal_light = DirectionalLight3D.new()
	reveal_light.rotation_degrees = Vector3(-55, 35, 0)
	reveal_light.light_energy = 0.9
	add_child(reveal_light)


func _set_reveal(on: bool) -> void:
	reveal_on = on
	if on and reveal_root == null:
		_build_reveal()
	if reveal_root:
		reveal_root.visible = on
		reveal_light.visible = on
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if on else Environment.AMBIENT_SOURCE_DISABLED
	world_env.ambient_light_color = Color(0.75, 0.78, 0.85)
	world_env.ambient_light_energy = 0.75
	world_env.background_color = Color(0.05, 0.07, 0.13) if on else Color.BLACK
	var alive: Array = []
	for entry in reveal_visuals:
		# 지나간 차처럼 이미 사라진 물체는 건너뛴다 (타입 변수에 넣기 전에 확인해야 오류가 나지 않는다)
		if not is_instance_valid(entry[0]):
			continue
		var mi: MeshInstance3D = entry[0]
		alive.append(entry)
		mi.material_override = _reveal_mat(str(entry[1])) if on else black_material
	reveal_visuals = alive
	if on:
		_notify("화면 보기 — 지금까지 지팡이로 더듬던 길의 실제 모습이다. (%s: 끄기)" % _k("toggle_view"), 4)
	else:
		_notify("화면 끄기 — 다시 지팡이 끝과 희미한 울림만 남는다.", 3)
