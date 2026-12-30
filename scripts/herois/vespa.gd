extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	golpes.basico = ataque(20, 9.5, 0.3, {"costas": 1.3, "largura": 0.5})
	golpes.lanca = secundario({"lentidao": 0.42, "tempo_lentidao": 2.1})
	golpes.pacto = ataque(0, 1.2, recarga_1, {"oculta": 2.0})
	golpes.algemas = ataque(37, 2.9, recarga_2, {"forma": "area", "momento": 0.28,
		"atravessa": true, "impulso_local": Vector3(24, 0, 0.25)})
	golpes.escarlate = ataque(73, 6.5, 10.0, {"forma": "area", "cura": 36})


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	super(delta * (1.3 if jogador.rede_ultimate else 1.0), atacando)


func dados_golpe(tipo: String, em_ultimate: bool) -> Dictionary:
	var g := super(tipo, em_ultimate)
	if tipo == "basico" and em_ultimate:
		g.recarga /= 1.3
		g.duracao /= 1.3
	return g


func ajustar_dano_causado(dano: int, alvo: Node3D) -> int:
	if alvo is Jogador and alvo.vida * 3 < alvo.heroi.vida_maxima:
		return roundi(dano * 1.07)
	return dano


func _usar_shift_bot(distancia: float, perigo: bool, _bot: Bot) -> bool:
	return perigo or distancia < 5.0
