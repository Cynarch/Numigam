extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	queda_maxima = 8.0
	golpes.basico = ataque(28, 23.0, 0.48, {"corrente": 7, "cor": cor_ultimate, "largura": 0.4})
	golpes.lanca = secundario({"todos": true, "lentidao": 0.35, "tempo_lentidao": 1.1})
	golpes.pacto = ataque(0, 1.0, recarga_1, {"esfera": {"raio": 3.4, "velocidade": 6.0,
		"tempo": 3.2, "ritmo": 0.42, "dano": 19, "cor": cor_ultimate, "arma": "Frente fria"}})
	golpes.algemas = ataque(18, 4.0, recarga_2, {"forma": "area", "empurrao": 11.0,
		"impulso_local": Vector3(10, 12, 0.23), "momento": 0.08})
	golpes.escarlate = ataque(0, 28.0, 10.0, {"queda": {"raio": 5.7, "espera": 0.75,
		"dano": 135, "lentidao": 0.6, "tempo_lentidao": 1.4, "cor": cor_ultimate, "arma": "Sobrecarga"}})


func _usar_shift_bot(distancia: float, perigo: bool, _bot: Bot) -> bool:
	return perigo or distancia < 4.0
