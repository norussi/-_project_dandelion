extends Node3D
## 연기 속 탈출 — 화재 대피 체험
## 교실에서 잠깐 잠들었다 깨어나 보니 연기가 가득하다. 앞이 잘 보이지 않는다.
## 자세를 낮추고, 코와 입을 막고, 초록색 유도등을 따라 계단으로 대피해야 한다.

const DEFAULT_DENSITY := 0.5
## 자세를 낮추고 코와 입도 막았을 때 연기 속에서 호흡이 줄어드는 속도 배율 (낮춤만 1.0, 막기만 0.45)
const BOTH_ACTIONS_DRAIN := 0.06

var player: CharacterBody3D
var env: Environment

var breath := 100.0           # 호흡 (0 이 되면 의식을 잃음)
var _state := "intro"         # intro → play → escaped / fainted
var _density := DEFAULT_DENSITY
var _smoke_color := Color(0.13, 0.12, 0.11)
var _heat := 0.0
var _cough_timer := 3.0
var _blur_pulse := 0.0
var _view_clear := 0.0         # 1 = 하강 연출 중 시야 효과(흐림·비네트·열기)를 끈 상태
var _alarm_on := false

# 기록 (엔딩 평가용)
var _t_play := 0.0
var _t_moving := 0.0
var _t_moving_low := 0.0
var _t_smoke := 0.0
var _t_smoke_cover := 0.0
var _elevator_tried := false
var _hot_checked := false
var _backdraft_hit := false     # 뜨거운 문을 열어 불길이 덮쳤다
var _flash := 0.0              # 백드래프트 때 화면이 주황빛으로 번쩍임 (1 → 0)
var _hints := {}
var _stand_smoke_time := 0.0
var _f1_reached := false      # 1층까지 내려가 출구가 막힌 것을 확인함
var _desc_log := {}           # 완강기 사용 단계 기록
var _outside := false
var _descent_t := 0.0
var _descent_view: Node3D      # 완강기 하강 3인칭 연출 (scripts/descent_view.gd)
var _objective: Label
var _hud_status: Array[Control] = []   # 왼쪽 위 호흡·자세·목표 (결과 화면에서는 숨긴다)

# HUD
var _fx: ShaderMaterial
var _msg_box: PanelContainer
var _msg: Label
var _msg_tween: Tween
var _prompt: Label
var _breath_bar: ProgressBar
var _breath_fill: StyleBoxFlat
var _posture: Label
var _sleeve: Panel
var _end_panel: PanelContainer
var _end_title: Label
var _end_body: RichTextLabel
var _end_pages: Array = []
var _end_page := 0
var _end_prev: Button
var _end_next: Button
var _end_page_label: Label


func _ready() -> void:
	randomize()
	Descender.reset()
	# 맵(완강기 부분들)이 먼저 준비되므로, 단계를 처음으로 돌린 뒤 겉모습도 다시 맞춘다
	get_tree().call_group("descender_parts", "_refresh_instant")
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _smoke_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.45)
	env.ambient_light_energy = 0.35
	env.fog_enabled = true
	env.fog_light_color = _smoke_color
	env.fog_density = DEFAULT_DENSITY
	env.fog_sky_affect = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var map := get_node("Map")
	var start: Node3D = map.get_node("Markers/PlayerStart")
	var escape: Area3D = map.get_node("EscapeZone")
	escape.body_entered.connect(_on_escape_entered)

	player = preload("res://scripts/player.gd").new()
	add_child(player)
	player.global_position = start.global_position + Vector3(0, 0.05, 0)
	player.rotation.y = start.global_rotation.y

	_build_hud()
	_intro()


# ================================================================== 진행
func _process(delta: float) -> void:
	_update_smoke(delta)
	if _state == "play":
		_update_breath(delta)
		_update_prompt()
		_update_hints(delta)
		_update_mission()
	elif _state == "installing":
		_update_mission()   # 완강기 설치 동작 중: 호흡은 줄지 않고 목표만 갱신한다
	elif _state == "descending":
		_descent_t += delta
		player.camera.rotation.z = sin(_descent_t * 1.6) * 0.035   # 로프에 매달려 살짝 흔들림
	_update_fx(delta)


