class_name Cupula
extends MeshInstance3D
## Campo de energia transparente. Com `dono`, segue o jogador e some quando a ultimate dele acaba.

var raio := 4.5
var cor := Color("9dff5a")
var dono: Jogador
var _tempo := 0.0


func _ready() -> void:
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	var m := ShaderMaterial.new()
	m.shader = load("res://materiais/cupula.gdshader")
	m.set_shader_parameter("cor", cor)
	malha.material = m
	mesh = malha
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * 0.05
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _process(delta: float) -> void:
	_tempo += delta
	if dono and _tempo > 0.4 and (dono.morto or not dono.rede_ultimate):
		queue_free()
