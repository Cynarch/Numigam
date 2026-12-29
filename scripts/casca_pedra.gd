class_name CascaPedra
extends Node3D
## Pedras girando em volta de quem recebeu a casca do Pebe.


func _ready() -> void:
	var pedra := StandardMaterial3D.new()
	pedra.albedo_color = Color("868b90")
	pedra.roughness = 0.9
	for i in 7:
		var malha := BoxMesh.new()
		malha.size = Vector3(0.34, 0.42, 0.16) * randf_range(0.8, 1.15)
		malha.material = pedra
		var p := MeshInstance3D.new()
		p.mesh = malha
		var ang := i * TAU / 7.0
		p.position = Vector3(cos(ang) * 0.9, 0.55 + 0.45 * (i % 2), sin(ang) * 0.9)
		p.rotation = Vector3(randf_range(-0.3, 0.3), PI / 2.0 - ang, randf_range(-0.3, 0.3))
		add_child(p)
	scale = Vector3.ONE * 0.2
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _process(delta: float) -> void:
	rotate_y(delta * 1.8)
