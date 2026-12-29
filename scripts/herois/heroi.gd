class_name Heroi
extends Node
## Base de todos os heróis: cuida das recargas e da carga da ultimate.
## Para criar um herói novo, estenda este script e preencha as funções do fim.

@export var nome := "Herói"
@export var vida_maxima := 200
@export var velocidade := 1.0      # multiplica a velocidade de andar
@export var usa_arma := true       # false = o clique ataca corpo a corpo
@export var recarga_1 := 5.0       # habilidade 1, em segundos
@export var tempo_carga_1 := 0.0   # maior que 0 = segurar a habilidade 1 dá mais força
@export var recarga_2 := 7.0       # habilidade 2, em segundos
@export var habilidade_2_mira := true  # true = segurar mira e soltar usa
@export var dano_para_ultimate := 600.0
@export var carga_por_segundo := 0.5  # % ganho sozinho com o tempo
@export var duracao_ultimate := 6.0
@export var espera_regenerar := 6.0    # segundos sem apanhar até começar a curar
@export_range(0.0, 1.0) var firmeza := 0.0  # 0.4 = empurrões 40% mais fracos
@export var cor_ultimate := Color("5edbff")  # borda da tela durante a ultimate

@export_group("Teclas")
@export_enum("E", "F", "Shift", "Botão direito") var tecla_1 := 0      # habilidade 1
@export_enum("E", "F", "Shift", "Botão direito") var tecla_melee := 1  # golpe (melee)
@export_enum("E", "F", "Shift", "Botão direito") var tecla_2 := 2      # habilidade 2

@export_group("Golpe (melee)")
@export var melee_dano := 45
@export var melee_alcance := 2.6
@export var melee_recarga := 0.9
@export var melee_empurrao := 0.0
@export var melee_acerta_todos := false  # true = atinge todos à frente

@export_group("Ícones (golpe, habilidade 1, habilidade 2, ultimate)")
@export var simbolos: Array[IconeHabilidade.Simbolo] = [
	IconeHabilidade.Simbolo.SOCO, IconeHabilidade.Simbolo.ARRANCADA,
	IconeHabilidade.Simbolo.GRANADA, IconeHabilidade.Simbolo.RAIO]

var resistencia := 1.0         # multiplica o tempo de lentidão, dança e flutuação que sofre
var espera_1 := 0.0
var espera_2 := 0.0
var espera_melee := 0.0
var carregando := false        # segurando a habilidade 1 para dar mais força
var forca := 0.0               # 0 a 1: quanto já carregou
var mirando := false           # segurando a habilidade 2 para mirar
var carga := 0.0               # 0 a 100
var ultimate_restante := 0.0
var recurso := -1.0            # 0 a 100; -1 = este herói não usa recurso próprio
var nome_recurso := ""
var tecla_ultimate := "Q"      # como aparece na tela
var alcance_aliado := 0.0      # maior que 0 = tem habilidade que mira em um aliado
var aliado_mirado: Jogador
var passos_leves := false      # true = os adversários não ouvem os passos
var queda_maxima := INF        # velocidade máxima ao cair
var revide := 0                # dano em quem bate de perto
var altura_corpo := 1.6        # até onde o corpo pode ser atingido

@onready var jogador: Jogador = get_parent()


## Deixa o herói no ritmo geral do jogo. Chamada em todos os PCs, antes de ele entrar na partida.
func aplicar_ritmo() -> void:
	recarga_1 *= Ritmo.RECARGAS
	recarga_2 *= Ritmo.RECARGAS
	melee_recarga *= Ritmo.RECARGAS
	carga_por_segundo *= Ritmo.ULTIMATE
	dano_para_ultimate /= Ritmo.ULTIMATE
	espera_regenerar *= Ritmo.ESPERA_REGENERAR


## Como a tecla escolhida aparece na tela.
func nome_tecla(tecla: int) -> String:
	return ["E", "F", "Shift", "Direito"][tecla]


