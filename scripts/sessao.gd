class_name Sessao
extends RefCounted
## Dados que precisam sobreviver à troca de cenas (menu -> partida -> menu).

enum Modo { TREINO, HOST, CLIENTE, BOT }

const PORTA := 7777
const MAX_JOGADORES := 12
const ARQUIVO := "user://config.cfg"

## Lista de heróis, na ordem do menu: tanks, DPS e suportes. Para adicionar um, crie a cena dele, inclua aqui
## e escreva as habilidades em scripts/habilidades.gd.
const HEROIS := {
	"ork": {
		"nome": "Sebastião",
		"funcao": "tank",
		"cor": Color("ff9a4c"),
		"cena": "res://cenas/jogador_ork.tscn",
		"modelo": "res://cenas/herois/sebastiao.tscn",
		"resumo": "TANK   ·   Ogro   ·   450 de vida",
	},
	"rebite": {
		"nome": "Rebite",
		"funcao": "tank",
		"cor": Color("9dff5a"),
		"cena": "res://cenas/jogador_rebite.tscn",
		"modelo": "res://cenas/herois/rebite.tscn",
		"resumo": "TANK   ·   Máquina   ·   400 de vida",
	},
	"pebe": {
		"nome": "Pebe",
		"funcao": "tank",
		"cor": Color("5dffb0"),
		"cena": "res://cenas/jogador_pebe.tscn",
		"modelo": "res://cenas/herois/pebe.tscn",
		"resumo": "TANK   ·   Magia   ·   400 de vida (se cair, o gnomo continua)",
	},
	"khirgakk": {
		"nome": "Khirgakk",
		"funcao": "tank",
		"cor": Color("ffd45e"),
		"cena": "res://cenas/jogador_khirgakk.tscn",
		"modelo": "res://cenas/herois/khirgakk.tscn",
		"resumo": "TANK   ·   Magia divina (anão)   ·   450 de vida",
	},
	"brasa": {
		"nome": "Rasvan",
		"funcao": "tank",
		"cor": Color("ff762f"),
		"cena": "res://cenas/jogador_brasa.tscn",
		"modelo": "res://cenas/herois/brasa.tscn",
		"resumo": "TANK   ·   Rei de Erabi’Su   ·   435 de vida",
	},
	"boreal": {
		"nome": "Sentinela Azul",
		"funcao": "tank",
		"cor": Color("63cbff"),
		"cena": "res://cenas/jogador_boreal.tscn",
		"modelo": "res://cenas/herois/boreal.tscn",
		"resumo": "TANK   ·   Cavaleiro protetor   ·   405 de vida",
	},
	"raiz": {
		"nome": "Elloel Turi",
		"funcao": "tank",
		"cor": Color("abe360"),
		"cena": "res://cenas/jogador_raiz.tscn",
		"modelo": "res://cenas/herois/raiz.tscn",
		"resumo": "TANK   ·   A Besta de Saturno   ·   420 de vida",
	},
	"onix": {
		"nome": "Naarfin",
		"funcao": "tank",
		"cor": Color("bf8aff"),
		"cena": "res://cenas/jogador_onix.tscn",
		"modelo": "res://cenas/herois/onix.tscn",
		"resumo": "TANK   ·   Imperador Caolho   ·   415 de vida",
	},
	"faisca": {
		"nome": "Esfaki Ador",
		"funcao": "dps",
		"cor": Color("ffc93c"),
		"cena": "res://cenas/jogador_faisca.tscn",
		"modelo": "res://cenas/herois/faisca.tscn",
		"resumo": "DPS   ·   Máquina   ·   225 de vida",
	},
	"arc": {
		"nome": "Arc Predonius",
		"funcao": "dps",
		"cor": Color("d28bff"),
		"cena": "res://cenas/jogador_arc.tscn",
		"modelo": "res://cenas/herois/arc.tscn",
		"resumo": "DPS   ·   Magia (Logidis)   ·   200 de vida",
	},
	"mergold": {
		"nome": "Mergold",
		"funcao": "dps",
		"cor": Color("ffb347"),
		"cena": "res://cenas/jogador_mergold.tscn",
		"modelo": "res://cenas/herois/mergold.tscn",
		"resumo": "DPS   ·   Magia (Lenqno)   ·   250 de vida",
	},
	"gel": {
		"nome": "Gel Azemn",
		"funcao": "dps",
		"cor": Color("ffe08a"),
		"cena": "res://cenas/jogador_gel.tscn",
		"modelo": "res://cenas/herois/gel.tscn",
		"resumo": "DPS   ·   Magia (elfo Obstectis)   ·   200 de vida",
	},
	"lazaro": {
		"nome": "Lázaro",
		"funcao": "dps",
		"cor": Color("7cc4ff"),
		"cena": "res://cenas/jogador_lazaro.tscn",
		"modelo": "res://cenas/herois/lazaro.tscn",
		"resumo": "DPS   ·   Batuqueiro   ·   200 de vida",
	},
	"vespa": {
		"nome": "Xhwel Vkyz",
		"funcao": "dps",
		"cor": Color("48e4ca"),
		"cena": "res://cenas/jogador_vespa.tscn",
		"modelo": "res://cenas/herois/vespa.tscn",
		"resumo": "DPS   ·   Zarrae · Ladino   ·   185 de vida",
	},
	"nimbo": {
		"nome": "Nerumiel",
		"funcao": "dps",
		"cor": Color("64cdff"),
		"cena": "res://cenas/jogador_nimbo.tscn",
		"modelo": "res://cenas/herois/nimbo.tscn",
		"resumo": "DPS   ·   Atira Dor · Magitecnologia   ·   200 de vida",
	},
	"mirra": {
		"nome": "Erulietta",
		"funcao": "dps",
		"cor": Color("ff81bd"),
		"cena": "res://cenas/jogador_mirra.tscn",
		"modelo": "res://cenas/herois/mirra.tscn",
		"resumo": "DPS   ·   Chapéu encantado   ·   195 de vida",
	},
	"taehl": {
		"nome": "Taehl",
		"funcao": "suporte",
		"cor": Color("9f8bff"),
		"cena": "res://cenas/jogador_taehl.tscn",
		"modelo": "res://cenas/herois/taehl.tscn",
		"resumo": "SUPORTE   ·   Magia (elfo)   ·   200 de vida",
	},
	"jekel": {
		"nome": "Jekel Fusion",
		"funcao": "suporte",
		"cor": Color("ffcf3f"),
		"cena": "res://cenas/jogador_jekel.tscn",
		"modelo": "res://cenas/herois/jekel.tscn",
		"resumo": "SUPORTE   ·   Magia (orc)   ·   275 de vida",
	},
	"sillus": {
		"nome": "Sillus",
		"funcao": "suporte",
		"cor": Color("ff9ff0"),
		"cena": "res://cenas/jogador_sillus.tscn",
		"modelo": "res://cenas/herois/sillus.tscn",
		"resumo": "SUPORTE   ·   Magia (gnomo)   ·   200 de vida",
	},
	"alwin": {
		"nome": "Alwin",
		"funcao": "suporte",
		"cor": Color("ff2f45"),
		"cena": "res://cenas/jogador_alwin.tscn",
		"modelo": "res://cenas/herois/alwin.tscn",
		"resumo": "SUPORTE   ·   Magia de sangue   ·   225 de vida",
	},
	"aurora": {
		"nome": "Aleria Junesar",
		"funcao": "suporte",
		"cor": Color("ffcc60"),
		"cena": "res://cenas/jogador_aurora.tscn",
		"modelo": "res://cenas/herois/aurora.tscn",
		"resumo": "SUPORTE   ·   Voz de Qfanzua   ·   220 de vida",
	},
	"mare": {
		"nome": "Golvan",
		"funcao": "suporte",
		"cor": Color("a6ff94"),
		"cena": "res://cenas/jogador_mare.tscn",
		"modelo": "res://cenas/herois/mare.tscn",
		"resumo": "SUPORTE   ·   Seiva-Nova · Druida   ·   235 de vida",
	},
	"tempo": {
		"nome": "Adratina",
		"funcao": "suporte",
		"cor": Color("b8acff"),
		"cena": "res://cenas/jogador_tempo.tscn",
		"modelo": "res://cenas/herois/tempo.tscn",
		"resumo": "SUPORTE   ·   Mãe dos Dragões   ·   210 de vida",
	},
	"forja": {
		"nome": "Petr Goyasho",
		"funcao": "suporte",
		"cor": Color("ff9952"),
		"cena": "res://cenas/jogador_forja.tscn",
		"modelo": "res://cenas/herois/forja.tscn",
		"resumo": "SUPORTE   ·   Artífice goblin   ·   250 de vida",
	},
}