func _update_smoke(delta: float) -> void:
	# 지금 서 있는 연기 구역 찾기 (겹치면 작은 구역 우선)
	var head: Vector3 = player.camera.global_position
	var best: Node = null
	for z in get_tree().get_nodes_in_group("smoke_zones"):
		if z.contains(head) and (best == null or z.volume() < best.volume()):
			best = z
	var target_density: float = best.density if best else DEFAULT_DENSITY
	var target_color: Color = best.smoke_color if best else Color(0.13, 0.12, 0.11)
	# 건물 밖(창밖)은 맑은 밤공기. 완강기 하강 중에는 바깥 카메라로 보므로 처음부터 바깥 공기로 본다.
	_outside = (player.global_position.z > 11.4 and player.global_position.x > -13.9) or _state == "descending"
	if _outside:
		target_density = 0.02
		target_color = Color(0.1, 0.12, 0.17)
	# 불의 열기
	_heat = 0.0
	for f in get_tree().get_nodes_in_group("fires"):
		var d: float = player.global_position.distance_to(f.global_position)
		if d < f.heat_radius:
			_heat = maxf(_heat, 1.0 - d / f.heat_radius)
	target_color = target_color.lerp(Color(0.4, 0.17, 0.06), _heat * 0.7)
	_density = lerpf(_density, target_density, clampf(delta * 1.5, 0.0, 1.0))
	_smoke_color = _smoke_color.lerp(target_color, clampf(delta * 1.5, 0.0, 1.0))
	# 연기는 위로 모인다: 자세를 낮추면 덜 가려짐
	var low_t := clampf((player.head_height - 0.85) / (1.6 - 0.85), 0.0, 1.0)   # 0 = 낮춤, 1 = 섬
	env.fog_density = _density * lerpf(0.5, 1.0, low_t)
	env.fog_light_color = _smoke_color
	env.background_color = _smoke_color


func _update_breath(delta: float) -> void:
	var low: bool = player.head_height < 1.2
	var in_smoke := _density > 0.12
	var drain := 0.0
	if in_smoke:
		drain = (_density / 0.6) * (1.0 if low else 3.0) * (0.45 if player.covering else 1.0)
		# 올바른 행동 두 가지(자세 낮추기 + 코와 입 막기)를 함께 하면 호흡이 거의 줄지 않는다
		if low and player.covering:
			drain = (_density / 0.6) * BOTH_ACTIONS_DRAIN
		_t_smoke += delta
		if player.covering:
			_t_smoke_cover += delta
	# 연기가 옅은 곳(계단 등)에서도 호흡이 차오르지 않는다. 한 번 잃은 호흡은 되돌아오지 않는다.
	drain += _heat * 28.0
	breath = clampf(breath - drain * delta, 0.0, 100.0)
	_t_play += delta
	if player.is_moving:
		_t_moving += delta
		if low:
			_t_moving_low += delta

	# 기침
	_cough_timer -= delta
	if in_smoke and not player.covering and _cough_timer <= 0.0:
		Sfx.play("cough", -4.0, randf_range(0.9, 1.1))
		player.shake(0.5)
		_blur_pulse = 0.6
		breath = maxf(0.0, breath - 1.5)
		_cough_timer = randf_range(6.0, 10.0) if low else randf_range(2.5, 5.0)
	elif player.covering:
		_cough_timer = maxf(_cough_timer, 1.5)

	_breath_bar.value = breath
	_breath_fill.bg_color = Color(0.85, 0.2, 0.15).lerp(Color(0.3, 0.75, 0.4), breath / 100.0)
	_posture.text = ("자세: 낮춤" if low else "자세: 서 있음") + ("   ·   코와 입을 막는 중" if player.covering else "")

	if breath <= 0.0:
		_faint()


func _update_prompt() -> void:
	var obj: Object = player.looked_object()
	var t: String = obj.get_prompt() if obj else ""
	# 부품들이 "E  ..."로 쓴 안내를 지금 설정한 상호작용 키로 바꿔 보여 준다
	if t.begins_with("E  "):
		t = Settings.key("interact") + "  " + t.substr(3)
	_prompt.text = t


