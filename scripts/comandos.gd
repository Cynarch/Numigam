class_name Comandos
extends RefCounted
## O que um personagem quer fazer neste quadro. Quem preenche é o teclado
## (jogador) ou a IA (bot); o resto do jogo não sabe a diferença.

## Comandos do projeto, na ordem das opções de tecla do herói: E, F, Shift e botão direito.
const TECLAS := ["habilidade_1", "melee", "habilidade_2", "botao_direito"]

var mover := Vector2.ZERO        # x: direita, y: para trás
var pular := false               # só no quadro em que apertou
var atirar := false
var recarregar := false          # só no quadro em que apertou
var melee_seguro := false
var subir := false
var descer := false
var melee := false               # só no quadro em que apertou
var habilidade_1 := false        # só no quadro em que apertou
var habilidade_1_segura := false # enquanto segura
var habilidade_2 := false        # enquanto segura
var habilidade_2_agora := false  # só no quadro em que apertou
var ultimate := false            # só no quadro em que apertou
var ultimate_segura := false     # enquanto segura


func limpar() -> void:
	mover = Vector2.ZERO
	pular = false
	atirar = false
	recarregar = false
	melee_seguro = false
	subir = false
	descer = false
	melee = false
	habilidade_1 = false
	habilidade_1_segura = false
	habilidade_2 = false
	habilidade_2_agora = false
	ultimate = false
	ultimate_segura = false


## O herói diz em que tecla fica cada uma das três habilidades dele.
func ler_teclado(heroi: Heroi) -> void:
	var tecla_1: String = TECLAS[heroi.tecla_1]
	var tecla_f: String = TECLAS[heroi.tecla_melee]
	var tecla_2: String = TECLAS[heroi.tecla_2]
	mover = Input.get_vector("esquerda", "direita", "frente", "tras")
	pular = Input.is_action_just_pressed("pular")
	atirar = Input.is_action_pressed("atirar")
	recarregar = Input.is_action_just_pressed("recarregar")
	melee_seguro = Input.is_action_pressed(tecla_f)
	subir = Input.is_action_pressed("pular")
	descer = Input.is_key_pressed(KEY_CTRL)
	melee = Input.is_action_just_pressed(tecla_f)
	habilidade_1 = Input.is_action_just_pressed(tecla_1)
	habilidade_1_segura = Input.is_action_pressed(tecla_1)
	habilidade_2 = Input.is_action_pressed(tecla_2)
	habilidade_2_agora = Input.is_action_just_pressed(tecla_2)
	ultimate = Input.is_action_just_pressed("ultimate")
	ultimate_segura = Input.is_action_pressed("ultimate")
