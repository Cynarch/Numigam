class_name Ponto
extends Objetivo
## Capturar o ponto: o time que ficar sozinho na zona toma o ponto. Quem é dono soma até 100% e vence.
## Com os dois times na zona, ninguém captura. Em 99%, o dono só vence quando não houver adversário nela.

@export var tempo_captura := 7.0        # segundos para uma pessoa tomar o ponto; com mais gente é mais rápido
@export var tempo_para_vencer := 120.0  # segundos como dono para chegar a 100%

var dono := 0
var tomando := 0                        # time que está tomando o ponto
var captura := 0.0                      # 0 a 1
var pontos: Array[float] = [0.0, 0.0, 0.0]

var _material: StandardMaterial3D


func _ao_ligar() -> void:
	_material = desenhar_zona(self, raio)


func _zerar() -> void:
	dono = 0
	tomando = 0
	captura = 0.0
	pontos = [0.0, 0.0, 0.0]


func _ao_abrir() -> void:
	_avisar.rpc("Ponto liberado", "Fiquem na zona para tomar o ponto.", 0)


func _jogar(delta: float) -> void:
	var quem := sozinho()
	if quem != 0 and quem != dono:
		if tomando != quem:
			# Primeiro desfaz o que o outro time já tinha tomado.
			captura -= delta / tempo_captura * 2.0
			if captura <= 0.0:
				captura = 0.0
				tomando = quem
		else:
			captura += delta / tempo_captura * (1.0 + 0.35 * (mini(na_zona[quem], 3) - 1))
		if captura >= 1.0:
			captura = 0.0
			tomando = 0
			dono = quem
			_avisar.rpc("Ponto do time %s" % Jogo.NOMES_TIMES[dono], "O outro time precisa tomar de volta.", dono)
	elif not disputado():
		captura = maxf(captura - delta / tempo_captura * 0.5, 0.0)
	prorrogacao = false
	if dono == 0:
		return
	pontos[dono] += delta * 100.0 / tempo_para_vencer
	var rival := Jogo.AZUL + Jogo.LARANJA - dono
	if pontos[dono] >= 99.0 and (na_zona[rival] > 0 or tomando == rival and captura > 0.0):
		pontos[dono] = 99.0
		prorrogacao = true
	elif pontos[dono] >= 100.0:
		pontos[dono] = 100.0
		_acabar(dono, "O time %s segurou o ponto.  %d%% x %d%%" % [Jogo.NOMES_TIMES[dono], pontos[Jogo.AZUL], pontos[Jogo.LARANJA]])


func _estado() -> Array:
	return [dono, tomando, captura, pontos[Jogo.AZUL], pontos[Jogo.LARANJA]]


func _ler_estado(dados: Array) -> void:
	dono = dados[0]
	tomando = dados[1]
	captura = dados[2]
	pontos = [0.0, dados[3], dados[4]]


func _mostrar(_delta: float) -> void:
	_material.albedo_color = cor_atual()


func cor_atual() -> Color:
	return Jogo.CORES_TIMES[dono]


func situacao() -> String:
	if fase == Fase.PREPARANDO:
		return "O ponto abre em %d" % ceili(relogio)
	if fase == Fase.FIM:
		return "Nova partida em %d" % ceili(relogio)
	if prorrogacao:
		return "Prorrogação!"
	if disputado():
		return "Ponto disputado"
	if tomando != 0 and captura > 0.0 and sozinho() == tomando:
		return "Time %s tomando o ponto" % Jogo.NOMES_TIMES[tomando]
	return "Ponto sem dono" if dono == 0 else "Ponto do time %s" % Jogo.NOMES_TIMES[dono]


func desenhar(p: PainelObjetivo) -> void:
	var meio := p.size.x / 2.0
	for time: int in [Jogo.AZUL, Jogo.LARANJA]:
		var x := meio - 250.0 if time == Jogo.AZUL else meio + 50.0
		p.barra(Rect2(x, 34, 200, 14), pontos[time] / 100.0, Jogo.CORES_TIMES[time], time == Jogo.AZUL)
		p.texto(Vector2(x + 100, 26), "%s  %d%%" % [Jogo.NOMES_TIMES[time], floori(pontos[time])], 20, Jogo.CORES_TIMES[time])
	var c := Vector2(meio, 40)
	p.draw_circle(c, 26, Color(0.05, 0.08, 0.12, 0.8))
	p.draw_circle(c, 17, Color(cor_atual(), 0.9 if dono != 0 else 0.35))
	if captura > 0.0:
		p.draw_arc(c, 23, -PI / 2.0, -PI / 2.0 + TAU * captura, 40, Jogo.CORES_TIMES[tomando], 5.0)
