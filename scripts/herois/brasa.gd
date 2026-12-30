extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	golpes.basico = ataque(46, 3.35, 0.72, {"forma": "frente", "todos": true})
	golpes.lanca = secundario({"largura": 0.8, "empurrao": 15.0, "batida": 26})
	golpes.pacto = ataque(0, 1.8, recarga_1, {"escudo": 100, "so_eu": true, "tempo_escudo": 3.0})
	golpes.algemas = ataque(32, 3.6, recarga_2, {"forma": "area", "empurrao": 7.0,
		"momento": 0.58, "impulso_local": Vector3(21, 0, 0.28)})
	golpes.escarlate = ataque(85, 7.0, 10.0, {"forma": "area", "subida": 9.0,
		"escudo": 65, "tempo_escudo": 4.0, "duracao": 0.85, "momento": 0.4})


func ajustar_dano_sofrido(dano: int) -> int:
	return roundi(dano * 0.92) if jogador.vida * 3 < vida_maxima else dano
