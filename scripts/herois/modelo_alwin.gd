extends ModeloDuelista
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
