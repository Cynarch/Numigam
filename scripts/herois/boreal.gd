extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	resistencia = 0.85
	golpes.basico = ataque(29, 12.5, 0.58, {"lentidao": 0.18, "tempo_lentidao": 0.6})
	golpes.lanca = secundario({"largura": 0.65, "puxa": true})
	golpes.pacto = protecao(15, {"limpa": true, "escudo": 78, "tempo": 3.0},
		{"limpa": true, "escudo": 48, "tempo": 3.0})
	golpes.algemas = ataque(32, 4.8, recarga_2, {"forma": "area", "empurrao": 6.0,
		"zona": {"tipo": "leve", "nos_pes": true, "raio": 4.8, "tempo": 3.0,
			"gravidade": 1.0, "lentidao": 0.42, "cor": cor_ultimate}})
	golpes.escarlate = ataque(60, 7.5, 10.0, {"forma": "area", "lentidao": 1.0,
		"tempo_lentidao": 2.0, "escudo": 120, "tempo_escudo": 4.0, "so_eu": true})
