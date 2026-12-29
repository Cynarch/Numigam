class_name Granada
extends Node3D
## Bomba de choque de Esfaki Ador: explode em quem acertar ou gruda no cenário e espera o pavio ou a ordem dele.
## Todos os PCs mostram o voo, mas só o host decide
## onde ela explode e quem leva dano.

const VELOCIDADE := 22.0
const GRAVIDADE := 13.0
const RAIO := 4.5
const DANO_CENTRO := 40
const DANO_BORDA := 20
const MARCAS := 2             # marcas elétricas em quem for atingido
const TEMPO_MAXIMO := 4.0
const PAVIO := 3.0            # segundos grudada na parede ou no chão antes de explodir sozinha

var dono := 0
var velocidade := Vector3.ZERO

var explodiu := false         # usado só no host

var _tempo := 0.0
var _pavio := PAVIO
var _parada := false
var _rastro := 0.0


## Avança um quadro. Usado pela granada e pela prévia da trajetória,
## para que o arco mostrado seja igual ao voo de verdade.
static func passo(espaco: PhysicsDirectSpaceState3D, pos: Vector3, vel: Vector3, delta: float, ignorar: Array[RID]) -> Dictionary:
	vel.y -= GRAVIDADE * delta
	var destino := pos + vel * delta
	# Os trechos se sobrepõem para a granada nunca passar entre dois quadros.
	var folga := vel.normalized() * 0.13
	var consulta := PhysicsRayQueryParameters3D.create(pos - folga, destino + folga)
	consulta.exclude = ignorar
	var r := espaco.intersect_ray(consulta)
	if r.is_empty():
		return {"pos": destino, "vel": vel, "bateu": false}
	return {"pos": r.position + r.normal * 0.15, "vel": vel, "bateu": true, "normal": r.normal, "alvo": r.collider}


func _physics_process(delta: float) -> void:
	_tempo += delta
	if _tempo > TEMPO_MAXIMO + PAVIO + 1.0:
		queue_free()  # segurança, caso o aviso de explosão não chegue
		return
	if _parada:
		_pavio -= delta
		scale = Vector3.ONE * (1.0 + 0.35 * absf(sin(pow(PAVIO - _pavio, 2.0) * 4.0)))
		if _pavio <= 0.0:
			_explodir()
		return
	var quem := get_parent().get_node_or_null("Jogadores/%d" % dono) as Jogador
	var ignorar := (get_parent() as Jogo).corpos_do_time(quem)
	var p := passo(get_world_3d().direct_space_state, global_position, velocidade, delta, ignorar)
	global_position = p.pos
	velocidade = p.vel
	rotate_object_local(Vector3.RIGHT, 14.0 * delta)
	_rastro -= delta
	if _rastro <= 0.0:
		_rastro = 0.025
		Efeitos.faisca(get_parent(), global_position, 0.05)
	if not p.bateu and _tempo < TEMPO_MAXIMO:
		return
	_parada = true
	if not p.bateu or p.alvo.has_method("receber_dano"):
		_pavio = 0.0
		_explodir()


func _explodir() -> void:
	if multiplayer.is_server() and not explodiu:
		explodiu = true
		(get_parent() as Jogo).explodir_granada(self)
