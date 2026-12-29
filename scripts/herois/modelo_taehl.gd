class_name ModeloTaehl
extends ModeloEsqueleto
## Taehl (modelos/taehl.glb). O arquivo não tem animações: os movimentos comuns estão em modelo_esqueleto.gd;
## aqui ficam os gestos de magia, a capa e o chifre pendurado no peito.

var _vento := 0.0


func _posar_maos() -> void:
	relaxar_maos(_esqueleto)


## Dedos levemente curvados. Também usada para recortar os braços da primeira pessoa.
static func relaxar_maos(esqueleto: Skeleton3D) -> void:
	for lado: String in ["L", "R"]:
		var s := -1.0 if lado == "L" else 1.0
		for n in DEDOS.size():
			for parte in [1, 2]:
				esqueleto.set_bone_pose_rotation(esqueleto.find_bone("%s_%d_%s" % [DEDOS[n], parte, lado]),
					Quaternion(Vector3.BACK, s * (0.16 + 0.09 * n) * (1.0 if parte == 1 else 1.4)))


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	super(velocidade, no_chao, mira, em_ultimate, delta)
	# A capa abre para trás correndo e balança de leve parada.
	var alvo := clampf(-velocidade.z * 0.05, 0.0, 0.4) + (0.0 if no_chao else 0.25)
	_vento = lerpf(_vento, alvo, 1.0 - exp(-6.0 * delta))
	var onda := sin(_tempo * 1.7) * 0.02 + sin(_tempo * 9.0) * 0.12 * _vento
	_girar("cape_1", Vector3(_vento * 0.7 + 0.02 + onda * 0.5, 0, 0))
	_girar("cape_2", Vector3(_vento * 0.5 + onda, 0, 0))
	_girar("cape_3", Vector3(_vento * 0.4 - onda, 0, 0))
	_girar("horn", Vector3(0, 0, sin(_passo) * 0.12 * _forca + sin(_tempo * 1.3) * 0.02))


## Abre (negativo) ou fecha (positivo) os dedos a partir do descanso.
func _dedos(lado: String, quanto: float) -> void:
	var s := -1.0 if lado == "L" else 1.0
	for dedo in DEDOS:
		for parte in [1, 2]:
			_girar("%s_%d_%s" % [dedo, parte, lado], Vector3(0, 0, s * quanto))


func _golpe_no_corpo(t: float) -> void:
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.65, 1.0, t))
	match _golpe_atual:
		"basico":
			# Lança o fio com a palma direita.
			_soltar_braco("R", ativo)
			_braco("R", 1.45 * ativo, 0.05 * ativo, lerpf(0.9, 0.15, smoothstep(0.05, 0.3, t)) * ativo)
			_dobrar("hand_R", 0.8 * ativo)
			_dedos("R", -0.2 * ativo)
			_girar("chest", Vector3(0, 0.25 * ativo, 0))
		"cura", "veu":
			# Estende a mão esquerda para o aliado.
			_soltar_braco("L", ativo)
			_braco("L", 1.35 * ativo, 0.1 * ativo, lerpf(0.9, 0.2, smoothstep(0.05, 0.3, t)) * ativo)
			_dobrar("hand_L", 0.5 * ativo)
			_dedos("L", -0.2 * ativo)
			_girar("chest", Vector3(0, -0.25 * ativo, 0))
		"maldicao":
			# Ergue a mão em garra e a joga para a frente.
			var joga := smoothstep(0.25, 0.45, t)
			_soltar_braco("R", ativo)
			_braco("R", lerpf(2.5, 1.35, joga) * ativo, 0.2 * (1.0 - joga) * ativo, lerpf(1.1, 0.1, joga) * ativo)
			_dobrar("hand_R", 0.7 * ativo)
			_dedos("R", 0.35 * ativo)
			_girar("chest", Vector3(0.15 * joga, lerpf(-0.3, 0.4, joga), 0) * ativo)
		"f":
			# Junta as mãos no peito e abre os braços.
			var abre := smoothstep(0.2, 0.5, t)
			for lado: String in ["L", "R"]:
				_soltar_braco(lado, ativo)
				_braco(lado, lerpf(0.7, 0.9, abre) * ativo, lerpf(-0.3, 0.9, abre) * ativo, lerpf(1.7, 0.4, abre) * ativo)
				_dobrar("hand_" + lado, 0.4 * abre * ativo)
			_girar("chest", Vector3(-0.2 * abre * ativo, 0, 0))
		"ritual":
			# Ergue os dois braços e olha para o alto.
			var sobe := smoothstep(0.1, 0.45, t)
			for lado: String in ["L", "R"]:
				_soltar_braco(lado, ativo)
				_braco(lado, lerpf(0.5, 2.5, sobe) * ativo, 0.35 * ativo, lerpf(1.4, 0.3, sobe) * ativo)
				_dobrar("hand_" + lado, 0.4 * sobe * ativo)
				_dedos(lado, -0.2 * sobe * ativo)
			_girar("chest", Vector3(-0.2 * sobe * ativo, 0, 0))
			_girar("head", Vector3(-0.25 * sobe * ativo, 0, 0))
