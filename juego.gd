extends Node
## =====================================================================
##  JUEGO  ·  Rol: Juego  ·  Proyecto final de Graficación (Isla)
## ---------------------------------------------------------------------
##  Es el "árbitro" del juego. Lleva:
##    1. Los estados del juego: JUGANDO, GANASTE y PERDISTE.
##    2. El puntaje y cuántos objetos llevas recogidos.
##    3. El tiempo que queda (cuenta regresiva con dt).
##    4. Las vidas: se pierden al chocar con un obstáculo o al caer al agua.
##  El HUD (hud.gd) solo LEE estas variables para dibujarlas.
##  Unidades del temario: 5 (estados y dt) y apoya a la 1 (HUD).
## =====================================================================

# ---------------------------------------------------------------------
# 1. ESTADOS DEL JUEGO
# ---------------------------------------------------------------------
# Un enum es una lista de nombres que por dentro son números 0, 1, 2.
# Así no hay errores de dedo como "ganate" en lugar de "ganaste".
enum Estado { JUGANDO, GANASTE, PERDISTE }

# ---------------------------------------------------------------------
# 2. AJUSTES (se cambian desde el Inspector sin tocar el código)
# ---------------------------------------------------------------------
@export var tiempo_limite: float = 75.0       # segundos para recoger todo
@export var vidas_iniciales: int = 3
@export var segundos_invulnerable: float = 1.5 # tras un golpe no te vuelven a pegar
@export var fuerza_rebote: float = 5.5        # salto hacia arriba al recibir golpe
@export var nivel_agua: float = -1.6          # si el personaje baja de aquí, cayó al agua
@export var bono_por_segundo: int = 5         # puntos extra por cada segundo sobrante al ganar

# ---------------------------------------------------------------------
# 3. VARIABLES DEL JUEGO (las lee el HUD)
# ---------------------------------------------------------------------
var estado: Estado = Estado.JUGANDO
var puntaje: int = 0
var objetos_recogidos: int = 0
var objetos_totales: int = 0
var tiempo_restante: float = 0.0
var vidas: int = 0
var bono_tiempo: int = 0
var motivo_fin: String = ""

var tiempo_invulnerable: float = 0.0   # cuenta regresiva del parpadeo
var mensaje: String = ""               # texto corto que aparece arriba al centro
var tiempo_mensaje: float = 0.0        # cuánto le queda al mensaje en pantalla
var tiempo_jugado: float = 0.0         # para mostrar las instrucciones al inicio

@onready var personaje: CharacterBody3D = get_node("../Personaje")
@onready var visual_personaje: Node3D = get_node("../Personaje/Visual")
var posicion_inicio: Vector3


func _ready() -> void:
	# Este nodo debe seguir funcionando cuando el árbol se pausa (para leer R).
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false

	# Cuenta automáticamente cuántos coleccionables hay en la escena.
	# Cada coleccionable está en el grupo "coleccionables" (coleccionable.tscn).
	objetos_totales = get_tree().get_nodes_in_group("coleccionables").size()

	tiempo_restante = tiempo_limite
	vidas = vidas_iniciales
	posicion_inicio = personaje.global_position
	mostrar_mensaje("Recoge las %d monedas antes de que acabe el tiempo" % objetos_totales, 4.0)


# ---------------------------------------------------------------------
# 4. CICLO PRINCIPAL: se llama cada cuadro con delta (dt)
# ---------------------------------------------------------------------
func _process(delta: float) -> void:
	# Fuera de JUGANDO el juego está en pausa: solo esperamos la tecla R / Enter.
	if estado != Estado.JUGANDO:
		if Input.is_action_just_pressed("reiniciar"):
			reiniciar()
		return

	tiempo_jugado += delta

	# Cuenta regresiva con dt: se resta el tiempo real que pasó entre cuadros,
	# así el reloj dura lo mismo a 30 FPS que a 144 FPS.
	tiempo_restante = maxf(tiempo_restante - delta, 0.0)

	# Mensaje temporal
	if tiempo_mensaje > 0.0:
		tiempo_mensaje -= delta

	# Parpadeo de invulnerabilidad: se prende y apaga 10 veces por segundo.
	if tiempo_invulnerable > 0.0:
		tiempo_invulnerable -= delta
		visual_personaje.visible = int(tiempo_invulnerable * 10.0) % 2 == 0
	else:
		visual_personaje.visible = true

	# ¿Se cayó al agua o fuera de la isla?
	if personaje.global_position.y < nivel_agua:
		caer_al_agua()

	# ¿Se acabó el tiempo?
	if tiempo_restante <= 0.0:
		terminar(Estado.PERDISTE, "Se acabó el tiempo")


# ---------------------------------------------------------------------
# 5. COLECCIÓN: lo llama coleccionable.gd cuando el personaje lo toca
# ---------------------------------------------------------------------
func recoger(objeto: Node) -> void:
	if estado != Estado.JUGANDO:
		return
	puntaje += objeto.puntos
	objetos_recogidos += 1
	mostrar_mensaje("+%d puntos" % objeto.puntos, 1.0)

	if objetos_recogidos >= objetos_totales:
		terminar(Estado.GANASTE, "Recogiste todas las monedas")


# ---------------------------------------------------------------------
# 6. COLISIÓN CON OBSTÁCULO: lo llama obstaculo.gd
# ---------------------------------------------------------------------
func recibir_golpe() -> void:
	# Mientras parpadea no se le puede volver a pegar (si no, perdería
	# las 3 vidas en 3 cuadros seguidos estando dentro del obstáculo).
	if estado != Estado.JUGANDO or tiempo_invulnerable > 0.0:
		return
	vidas -= 1
	tiempo_invulnerable = segundos_invulnerable
	personaje.velocity.y = fuerza_rebote   # rebote hacia arriba
	mostrar_mensaje("¡Te golpeó un obstáculo! -1 vida", 1.5)
	if vidas <= 0:
		terminar(Estado.PERDISTE, "Te quedaste sin vidas")


func caer_al_agua() -> void:
	vidas -= 1
	personaje.global_position = posicion_inicio   # regresa al punto de inicio
	personaje.velocity = Vector3.ZERO
	tiempo_invulnerable = segundos_invulnerable
	mostrar_mensaje("¡Caíste al agua! -1 vida", 1.5)
	if vidas <= 0:
		terminar(Estado.PERDISTE, "Te quedaste sin vidas")


# ---------------------------------------------------------------------
# 7. CAMBIO DE ESTADO: de JUGANDO a GANASTE o PERDISTE
# ---------------------------------------------------------------------
func terminar(nuevo_estado: Estado, motivo: String) -> void:
	if estado != Estado.JUGANDO:
		return   # solo se puede terminar una vez
	estado = nuevo_estado
	motivo_fin = motivo
	if nuevo_estado == Estado.GANASTE:
		bono_tiempo = int(ceil(tiempo_restante)) * bono_por_segundo
		puntaje += bono_tiempo
	visual_personaje.visible = true
	# Pausar el árbol congela al personaje, a los obstáculos y a las monedas.
	# Este nodo y el HUD siguen vivos porque su process_mode es ALWAYS.
	get_tree().paused = true


func reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func mostrar_mensaje(texto: String, segundos: float) -> void:
	mensaje = texto
	tiempo_mensaje = segundos


# Fracción de tiempo que queda: 1.0 al inicio y 0.0 al final (la usa el HUD).
func fraccion_tiempo() -> float:
	return tiempo_restante / tiempo_limite
