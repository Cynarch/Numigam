extends Node3D
## Caixinha de som num canto do mapa. Volume e alcance ficam no nó Musica (Volume Db e Max Distance).

@onready var musica: AudioStreamPlayer3D = $Musica


func _ready() -> void:
	# Começa pela hora do relógio, para quem joga junto ouvir quase o mesmo trecho.
	musica.play(fmod(Time.get_unix_time_from_system(), musica.stream.get_length()))
