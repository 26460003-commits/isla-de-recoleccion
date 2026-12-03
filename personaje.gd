extends CharacterBody3D

@export var velocidad_caminar: float = 5.0
@export var velocidad_correr: float = 9.0
@export var fuerza_salto: float = 6.5
@export var gravedad: float = 18.0
@export var velocidad_rotacion: float = 10.0

@onready var visual: Node3D = $Visual
@onready var anim_player: AnimationPlayer = $AnimationPlayer

var velocidad_actual: float = 5.0

func _physics_process(delta: float) -> void:
	# 1. Gravedad independiente de los FPS
	if not is_on_floor():
		velocity.y -= gravedad * delta

	# 2. Salto
	if Input.is_action_just_pressed("saltar") and is_on_floor():
		velocity.y = fuerza_salto

	# 3. Entrada de teclado con los nombres exactos de tu Mapa de Entrada
	var input_dir := Input.get_vector("izquierda", "derecha", "adelante", "atras")
	var direccion := Vector3(input_dir.x, 0.0, input_dir.y)

	# Normalización para que moverse en diagonal no sea más rápido
	if direccion.length() > 0.0:
		direccion = direccion.normalized()

	# Correr al mantener Shift presionado
	velocidad_actual = velocidad_correr if Input.is_key_pressed(KEY_SHIFT) else velocidad_caminar

	velocity.x = direccion.x * velocidad_actual
	velocity.z = direccion.z * velocidad_actual

	# Rotar el cuerpo visual hacia donde camina
	if direccion != Vector3.ZERO:
		var angulo_objetivo := atan2(direccion.x, direccion.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, angulo_objetivo, velocidad_rotacion * delta)

	move_and_slide()
	actualizar_animacion()

func actualizar_animacion() -> void:
	# Calculamos la velocidad real horizontal en el plano XZ
	var vel_horizontal := Vector2(velocity.x, velocity.z).length()

	if not is_on_floor():
		if anim_player.has_animation("saltar"):
			anim_player.play("saltar")
	elif vel_horizontal > 0.1:
		# Cambia de caminar a correr según la velocidad real
		if vel_horizontal > 6.5 and anim_player.has_animation("correr"):
			anim_player.play("correr")
		elif anim_player.has_animation("caminar"):
			anim_player.play("caminar")
	else:
		if anim_player.has_animation("detenido"):
			anim_player.play("detenido")
