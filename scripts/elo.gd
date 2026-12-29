class_name Elo
extends MeshInstance3D
## Feixe entre o Rebite e o aliado que ele está protegendo.

var guarda: Jogador
var aliado: Jogador
var restante := 4.0

var _mat := StandardMaterial3D.new()


func _ready() -> void:
	top_level = true
	var malha := CylinderMesh.new()
	malha.top_radius = 0.045
	malha.bottom_radius = 0.045
	malha.height = 1.0
	malha.radial_segments = 8
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malha.material = _mat
	mesh = malha
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	restante -= delta
	if restante <= 0.0 or not is_instance_valid(guarda) or not is_instance_valid(aliado) \
			or not guarda.is_inside_tree() or not aliado.is_inside_tree() or guarda.morto or aliado.morto:
		queue_free()
		return
	var a := guarda.global_position + Vector3.UP * 0.9
	var b := aliado.global_position + Vector3.UP * 0.9
	var longe := a.distance_to(b)
	_mat.albedo_color = Color(0.62, 1.0, 0.35, 0.5 + 0.25 * sin(restante * 14.0))
	if longe > 0.05:
		global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a) / longe)).scaled_local(Vector3(1, longe, 1)), (a + b) / 2.0)
