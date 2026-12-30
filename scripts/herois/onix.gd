extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	golpes.basico = ataque(43, 3.8, 0.64, {"todos": true, "forma": "frente"})
	golpes.lanca = secundario({"flutua": 0.8})
	golpes.pacto = ataque(0, 1.4, recarga_1, {"momento": 0.08,
		"apara": {"tempo": 1.25, "dano": 19, "tontura": 0.18}})
	golpes.algemas = ataque(24, 4.2, recarga_2, {"forma": "area", "puxa": true,
		"impulso_local": Vector3(17, 0, 0.28), "momento": 0.56})
	golpes.escarlate = ataque(0, 17, 10.0, {"gravidade_zero": {"raio": 5.0,
		"espera": 0.55, "tempo": 1.2, "dano": 22, "queda": 66, "cor": cor_ultimate, "arma": "Horizonte"}})


func ajustar_dano_sofrido(dano: int) -> int:
	return roundi(dano * 0.96) if jogador.is_on_floor() else dano
