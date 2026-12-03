extends Camera3D

@export var objetivo: Node3D
@export var offset: Vector3 = Vector3(0.0, 4.0, 7.0)
@export var suavizado: float = 5.0

func _process(delta: float) -> void:
	if objetivo == null:
		return

	var posicion_deseada: Vector3 = objetivo.global_position + offset
	var factor: float = 1.0 - exp(-suavizado * delta)
	global_position = global_position.lerp(posicion_deseada, factor)

	look_at(objetivo.global_position + Vector3.UP * 1.2, Vector3.UP)
