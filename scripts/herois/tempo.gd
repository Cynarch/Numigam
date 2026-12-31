extends "res://scripts/herois/conjurador.gd"

var historico := {}
var amostra := 0.0


func configurar() -> void:
	golpes.basico = ataque(21,18,0.46,{"lentidao":0.22,"tempo_lentidao":0.65})
	golpes.lanca = secundario({"flutua":1.0})
	alcance_aliado = 19
	golpes.pacto = ataque(0,19,recarga_1,{"aliado":0,"voltar":true})
	golpes.algemas = ataque(0,8,recarga_2,{"adiantar":3.0})
	golpes.escarlate = ataque(27,10,10,{"forma":"area","voltar":true,"lentidao":1.0,"tempo_lentidao":1.6})


func reiniciar() -> void:
	super()
	historico.clear()
	amostra = 0.0


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	super(delta,livre,cmd)
	amostra -= delta
	if amostra > 0:
		return
	amostra = 0.25
	for j: Jogador in jogador.get_parent().get_children():
		if j.morto:
			historico.erase(j.id())
		elif j == jogador or jogador._jogo.aliados(jogador,j):
			var lista: Array = historico.get_or_add(j.id(),[])
			lista.append(j.vida)
			if lista.size() > 13:
				lista.pop_front()


func reverter(j: Jogador) -> void:
	var lista: Array = historico.get(j.id(),[])
	if not lista.is_empty():
		jogador._jogo.poderes.curar(jogador, j, maxi(0, lista[0] - j.vida))
		lista.clear()
		lista.append(j.vida)
