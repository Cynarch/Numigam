extends "res://scripts/herois/conjurador.gd"

func configurar() -> void:
	golpes.basico = ataque(24,16,0.55,{"todos":true,"cura_time":13})
	golpes.lanca = secundario({"todos":true,"lentidao":1.0,"tempo_lentidao":1.3})
	golpes.pacto = protecao(20,{"tempo":2,"limpa":true},{"escudo":50,"tempo":3})
	golpes.pacto.puxa_aliado = 55
	golpes.algemas = ataque(0,17,recarga_2,{"zona":{"tipo":"sagrado","nos_pes":false,"raio":4.5,"tempo":5,"escudo":65,"ritmo":5,"lentidao":0.43,"cor":cor_ultimate}})
	golpes.escarlate = ataque(35,8,10,{"forma":"area","cura_area":105,"lentidao":1.0,"tempo_lentidao":1.7})


func fator_velocidade(_em_ultimate: bool) -> float:
	return velocidade * (1.12 if jogador.escudo > 0 else 1)