## Chamada a cada quadro de física, só no PC de quem controla o herói.
func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	if jogador.local() and alcance_aliado > 0.0:
		aliado_mirado = jogador.aliado_na_mira(alcance_aliado) if livre else null
	espera_1 = maxf(espera_1 - delta, 0.0)
	espera_2 = maxf(espera_2 - delta, 0.0)
	espera_melee = maxf(espera_melee - delta, 0.0)
	if ultimate_restante > 0.0:
		ultimate_restante -= delta
		if ultimate_restante <= 0.0:
			ultimate_restante = 0.0
			_terminar_ultimate()
	else:
		carga = minf(carga + carga_por_segundo * delta, 100.0)
	if not livre:
		if mirando:
			mirando = false
			_mirar_habilidade_2(false)
		carregando = false
		return
	if carregando:
		# Solta sozinho pouco depois de chegar na força máxima.
		forca = minf(forca + delta / tempo_carga_1, 1.4)
		if not cmd.habilidade_1_segura or forca >= 1.4:
			carregando = false
			forca = minf(forca, 1.0)
			_usar_habilidade_1()
			espera_1 = recarga_1
		return
	if jogador.preparando_habilidade():
		return
	if cmd.habilidade_1 and espera_1 <= 0.0 and _pagar(0):
		if tempo_carga_1 > 0.0:
			carregando = true
			forca = 0.0
			mirando = false
			_mirar_habilidade_2(false)
			jogador.mostrar_pose("carregar", tempo_carga_1 * 1.4)
			return
		_usar_habilidade_1()
		espera_1 = recarga_1
	if cmd.melee and espera_melee <= 0.0 and not mirando and _pagar(1):
		espera_melee = melee_recarga
		_usar_melee()
	if cmd.habilidade_2_agora and espera_2 <= 0.0 and _pagar(2):
		if habilidade_2_mira:
			mirando = true
		else:
			_usar_habilidade_2()
			espera_2 = recarga_2
	# Segurar mira, soltar usa. Um toque rápido usa na hora.
	if mirando:
		_mirar_habilidade_2(true)
		if not cmd.habilidade_2:
			mirando = false
			_mirar_habilidade_2(false)
			_usar_habilidade_2()
			espera_2 = recarga_2
	if cmd.ultimate and carga >= 100.0 and ultimate_restante <= 0.0 and pode_ultimate():
		carga = 0.0
		ultimate_restante = duracao_ultimate
		_usar_ultimate()


## Causar dano carrega a ultimate (menos enquanto ela está ativa).
func ao_causar_dano(dano: int) -> void:
	if ultimate_restante <= 0.0:
		carga = minf(carga + dano * 100.0 / dano_para_ultimate, 100.0)


func ganhar_carga(quanto: float) -> void:
	carga = minf(carga + quanto, 100.0)


func _pagar(habilidade: int) -> bool:
	if not tem_recurso(habilidade):
		return false
	if recurso >= 0.0:
		recurso -= custo(habilidade)
	return true


func tem_recurso(habilidade: int) -> bool:
	return recurso < 0.0 or recurso >= custo(habilidade)


## Ao morrer ou renascer: cancela o que estava em uso e zera as recargas.
## A carga da ultimate é mantida.
func reiniciar() -> void:
	espera_1 = 0.0
	espera_2 = 0.0
	espera_melee = 0.0
	carregando = false
	if mirando:
		mirando = false
		_mirar_habilidade_2(false)
	if ultimate_restante > 0.0:
		ultimate_restante = 0.0
		_terminar_ultimate()


# --- Cada herói define o que quiser daqui para baixo ---

func _usar_melee() -> void: jogador.golpear("f")
func _usar_habilidade_1() -> void: pass
func _usar_habilidade_2() -> void: pass
func _mirar_habilidade_2(_ativo: bool) -> void: pass
func _usar_ultimate() -> void: jogador.rede_ultimate = true
## Falta alguma condição para a ultimate, além da carga?
func pode_ultimate() -> bool: return true
## Texto curto mostrado perto da mira.
func aviso() -> String: return ""
func _terminar_ultimate() -> void: jogador.rede_ultimate = false

## Custo em recurso: 0 = habilidade 1, 1 = golpe, 2 = habilidade 2.
func custo(_habilidade: int) -> float: return 0.0
## Efeito visual de um golpe ou habilidade, chamado em todos os PCs.
func mostrar_efeito(_jogo: Jogo, _tipo: String, _fim: Vector3, _alcance: float) -> void: pass
func ao_sofrer_dano(_dano: int) -> void: pass
## Só no host: a passiva pode mudar um pouco o dano que este herói causa ou sofre.
func ajustar_dano_causado(dano: int, _alvo: Node3D) -> int: return dano
func ajustar_dano_sofrido(dano: int) -> int: return dano
## Só no host: este herói curou outra pessoa.
func ao_curar_aliado(_quanto: int) -> void: pass
## Só no host: a vida acabou. Devolver true evita a morte (por exemplo, trocando de forma).
func sobreviver() -> bool: return false
## Jogador.forma mudou. Chamada em todos os PCs.
func mudar_forma(_forma: int) -> void: pass
## Terminou um salto feito com jogador.saltar_para().
func ao_pousar() -> void: pass
## Um golpe com "detona" acertou alguém que tinha `marcas` acumuladas.
func ao_detonar(_marcas: int) -> void: pass

