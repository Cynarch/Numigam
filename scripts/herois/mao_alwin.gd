extends Node3D

var emissao := Marker3D.new()
var punho := Marker3D.new()
@onready var manga: Node3D = get_node("../Antebraco")

func _ready() -> void:
	var ossos := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var palma := BoneAttachment3D.new()
	ossos.add_child(palma)
	palma.bone_name = "Palma"
	var repouso := ossos.get_bone_global_rest(ossos.find_bone("Palma")).affine_inverse()
	palma.add_child(emissao)
	palma.add_child(punho)
	emissao.position = repouso * Vector3(0, -1.25, -6.1)
	punho.position = repouso * Vector3(0, 0, 3.8)

func alinhar(cotovelo: Vector3) -> void:
	var inicio := punho.global_position
	var eixo := cotovelo - inicio
	manga.global_transform = Transform3D(Basis.looking_at(eixo, global_basis.y.normalized()).scaled_local(Vector3(1, 1, eixo.length())), inicio)
