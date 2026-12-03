extends Node
## 시각장애인용 음성 모드 (접근성).
## - 어디서든 F1로 켜고 끈다. 설정 > 소리에도 있다.
## - 켜져 있으면 키보드 포커스가 옮겨 간 메뉴 항목(버튼, 켜기/끄기, 슬라이더, 탭)을 읽는다.
## - 화면에 포커스를 받은 항목이 없으면 첫 버튼에 포커스를 준다. 그래서 마우스 없이
##   화살표·Tab·Enter만으로 메뉴를 고를 수 있다.
## - 게임 속 안내 문구는 각 체험이 say()로 넘긴다.
## - 스크린리더(NVDA, 내레이터, VoiceOver 등)가 켜져 있으면 Godot 4.5+가 AccessKit으로
##   포커스된 메뉴 항목을 스크린리더에 직접 넘긴다. 이때 우리도 읽으면 두 목소리가 겹치므로
##   메뉴 항목 읽기는 스크린리더에 맡기고, 게임 속 안내(스크린리더가 모르는 말)만 읽는다.
##   우리가 만든 설명(a11y 메타)은 accessibility_name으로도 넘겨 스크린리더도 같은 말을 읽게 한다.

signal toggled(on: bool)

var _clock := 0.0
var _auto_focus := false     # 자동으로 포커스를 줄 때는 지금 읽는 말을 끊지 않는다
var _last_text := ""
var _last_time := -100.0
var _range_clock := {}       # 슬라이더 값을 너무 자주 읽지 않게
var _queue_until := 0.0      # 이 시각 전까지는 포커스 안내를 앞의 말 뒤에 잇는다
var _sr_state := 0           # 스크린리더: 1 켜짐, 0 꺼짐, -1 알 수 없음
var _sr_clock := 100.0
var history: Array[String] = []   # 최근 안내 (다시 듣기용)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_on_focus)
	get_tree().node_added.connect(_on_node_added)


func enabled() -> bool:
	return bool(Settings.get_value("voice_mode"))


## 스크린리더가 켜져 있는지 (Godot 4.5+, AccessKit). 운영체제가 알려 주지 않으면 false.
func screen_reader_on() -> bool:
	return _sr_state == 1


func _poll_screen_reader(delta: float) -> void:
	_sr_clock += delta
	if _sr_clock < 2.0:
		return
	_sr_clock = 0.0
	var st := DisplayServer.accessibility_screen_reader_active()
	if st != _sr_state:
		_sr_state = st


## 안내를 기록해 둔다 (다시 듣기). 같은 말이 바로 이어지면 한 번만.
func remember(text: String) -> void:
	var t := text.strip_edges()
	if t == "" or (not history.is_empty() and history[-1] == t):
		return
	history.append(t)
	if history.size() > 8:
		history.pop_front()


## 방금 읽은 말이라도 다시 읽는다 (다시 듣기 키)
func say_again(text: String) -> void:
	_last_text = ""
	say(text, true)


## 음성 모드에서 보는 사람용 문구를 듣는 사람용으로 바꾼다 (자막은 그대로 둔다)
const LISTENER_TEXT := [
	["마우스나 ←/→ 키로", "←/→ 키로"],
	["마우스 몸 돌리기/숙이기 · ", ""],
	["실제 감각의 재현이 아닌 허구적 시각화입니다.", "실제 감각을 그대로 재현한 것은 아닙니다."],
	["이 작품의 윤곽선은 허구적 시각화이며", "이 작품의 소리와 연출은 허구이며"],
	["음성 모드: 화면의 안내를 모두 읽어 준다.", "음성 모드: 안내를 모두 읽어 준다."],
	["발밑의 노란 점자블록", "발밑의 점자블록"],
	["일시정지 화면에서", "일시정지 메뉴에서"],
	["바라보는 곳", "몸이 향한 곳"],
	["가까운 벽에서 돌아오는 희미한 울림뿐", "주변에서 들리는 소리뿐"],
	["같은 길, 보이는 화면", "같은 길, 함께 보는 사람을 위한 화면"],
	["이번에는 실제 거리 모습을 켜고 끌 수 있다.", "이번에는 옆에서 함께 보는 사람에게 실제 거리 모습을 화면으로 보여 줄 수 있다. 소리와 조작은 처음과 같다."],
	["화면을 켜면 지팡이로 짚었던 것들이 실제로 어떤 모습이었는지 보인다.", "화면을 켜면 지팡이로 짚었던 것들의 실제 모습이 화면에 나타난다."],
	["화면을 끄면 처음처럼 지팡이 끝과 희미한 울림만 남는다. 둘을 번갈아 비교해 보자.", "화면을 끄면 처음 화면으로 돌아간다."],
	["화면 보기 — 지금까지 지팡이로 더듬던 길의 실제 모습이다.", "화면 보기를 켰다. 함께 보는 사람에게 실제 거리 모습이 보인다."],
	["화면 끄기 — 다시 지팡이 끝과 희미한 울림만 남는다.", "화면 보기를 껐다."],
]


func for_listener(text: String) -> String:
	var t := text
	for pair in LISTENER_TEXT:
		t = t.replace(pair[0], pair[1])
	return t


## 음성 모드일 때 읽는다. force면 음성 모드가 꺼져 있어도 읽는다 (켜는 방법 안내 등).
## interrupt가 false면 지금 읽는 말이 끝난 뒤에 읽는다.
func say(text: String, interrupt := true, force := false) -> void:
	if not (enabled() or force):
		return
	var line := clean(text)
	if line == "":
		return
	# 같은 말을 짧은 시간에 되풀이하지 않는다
	var now := Time.get_ticks_msec() / 1000.0
	if line == _last_text and now - _last_time < 4.0:
		return
	_last_text = line
	_last_time = now
	Settings.speak_raw(line, interrupt)


