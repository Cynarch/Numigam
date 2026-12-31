extends Node3D

var emissao := Marker3D.new()

var falanges: Array[int] = []
@onready var ossos := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _ready() -> void:
	for nome in ["Indicador", "Médio", "Anelar", "Mínimo", "Polegar"]:
		for junta in range(1, 4):
			falanges.append(ossos.find_bone(nome + "." + str(junta)))
	var palma := BoneAttachment3D.new()
	ossos.add_child(palma)
	palma.bone_name = "Palma"
	var repouso := ossos.get_bone_global_rest(ossos.find_bone("Palma")).affine_inverse()
	palma.add_child(emissao)
	emissao.position = repouso * Vector3(0, -1.25, -6.1)


func ondular(tempo: float, ativos: int, intensidade: float) -> void:
	for dedo in 5:
		var flexao := 56.0 if dedo < 4 else 24.0
		if dedo < ativos:
			flexao = 14.0 + 10.0 * sin(tempo - dedo * 1.16)
			if ativos == 5:
				flexao += 11.0
		for junta in 3:
			var indice := falanges[dedo * 3 + junta]
			var angulo := -deg_to_rad(flexao * [0.62, 1.0, 0.57][junta])
			var base := ossos.get_bone_rest(indice).basis.get_rotation_quaternion()
			var alvo := base * Quaternion(Vector3.RIGHT, angulo)
			if junta == 0 and ativos < 5 and dedo < ativos:
				alvo *= Quaternion(Vector3.BACK, (1.0 - dedo) * 0.11)
			ossos.set_bone_pose_rotation(indice, ossos.get_bone_pose_rotation(indice).slerp(alvo, intensidade))


@onready var antebraco := ossos.find_bone("Antebraco")
@onready var cotovelo := ossos.find_bone("Cotovelo")

# Trabalha no espaço do esqueleto para preservar o espelhamento da mão esquerda.
func dobrar_braco(alvo: Vector3, ombro: Vector3) -> void:
	var pulso := ossos.get_bone_global_pose(ossos.get_bone_parent(antebraco))
	var base := pulso * ossos.get_bone_rest(antebraco)
	var direcao := base.origin.direction_to(ossos.to_local(alvo))
	base.basis = Basis(Quaternion(base.basis.y.normalized(), direcao)) * base.basis
	ossos.set_bone_global_pose(antebraco, base)
	var junta := base * ossos.get_bone_rest(cotovelo)
	var retorno := junta.origin.direction_to(ossos.to_local(ombro))
	junta.basis = Basis(Quaternion(junta.basis.y.normalized(), retorno)) * junta.basis
	ossos.set_bone_global_pose(cotovelo, junta)
