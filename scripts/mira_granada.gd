class_name MiraGranada
extends Node3D
## Prévia da granada: pontos no caminho e um anel onde ela vai explodir.
## Só aparece para quem está mirando.

const AZUL := Color(0.45, 0.88, 1.0, 0.85)
const LARANJA := Color(1.0, 0.6, 0.24, 0.95)

var _pontos: MultiMeshInstance3D
var _anel: MeshInstance3D
var _mat := StandardMaterial3D.new()


func _ready() -> void:
	top_level = true
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = AZUL
	var bola := SphereMesh.new()
	bola.radius = 0.05
	bola.height = 0.1
	bola.radial_segments = 8
	bola.rings = 4
	bola.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bola
	mm.instance_count = 240
	_pontos = MultiMeshInstance3D.new()
	_pontos.multimesh = mm
	_pontos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pontos)
	var rosca := TorusMesh.new()
	rosca.inner_radius = Granada.RAIO - 0.07
	rosca.outer_radius = Granada.RAIO
	rosca.rings = 48
	rosca.ring_segments = 6
	rosca.material = _mat
	_anel = MeshInstance3D.new()
	_anel.mesh = rosca
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_anel)
	visible = false


func mostrar(origem: Vector3, vel: Vector3, ignorar: Array[RID]) -> void:
	global_transform = Transform3D.IDENTITY
	visible = true
	var espaco := get_world_3d().direct_space_state
	var mm := _pontos.multimesh
	var pos := origem
	var n := 0
	var p := {}
	for i in roundi(Granada.TEMPO_MAXIMO * 60.0):
		p = Granada.passo(espaco, pos, vel, 1.0 / 60.0, ignorar)
		pos = p.pos
		vel = p.vel
		if p.bateu:
			break
		if i >= 2 and n < mm.instance_count:
			# Menores perto da câmera, para não tampar a visão.
			var tamanho := clampf(pos.distance_to(origem) * 0.12, 0.15, 1.0)
			mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * tamanho), pos))
			n += 1
	mm.visible_instance_count = n
	_anel.visible = p.bateu
	_mat.albedo_color = AZUL
	if p.bateu:
		# O anel fica sempre deitado, no chão abaixo do ponto da explosão.
		var consulta := PhysicsRayQueryParameters3D.create(pos, pos + Vector3.DOWN * Granada.RAIO)
		consulta.exclude = ignorar.duplicate()
		if p.alvo is CollisionObject3D:
			consulta.exclude += [p.alvo.get_rid()]
		var chao := espaco.intersect_ray(consulta)
		_anel.global_position = chao.position + Vector3.UP * 0.05 if not chao.is_empty() else pos
		if p.alvo.has_method("receber_dano"):
			_mat.albedo_color = LARANJA  # vai acertar alguém em cheio