## Segundos entre tiros. O host também usa isto para validar a cadência.
func intervalo_tiro(_em_ultimate: bool) -> float: return Jogador.INTERVALO_TIRO
func gasta_municao(_em_ultimate: bool) -> bool: return true
func fator_velocidade(_em_ultimate: bool) -> float: return velocidade
func intangivel_na_ultimate() -> bool: return false

## Para heróis sem arma: chamada a cada quadro; `atacando` = clique apertado.
func atacar_sem_arma(_delta: float, _atacando: bool) -> void: pass

## Movimento das mãos na tela durante um golpe (t vai de 0 a 1):
## [posição esquerda, giro esquerda, posição direita, giro direita].
func pose_das_maos(_tipo: String, _t: float, _lado: float) -> Array[Vector3]:
	return [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]

## Dados de um golpe. O host usa isto para validar e aplicar o efeito.
## Devolver {} significa que o herói não tem esse golpe. O ataque do clique se chama "basico".
## Obrigatórios: dano, alcance, recarga, duracao, arma. Opcionais:
##   forma: "frente" (padrão), "area" (em volta), "linha" (reta, com `largura`)
##   todos: atinge todos, e não só o primeiro    momento: quando acerta (0 a 1)
##   empurrao, subida: arremessa    batida: dano extra se o alvo bater na parede
##   puxa: traz o alvo    lentidao, tempo_lentidao
##   cura: cura quem bateu    marca: marcas aplicadas    detona: dano por marca
##   corrente: dano que salta para outro inimigo perto    cor: cor desse raio
##   perto, dano_perto: até essa distância o dano é outro
##   escudo, tempo_escudo: protege quem usou e os aliados no alcance    so_eu: não protege os aliados
##   aliado: id de quem recebe a "casca" ou o "elo" (0 = ninguém)
##   veu: {oculta, escudo} em segundos e vida, para `aliado` ou para quem usou
##   casca: {escudo, tempo} que estoura no fim    elo: segundos dividindo o dano
##   constroi: dados de uma Construcao    arena: raio do anel de muros
##   costas: multiplica o dano pelas costas    emboscada: dano a mais se estava invisível
##   oculta: segundos invisível    cega: segundos sem enxergar
##   queda, esfera, apara, circuito, sombra: ver scripts/poderes.gd
##   apoio: {raio, tempo, embalo, furia} para quem usou e aliados    amaldicoa, danca, flutua: segundos
##   cura_aliado: vida para `aliado`    cura_time: vida para o aliado mais ferido por perto, ao acertar
##   cura_area: vida para todos no alcance    limpa: tira lentidão e prisões    puxa_aliado: escudo de quem vem
##   fortalece: {aliado, eu}, cada um com {custo, escudo, furia, embalo, limpa, tempo}: vale "eu" se não há aliado
##   zona, gravidade_zero: ver scripts/poderes.gd
##   chuva: {quantos, raio, dano, raio_queda} de meteoros    refaz: segundos até voltar à forma normal
func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	if tipo != "f":
		return {}
	return {
		"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.36,
		"todos": melee_acerta_todos, "empurrao": melee_empurrao, "cura": 0, "arma": "corpo a corpo"}

# --- IA: como o bot joga com este herói ---

## Distância que o bot tenta manter do adversário (mínima, máxima).
func distancia_bot() -> Vector2: return Vector2(8.0, 14.0)

## Decide quando o bot usa cada habilidade. `bot.cmd` são as "teclas" dele.
## Aliado que o bot deve olhar agora em vez do adversário (null = nenhum).
func aliado_do_bot() -> Jogador: return null

## Foge para se curar quando está com pouca vida?
func recua_bot() -> bool: return true

## Suportes andam com o time.
func segue_aliados() -> bool: return false

## Chamada enquanto o bot olha para o aliado de aliado_do_bot().
func apoiar_bot(_bot: Bot, _aliado: Jogador) -> void: pass

func pensar_bot(_bot: Bot, _alvo: Jogador, _distancia: float, _vendo: bool) -> void: pass
