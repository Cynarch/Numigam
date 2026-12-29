class_name MarcasEletricas
extends Node3D
## Raios girando em cima de quem foi marcado por Esfaki Ador (de 1 a 3).

const COR := Color("7fe3ff")
const COR_CHEIA := Color("ffe066")  # 3 marcas: hora de usar a arrancada

var _raios: Array[MeshInstance3D] = []
var _mat := StandardMaterial3D.new()


static func mostrar(alvo: Node3D, n: int) -> void:
	var m := alvo.get_node_or_null("MarcasEletricas") as MarcasEletricas
	if m == null:
		if n == 0:
			return
		m = MarcasEletricas.new()
		m.name = "MarcasEletricas"
		alvo.add_child(m)
	m.visible = n > 0
	m._mat.albedo_color = COR_CHEIA if n >= Jogo.MARCAS_MAXIMAS else COR
	for i in m._raios.size():
		m._raios[i].visible = i < n


func _init() -> void:
	position.y = 1.15
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var malha := ImmediateMesh.new()
	malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
	for v: Vector2 in [Vector2(4, 20), Vector2(-11, -3), Vector2(-1, -3), Vector2(-4, -20), Vector2(11, 4), Vector2(1, 4)]:
		malha.surface_add_vertex(Vector3(v.x, v.y, 0) * 0.011)
	malha.surface_end()
	for i in Jogo.MARCAS_MAXIMAS:
		var r := MeshInstance3D.new()
		r.mesh = malha
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ang := i * TAU / Jogo.MARCAS_MAXIMAS
		r.position = Vector3(cos(ang), 0, sin(ang)) * 0.85
		r.rotation.y = -ang + PI / 2.0
		add_child(r)
		_raios.append(r)


func _process(delta: float) -> void:
	rotate_y(delta * 3.0)
