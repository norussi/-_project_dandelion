@tool
class_name FireDoor
extends StaticBody3D
## 양개형(쌍여닫이) 방화문. 복도를 가로질러 문틀을 세우고 문짝 두 장을 양쪽 기둥에 단다.
## 평소에는 문짝을 복도 벽 쪽으로 활짝 열어 도어 홀더(자석)에 붙여 두고,
## 닫혀 있으면 복도를 막아 불길과 연기가 번지지 않게 한다.
## 문틀 위쪽은 천장까지 벽(상부 벽)으로 막는다.
## 기준점 = 바닥 가운데. 문은 X축 방향으로 펼쳐지고, 열린 문짝은 -Z 쪽 벽에 붙는다.

## 막는 통로의 폭 (m)
@export_range(1.5, 6.0, 0.05) var width := 2.8:
	set(v):
		width = v
		_rebuild()
## 바닥에서 천장까지 높이 (m)
@export_range(2.4, 4.0, 0.05) var height := 3.0:
	set(v):
		height = v
		_rebuild()
## 닫혀 있는지 (닫히면 지나갈 수 없다)
@export var closed := false:
	set(v):
		closed = v
		_rebuild()

const DOOR_H := 2.2        # 문짝 높이
const JAMB := 0.1          # 문틀 기둥 폭
const DEPTH := 0.2         # 문틀·상부 벽 두께
const LEAF_T := 0.05       # 문짝 두께

var _leaves: Array[Node3D] = []


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		add_to_group("fire_doors")


func get_prompt() -> String:
	return "E  방화문 살펴보기"


func interact() -> Dictionary:
	if closed:
		# 뜨거운 손잡이를 확인한 것이므로 다른 뜨거운 문과 같이 처리한다 (결과 화면 ‘뜨거운 문을 열지 않고 다른 길을 찾았다’)
		return {"msg": "방화문이 닫혀 복도를 막고 있다.\n손등을 손잡이에 대 보니 뜨겁다. 건너편에 불길이 번졌다. 이쪽으로는 갈 수 없다.", "event": "hot_checked"}
	return {"msg": "평소에 열어 두는 방화문이다.\n화재 때 닫히면 불길과 연기가 번지는 것을 막는다.", "event": "fire_door"}


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		if c.has_meta("_gen"):
			remove_child(c)
			c.free()
	_leaves.clear()
	var metal := preload("res://materials/metal.tres")
	var wall := preload("res://materials/wall.tres")
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.32, 0.33, 0.35)
	frame_mat.metallic = 0.4
	frame_mat.roughness = 0.5
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.62, 0.6, 0.55)
	leaf_mat.metallic = 0.25
	leaf_mat.roughness = 0.6
	var half := width * 0.5
	var open_w := width - JAMB * 2.0          # 문짝 두 장이 차지하는 폭
	var leaf_w := open_w * 0.5
	# 문틀: 양쪽 기둥과 윗틀
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(sx * (half - JAMB * 0.5), DOOR_H * 0.5, 0), Vector3(JAMB, DOOR_H, DEPTH), frame_mat, self)
	_box(Vector3(0, DOOR_H + 0.05, 0), Vector3(width, 0.1, DEPTH), frame_mat, self)
	# 문틀 위 천장까지 막는 상부 벽
	var top_h := height - DOOR_H - 0.1
	if top_h > 0.01:
		_box(Vector3(0, DOOR_H + 0.1 + top_h * 0.5, 0), Vector3(width, top_h, DEPTH), wall, self)
	# 상부 벽 앞뒤 표지
	for side: float in [1.0, -1.0]:
		var basis := Basis.IDENTITY if side > 0 else Basis(Vector3.UP, PI)
		_label("방화문", basis, Vector3(0, DOOR_H + 0.1 + top_h * 0.55, (DEPTH * 0.5 + 0.005) * side), 60, Color(0.82, 0.08, 0.05), self)
		_label("화재 시 닫혀 불길과 연기를 막습니다", basis, Vector3(0, DOOR_H + 0.1 + top_h * 0.25, (DEPTH * 0.5 + 0.005) * side), 20, Color(0.15, 0.15, 0.15), self)
	# 문짝 두 장: 왼쪽은 -X 기둥, 오른쪽은 +X 기둥에 경첩을 단다
	for sx: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(sx * (half - JAMB), 0, 0)
		_add(hinge, self)
		_leaves.append(hinge)
		var cx := -sx * leaf_w * 0.5                      # 경첩에서 문짝 가운데까지
		_box(Vector3(cx, DOOR_H * 0.5, 0), Vector3(leaf_w - 0.01, DOOR_H - 0.02, LEAF_T), leaf_mat, hinge)
		# 작은 유리창 (방화유리)
		_box(Vector3(cx, 1.55, 0), Vector3(0.22, 0.5, LEAF_T + 0.004), preload("res://materials/glass.tres"), hinge)
		# 손잡이 (가운데 쪽 끝, 앞뒤 양쪽)
		for side: float in [1.0, -1.0]:
			_box(Vector3(-sx * (leaf_w - 0.1), 1.0, (LEAF_T * 0.5 + 0.03) * side), Vector3(0.04, 0.3, 0.03), metal, hinge)
			var basis := Basis.IDENTITY if side > 0 else Basis(Vector3.UP, PI)
			_label("방화문", basis, Vector3(cx, 1.15, (LEAF_T * 0.5 + 0.004) * side), 26, Color(0.82, 0.08, 0.05), hinge)
		# 열려 있을 때 문짝을 붙잡는 벽의 도어 홀더 (자석)
		if not closed:
			var tip := Vector3(sx * (half - JAMB) + 0.0, 1.0, -(leaf_w - 0.05))
			_box(Vector3(sx * (half - 0.03), tip.y, tip.z), Vector3(0.06, 0.08, 0.08), metal, self)
		# 열린 문짝은 -Z 쪽 벽에 붙도록 90도 돌린다
		hinge.rotation.y = 0.0 if closed else deg_to_rad(90.0 * -sx)
	# 충돌: 닫혀 있으면 통로 전체, 열려 있으면 벽에 붙은 문짝만
	if closed:
		_shape(Vector3(width, height, DEPTH), Vector3(0, height * 0.5, 0))
	else:
		for sx: float in [-1.0, 1.0]:
			_shape(Vector3(LEAF_T + 0.04, DOOR_H, leaf_w), Vector3(sx * (half - JAMB - LEAF_T * 0.5), DOOR_H * 0.5, -leaf_w * 0.5))
	# 위쪽 상부 벽은 늘 막혀 있다 (위를 지나 시선 검사가 통과하지 않도록)
	_shape(Vector3(width, height - DOOR_H, DEPTH), Vector3(0, DOOR_H + (height - DOOR_H) * 0.5, 0))
	if not closed:
		for sx: float in [-1.0, 1.0]:
			_shape(Vector3(JAMB, DOOR_H, DEPTH), Vector3(sx * (half - JAMB * 0.5), DOOR_H * 0.5, 0))


func _shape(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	_add(cs, self)


func _box(pos: Vector3, size: Vector3, mat: Material, parent: Node) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_add(mi, parent)


func _label(text: String, basis: Basis, pos: Vector3, size: int, color: Color, parent: Node) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = UiTheme.bold_font()
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	l.transform = Transform3D(basis, pos)
	_add(l, parent)


func _add(n: Node, parent: Node) -> void:
	n.set_meta("_gen", true)
	parent.add_child(n)
