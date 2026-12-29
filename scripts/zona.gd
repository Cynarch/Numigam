class_name Zona
extends Node3D
## Círculo de poder no chão (Ritual do Pryzma e campo leve do Sillus). Só o visual.

var raio := 5.0
var tempo := 6.0
var cor := Color.WHITE
var cristais := false
var _idade := 0.0
var _pecas: Array[MeshInstance3D] = []
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = Efeitos.brilho(Color(cor, 0.22))
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var disco := CylinderMesh.new()
	disco.top_radius = raio
	disco.bottom_radius = raio
	disco.height = 0.04
	disco.material = _mat
	_por(disco, Vector3.UP * 0.05)
	var anel := TorusMesh.new()
	anel.inner_radius = raio - 0.12
	anel.outer_radius = raio
	anel.material = Efeitos.brilho(Color(cor, 0.95))
	_por(anel, Vector3.UP * 0.08)
	var forma: PrimitiveMesh
	if cristais:
		var c := CylinderMesh.new()  # cristal de seis lados com duas pontas
		c.top_radius = 0.0
		c.bottom_radius = 0.22
		c.height = 1.1
		c.radial_segments = 6
		forma = c
	else:
		var b := SphereMesh.new()
		b.radius = 0.13
		b.height = 0.26
		forma = b
	forma.material = Efeitos.brilho(Color(cor.lightened(0.25), 0.9))
	for i in 13 if cristais else 16:
		_pecas.append(_por(forma, Vector3.ZERO))
	scale = Vector3(0.1, 1, 0.1)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _por(malha: Mesh, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _physics_process(delta: float) -> void:
	_idade += delta
	if _idade > tempo:
		Efeitos.onda_no_chao(get_parent(), global_position, raio, cor)
		queue_free()
		return
	_mat.albedo_color.a = 0.2 + 0.08 * sin(_idade * 5.0)
	for i in _pecas.size():
		if cristais:
			var ang := i * TAU / 12.0 + _idade * 0.5
			_pecas[i].position = Vector3(cos(ang) * raio, 1.2 + 0.25 * sin(_idade * 2.0 + i), sin(ang) * raio)
			if i == 12:  # o maior flutua no centro
				_pecas[i].position = Vector3.UP * (3.4 + 0.2 * sin(_idade * 2.0))
				_pecas[i].scale = Vector3.ONE * 2.0
			_pecas[i].rotation.y = _idade * 2.0
		else:
			var longe := raio * sqrt(fmod(i * 0.618, 1.0)) * 0.95
			var sobe := fmod(_idade * 1.3 + i * 0.47, 3.2)
			_pecas[i].position = Vector3(cos(i * 2.4) * longe, sobe, sin(i * 2.4) * longe)
			_pecas[i].scale = Vector3.ONE * (1.0 - sobe / 3.4)