func is_speaking() -> bool:
	return Settings.tts_voice != "" and DisplayServer.tts_is_speaking()


## 화면이 바뀔 때의 안내. 바로 뒤에 포커스가 옮겨 가도 이 말을 끊지 않고 이어서 읽는다.
func announce(text: String, force := false) -> void:
	say(text, true, force)
	_queue_until = Time.get_ticks_msec() / 1000.0 + 1.2


## 화면용 기호와 줄바꿈을 읽기 좋게 바꾼다
func clean(text: String) -> String:
	var t := text
	for pair in [["\n", " "], ["—", ", "], ["…", ", "], ["·", ", "], ["“", ""], ["”", ""], ["‘", ""], ["’", ""],
			["▲", ""], ["▼", ""], ["◀", ""], ["▶", ""], ["→", ", "], ["%", " 퍼센트"], ["×", ""]]:
		t = t.replace(pair[0], pair[1])
	while t.find("  ") >= 0:
		t = t.replace("  ", " ")
	return t.strip_edges()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		var on := not enabled()
		Settings.set_value("voice_mode", on)
		if on:
			say("시각장애인용 음성 모드를 켰습니다. 메뉴는 위아래 화살표나 탭 키로 옮기고 엔터로 고릅니다. 다시 F1을 누르면 끕니다.", true, true)
		else:
			say("음성 모드를 껐습니다.", true, true)
		toggled.emit(on)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_poll_screen_reader(delta)
	if not enabled():
		return
	_clock += delta
	if _clock < 0.35:
		return
	_clock = 0.0
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused and focused.is_visible_in_tree():
		return
	var first := _top_focusable(get_tree().current_scene)
	if first:
		_auto_focus = true
		first.grab_focus()
		_auto_focus = false


## 맨 위에 그려지는 화면(나중에 붙은 자식)부터 찾아, 그 안에서는 위에서부터 첫 버튼
func _top_focusable(n: Node) -> Control:
	if n == null:
		return null
	var kids := n.get_children()
	kids.reverse()
	for c in kids:
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is CanvasLayer and not (c as CanvasLayer).visible:
			continue
		var found := _first_focusable(c)
		if found:
			return found
	return null


func _first_focusable(n: Node) -> Control:
	for c in n.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is BaseButton and c.is_visible_in_tree() and c.focus_mode != Control.FOCUS_NONE and not c.disabled:
			return c
		var found := _first_focusable(c)
		if found:
			return found
	return null


# ---------------------------------------------------------------- 읽을 말 만들기

func describe(c: Control) -> String:
	if c.has_meta("a11y"):
		return str(c.get_meta("a11y"))
	var name := str(c.get_meta("a11y_name", ""))
	if c is CheckButton or c is CheckBox or (c is BaseButton and c.toggle_mode and c.text == ""):
		return "%s, %s" % [name if name != "" else c.text, "켜짐" if c.button_pressed else "꺼짐"]
	if c is OptionButton:
		return "%s, %s, 고르기" % [name, c.text]
	if c is Button:
		var t: String = c.text if c.text != "" else name
		if c.toggle_mode and c.button_pressed:
			t += ", 선택됨"
		if c.disabled:
			t += ", 사용할 수 없음"
		return t + ", 버튼"
	if c is Range:
		return "%s, %s" % [name, _range_text(c)]
	if c is TabBar:
		return "%s 탭, 좌우 화살표로 바꾸기" % c.get_tab_title(c.current_tab)
	return name


func _range_text(r: Range) -> String:
	if r.has_meta("a11y_fmt"):
		var fmt: Callable = r.get_meta("a11y_fmt")
		return clean(str(fmt.call(r.value)))
	return str(snappedf(r.value, 0.01))


func _on_focus(c: Control) -> void:
	if c == null:
		return
	if c.has_meta("a11y"):
		c.accessibility_name = clean(str(c.get_meta("a11y")))   # 키 바꾸기 등으로 달라졌을 수 있다
	if not enabled() or screen_reader_on():
		return   # 스크린리더가 켜져 있으면 스크린리더가 이미 읽는다
	var queued := _auto_focus or Time.get_ticks_msec() / 1000.0 < _queue_until
	say(describe(c), not queued)


func _on_node_added(n: Node) -> void:
	if n is Control:
		_give_name.call_deferred(n)
	if n is BaseButton and n.toggle_mode:
		n.toggled.connect(func(_on): _speak_change(n))
	elif n is Range and not (n is ScrollBar):
		n.value_changed.connect(func(_v): _speak_change(n))
	elif n is OptionButton:
		n.item_selected.connect(func(_i): _speak_change(n))
	elif n is TabContainer:
		n.tab_changed.connect(func(i): say("%s 탭" % n.get_tab_title(i)))


## 우리가 만든 설명을 스크린리더용 이름으로도 넘긴다
func _give_name(c: Control) -> void:
	if not is_instance_valid(c) or c.accessibility_name != "":
		return
	if c.has_meta("a11y"):
		c.accessibility_name = clean(str(c.get_meta("a11y")))
	elif c.has_meta("a11y_name"):
		c.accessibility_name = clean(str(c.get_meta("a11y_name")))


func _speak_change(c: Control) -> void:
	if not enabled() or screen_reader_on() or not is_instance_valid(c) or not c.has_focus():
		return
	if c is Range:
		var now := Time.get_ticks_msec()
		if now - int(_range_clock.get(c.get_instance_id(), 0)) < 150:
			return
		_range_clock[c.get_instance_id()] = now
		say(_range_text(c))
		return
	say(describe(c))
