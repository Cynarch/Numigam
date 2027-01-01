extends Node3D

var emissao := Marker3D.new()
var inchaco := 0.0
var escala_palma := 1.0
var _pose_original := Transform3D.IDENTITY
var _reduzida := false

var falanges: Array[int] = []
@onready var ossos := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _ready() -> void:
	var esquerda := transform.basis.determinant() < 0.0
	var unha := find_child("*Polegar" if esquerda else "*Mínimo", true, false) as MeshInstance3D
	if unha:
		var queratina := unha.get_active_material(0).duplicate() as StandardMaterial3D
		queratina.albedo_texture = preload("res://modelos/alwin/polegar_fissura.png") if esquerda else preload("res://modelos/alwin/minimo_necrose.png")
		queratina.roughness = 0.35 if esquerda else 0.84
		unha.set_surface_override_material(0, queratina)
	else:
		push_warning("Unha de Alwin ausente na malha")
	for nome in ["Indicador", "Médio", "Anelar", "Mínimo", "Polegar"]:
		for junta in range(1, 4):
			falanges.append(ossos.find_bone(nome + "." + str(junta)))
	var palma := BoneAttachment3D.new()
	ossos.add_child(palma)
	palma.bone_name = "Palma"
	var repouso := ossos.get_bone_global_rest(ossos.find_bone("Palma")).affine_inverse()
	palma.add_child(emissao)
	emissao.position = repouso * Vector3(0, -1.25, -6.1)


# Indicador solto, anelar e mínimo mais fechados. A ponta acompanha a base.
func relaxar(tempo: float, peso: float) -> void:
	if peso < 0.001:
		return
	for dedo in 5:
		var curva: float = [32, 44, 56, 61, 21][dedo]
		for junta in 3:
			var indice := falanges[dedo * 3 + junta]
			var flexao := curva + 3.0 * sin(tempo - dedo * 0.55 - junta * 0.28)
			var angulo := -deg_to_rad(flexao * [0.35, 1.0, 0.5][junta])
			var alvo := ossos.get_bone_rest(indice).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, angulo)
			if junta == 0 and dedo < 4:
				alvo *= Quaternion(Vector3.BACK, (1.5 - dedo) * 0.076)
			var mistura := smoothstep(0.09 * junta, 1.0, peso)
			ossos.set_bone_pose_rotation(indice, ossos.get_bone_pose_rotation(indice).slerp(alvo, mistura))


func ondular(tempo: float, ativos: int, intensidade: float) -> void:
	for dedo in 5:
		var flexao := 56.0 if dedo < 4 else 24.0
		if dedo < ativos:
			flexao = 8.0 + 7.0 * sin(tempo - dedo * 1.16)
			if ativos == 5:
				flexao += 17.0
		for junta in 3:
			var indice := falanges[dedo * 3 + junta]
			var angulo := -deg_to_rad(flexao * [0.62, 1.0, 0.57][junta])
			var base := ossos.get_bone_rest(indice).basis.get_rotation_quaternion()
			var alvo := base * Quaternion(Vector3.RIGHT, angulo)
			if junta == 0 and ativos < 5 and dedo < ativos:
				alvo *= Quaternion(Vector3.BACK, (1.0 - dedo) * 0.17)
			ossos.set_bone_pose_rotation(indice, ossos.get_bone_pose_rotation(indice).slerp(alvo, intensidade))


@onready var antebraco := ossos.find_bone("Antebraco")
@onready var cotovelo := ossos.find_bone("Cotovelo")

# Os dois segmentos medem 25 unidades no espaço do esqueleto.
# O polo escolhe para onde o cotovelo abre na circunferência de soluções.
func dobrar_braco(polo: Vector3, ombro: Vector3) -> void:
	var palma := ossos.get_bone_parent(antebraco)
	var mao := ossos.get_bone_global_pose(palma)
	var pulso := mao * ossos.get_bone_rest(antebraco)
	var comprimento := ossos.get_bone_rest(cotovelo).origin.length()
	var alcance := ossos.to_local(ombro) - pulso.origin
	var eixo := alcance.normalized()
	var metade := minf(alcance.length() * 0.5, comprimento)
	var abertura := sqrt(maxf(0.0, comprimento * comprimento - metade * metade))
	var lateral := (ossos.to_local(polo) - pulso.origin).slide(eixo).normalized()
	var dobra := pulso.origin + eixo * metade + lateral * abertura
	var direcao := pulso.origin.direction_to(dobra)

	# Limita a flexão da mão ao redor do pulso, mantendo a rotação da palma.
	var ajuste := Quaternion(pulso.basis.y.normalized(), direcao)
	var angulo := ajuste.get_angle()
	if angulo > deg_to_rad(22.0):
		var correcao := Basis(Quaternion.IDENTITY.slerp(ajuste, 1.0 - deg_to_rad(22.0) / angulo))
		mao.origin = pulso.origin + correcao * (mao.origin - pulso.origin)
		mao.basis = correcao * mao.basis
		ossos.set_bone_global_pose(palma, mao)
	if escala_palma != 1.0 or inchaco > 0.0:
		_pose_original = mao
		_reduzida = true
		# Reduz palma e dedos em torno do pulso, preservando a manga.
		mao.origin = pulso.origin.lerp(mao.origin, escala_palma)
		mao.basis = mao.basis.scaled_local(Vector3(1.0 + 0.046 * inchaco, 1.0, 1.0 + 0.11 * inchaco) * escala_palma)
		ossos.set_bone_global_pose(palma, mao)
	pulso.basis = Basis(ajuste) * pulso.basis
	ossos.set_bone_global_pose(antebraco, pulso)
	var junta := pulso * ossos.get_bone_rest(cotovelo)
	var retorno := junta.origin.direction_to(ossos.to_local(ombro))
	junta.basis = Basis(Quaternion(junta.basis.y.normalized(), retorno)) * junta.basis
	ossos.set_bone_global_pose(cotovelo, junta)

func restaurar_palma() -> void:
	if _reduzida:
		ossos.set_bone_global_pose(ossos.get_bone_parent(antebraco), _pose_original)
		_reduzida = false
