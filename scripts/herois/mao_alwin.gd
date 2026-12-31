extends Node3D

var emissao := Marker3D.new()

func _ready() -> void:
	var ossos := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var palma := BoneAttachment3D.new()
	ossos.add_child(palma)
	palma.bone_name = "Palma"
	var repouso := ossos.get_bone_global_rest(ossos.find_bone("Palma")).affine_inverse()
	palma.add_child(emissao)
	emissao.position = repouso * Vector3(0, -1.25, -6.1)
