extends Control
## =====================================================================
##  HUD 2D  ·  Rol: Juego  ·  Unidad 1 (primitivas y modelos de color)
## ---------------------------------------------------------------------
##  No usa Label, ProgressBar ni imágenes: todo se dibuja en _draw()
##  con primitivas 2D propias:
##     · polígonos  (draw_colored_polygon): panel, rombos, corazones, reloj
##     · líneas     (draw_polyline / draw_line): bordes y contornos
##     · texto      (draw_string): puntaje, tiempo y pantallas finales
##  Los colores se eligen en el modelo HSV (matiz, saturación, valor) y
##  se convierten a RGB con nuestra función hsv_a_rgb().
##  El panel se coloca en una esquina con una MATRIZ de transformación
##  2D (Transform2D) aplicada con draw_set_transform_matrix().
## =====================================================================

enum Esquina { SUPERIOR_IZQUIERDA, SUPERIOR_DERECHA, INFERIOR_IZQUIERDA, INFERIOR_DERECHA }

@export var esquina: Esquina = Esquina.SUPERIOR_IZQUIERDA
@export var escala_hud: float = 1.0
@export var margen: float = 16.0

const TAM_PANEL := Vector2(330, 150)   # tamaño del panel en coordenadas locales
const Juego := preload("res://juego.gd")  # para usar Juego.Estado.GANASTE, etc.

var juego: Node = null
var fuente: Font


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # se sigue dibujando en pausa
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	fuente = ThemeDB.fallback_font
	juego = get_tree().get_first_node_in_group("juego")


func _process(_delta: float) -> void:
	queue_redraw()   # pide volver a llamar a _draw() en este cuadro


# ---------------------------------------------------------------------
# 1. MODELO DE COLOR: HSV → RGB (hecho por nosotros)
# ---------------------------------------------------------------------
#  h = matiz en grados (0 rojo, 60 amarillo, 120 verde, 240 azul)
#  s = saturación 0..1 (0 = gris, 1 = color puro)
#  v = valor 0..1 (0 = negro, 1 = máximo brillo)
#  Se divide el círculo de matices en 6 sectores de 60°; en cada uno
#  un canal vale v, otro vale m = v - c y el tercero va subiendo/bajando.
func hsv_a_rgb(h: float, s: float, v: float, alfa: float = 1.0) -> Color:
	h = fposmod(h, 360.0)
	var c := v * s                                   # croma
	var x := c * (1.0 - absf(fmod(h / 60.0, 2.0) - 1.0))
	var m := v - c
	var r := 0.0
	var g := 0.0
	var b := 0.0
	if h < 60.0:
		r = c; g = x; b = 0.0
	elif h < 120.0:
		r = x; g = c; b = 0.0
	elif h < 180.0:
		r = 0.0; g = c; b = x
	elif h < 240.0:
		r = 0.0; g = x; b = c
	elif h < 300.0:
		r = x; g = 0.0; b = c
	else:
		r = c; g = 0.0; b = x
	return Color(r + m, g + m, b + m, alfa)


# Paleta del HUD, toda elegida en HSV:
func color_panel() -> Color:   return hsv_a_rgb(220.0, 0.55, 0.16, 0.78)  # azul muy oscuro, translúcido
func color_borde() -> Color:   return hsv_a_rgb(200.0, 0.35, 0.90)        # azul claro
func color_texto() -> Color:   return hsv_a_rgb(0.0, 0.0, 1.0)            # blanco (s = 0)
func color_moneda() -> Color:  return hsv_a_rgb(45.0, 0.85, 1.0)          # dorado
func color_vacio() -> Color:   return hsv_a_rgb(0.0, 0.0, 0.55)           # gris
func color_corazon() -> Color: return hsv_a_rgb(350.0, 0.80, 0.95)        # rojo rosado

# Color del tiempo: el MATIZ va de 120° (verde) a 0° (rojo) según el
# tiempo que queda. Saturación y valor se quedan fijos.
func color_tiempo(fraccion: float) -> Color:
	var matiz := lerpf(0.0, 120.0, clampf(fraccion, 0.0, 1.0))
	return hsv_a_rgb(matiz, 0.9, 0.95)


# ---------------------------------------------------------------------
# 2. MATRIZ DE TRANSFORMACIÓN 2D para colocar el panel
# ---------------------------------------------------------------------
#  Transform2D(eje_x, eje_y, origen) es la matriz
#       | s  0  tx |
#       | 0  s  ty |
#       | 0  0  1  |
#  Un punto local p = (x, y) del panel se dibuja en p' = M·p = (s·x + tx, s·y + ty).
#  s escala el panel y (tx, ty) lo traslada a la esquina elegida.
func matriz_panel() -> Transform2D:
	var s := escala_hud
	var ancho := TAM_PANEL.x * s
	var alto := TAM_PANEL.y * s
	var tx := margen
	var ty := margen
	if esquina == Esquina.SUPERIOR_DERECHA or esquina == Esquina.INFERIOR_DERECHA:
		tx = size.x - ancho - margen
	if esquina == Esquina.INFERIOR_IZQUIERDA or esquina == Esquina.INFERIOR_DERECHA:
		ty = size.y - alto - margen
	return Transform2D(Vector2(s, 0.0), Vector2(0.0, s), Vector2(tx, ty))


