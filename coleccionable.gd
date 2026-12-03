extends Area3D
## =====================================================================
##  COLECCIONABLE (moneda)  ·  Rol: Juego
## ---------------------------------------------------------------------
##  Un Area3D detecta cuando un cuerpo físico entra en su forma de
##  colisión (no lo empuja, solo avisa). Cuando entra el personaje:
##  le avisa a Juego para sumar puntos y desaparece.
##  Mientras tanto gira y flota usando dt.
## =====================================================================

@export var puntos: int = 10              # cuánto vale esta moneda
@export var velocidad_giro: float = 2.5   # radianes por segundo
@export var altura_flote: float = 0.15    # cuánto sube y baja
@export var frecuencia_flote: float = 2.0 # qué tan rápido sube y baja

var altura_base: float
var tiempo: float = 0.0
var recogido: bool = false


func _ready() -> void:
	altura_base = position.y
	# Desfase distinto por moneda para que no floten todas al mismo tiempo.
	tiempo = position.x + position.z
	body_entered.connect(_al_tocar)


func _process(delta: float) -> void:
	tiempo += delta
	# Giro: ángulo = ángulo + velocidad · dt  (no depende de los FPS)
	rotation.y += velocidad_giro * delta
	# Flote: y = base + A · sen(ω · t)
	position.y = altura_base + sin(tiempo * frecuencia_flote) * altura_flote


func _al_tocar(cuerpo: Node3D) -> void:
	# Solo cuenta si quien la toca es el personaje (CharacterBody3D).
	if recogido or not cuerpo is CharacterBody3D:
		return
	recogido = true
	get_tree().get_first_node_in_group("juego").recoger(self)

	# Pequeña animación: la moneda (solo la malla) se encoge en 0.2 s
	# y luego se borra de la escena con queue_free().
	set_deferred("monitoring", false)
	var animacion := create_tween()
	animacion.tween_property($MeshInstance3D, "scale", Vector3(0.01, 0.01, 0.01), 0.2)
	animacion.tween_callback(queue_free)
