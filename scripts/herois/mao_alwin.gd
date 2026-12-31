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
	punho.position = repouso * Vector3(0, 0, 3.25)

	ossos.skeleton_updated.connect(ajustar_manga)

# O osso termina de atualizar depois do seek da animação.
func ajustar_manga() -> void:
	var lado := 1.0 if get_parent().name == &"MaoD" else -1.0
	var base := get_parent().get_parent() as Node3D
	var cotovelo := base.to_global(Vector3(lado * 0.51, -0.47, 0.12))
	var inicio := punho.global_position
	var eixo := cotovelo - inicio
	var orientacao := Basis.looking_at(eixo, global_basis.y.normalized())
	manga.global_transform = Transform3D(orientacao.scaled_local(Vector3(1, 1, eixo.length())), inicio)
