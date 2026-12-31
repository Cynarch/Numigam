extends "res://scripts/herois/conjurador.gd"

func configurar() -> void:
	golpes.basico = ataque(23,16,0.4,{"perto":6,"dano_perto":34,"momento":0.14})
	golpes.lanca = secundario({"lentidao":1.0,"tempo_lentidao":0.82})
	golpes.pacto = ataque(0,4.5,recarga_1,{"constroi":{"tipo":"gerador","vida":150,"tempo":10,"raio":4.5,"cor":cor_ultimate}})
	golpes.algemas = ataque(0,6,recarga_2,{"escudo":45,"tempo_escudo":4,"reparar":150})
	golpes.escarlate = ataque(0,10,10,{"apoio":{"raio":10,"tempo":5,"embalo":1.28},"esfera":{"raio":4,"velocidade":4,"tempo":4,"ritmo":0.45,"dano":22,"cor":cor_ultimate,"arma":"Linha de montagem"}})


func apos_acerto(_chave: String, _alvo: Node3D) -> void:
	reparar(16)


func reparar(valor: int) -> void:
	for c in jogador._jogo.construcoes():
		if c.dono == jogador.id() and not c.foi_derrotado():
			c.vida = mini(c.vida_maxima,c.vida + valor)
