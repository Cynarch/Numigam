extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	golpes.basico = ataque(21, 16, 0.42, {"perto": 6.0, "dano_perto": 27})
	golpes.lanca = secundario({"lentidao": 1.0, "tempo_lentidao": 0.82})
	golpes.pacto = ataque(0, 4.3, recarga_1, {"constroi": {"tipo": "gerador", "vida": 120,
		"tempo": 5.8, "raio": 4.3, "cor": cor_ultimate}})
	golpes.algemas = ataque(0, 6.0, recarga_2, {"escudo": 43, "tempo_escudo": 4.0})
	golpes.escarlate = ataque(0, 10, 10.0, {"escudo": 60, "tempo_escudo": 5.0,
		"apoio": {"raio": 10, "tempo": 5.0, "furia": 1.18},
		"esfera": {"raio": 4.0, "velocidade": 4.0, "tempo": 4.0, "ritmo": 0.45,
			"dano": 21, "cor": cor_ultimate, "arma": "Arsenal"}})


func ajustar_dano_causado(dano: int, _alvo: Node3D) -> int:
	return roundi(dano * 1.05) if jogador.escudo > 0 else dano
