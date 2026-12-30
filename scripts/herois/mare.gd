extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	golpes.basico = ataque(23, 15, 0.51, {"todos": true, "largura": 0.44})
	golpes.lanca = secundario({"todos": true, "empurrao": 13.5, "largura": 1.2})
	golpes.pacto = protecao(18, {"limpa": true, "tempo": 3.5, "escudo": 55, "embalo": 1.25},
		{"limpa": true, "tempo": 3.5, "escudo": 30, "embalo": 1.18})
	golpes.algemas = ataque(0, 4.5, recarga_2, {"momento": 0.5,
		"impulso_local": Vector3(18, 0, 0.25), "escudo": 25, "tempo_escudo": 2.5})
	golpes.escarlate = ataque(36, 7.5, 10.0, {"forma": "area", "empurrao": 13.0,
		"zona": {"tipo": "sagrado", "nos_pes": true, "raio": 7.5, "tempo": 6.0,
			"escudo": 68, "ritmo": 4, "lentidao": 0.38, "cor": cor_ultimate}})


func fator_velocidade(_em_ultimate: bool) -> float:
	return velocidade * (1.07 if jogador.escudo > 0 else 1.0)
