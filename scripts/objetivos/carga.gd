class_name Carga
extends Objetivo
## Levar a carga: um time empurra o carrinho pelo trajeto e o outro impede. Depois os papéis trocam,
## e vence quem levou mais longe (ou mais rápido, se os dois chegaram ao fim).
## O nó é um Path3D: o trajeto são os pontos da curva dele, desenhados no editor, do ataque para a defesa.

@export var velocidade := 1.1           # metros por segundo com uma pessoa; até três ajudam
@export var paradas: Array[float] = [0.5]  # partes do trajeto (0 a 1) que dão mais tempo e não voltam atrás
@export var tempo_inicial := 150.0
@export var tempo_por_parada := 75.0
@export var espera_para_voltar := 8.0   # segundos sem ninguém até a carga recuar

var rodada := 1                         # 1 = Azul ataca; 2 = Laranja ataca
var andou := 0.0                        # metros
var melhor := 0.0                       # metros que o Azul levou na rodada 1

var _trajeto: Path3D
var _tamanho := 1.0
var _visto := 0.0                       # posição suavizada, neste PC
var _parada := 0.0                      # daqui a carga não volta
var _abandonada := 0.0
var _sem_ataque := 0.0
var _gasto := 0.0                       # segundos usados na rodada
var _gasto_azul := 0.0
var _entre_rodadas := false
var _material: StandardMaterial3D

@onready var carrinho: AnimatableBody3D = $Carrinho


func _ready() -> void:
	super()
	_trajeto = (self as Node3D) as Path3D
	if _trajeto == null or _trajeto.curve == null or _trajeto.curve.point_count < 2:
		push_error("Carga: desenhe o trajeto, com pelo menos dois pontos na curva do nó Carga.")
		_trajeto = null
	else:
		_tamanho = _trajeto.curve.get_baked_length()
	# Fora do modo carga, o carrinho não pode ficar no caminho.
	$Carrinho/Colisao.disabled = true


func _ao_ligar() -> void:
	$Carrinho/Colisao.disabled = false
	_material = desenhar_zona(carrinho, raio)
	_desenhar_trilho()
	_mover_carrinho()


func pronto() -> bool:
	return _trajeto != null


func atacante() -> int:
	return Jogo.AZUL if rodada == 1 else Jogo.LARANJA


func defensor() -> int:
	return Jogo.LARANJA if rodada == 1 else Jogo.AZUL


## O ataque sempre nasce na base A, perto do começo do trajeto.
func lado_do_time(time: int) -> int:
	return Jogo.AZUL if time == atacante() else Jogo.LARANJA


func centro() -> Vector3:
	return carrinho.global_position


func _zerar() -> void:
	rodada = 1
	melhor = 0.0
	_gasto_azul = 0.0
	_zerar_rodada()


func _zerar_rodada() -> void:
	andou = 0.0
	_visto = 0.0
	_parada = 0.0
	_abandonada = 0.0
	_sem_ataque = 0.0
	_gasto = 0.0
	_entre_rodadas = false


func _ao_abrir() -> void:
	relogio = tempo_inicial
	_avisar.rpc("Time %s leva a carga" % Jogo.NOMES_TIMES[atacante()], "Fiquem perto dela para empurrar. O outro time deve impedir.", atacante())


func _jogar(delta: float) -> void:
	_gasto += delta
	var empurrando := na_zona[atacante()]
	if empurrando > 0 and na_zona[defensor()] == 0:
		andou = minf(andou + velocidade * (1.0 + 0.25 * (mini(empurrando, 3) - 1)) * delta, _tamanho)
	_abandonada = 0.0 if empurrando > 0 else _abandonada + delta
	if _abandonada > espera_para_voltar:
		andou = maxf(andou - velocidade * 0.6 * delta, _parada)
	for parte in paradas:
		var metros := parte * _tamanho
		if andou >= metros and metros > _parada + 0.01:
			_parada = metros
			relogio += tempo_por_parada
			_avisar.rpc("Parada alcançada", "Mais %d segundos para o ataque." % roundi(tempo_por_parada), atacante())
	if andou >= _tamanho - 0.05:
		andou = _tamanho
		_acabar_rodada()
		return
	if rodada == 2:
		if melhor < _tamanho and andou > melhor + 0.5:
			_acabar_rodada()  # já passou da marca do Azul
			return
		if melhor >= _tamanho and _gasto > _gasto_azul:
			_acabar_rodada()  # o Azul chegou ao fim em menos tempo
			return
	# Acabou o tempo: enquanto houver ataque perto da carga, a rodada segue.
	prorrogacao = relogio <= 0.0
	_sem_ataque = _sem_ataque + delta if empurrando == 0 else 0.0
	if prorrogacao and _sem_ataque > 1.0:
		_acabar_rodada()


func _acabar_rodada() -> void:
	prorrogacao = false
	if rodada == 1:
		melhor = andou
		_gasto_azul = _gasto
		fase = Fase.FIM
		relogio = 6.0
		_entre_rodadas = true
		_jogo.tregua = true
		_avisar.rpc("Troca de lados", "O Azul levou a carga por %d metros. Agora o Laranja ataca." % roundi(melhor), 0)
		return
	var vencedor := 0
	if melhor >= _tamanho and andou >= _tamanho:
		vencedor = Jogo.LARANJA if _gasto < _gasto_azul else Jogo.AZUL
	elif absf(andou - melhor) > 0.5:
		vencedor = Jogo.LARANJA if andou > melhor else Jogo.AZUL
	_acabar(vencedor, _resumo())


