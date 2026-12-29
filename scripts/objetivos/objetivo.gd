class_name Objetivo
extends Node3D
## Base dos modos com objetivo (ponto e carga). Basta colocar a cena do modo dentro de um mapa:
## a partida em times passa a ter objetivo, vitória e fim. Sem ela, vale a contagem de abates.
## O host decide tudo e avisa os outros PCs.

enum Fase { PREPARANDO, JOGANDO, FIM }

const ENVIO := 0.1  # segundos entre os avisos do host

@export var modo := "ponto"             # para escolher o modo em mapas que têm mais de um
@export var raio := 5.0                 # tamanho da zona, em metros
@export var altura := 3.0               # até que altura acima do chão ainda conta
@export var tempo_preparo := 12.0       # segundos até o objetivo valer
@export var tempo_renascer := 8.0
@export var pausa_no_fim := 12.0        # segundos entre o fim e a próxima partida

var ativo := false
var fase := Fase.PREPARANDO
var relogio := 0.0                      # segundos que faltam na fase, quando ela tem tempo
var na_zona: Array[int] = [0, 0, 0]     # quantos de cada time estão valendo na zona
var prorrogacao := false

var _jogo: Jogo
var _painel: PainelObjetivo
var _envio := 0.0


func _ready() -> void:
	visible = false


## Liga o objetivo neste PC. O host chama no começo; nos outros, acontece no primeiro aviso.
func ligar(jogo: Jogo) -> void:
	if ativo:
		return
	ativo = true
	visible = true
	_jogo = jogo
	_jogo.objetivo = self
	_painel = PainelObjetivo.new()
	_painel.objetivo = self
	_jogo.hud.add_child(_painel)
	_jogo.hud.move_child(_painel, 0)
	_jogo.hud.get_node("%PlacarTimes").visible = false
	_ao_ligar()
	if multiplayer.is_server():
		_comecar_partida()


func _physics_process(delta: float) -> void:
	if not ativo:
		return
	if multiplayer.is_server():
		_contar()
		relogio = maxf(relogio - delta, 0.0)
		match fase:
			Fase.PREPARANDO:
				if relogio <= 0.0:
					fase = Fase.JOGANDO
					_ao_abrir()
			Fase.JOGANDO:
				_jogar(delta)
			Fase.FIM:
				if relogio <= 0.0:
					_depois_do_fim()
		_envio -= delta
		if _envio <= 0.0:
			_envio = ENVIO
			_receber.rpc(fase, relogio, na_zona, prorrogacao, _estado())
	_mostrar(delta)


@rpc("authority", "unreliable_ordered")
func _receber(nova_fase: Fase, falta: float, contagem: Array[int], extra: bool, dados: Array) -> void:
	if not ativo:
		var jogo := get_node_or_null("/root/Jogo") as Jogo
		if jogo == null:
			return
		ligar(jogo)
	fase = nova_fase
	relogio = falta
	na_zona = contagem
	prorrogacao = extra
	_ler_estado(dados)


func _contar() -> void:
	na_zona = [0, 0, 0]
	for j: Jogador in _jogo.jogadores.get_children():
		if j.time != 0 and not j.morto and not j.oculto and dentro(j.global_position):
			na_zona[j.time] += 1


func dentro(ponto: Vector3) -> bool:
	var d := ponto - centro()
	return Vector2(d.x, d.z).length() <= raio and d.y > -1.5 and d.y < altura


func disputado() -> bool:
	return na_zona[Jogo.AZUL] > 0 and na_zona[Jogo.LARANJA] > 0


## O time que está sozinho na zona (0 = ninguém, ou os dois).
func sozinho() -> int:
	if disputado() or na_zona[Jogo.AZUL] + na_zona[Jogo.LARANJA] == 0:
		return 0
	return Jogo.AZUL if na_zona[Jogo.AZUL] > 0 else Jogo.LARANJA


## Só no host: encerra a partida. vencedor 0 = empate.
func _acabar(vencedor: int, texto: String) -> void:
	fase = Fase.FIM
	relogio = pausa_no_fim
	prorrogacao = false
	_jogo.tregua = true
	_anunciar_fim.rpc(vencedor, texto)


@rpc("authority", "call_local", "reliable")
func _anunciar_fim(vencedor: int, texto: String) -> void:
	if not ativo:
		return
	_jogo.hud.esconder_morte()
	if vencedor == 0:
		_jogo.hud.mostrar_faixa("Empate", texto, Color.WHITE, pausa_no_fim)
		return
	var ganhei := vencedor == _jogo.meu_time()
	_jogo.hud.mostrar_faixa("Vitória!" if ganhei else "Derrota", texto,
		Color("ffd23c") if ganhei else Color("ff5a4d"), pausa_no_fim)
	Sons.na_tela(_jogo, "ultimate" if ganhei else "morte")


## Aviso para todos. `time` pinta o título com a cor dele.
@rpc("authority", "call_local", "reliable")
func _avisar(titulo: String, texto: String, time: int) -> void:
	if not ativo:
		return
	_jogo.hud.mostrar_faixa(titulo, texto, Jogo.CORES_TIMES[time], 3.5)
	Sons.na_tela(_jogo, "comecar", -4.0)


func _comecar_partida() -> void:
	fase = Fase.PREPARANDO
	relogio = tempo_preparo
	prorrogacao = false
	_jogo.tregua = false
	_zerar()


func _depois_do_fim() -> void:
	_comecar_partida()
	_jogo.recomecar_partida(true)


## Lugar para onde este bot deve ir. Cada um do time recebe um canto da zona, para não se amontoarem.
func destino_do_bot(j: Jogador) -> Vector3:
	var time := _jogo.do_time(j.time)
	var angulo := TAU * (time.find(j) + 0.5 * (j.time - 1)) / maxi(time.size(), 1)
	return centro() + Vector3(cos(angulo), 0, sin(angulo)) * raio * 0.65


# --- Cada modo define o que quiser daqui para baixo ---

func centro() -> Vector3: return global_position
## Base em que o time nasce: Jogo.AZUL = lado A, Jogo.LARANJA = lado B.
func lado_do_time(time: int) -> int: return time
func _ao_ligar() -> void: pass
func _zerar() -> void: pass
func _ao_abrir() -> void: pass
func _jogar(_delta: float) -> void: pass
func _mostrar(_delta: float) -> void: pass
## O que os outros PCs precisam saber além da fase, na mesma ordem de _ler_estado().
func _estado() -> Array: return []
func _ler_estado(_dados: Array) -> void: pass
## Frase curta no alto da tela.
func situacao() -> String: return ""
## Cor do marcador que aparece na tela, na direção da zona.
func cor_atual() -> Color: return Color.WHITE
## Desenha a barra do alto da tela.
func desenhar(_painel_da_tela: PainelObjetivo) -> void: pass


# --- Peças visuais ---

## Anel e disco no chão marcando a zona. Devolve o material, para trocar a cor.
static func desenhar_zona(pai: Node3D, tamanho: float) -> StandardMaterial3D:
	var mat := Efeitos.brilho(Color.WHITE)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var anel := TorusMesh.new()
	anel.inner_radius = tamanho - 0.14
	anel.outer_radius = tamanho
	anel.material = mat
	var peca := MeshInstance3D.new()
	peca.mesh = anel
	peca.position.y = 0.08
	peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(peca)
	return mat
