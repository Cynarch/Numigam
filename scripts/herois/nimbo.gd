extends "res://scripts/herois/conjurador.gd"

func configurar() -> void:
	queda_maxima = 7
	golpes.basico = ataque(22,26,0.32,{"marca":1,"largura":0.38,"momento":0.11})
	golpes.lanca = secundario({"todos":true,"detona":25,"largura":0.65,"momento":0.42})
	golpes.pacto = ataque(0,1,recarga_1,{"esfera":{"raio":3.4,"velocidade":6,"tempo":3.2,"ritmo":0.42,"dano":19,"cor":cor_ultimate,"arma":"Bobina"}})
	golpes.algemas = ataque(17,4,recarga_2,{"forma":"area","empurrao":12,"impulso_local":Vector3(10,12,0.24),"momento":0.08})
	golpes.escarlate = ataque(0,30,10,{"queda":{"raio":5,"espera":0.75,"dano":150,"lentidao":0.6,"tempo_lentidao":1.4,"cor":cor_ultimate,"arma":"Disparo orbital"}})


func ao_detonar(marcas: int) -> void:
	if marcas >= 3:
		espera_2 = 0