func _resumo() -> String:
	if melhor >= _tamanho and andou >= _tamanho:
		return "Os dois times chegaram ao fim.  Azul: %d s    Laranja: %d s" % [roundi(_gasto_azul), roundi(_gasto)]
	return "Azul: %.1f m    Laranja: %.1f m    (trajeto de %d m)" % [melhor, andou, roundi(_tamanho)]


func _depois_do_fim() -> void:
	if not _entre_rodadas:
		super()
		return
	rodada = 2
	_zerar_rodada()
	fase = Fase.PREPARANDO
	relogio = tempo_preparo
	_jogo.tregua = false
	_jogo.recomecar_partida(false)


func _estado() -> Array:
	return [rodada, andou, melhor, _entre_rodadas]


func _ler_estado(dados: Array) -> void:
	rodada = dados[0]
	andou = dados[1]
	melhor = dados[2]
	_entre_rodadas = dados[3]


func _mostrar(delta: float) -> void:
	_visto = andou if absf(andou - _visto) > 3.0 else lerpf(_visto, andou, 1.0 - exp(-12.0 * delta))
	_mover_carrinho()
	_material.albedo_color = Color.WHITE if disputado() else cor_atual()


func _mover_carrinho() -> void:
	var curva := _trajeto.curve
	var aqui := curva.sample_baked(_visto)
	var frente := curva.sample_baked(minf(_visto + 0.5, _tamanho)) - curva.sample_baked(maxf(_visto - 0.5, 0.0))
	frente.y = 0.0
	carrinho.position = aqui
	if frente.length() > 0.01:
		carrinho.basis = Basis.looking_at(frente.normalized())


func _desenhar_trilho() -> void:
	var curva := _trajeto.curve
	var malha := BoxMesh.new()
	malha.size = Vector3(0.16, 0.04, 0.8)
	malha.material = Efeitos.brilho(Color(1, 1, 1, 0.5))
	var quantos := floori(_tamanho / 1.6)
	var trilho := MultiMesh.new()
	trilho.transform_format = MultiMesh.TRANSFORM_3D
	trilho.mesh = malha
	trilho.instance_count = quantos
	for i in quantos:
		var a := curva.sample_baked(i * 1.6)
		var b := curva.sample_baked(i * 1.6 + 0.8)
		var giro := Basis.looking_at(b - a) if a.distance_to(b) > 0.01 and absf((b - a).normalized().y) < 0.95 else Basis.IDENTITY
		trilho.set_instance_transform(i, Transform3D(giro, (a + b) / 2.0 + Vector3.UP * 0.05))
	var peca := MultiMeshInstance3D.new()
	peca.multimesh = trilho
	add_child(peca)


## O ataque cerca a carga; a defesa espera um pouco à frente dela.
func destino_do_bot(j: Jogador) -> Vector3:
	var lugar := super(j)
	if j.time == defensor():
		lugar += _trajeto.to_global(_trajeto.curve.sample_baked(minf(_visto + raio * 0.5, _tamanho))) - centro()
	# O carrinho está no meio: dá a volta em vez de bater nele.
	var de := j.global_position - centro()
	var ate := lugar - centro()
	de.y = 0.0
	ate.y = 0.0
	if de.length() < raio + 1.0 and de.length() > 0.1 and absf(de.signed_angle_to(ate, Vector3.UP)) > 1.2:
		var passo := de.normalized().rotated(Vector3.UP, signf(de.signed_angle_to(ate, Vector3.UP)) * 0.9)
		return centro() + passo * raio * 0.75
	return lugar


func cor_atual() -> Color:
	return Jogo.CORES_TIMES[atacante()]


func situacao() -> String:
	if fase == Fase.PREPARANDO:
		return "Time %s ataca em %d" % [Jogo.NOMES_TIMES[atacante()], ceili(relogio)]
	if fase == Fase.FIM:
		return ("Troca de lados em %d" if _entre_rodadas else "Nova partida em %d") % ceili(relogio)
	if prorrogacao:
		return "Prorrogação!"
	var tempo := "%d:%02d" % [ceili(relogio) / 60, ceili(relogio) % 60]
	if disputado():
		return "%s   Carga disputada" % tempo
	return "%s   %s" % [tempo, "Carga avançando" if na_zona[atacante()] > 0 else "Carga parada"]


func desenhar(p: PainelObjetivo) -> void:
	var r := Rect2(p.size.x / 2.0 - 230.0, 34, 460, 14)
	p.barra(r, andou / _tamanho, cor_atual())
	for parte in paradas:
		p.draw_rect(Rect2(r.position.x + r.size.x * parte - 2, r.position.y - 5, 4, 24), Color.WHITE)
	if rodada == 2:
		p.draw_rect(Rect2(r.position.x + r.size.x * melhor / _tamanho - 2, r.position.y - 5, 4, 24), Jogo.CORES_TIMES[Jogo.AZUL])
	p.draw_circle(Vector2(r.position.x + r.size.x * andou / _tamanho, 41), 12, cor_atual())
	var ataco := _jogo.meu_time() == atacante()
	p.texto(Vector2(p.size.x / 2.0, 26), "%s   (rodada %d de 2)" % ["Leve a carga" if ataco else "Impeça a carga", rodada], 20, cor_atual())
