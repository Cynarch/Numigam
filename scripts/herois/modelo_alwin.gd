extends ModeloDuelista
@export var identidade := ""
## A barra da capa fica atrás das pernas mesmo durante o avanço.


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	var inclinacao := capa.rotation.x
	super(velocidade, no_chao, mira, em_ultimate, delta)
	var apoio := sin(_passo) * _forca
	tronco.rotation.z += apoio * 0.045
	tronco.rotation.y -= apoio * 0.085
	cabeca.rotation.z = -tronco.rotation.z * 0.55
	capa.rotation.z = lerpf(capa.rotation.z, -tronco.rotation.z * 1.6, 1.0 - exp(-5.0 * delta))
	if _soco > 0.0:
		var t := 1.0 - _soco
		var peso := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.55, 1.0, t))
		var soltar := smoothstep(0.16, 0.43, t)
		var impulso := lerpf(-0.18, 0.23, soltar) * peso
		match _golpe_atual:
			"basico":
				tronco.rotation.x -= impulso * 0.45
				braco_d.rotation.z += 0.24 * peso
				braco_e.rotation.z -= 0.24 * peso
			"lanca", "pacto":
				var direita := _golpe_atual == "lanca"
				var mao := braco_d if direita else braco_e
				mao.rotation.x += (1.0 - soltar) * peso * 0.75
				mao.rotation.z += (0.42 if direita else -0.42) * peso * (1.0 - soltar)
				tronco.rotation.y += impulso * (1.4 if direita else -1.4)
			"algemas", "escarlate":
				var abrir := soltar if _golpe_atual == "escarlate" else 1.0 - soltar
				braco_e.rotation.z -= abrir * peso * 0.95
				braco_d.rotation.z += abrir * peso * 0.95
				tronco.position.y -= 0.075 * peso * (1.0 - soltar)
				tronco.rotation.x += impulso
	var vento := clampf(-velocidade.z * 0.085, 0.0, 0.85)
	var alvo := -tronco.rotation.x - vento - 0.035 * sin(_tempo * 2.1)
	capa.rotation.x = lerpf(inclinacao, alvo, 1.0 - exp(-8.0 * delta))
	if identidade.is_empty():
		# Alwin mantém a mão de conjuração aberta, com o ombro relaxado.
		var repouso := (1.0 - _forca) * (1.0 - smoothstep(0.0, 0.25, _soco))
		braco_d.rotation.x += (0.48 + sin(_tempo * 2.1) * 0.048) * repouso
		braco_d.rotation.z += 0.16 * repouso
		braco_e.rotation.z -= 0.09 * repouso
		capa.rotation.y = 0.045 * sin(_tempo * 1.7) + 0.12 * apoio
		return
	var fase := 1.0 - _soco
	var gestual := smoothstep(0, 0.18, fase) * (1.0 - smoothstep(0.48, 1, fase))
	var ataque := _golpe_atual.get_slice(":", 0) in ["basico", "lanca"]
	var amplitude := gestual if ataque else 0.0
	var corte := (smoothstep(0.21, 0.53, fase) * 2 - 1) * amplitude
	match identidade:
		"nimbo", "forja":
			braco_d.rotation = Vector3(1.09 + 0.16 * amplitude, 0.22, 0)
			braco_e.rotation = Vector3(1.06, -0.76, 0.12)
			espada.rotation = Vector3(-1.09, -0.12, 0)
		"brasa", "boreal", "onix", "raiz", "vespa":
			braco_d.rotation.x += amplitude * 1.25
			braco_d.rotation.y += corte * _lado * 1.15
			tronco.rotation.y += corte * _lado * 0.42
			espada.rotation.x = -0.23 - amplitude * 0.85
			if identidade == "vespa":
				tronco.rotation.x -= 0.22
				braco_d.rotation.x += 0.49
				espada.rotation.x -= 1.3
				braco_e.rotation.z -= 0.31
			if identidade == "brasa":
				braco_e.rotation.z -= 0.24
				braco_d.rotation.z += 0.21
			if identidade == "onix":
				braco_d.rotation.x += 0.42
				espada.rotation.x -= 0.39
			if identidade == "boreal":
				braco_e.rotation.x += 0.52 + gestual * 0.35
			if identidade == "raiz":
				_forma_de_elloel(em_ultimate, delta)
		"aurora":
			braco_d.rotation = Vector3(0.49, 0.16, 0.09)
			espada.rotation = Vector3(-0.49, -0.29, -0.17)
			braco_e.rotation = Vector3(0.93, -0.77 + corte * 0.34, 0.31)
		_:
			braco_d.rotation.x += 0.56 + amplitude * 0.75
			espada.rotation.x = -0.73 - corte * 0.76
			espada.rotation.z = -0.12 + 0.09 * sin(_tempo * 1.7) + corte * 0.55


func _forma_de_elloel(ativa: bool, delta: float) -> void:
	var fator := 1.0 - exp(-10.0 * delta)
	tronco.scale = tronco.scale.lerp(Vector3(1.24, 1.18, 1.24) if ativa else Vector3.ONE, fator)
	var peso := clampf((tronco.scale.y - 1.0) / 0.18, 0, 1)
	$Tronco/CabecaVisual/Visual.visible = peso < 0.35
	$Tronco/CabecaVisual/Besta.visible = peso >= 0.35
	$Tronco/Peitoral.visible = peso >= 0.35
	$Tronco/Bracos/BracoD/GarraD.visible = peso >= 0.35
	$Tronco/Bracos/BracoE/GarraE.visible = peso >= 0.35
	tronco.rotation.x -= 0.27 * peso
	cabeca.rotation.x += 0.19 * peso
	braco_d.rotation.z += 0.33 * peso
	braco_e.rotation.z -= 0.33 * peso
	braco_e.rotation.x += 0.44 * peso
	espada.scale = Vector3.ONE * (1.0 + 0.28 * peso)