static var modo: Modo = Modo.TREINO
static var ip := "127.0.0.1"
static var nome := "Jogador"
static var heroi := "faisca"
static var heroi_bot := ""       # vazio = aleatório
static var formato := 1          # jogadores por time: 1 (sem times), 3 ou 6
static var chefe := false        # modo PVE: quatro heróis contra o Lázaro (vale com BOT e HOST)
static var time := 0             # time preferido: 0 (tanto faz), 1 (Azul) ou 2 (Laranja)
static var mapa := ""            # cena do mapa (vazio = o que está em cenas/jogo.tscn)
static var objetivo := "ponto"   # "ponto" ou "carga", em mapas que têm os dois (vazio = o primeiro)
static var aviso := ""           # mensagem exibida ao voltar para o menu
static var volume := 0.7         # de 0 a 1, no menu e na pausa
static var sensibilidade := 1.0  # ajustável no menu de pausa (Esc)


static func carregar() -> void:
	var c := ConfigFile.new()
	modo = Modo.BOT  # na primeira vez, o menu abre em "Contra bots"
	if c.load(ARQUIVO) == OK:
		nome = str(c.get_value("jogador", "nome", nome))
		ip = str(c.get_value("jogador", "ip", ip))
		sensibilidade = float(c.get_value("jogador", "sensibilidade", sensibilidade))
		volume = clampf(float(c.get_value("jogador", "volume", volume)), 0.0, 1.0)
		heroi = str(c.get_value("jogador", "heroi", heroi))
		heroi_bot = str(c.get_value("jogador", "heroi_bot", heroi_bot))
		formato = int(c.get_value("jogador", "formato", formato))
		time = int(c.get_value("jogador", "time", time))
		modo = int(c.get_value("jogador", "modo", modo)) as Modo
		chefe = bool(c.get_value("jogador", "chefe", chefe))
		objetivo = str(c.get_value("jogador", "objetivo", objetivo))
	if not modo in Modo.values():
		modo = Modo.TREINO
	if not modo in [Modo.BOT, Modo.HOST]:
		chefe = false
	if not objetivo in ["ponto", "carga"]:
		objetivo = "ponto"
	if not time in [0, 1, 2]:
		time = 0
	if formato == 5:
		formato = 6  # configuração salva antes de o 5 x 5 virar 6 x 6
	if not formato in [1, 3, 6]:
		formato = 1
	if not HEROIS.has(heroi):
		heroi = "faisca"
	if not HEROIS.has(heroi_bot):
		heroi_bot = ""


static func salvar() -> void:
	var c := ConfigFile.new()
	c.set_value("jogador", "nome", nome)
	c.set_value("jogador", "ip", ip)
	c.set_value("jogador", "sensibilidade", sensibilidade)
	c.set_value("jogador", "volume", volume)
	c.set_value("jogador", "heroi", heroi)
	c.set_value("jogador", "heroi_bot", heroi_bot)
	c.set_value("jogador", "formato", formato)
	c.set_value("jogador", "time", time)
	c.set_value("jogador", "modo", modo)
	c.set_value("jogador", "chefe", chefe)
	c.set_value("jogador", "objetivo", objetivo)
	c.save(ARQUIVO)
