extends ModeloDuelista
## A barra da capa fica atrás das pernas mesmo durante o avanço.


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	var inclinacao := capa.rotation.x
	super(velocidade, no_chao, mira, em_ultimate, delta)
	var vento := clampf(-velocidade.z * 0.085, 0.0, 0.85)
	var alvo := -tronco.rotation.x - vento - 0.035 * sin(_tempo * 2.1)
	capa.rotation.x = lerpf(inclinacao, alvo, 1.0 - exp(-8.0 * delta))
