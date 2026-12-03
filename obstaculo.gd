@tool
extends Node3D
## =====================================================================
##  OBSTÁCULO EN CURVA  ·  Rol: Juego  ·  Unidad 2 (curvas)
## ---------------------------------------------------------------------
##  Una bola con picos que recorre una curva que evaluamos NOSOTROS
##  (no se usa Path3D ni Curve3D de Godot). Hay dos tipos de curva:
##
##   · BÉZIER   (algoritmo de De Casteljau). Pasa por el PRIMER y el
##               ÚLTIMO punto de control; los de en medio solo "jalan"
##               la curva. El obstáculo va de ida y vuelta (0→1→0).
##
##   · B-SPLINE cúbica uniforme y CERRADA. No pasa por los puntos de
##               control, es más suave y da la vuelta completa sin parar.
##
##  Con los MISMOS puntos de control, cambiar tipo_curva en el
##  Inspector cambia el recorrido (sirve para el Hechizo Mutador).
##  El nodo "Ruta" dibuja la curva (línea de color) y el polígono de
##  control (línea gris) para poder explicar la diferencia.
## =====================================================================

enum TipoCurva { BEZIER, BSPLINE }

@export var tipo_curva: TipoCurva = TipoCurva.BEZIER:
	set(valor):
		tipo_curva = valor
		_actualizar_en_editor()

# Puntos de control en coordenadas LOCALES de este nodo.
@export var puntos_control: PackedVector3Array = PackedVector3Array([
	Vector3(-3, 0.5, 0), Vector3(-1, 0.5, -3), Vector3(1, 0.5, 3), Vector3(3, 0.5, 0)
]):
	set(valor):
		puntos_control = valor
		_actualizar_en_editor()

@export var duracion: float = 6.0          # segundos para recorrer la curva una vez
@export var velocidad_giro: float = 4.0    # giro de la bola (rad/s), solo decorativo
@export var mostrar_ruta: bool = true:
	set(valor):
		mostrar_ruta = valor
		_actualizar_en_editor()
# Polígono de control (líneas grises y cruces). Oculto al jugar para no
# estorbar; se prende/apaga con la tecla C (útil en la defensa).
# En el editor siempre se ve.
@export var mostrar_control: bool = false:
	set(valor):
		mostrar_control = valor
		_actualizar_en_editor()

var tiempo: float = 0.0
var juego: Node = null

@onready var cuerpo: Area3D = $Cuerpo
@onready var ruta: MeshInstance3D = $Ruta


func _ready() -> void:
	dibujar_ruta()
	cuerpo.position = evaluar(0.0)
	if not Engine.is_editor_hint():
		juego = get_tree().get_first_node_in_group("juego")


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() and Input.is_action_just_pressed("ver_control"):
		mostrar_control = not mostrar_control   # el setter redibuja la ruta


# ---------------------------------------------------------------------
# 1. MOVIMIENTO: avanzar el parámetro t con dt y evaluar la curva
# ---------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return   # en el editor no se mueve, solo se dibuja la ruta

	tiempo += delta
	var t := parametro_t(tiempo)
	cuerpo.position = evaluar(t)
	cuerpo.rotation.y += velocidad_giro * delta

	# 2. COLISIÓN: si el personaje está dentro del Area3D, es un golpe.
	#    Juego decide si cuenta (no cuenta mientras el personaje parpadea).
	for otro in cuerpo.get_overlapping_bodies():
		if otro is CharacterBody3D:
			juego.recibir_golpe()


# Convierte el tiempo en el parámetro t ∈ [0, 1] de la curva.
func parametro_t(segundos: float) -> float:
	var vueltas := segundos / duracion
	if tipo_curva == TipoCurva.BEZIER:
		return pingpong(vueltas, 1.0)    # 0 → 1 → 0 → 1 ... (ida y vuelta)
	return fposmod(vueltas, 1.0)         # 0 → 1, 0 → 1 ... (circuito cerrado)


func evaluar(t: float) -> Vector3:
	if puntos_control.size() < 2:
		return Vector3.ZERO
	if tipo_curva == TipoCurva.BEZIER:
		return bezier(puntos_control, t)
	return bspline_cerrada(puntos_control, t)


