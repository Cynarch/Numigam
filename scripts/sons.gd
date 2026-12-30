class_name Sons
extends RefCounted
## Toca os sons do jogo. Os arquivos ficam em sons/. Para trocar um som, substitua o .wav pelo seu,
## com o mesmo nome. Para mudar qual som uma habilidade usa, mude o nome na lista GOLPES.

const PASTA := "res://sons/%s.wav"
const MAXIMO := 36            # sons ao mesmo tempo no mapa
const INTERVALO := 45         # milissegundos entre dois sons iguais

## Som de cada golpe, por herói. As chaves são os nomes usados em dados_golpe().
const GOLPES := {
	"ork": {"basico": "soco", "disparo": "soco_forte", "f": "terremoto", "vapor": "vapor", "caldeira": "explosao"},
	"rebite": {"basico": "metal", "gerador": "escudo", "f": "rebites", "salto": "arrancada", "pouso": "baque", "fortaleza": "escudo"},
	"pebe": {"basico": "pedra", "marretada": "metal", "casca": "escudo", "f": "terremoto", "muro": "ergue", "montanha": "terremoto", "construir": "ergue"},
	"faisca": {"basico": "garra", "arrancada": "arrancada", "f": "cabo", "estouro": "raio_forte", "choque": "choque"},
	"arc": {"basico": "raio", "descarga": "raio_forte", "f": "magia", "esfera": "magia", "espada": "ergue", "corte": "corte_forte", "onda": "onda"},
	"mergold": {"basico": "corte", "terceiro": "corte_forte", "corte": "onda", "f": "rugido", "contra": "metal", "circuito": "onda"},
	"lazaro": {"basico": "martelo", "tambor": "tambor", "sumir": "some", "bando": "virada"},
	"gel": {"basico": "adaga", "f": "adaga", "refracao": "some", "clarao": "clarao", "sombra": "sombria"},
	"taehl": {"basico": "magia", "cura": "cura", "maldicao": "sombria", "f": "cura_time", "veu": "some", "ritual": "cristal"},
	"jekel": {"basico": "martelo", "compasso": "notas", "solo": "solo", "virada": "virada", "f": "riff", "refrao": "escudo", "show": "show"},
	"sillus": {"basico": "pedra", "atracao": "atrai", "orbita": "escudo", "f": "levita", "campo": "zona", "zero": "gravidade"},
	"khirgakk": {"basico": "martelo", "julgamento": "raio_forte", "juramento": "escudo", "investida": "arrancada", "sagrado": "cristal"},
	"alwin": {"basico": "garra", "lanca": "corte_forte", "pacto": "sombria", "algemas": "atrai", "escarlate": "sombria"},
	"brasa": {"basico": "soco", "lanca": "baque", "pacto": "escudo", "algemas": "arrancada", "escarlate": "explosao"},
	"boreal": {"basico": "cristal", "lanca": "cabo", "pacto": "escudo", "algemas": "baque", "escarlate": "cristal"},
	"raiz": {"basico": "pedra", "lanca": "atrai", "pacto": "ergue", "algemas": "terremoto", "escarlate": "zona"},
	"onix": {"basico": "martelo", "lanca": "levita", "pacto": "metal", "algemas": "atrai", "escarlate": "gravidade"},
	"vespa": {"basico": "adaga", "lanca": "corte_forte", "pacto": "some", "algemas": "arrancada", "escarlate": "onda"},
	"nimbo": {"basico": "raio", "lanca": "raio_forte", "pacto": "magia", "algemas": "arrancada", "escarlate": "raio_forte"},
	"mirra": {"basico": "magia", "lanca": "cristal", "pacto": "clarao", "algemas": "some", "escarlate": "sombria"},
	"aurora": {"basico": "magia", "lanca": "clarao", "pacto": "escudo", "algemas": "ergue", "escarlate": "cristal"},
	"mare": {"basico": "onda", "lanca": "baque", "pacto": "escudo", "algemas": "arrancada", "escarlate": "onda"},
	"tempo": {"basico": "cristal", "lanca": "levita", "pacto": "ergue", "algemas": "zona", "escarlate": "gravidade"},
	"forja": {"basico": "metal", "lanca": "rebites", "pacto": "escudo", "algemas": "metal", "escarlate": "ergue"},
}

static var _ultimo := {}


## Toca num ponto do mapa: fica mais baixo com a distância.
static func no_mapa(pai: Node3D, nome: String, ponto: Vector3, volume := 0.0, tom := 1.0) -> void:
	var agora := Time.get_ticks_msec()
	if nome == "" or not pai.is_inside_tree() or agora - int(_ultimo.get(nome, -1000)) < INTERVALO \
			or pai.get_tree().get_node_count_in_group("sons") >= MAXIMO:
		return
	_ultimo[nome] = agora
	var a := AudioStreamPlayer3D.new()
	a.stream = load(PASTA % nome)
	a.volume_db = volume
	a.pitch_scale = tom * randf_range(0.94, 1.06)  # para não soar repetido
	a.unit_size = 7.0
	a.max_distance = 60.0
	a.add_to_group("sons")
	a.finished.connect(a.queue_free)
	pai.add_child(a)
	a.global_position = ponto
	a.play()


## Toca igual nos dois lados: menu e avisos que só este jogador ouve.
static func na_tela(pai: Node, nome: String, volume := 0.0, tom := 1.0) -> void:
	if not pai.is_inside_tree():
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(PASTA % nome)
	a.volume_db = volume
	a.pitch_scale = tom
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	a.finished.connect(a.queue_free)
	pai.add_child(a)
	a.play()


static func golpe(jogo: Node3D, heroi: String, tipo: String, ponto: Vector3) -> void:
	var tom := 1.0
	if tipo.begins_with("compasso:1"):
		tom = 0.8  # a música Peso é mais grave
	no_mapa(jogo, GOLPES[heroi].get(tipo.get_slice(":", 0), ""), ponto + Vector3.UP, 0.0, tom)


static func musica(pai: Node, nome: String, volume: float) -> void:
	var som: AudioStreamWAV = load(PASTA % nome).duplicate()
	som.loop_mode = AudioStreamWAV.LOOP_FORWARD
	som.loop_end = roundi(som.get_length() * som.mix_rate)
	var a := AudioStreamPlayer.new()
	a.stream = som
	a.volume_db = volume
	pai.add_child(a)
	a.play()


## Volume geral, de 0 a 1.
static func ajustar_volume(valor: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(valor, 0.0001)))
	AudioServer.set_bus_mute(0, valor <= 0.0)