func _update_hints(delta: float) -> void:
	var low: bool = player.head_height < 1.2
	if not low and _density > 0.2:
		_stand_smoke_time += delta
		if _stand_smoke_time > 3.0:
			_hint("crouch", "연기는 위로 올라간다. 자세를 낮추자!  (%s)" % Settings.key("crouch_toggle"), 4.0)
	if _stand_smoke_time > 9.0:
		_hint("cover", "숨쉬기가 힘들다… 소매로 코와 입을 막자!  (%s 누르고 있기)" % Settings.key("cover"), 4.0)
	if player.global_position.z > 8.3:
		_hint("corridor", "복도도 연기로 가득하다.\n초록색 유도등을 따라가자.", 4.0)
	if player.global_position.x < -15.0:
		_hint("stairs", "비상계단이다. 1층 출구까지 내려가자!", 3.5)
	if _heat > 0.05:
		_hint("fire", "불이다! 너무 뜨겁다. 이쪽으로는 갈 수 없다.", 3.5)
	for d in get_tree().get_nodes_in_group("fire_doors"):
		if not d.closed:
			continue
		# 같은 층에서 가까이 갔을 때만 (윗층·아랫층 복도에서 바로 위·아래를 지날 때는 띄우지 않는다)
		var near: Vector3 = player.global_position - d.global_position
		if absf(near.y) < 1.5 and Vector2(near.x, near.z).length() < 4.5:
			_hint("fire_door", "방화문이 닫혀 복도가 막혀 있다.\n불길과 연기가 번지지 않게 막는 문이다. 계단으로 돌아가자.", 4.5)
	if breath < 35.0:
		_hint("low", "숨이 막힌다… 서둘러야 해!", 3.0)


const _STEPS := [
	"4층 복도 창가에서 완강기함을 열어 완강기를 찾는다",
	"완강기를 꺼낸다",
	"창문을 열고, 창문 아래 지지대를 세워 창밖으로 펼친다",
	"펼친 지지대 끝 고리에 완강기를 걸고 잠근다",
	"아래를 확인하고 로프를 창밖으로 던진다",
	"벨트를 입고 가슴 위로 조인다",
	"창틀에 걸터앉아 내려간다",
]


func _update_mission() -> void:
	if not _f1_reached and player.global_position.y < 0.6 and player.global_position.x < -14.2:
		_f1_reached = true
		_show_message("1층이다! 그런데 출구로 내려가는 계단에 불길이 번졌다.\n더는 내려갈 수 없다… 다른 길을 찾아야 한다!", 5.0)
	if not _f1_reached:
		_objective.text = "목표: 1층 출구로 대피한다"
		return
	var step: String = _STEPS[Descender.stage]
	if Descender.stage == 2 and Descender.window_open:
		step = "창문 아래 지지대를 세워 창밖으로 펼친다"
	_objective.text = "목표: 1층 출구가 불길로 막혔다 → 4층 완강기로 탈출\n  · " + step


func _hint(id: String, text: String, dur: float) -> void:
	if _hints.has(id):
		return
	_hints[id] = true
	_show_message(text, dur)