# ---------------------------------------------------------------------
# 3. BÉZIER con el algoritmo de De Casteljau
# ---------------------------------------------------------------------
#  Idea: interpolar linealmente entre cada par de puntos vecinos con el
#  mismo t, y repetir con los puntos nuevos hasta que quede uno solo.
#     lerp(A, B, t) = (1 - t)·A + t·B
#  Con 4 puntos da exactamente la fórmula de Bernstein de la cúbica:
#     B(t) = (1-t)³P0 + 3(1-t)²t·P1 + 3(1-t)t²·P2 + t³P3
#  B(0) = P0 y B(1) = P3: por eso la curva toca el primero y el último.
static func bezier(puntos: PackedVector3Array, t: float) -> Vector3:
	var q := puntos.duplicate()          # copia para no modificar los originales
	var n := q.size()
	for nivel in range(1, n):            # n-1 rondas de interpolación
		for i in range(n - nivel):
			q[i] = q[i].lerp(q[i + 1], t)
	return q[0]


# ---------------------------------------------------------------------
# 4. B-SPLINE cúbica uniforme CERRADA
# ---------------------------------------------------------------------
#  Con n puntos hay n tramos. El tramo i usa 4 puntos seguidos:
#  P[i], P[i+1], P[i+2], P[i+3]  (con % n para dar la vuelta al final).
#  Dentro del tramo, u ∈ [0, 1] y las funciones base son:
#     b0 = (1-u)³ / 6
#     b1 = (3u³ - 6u² + 4) / 6
#     b2 = (-3u³ + 3u² + 3u + 1) / 6
#     b3 = u³ / 6
#  Siempre suman 1, por eso el punto es un promedio ponderado de los 4
#  y casi nunca cae encima de un punto de control.
static func bspline_cerrada(puntos: PackedVector3Array, t: float) -> Vector3:
	var n := puntos.size()
	var s := t * n                      # t global → posición entre 0 y n
	var tramo := int(floorf(s))
	var u := s - floorf(s)              # t local dentro del tramo
	var p0 := puntos[tramo % n]
	var p1 := puntos[(tramo + 1) % n]
	var p2 := puntos[(tramo + 2) % n]
	var p3 := puntos[(tramo + 3) % n]

	var u2 := u * u
	var u3 := u2 * u
	var b0 := (1.0 - u) * (1.0 - u) * (1.0 - u) / 6.0
	var b1 := (3.0 * u3 - 6.0 * u2 + 4.0) / 6.0
	var b2 := (-3.0 * u3 + 3.0 * u2 + 3.0 * u + 1.0) / 6.0
	var b3 := u3 / 6.0
	return p0 * b0 + p1 * b1 + p2 * b2 + p3 * b3


# ---------------------------------------------------------------------
# 5. DIBUJO DE LA RUTA (curva de color + polígono de control gris)
# ---------------------------------------------------------------------
func dibujar_ruta() -> void:
	var nodo_ruta := get_node_or_null("Ruta") as MeshInstance3D
	if nodo_ruta == null:
		return
	nodo_ruta.visible = mostrar_ruta
	var malla := ImmediateMesh.new()
	if puntos_control.size() >= 2:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.vertex_color_use_as_albedo = true

		# a) La curva: 120 muestras de t entre 0 y 1 unidas con líneas.
		var color_curva := Color(1.0, 0.55, 0.1) if tipo_curva == TipoCurva.BEZIER else Color(0.2, 0.9, 1.0)
		malla.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
		var muestras := 120
		for k in range(muestras + 1):
			malla.surface_set_color(color_curva)
			malla.surface_add_vertex(evaluar(float(k) / muestras))
		malla.surface_end()

		if not (mostrar_control or Engine.is_editor_hint()):
			nodo_ruta.mesh = malla
			return

		# b) El polígono de control: une los puntos en orden.
		malla.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
		for p in puntos_control:
			malla.surface_set_color(Color(0.6, 0.6, 0.6))
			malla.surface_add_vertex(p)
		if tipo_curva == TipoCurva.BSPLINE:   # cerrada: regresa al primero
			malla.surface_set_color(Color(0.6, 0.6, 0.6))
			malla.surface_add_vertex(puntos_control[0])
		malla.surface_end()

		# c) Una cruz pequeña en cada punto de control.
		malla.surface_begin(Mesh.PRIMITIVE_LINES, material)
		for p in puntos_control:
			for eje in [Vector3(0.15, 0, 0), Vector3(0, 0.15, 0), Vector3(0, 0, 0.15)]:
				malla.surface_set_color(Color(1, 1, 1))
				malla.surface_add_vertex(p - eje)
				malla.surface_set_color(Color(1, 1, 1))
				malla.surface_add_vertex(p + eje)
		malla.surface_end()
	nodo_ruta.mesh = malla


# Redibuja en el editor cuando cambias los puntos o el tipo de curva.
func _actualizar_en_editor() -> void:
	if not is_inside_tree():
		return
	dibujar_ruta()
	var nodo_cuerpo := get_node_or_null("Cuerpo") as Node3D
	if nodo_cuerpo != null:
		nodo_cuerpo.position = evaluar(0.0)
