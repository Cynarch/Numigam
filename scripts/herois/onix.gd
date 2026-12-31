extends "res://scripts/herois/conjurador.gd"

func configurar() -> void:
	golpes.basico = ataque(40,3.9,0.69,{"todos":true,"forma":"frente","amaldicoa":2.25,"momento":0.48})
	golpes.lanca = secundario({"flutua":0.9})
	golpes.pacto = ataque(0,7,recarga_1,{"apoio":{"raio":7,"tempo":4,"furia":1.18},"escudo":42,"tempo_escudo":4})
	golpes.algemas = ataque(27,6.8,recarga_2,{"forma":"area","puxa":true})
	golpes.escarlate = ataque(0,18,10,{"gravidade_zero":{"raio":5.0,"espera":0.6,"tempo":1.2,"dano":22,"queda":82,"cor":cor_ultimate,"arma":"Khahrtalzaar"}})


func ajustar_dano_causado(dano: int, alvo: Node3D) -> int:
	return roundi(dano * 1.3) if alvo is Jogador and alvo.vida * 3 < alvo.heroi.vida_maxima else dano