func _update_fx(delta: float) -> void:
	_blur_pulse = maxf(0.0, _blur_pulse - delta * 0.8)
	_flash = maxf(0.0, _flash - delta * 0.6)
	var choke := 1.0 - breath / 100.0
	# 완강기 하강 연출이 시작되면(창밖 맑은 공기) 숨이 차서 흐려진 시야가 천천히 원래대로 돌아온다
	var want_clear := 1.0 if _state in ["descending", "escaped"] else 0.0
	_view_clear = move_toward(_view_clear, want_clear, delta / 1.2)
	var dim := 1.0 - smoothstep(0.0, 1.0, _view_clear)
	_fx.set_shader_parameter("blur", clampf(_density * 0.25 + choke * 0.6 + _blur_pulse, 0.0, 1.0) * dim)
	_fx.set_shader_parameter("vignette", lerpf(0.2, clampf(0.2 + choke * 0.8, 0.0, 1.0), dim))
	_fx.set_shader_parameter("tint", Color(1.0, 0.35, 0.05, maxf(_heat * 0.6, _flash * 0.85) * dim))
	# 소매 (코와 입 막기)
	var target := -150.0 if player.covering else 40.0
	_sleeve.offset_top = lerpf(_sleeve.offset_top, target, clampf(delta * 10.0, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if _state == "play" and event.is_action_pressed("interact") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var obj: Object = player.looked_object()
		if obj:
			_handle_result(obj.interact())
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		if _state in ["escaped", "fainted"]:
			Sfx.stop_all_loops()
			get_tree().reload_current_scene()


func _handle_result(res: Dictionary) -> void:
	if res.is_empty():
		return
	var ev: String = res.get("event", "")
	if ev.begins_with("desc_"):
		_desc_log[ev] = true
		Sfx.play("door" if ev == "desc_window" else "beep", -8.0)
	match ev:
		"descend":
			_start_descent(res.get("window"))
			return
		"backdraft":
			_backdraft(res.get("door"))
			return
		"alarm":
			_ring_alarm()
			return
		"exit_opened":
			Sfx.play("door", -4.0)
		"hot_checked":
			_hot_checked = true
			player.shake(0.3)
			_blur_pulse = 0.4
		"elevator":
			_elevator_tried = true
			Sfx.play("beep", -6.0)
	if res.get("msg", "") != "":
		_show_message(res.msg, 4.0)
	if res.has("anim"):
		_play_install(res.anim, res.get("look", Vector3.INF), res.get("stand", Vector3.INF))


## 완강기 설치 동작: 그동안 조작을 막고, 작업하기 좋은 자리(stand)로 다가가 시선을 작업하는 곳(look)으로 돌린다.
## 동작이 나오는 동안에는 호흡이 줄어들지 않는다. 창가에서 작업하도록 잠시 일어섰다가, 끝나면 원래 자세로 돌아간다.
func _play_install(duration: float, look: Vector3, stand: Vector3) -> void:
	_state = "installing"
	player.controls_enabled = false
	player.covering = false
	_prompt.text = ""
	var was_crouching: bool = player.crouching
	if stand != Vector3.INF:
		player.crouching = false
	var cam_from: Vector3 = player.camera.global_position
	if stand != Vector3.INF:
		cam_from.y = player.global_position.y + preload("res://scripts/player.gd").STAND_H
	if stand != Vector3.INF:
		var dest := Vector3(stand.x, player.global_position.y, stand.z)
		cam_from += dest - player.global_position
		create_tween().tween_property(player, "global_position", dest, 0.35).set_trans(Tween.TRANS_SINE)
	if look != Vector3.INF:
		var to: Vector3 = look - cam_from
		var yaw := atan2(-to.x, -to.z)
		var pitch := atan2(to.y, Vector2(to.x, to.z).length())
		var tw := create_tween().set_parallel(true)
		tw.tween_property(player, "rotation:y", player.rotation.y + angle_difference(player.rotation.y, yaw), 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(player.camera, "rotation:x", clampf(pitch, -1.35, 1.2), 0.35).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(duration).timeout
	if _state == "installing":
		_state = "play"
		player.controls_enabled = true
		player.crouching = was_crouching


## 뜨거운 문을 억지로 열었을 때: 산소가 모자라던 방에 공기가 들어가 불길이 폭발하듯 쏟아져 나온다.
func _backdraft(door: StaticBody3D) -> void:
	_backdraft_hit = true
	_hot_checked = true
	var fx: Node3D = preload("res://parts/backdraft.gd").new()
	door.get_parent().add_child(fx)
	fx.global_transform = door.global_transform
	# 방 안에서 크게 번진 불이 그대로 남는다 (가까이 가면 뜨겁다).
	# 문 뒤에 공간이 있으면 방 안에, 문 뒤가 바로 벽이면(모형이 없는 곳) 문간에 둔다.
	var fire: Node3D = preload("res://parts/fire_source.gd").new()
	fire.fire_size = 1.1
	fire.heat_radius = 2.2
	door.get_parent().add_child(fire)
	var inside := PhysicsRayQueryParameters3D.create(door.to_global(Vector3(0, 1.0, 0.3)), door.to_global(Vector3(0, 1.0, -1.2)))
	inside.exclude = [door.get_rid(), player.get_rid()]
	var room := get_world_3d().direct_space_state.intersect_ray(inside).is_empty()
	fire.global_position = door.to_global(Vector3(0, 0, -1.0 if room else 0.3))
	Sfx.play("whoosh", 2.0)
	player.shake(1.6)
	_blur_pulse = 1.0
	_flash = 1.0
	breath = maxf(breath - 55.0, 0.0)
	# 불길에 밀려 문에서 떨어진다: 문 앞 방향으로, 벽에 닿기 전까지 최대 1.5m
	player.controls_enabled = false
	player.frozen = true
	player.covering = false
	var away: Vector3 = door.global_basis.z
	away.y = 0.0
	away = away.normalized()
	var from: Vector3 = player.global_position + Vector3(0, 0.6, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + away * 2.0)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var dist := 1.5
	if not hit.is_empty():
		dist = clampf(from.distance_to(hit["position"]) - 0.4, 0.0, 1.5)
	var tw := create_tween()
	tw.tween_property(player, "global_position", player.global_position + away * dist, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(player.camera, "rotation:x", 0.35, 0.2)
	tw.tween_property(player.camera, "rotation:x", -0.05, 0.6).set_trans(Tween.TRANS_SINE)
	_show_message("펑!! 문을 여는 순간 불길이 확 덮쳤다! (백드래프트)\n산소가 모자라던 방에 공기가 들어가자 불이 폭발하듯 번졌다.\n뜨거운 문은 절대 열면 안 된다!", 5.5)
	await get_tree().create_timer(1.3).timeout
	player.frozen = false
	if _state == "play":
		player.controls_enabled = true


func _ring_alarm() -> void:
	if _alarm_on:
		_show_message("이미 비상벨이 울리고 있다.", 2.0)
		return
	_alarm_on = true
	Sfx.start_loop("alarm", -12.0)
	for a in get_tree().get_nodes_in_group("alarm_buttons"):
		a.set_lamp(true)
	_show_message("\"불이야!\" 비상벨을 눌러 건물 전체에 화재를 알렸다.", 3.5)


# ================================================================== 연출
func _intro() -> void:
	_state = "intro"
	player.controls_enabled = false
	player.camera.rotation.x = -1.0     # 책상에 엎드린 자세
	_fx.set_shader_parameter("fade", 1.0)
	_fx.set_shader_parameter("lid", 1.0)
	for a in get_tree().get_nodes_in_group("alarm_buttons"):
		a.set_lamp(false)
	await get_tree().create_timer(1.0).timeout
	_show_message("……", 1.5)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _fx.set_shader_parameter("fade", v), 1.0, 0.0, 1.2)
	tw.tween_method(_set_lid, 1.0, 0.55, 0.6)
	tw.tween_method(_set_lid, 0.55, 1.0, 0.3)
	tw.tween_method(_set_lid, 1.0, 0.35, 0.7)
	tw.tween_method(_set_lid, 0.35, 0.8, 0.3)
	tw.tween_method(_set_lid, 0.8, 0.0, 0.9)
	var tw2 := create_tween()
	tw2.tween_interval(1.5)
	tw2.tween_property(player.camera, "rotation:x", -0.12, 2.8).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Sfx.play("cough", -3.0)
	player.shake(0.5)
	_show_message("콜록콜록… 이게 무슨 냄새지?\n연기…! 불이 났다!", 3.5)
	await get_tree().create_timer(3.5).timeout
	_state = "play"
	player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_message("여기는 3층 교실이다.\n교실을 빠져나가 1층 출구로 대피해야 한다!", 3.5)


func _set_lid(v: float) -> void:
	_fx.set_shader_parameter("lid", v)


## 완강기로 창밖으로 내려가는 연출: 창틀로 → 몸을 내밂 → 일정한 속도로 하강 → 착지
func _start_descent(win: Node3D) -> void:
	_state = "descending"
	_descent_t = 0.0
	player.controls_enabled = false
	player.frozen = true
	# 내려가는 동안에는 두 손이 로프와 벽을 짚어야 하므로 코와 입을 막던 손을 뗀다.
	# (frozen이면 플레이어가 covering을 다시 계산하지 않아 막은 상태가 그대로 남았다)
	player.covering = false
	_prompt.text = ""
	_objective.text = ""
	var wp: Vector3 = win.global_position   # 창문 안쪽 벽면, 바닥 높이
	var ground_y := -1.85
	_show_message("창틀에 걸터앉아 몸을 밖으로 내민다…\n두 손으로 로프를 잡지 말고, 벽을 발로 밀며 내려가자.", 4.8)
	# 건물 밖 3인칭 카메라로 바꿔, 아래의 트윈으로 움직이는 플레이어 위치에 사람 모형을 보여 준다
	_descent_view = preload("res://scripts/descent_view.gd").new()
	add_child(_descent_view)
	_descent_view.begin(player, win)
	var tw := create_tween()
	# 걸어오는 시간과 창틀을 넘는 시간은 3인칭 연출(descent_view.gd)의 동작 길이에 맞춘다
	var t_in: float = _descent_view.APPROACH_TIME
	var t_out: float = _descent_view.EXIT_TIME
	tw.tween_property(player, "global_position", Vector3(wp.x, wp.y, wp.z - 0.35), t_in).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(player, "rotation:y", player.rotation.y + angle_difference(player.rotation.y, PI), t_in)
	tw.parallel().tween_property(player.camera, "rotation:x", -0.3, t_in)
	tw.tween_property(player, "global_position", Vector3(wp.x, wp.y, wp.z + 0.9), t_out).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: _show_message("로프가 풀리며 천천히 내려간다.\n속도는 일정하다. 침착하게…", 4.0))
	tw.tween_property(player, "global_position:y", ground_y + 0.05, 12.0)
	tw.parallel().tween_property(player, "global_position:z", wp.z + 1.4, 12.0)
	tw.parallel().tween_property(player.camera, "rotation:x", -0.55, 6.0)
	tw.tween_callback(_finish_descent)


func _finish_descent() -> void:
	player.camera.rotation.z = 0.0
	player.camera.rotation.x = -0.1
	if _descent_view:
		_descent_view.land()
	_show_message("무사히 지상에 도착했다! 벨트를 풀고 건물에서 멀리 떨어지자.", 3.0)
	await get_tree().create_timer(1.5).timeout
	_state = "play"
	_on_escape_entered(player)


func _on_escape_entered(body: Node) -> void:
	if body != player or _state != "play":
		return
	_state = "escaped"
	player.controls_enabled = false
	_show_message("", 0.0)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _fx.set_shader_parameter("fade", v), 0.0, 0.85, 1.5)
	await tw.finished
	_show_end(true)


func _faint() -> void:
	if _state != "play":
		return
	_state = "fainted"
	player.controls_enabled = false
	_show_message("", 0.0)
	var tw := create_tween()
	tw.tween_method(_set_lid, 0.0, 1.0, 2.5)
	tw.parallel().tween_property(player.camera, "rotation:z", 0.5, 2.5)
	await tw.finished
	_show_end(false)


func _show_end(success: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_prompt.text = ""
	# 결과 창 뒤로 왼쪽 위 호흡·목표 글자가 겹쳐 보이지 않게 숨긴다
	for c in _hud_status:
		c.visible = false
	var low_pct := int(100.0 * _t_moving_low / maxf(_t_moving, 0.01))
	var cover_pct := int(100.0 * _t_smoke_cover / maxf(_t_smoke, 0.01))
	var ok := "[color=#3a9a5b]✔[/color]"
	var no := "[color=#c0392b]✘[/color]"
	var t := ""
	if success:
		_end_title.text = "대피 성공!"
		t += "4층 완강기를 타고 창문을 통해 건물 밖으로 대피했습니다.\n"
		t += "걸린 시간 %d초   ·   남은 호흡 %d%%\n\n" % [int(_t_play), int(breath)]
	else:
		_end_title.text = "의식을 잃었습니다"
		t += "연기를 너무 많이 마셨습니다.\n"
		if _backdraft_hit:
			t += "뜨거운 문을 연 순간 쏟아져 나온 불길과 열기가 숨을 앗아 갔습니다.\n"
		t += "화재 사망자의 상당수는 불길이 아니라 연기 때문에 목숨을 잃습니다.\n\n"
	t += "[b]이번 대피 돌아보기[/b]\n"
	t += "%s 비상벨을 눌러 화재를 알렸다\n" % (ok if _alarm_on else no)
	t += "%s 자세를 낮춰 이동했다 (%d%%)\n" % [ok if low_pct >= 60 else no, low_pct]
	t += "%s 코와 입을 막았다 (%d%%)\n" % [ok if cover_pct >= 50 else no, cover_pct]
	# 의식을 잃은 경우에는 엘리베이터 앞까지 가지 않았을 수도 있으니, 실제로 눌러 본 경우에만 적는다
	if success or _elevator_tried:
		t += "%s 엘리베이터를 타려 하지 않았다\n" % (no if _elevator_tried else ok)
	if _backdraft_hit:
		t += "%s 뜨거운 문을 열어 불길이 덮쳤다 (백드래프트)\n" % no
	elif _hot_checked:
		t += "%s 뜨거운 문을 열지 않고 다른 길을 찾았다\n" % ok
	t += "%s 1층까지 내려가 출구 상황을 확인했다\n" % (ok if _f1_reached else no)
	t += "%s 지지대를 펼쳐 완강기를 고정하고 로프를 내린 뒤 벨트를 입고 내려왔다\n" % (ok if (_desc_log.has("desc_arm") and _desc_log.has("desc_hook") and _desc_log.has("desc_rope") and _desc_log.has("desc_belt") and success) else no)
	_end_pages = [t, ""]
	t = "[b]실제 화재가 났을 때[/b]\n\n"
	t += "1. \"불이야!\" 크게 외치고 비상벨(발신기)을 누릅니다.\n"
	t += "2. 젖은 수건이나 옷소매로 코와 입을 막고, 자세를 낮춰 이동합니다.\n"
	t += "3. 초록색 유도등을 따라 계단으로 대피합니다. 엘리베이터는 타지 않습니다.\n"
	t += "4. 문을 열기 전 손등으로 손잡이를 만져 보고, 뜨거우면 열지 않습니다.\n    닫힌 방에 공기가 들어가면 불길이 폭발하듯 덮칩니다(백드래프트).\n"
	t += "5. 계단이 불길이나 연기로 막혔다면 창가의 완강기(피난사다리)를 씁니다.\n"
	t += "6. 밖으로 대피한 뒤 119에 신고합니다.\n\n"
	_end_pages[1] = t
	_set_end_page(0)
	_end_panel.visible = true


## 엔딩 화면은 두 장: 1) 이번 대피 돌아보기  2) 실제 화재가 났을 때
func _set_end_page(i: int) -> void:
	_end_page = clampi(i, 0, _end_pages.size() - 1)
	_end_body.text = _end_pages[_end_page]
	_end_page_label.text = "%d / %d" % [_end_page + 1, _end_pages.size()]
	_end_prev.disabled = _end_page == 0
	_end_next.disabled = _end_page == _end_pages.size() - 1


# ================================================================== HUD
## 시각장애 보행 체험과 같은 글꼴(Pretendard). 없는 글자는 시스템 한글 글꼴로 채운다.
func _korean_font() -> Font:
	return UiTheme.font()


func _build_hud() -> void:
	var font := _korean_font()
	var theme := Theme.new()
	theme.default_font = font

	# 화면 효과 (흐림 / 비네트 / 열기 / 눈꺼풀)
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 0
	add_child(fx_layer)
	var fx_rect := ColorRect.new()
	fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx = ShaderMaterial.new()
	_fx.shader = preload("res://shaders/screen_fx.gdshader")
	fx_rect.material = _fx
	fx_layer.add_child(fx_rect)
	fx_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 소매 (코와 입 막기) — 화면 아래에서 올라옴
	_sleeve = Panel.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(0.16, 0.17, 0.22)
	ss.set_corner_radius_all(160)
	_sleeve.add_theme_stylebox_override("panel", ss)
	_sleeve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_sleeve)
	_sleeve.anchor_left = 0.18
	_sleeve.anchor_right = 0.82
	_sleeve.anchor_top = 1.0
	_sleeve.anchor_bottom = 1.0
	_sleeve.offset_top = 40.0
	_sleeve.offset_bottom = 260.0

	# 점 조준선
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.35)
	dot.size = Vector2(4, 4)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dot)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position -= Vector2(2, 2)

	# 호흡 게이지
	var bl := _label(root, 18, Color(1, 1, 1, 0.85))
	bl.text = "호흡"
	bl.position = Vector2(24, 17)
	_breath_bar = ProgressBar.new()
	_breath_bar.show_percentage = false
	_breath_bar.max_value = 100.0
	_breath_bar.value = 100.0
	_breath_bar.position = Vector2(80, 22)
	_breath_bar.size = Vector2(276, 18)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.set_corner_radius_all(4)
	_breath_fill = StyleBoxFlat.new()
	_breath_fill.bg_color = Color(0.3, 0.75, 0.4)
	_breath_fill.set_corner_radius_all(4)
	_breath_bar.add_theme_stylebox_override("background", bg)
	_breath_bar.add_theme_stylebox_override("fill", _breath_fill)
	_breath_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_breath_bar)
	_posture = _label(root, 16, Color(1, 1, 1, 0.65))
	_posture.position = Vector2(24, 50)
	_objective = _label(root, 18, Color(1, 0.95, 0.6, 0.95))
	_objective.position = Vector2(24, 80)
	_objective.add_theme_color_override("font_outline_color", Color.BLACK)
	_objective.add_theme_constant_override("outline_size", 4)
	_objective.text = "목표: 1층 출구로 대피한다"
	_hud_status = [bl, _breath_bar, _posture, _objective]

	# 상호작용 안내
	_prompt = _label(root, 23, Color(1, 1, 1, 0.95))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_top = -120
	_prompt.offset_bottom = -90
	_prompt.offset_left = -300
	_prompt.offset_right = 300
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 6)

	var help := _label(root, 15, Color(1, 1, 1, 0.5))
	help.text = "W A S D 이동  ·  마우스 시선  ·  C 자세 낮추기  ·  F / 우클릭(누르고 있기) 코와 입 막기  ·  E / 좌클릭 상호작용  ·  Esc 마우스 해제"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.offset_top = -32
	help.offset_bottom = -10

	# 안내 문구 (위쪽 가운데)
	var top := CenterContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 70
	top.offset_bottom = 200
	_msg_box = PanelContainer.new()
	var mb := StyleBoxFlat.new()
	mb.bg_color = Color(0, 0, 0, 0.55)
	mb.set_corner_radius_all(6)
	mb.content_margin_left = 26
	mb.content_margin_right = 26
	mb.content_margin_top = 14
	mb.content_margin_bottom = 14
	_msg_box.add_theme_stylebox_override("panel", mb)
	_msg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_msg_box)
	_msg = _label(_msg_box, 25, Color.WHITE)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_box.visible = false

	# 엔딩
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_panel = PanelContainer.new()
	var eb := StyleBoxFlat.new()
	eb.bg_color = Color(0.97, 0.96, 0.93, 0.97)
	eb.set_corner_radius_all(8)
	eb.set_content_margin_all(32)
	_end_panel.add_theme_stylebox_override("panel", eb)
	cc.add_child(_end_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_end_panel.add_child(vb)
	_end_title = _label(vb, 40, Color(0.12, 0.12, 0.12))
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body = RichTextLabel.new()
	_end_body.bbcode_enabled = true
	_end_body.fit_content = true
	_end_body.custom_minimum_size = Vector2(860, 420)
	_end_body.add_theme_font_size_override("normal_font_size", 22)
	_end_body.add_theme_font_size_override("bold_font_size", 24)
	_end_body.add_theme_color_override("default_color", Color(0.08, 0.08, 0.08))
	_end_body.add_theme_constant_override("line_separation", 9)
	_end_body.add_theme_font_override("normal_font", font)
	_end_body.add_theme_font_override("bold_font", UiTheme.bold_font())
	vb.add_child(_end_body)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 16)
	vb.add_child(nav)
	_end_prev = Button.new()
	_end_prev.text = "◀ 이전"
	_end_prev.custom_minimum_size = Vector2(130, 48)
	_end_prev.add_theme_font_size_override("font_size", 18)
	_end_prev.pressed.connect(func() -> void: _set_end_page(_end_page - 1))
	nav.add_child(_end_prev)
	_end_page_label = _label(nav, 19, Color(0.3, 0.3, 0.3))
	_end_next = Button.new()
	_end_next.text = "다음 ▶"
	_end_next.custom_minimum_size = Vector2(130, 48)
	_end_next.add_theme_font_size_override("font_size", 18)
	_end_next.pressed.connect(func() -> void: _set_end_page(_end_page + 1))
	nav.add_child(_end_next)
	var again := _label(vb, 18, Color(0.45, 0.45, 0.45))
	again.text = "[R] 다시 하기"
	again.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_panel.visible = false


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## duration 초 뒤 사라짐 (0 이면 즉시 숨김)
func _show_message(text: String, duration: float) -> void:
	if _msg_tween:
		_msg_tween.kill()
	_msg.text = text
	_msg_box.visible = text != ""
	_msg_box.modulate.a = 1.0
	if duration > 0.0 and text != "":
		_msg_tween = create_tween()
		_msg_tween.tween_interval(duration)
		_msg_tween.tween_property(_msg_box, "modulate:a", 0.0, 0.6)
		_msg_tween.tween_callback(func() -> void: _msg_box.visible = false)