# ---------------------------------------------------------------------
# 3. DIBUJO (Godot llama a _draw cuando pedimos queue_redraw)
# ---------------------------------------------------------------------
func _draw() -> void:
	if juego == null:
		return

	# a) Panel en coordenadas locales, movido con la matriz.
	draw_set_transform_matrix(matriz_panel())
	dibujar_panel()

	# b) Lo demás va en coordenadas de pantalla: matriz identidad.
	draw_set_transform_matrix(Transform2D.IDENTITY)
	dibujar_mensaje()
	dibujar_instrucciones()

	if juego.estado == Juego.Estado.GANASTE:
		dibujar_pantalla_final(true)
	elif juego.estado == Juego.Estado.PERDISTE:
		dibujar_pantalla_final(false)


func dibujar_panel() -> void:
	# Fondo: rectángulo con esquinas redondeadas hecho como polígono.
	var fondo := poligono_redondeado(Rect2(Vector2.ZERO, TAM_PANEL), 14.0)
	draw_colored_polygon(fondo, color_panel())
	var borde := fondo.duplicate()
	borde.append(fondo[0])                       # cerrar el contorno
	draw_polyline(borde, color_borde(), 2.0, true)

	# Puntaje (texto)
	draw_string(fuente, Vector2(18, 30), "PUNTAJE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color_borde())
	draw_string(fuente, Vector2(18, 62), str(juego.puntaje), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, color_texto())

	# Monedas: un rombo por moneda (lleno si ya la recogiste).
	for i in range(juego.objetos_totales):
		var centro := Vector2(26 + i * 20, 90)
		var rombo := PackedVector2Array([
			centro + Vector2(0, -8), centro + Vector2(7, 0),
			centro + Vector2(0, 8), centro + Vector2(-7, 0)])
		if i < juego.objetos_recogidos:
			draw_colored_polygon(rombo, color_moneda())
		var contorno := rombo.duplicate()
		contorno.append(rombo[0])
		draw_polyline(contorno, color_moneda() if i < juego.objetos_recogidos else color_vacio(), 1.5, true)
	draw_string(fuente, Vector2(18, 118), "Monedas %d/%d" % [juego.objetos_recogidos, juego.objetos_totales],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color_texto())

	# Vidas: corazones (polígono calculado con una curva paramétrica).
	for i in range(juego.vidas_iniciales):
		var lleno: bool = i < juego.vidas
		dibujar_corazon(Vector2(140 + i * 26, 113), 0.55, lleno)

	# Reloj: sector circular que se va "comiendo" con el tiempo.
	var fraccion: float = juego.fraccion_tiempo()
	var centro_reloj := Vector2(272, 58)
	var radio := 34.0
	draw_colored_polygon(circulo(centro_reloj, radio, 48), hsv_a_rgb(220.0, 0.4, 0.28, 0.9))
	if fraccion > 0.0:
		draw_colored_polygon(sector(centro_reloj, radio - 3.0, fraccion), color_tiempo(fraccion))
	var aro := circulo(centro_reloj, radio, 48)
	aro.append(aro[0])
	draw_polyline(aro, color_borde(), 2.0, true)
	draw_string(fuente, Vector2(222, 122), "%d s" % ceili(juego.tiempo_restante),
		HORIZONTAL_ALIGNMENT_CENTER, 100, 22, color_tiempo(fraccion))


func dibujar_mensaje() -> void:
	if juego.tiempo_mensaje <= 0.0 or juego.estado != Juego.Estado.JUGANDO:
		return
	var alfa := clampf(juego.tiempo_mensaje, 0.0, 1.0)   # se desvanece el último segundo
	var ancho := 640.0
	var x := (size.x - ancho) / 2.0
	var caja := poligono_redondeado(Rect2(x, size.y * 0.16, ancho, 44), 12.0)
	draw_colored_polygon(caja, hsv_a_rgb(220.0, 0.55, 0.12, 0.7 * alfa))
	draw_string(fuente, Vector2(x, size.y * 0.16 + 30), juego.mensaje,
		HORIZONTAL_ALIGNMENT_CENTER, ancho, 22, hsv_a_rgb(50.0, 0.25, 1.0, alfa))


func dibujar_instrucciones() -> void:
	if juego.tiempo_jugado > 8.0 or juego.estado != Juego.Estado.JUGANDO:
		return
	var texto := "WASD: moverte   ·   Espacio: saltar   ·   Shift: correr   ·   C: ver puntos de control"
	draw_string(fuente, Vector2(0, size.y - 22), texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18,
		hsv_a_rgb(0.0, 0.0, 1.0, 0.85))


# Pantallas de GANASTE y PERDISTE (estados finales del juego).
func dibujar_pantalla_final(gano: bool) -> void:
	# Velo que cubre toda la pantalla: verde si ganaste, rojo si perdiste.
	var matiz := 130.0 if gano else 355.0
	draw_rect(Rect2(Vector2.ZERO, size), hsv_a_rgb(matiz, 0.7, 0.18, 0.72))

	var ancho := 560.0
	var alto := 300.0
	var caja := Rect2((size.x - ancho) / 2.0, (size.y - alto) / 2.0, ancho, alto)
	var forma := poligono_redondeado(caja, 22.0)
	draw_colored_polygon(forma, color_panel())
	var contorno := forma.duplicate()
	contorno.append(forma[0])
	draw_polyline(contorno, hsv_a_rgb(matiz, 0.6, 1.0), 3.0, true)

	var titulo := "¡GANASTE!" if gano else "PERDISTE"
	draw_string(fuente, Vector2(caja.position.x, caja.position.y + 80), titulo,
		HORIZONTAL_ALIGNMENT_CENTER, ancho, 56, hsv_a_rgb(matiz, 0.6, 1.0))
	draw_string(fuente, Vector2(caja.position.x, caja.position.y + 125), juego.motivo_fin,
		HORIZONTAL_ALIGNMENT_CENTER, ancho, 22, color_texto())
	draw_string(fuente, Vector2(caja.position.x, caja.position.y + 170),
		"Monedas: %d/%d     Puntaje: %d" % [juego.objetos_recogidos, juego.objetos_totales, juego.puntaje],
		HORIZONTAL_ALIGNMENT_CENTER, ancho, 22, color_moneda())
	if gano:
		draw_string(fuente, Vector2(caja.position.x, caja.position.y + 205),
			"Bono por tiempo sobrante: +%d" % juego.bono_tiempo,
			HORIZONTAL_ALIGNMENT_CENTER, ancho, 18, color_texto())
	# Línea separadora
	draw_line(Vector2(caja.position.x + 60, caja.position.y + 230),
		Vector2(caja.end.x - 60, caja.position.y + 230), color_borde(), 1.5)
	draw_string(fuente, Vector2(caja.position.x, caja.position.y + 265),
		"Presiona R o Enter para jugar otra vez",
		HORIZONTAL_ALIGNMENT_CENTER, ancho, 20, hsv_a_rgb(0.0, 0.0, 0.85))


# ---------------------------------------------------------------------
# 4. FIGURAS: generan los vértices de cada polígono
# ---------------------------------------------------------------------
# Círculo aproximado con n vértices: (cx + r·cos θ, cy + r·sen θ)
func circulo(centro: Vector2, radio: float, n: int) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	for i in range(n):
		var ang := TAU * i / n
		puntos.append(centro + Vector2(cos(ang), sin(ang)) * radio)
	return puntos


# Sector de reloj: empieza arriba (-90°) y avanza en sentido horario.
func sector(centro: Vector2, radio: float, fraccion: float) -> PackedVector2Array:
	if fraccion >= 0.999:
		return circulo(centro, radio, 48)   # completo: evita repetir el primer punto
	var puntos := PackedVector2Array([centro])
	var pasos := maxi(2, int(48 * fraccion))
	for i in range(pasos + 1):
		var ang := -PI / 2.0 + TAU * fraccion * i / pasos
		puntos.append(centro + Vector2(cos(ang), sin(ang)) * radio)
	return puntos


# Rectángulo con esquinas redondeadas: 4 cuartos de círculo unidos.
func poligono_redondeado(r: Rect2, radio: float) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	var centros := [
		Vector2(r.end.x - radio, r.position.y + radio),   # arriba derecha
		Vector2(r.end.x - radio, r.end.y - radio),        # abajo derecha
		Vector2(r.position.x + radio, r.end.y - radio),   # abajo izquierda
		Vector2(r.position.x + radio, r.position.y + radio)]  # arriba izquierda
	for k in range(4):
		for i in range(7):
			var ang := -PI / 2.0 + PI / 2.0 * k + (PI / 2.0) * i / 6.0
			puntos.append(centros[k] + Vector2(cos(ang), sin(ang)) * radio)
	return puntos


# Corazón con la curva paramétrica clásica:
#   x = 16 sen³(t)      y = 13 cos t - 5 cos 2t - 2 cos 3t - cos 4t
# (y se invierte porque en pantalla la y crece hacia abajo)
func dibujar_corazon(centro: Vector2, escala: float, lleno: bool) -> void:
	var puntos := PackedVector2Array()
	for i in range(32):
		var t := TAU * i / 32.0
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		puntos.append(centro + Vector2(x, -y) * escala)
	if lleno:
		draw_colored_polygon(puntos, color_corazon())
	var contorno := puntos.duplicate()
	contorno.append(puntos[0])
	draw_polyline(contorno, color_corazon() if lleno else color_vacio(), 1.5, true)
