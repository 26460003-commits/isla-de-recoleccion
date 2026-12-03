@tool
extends Node3D

@export var niveles := 4
@export var largo_inicial := 1.6
@export var grosor_inicial := 0.16
@export var angulo_ramas := 28.0
@export var factor_escala := 0.72

var mat_tronco := StandardMaterial3D.new()
var mat_hoja := StandardMaterial3D.new()

func _ready() -> void:
	for hijo in get_children():
		hijo.queue_free()

	mat_tronco.albedo_color = Color(0.36, 0.22, 0.12)
	mat_tronco.roughness = 0.9

	mat_hoja.albedo_color = Color(0.15, 0.78, 0.38)
	mat_hoja.roughness = 0.35
	mat_hoja.metallic = 0.1

	generar_rama(self, niveles, largo_inicial, grosor_inicial)

func generar_rama(padre: Node3D, nivel: int, largo: float, grosor: float) -> void:
	# Caso base de la recursión
	if nivel <= 0:
		return

	# Crear segmento de rama actual
	var rama := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = grosor * factor_escala
	cilindro.bottom_radius = grosor
	cilindro.height = largo
	cilindro.radial_segments = 8
	rama.mesh = cilindro
	rama.position.y = largo / 2.0
	rama.material_override = mat_hoja if nivel == 1 else mat_tronco
	padre.add_child(rama)

	# Punto en la punta de esta rama
	var punta := Node3D.new()
	punta.position.y = largo
	padre.add_child(punta)

	# Regla recursiva: 3 sub-ramas abiertas a 120° entre sí
	for i in range(3):
		var pivote := Node3D.new()
		pivote.rotation_degrees.y = i * 120.0
		pivote.rotation_degrees.z = angulo_ramas
		punta.add_child(pivote)
		generar_rama(pivote, nivel - 1, largo * factor_escala, grosor * factor_escala)
