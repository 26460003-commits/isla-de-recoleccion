@tool
extends StaticBody3D

@export var tamano := 24.0
@export var subdivisiones := 32
@export var altura_maxima := 1.8

func _ready() -> void:
	generar_terreno()

func generar_terreno() -> void:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var paso := tamano / float(subdivisiones)
	var mitad := tamano / 2.0

	# 1. Crear rejilla de vértices y coordenadas de textura (UV)
	for z in range(subdivisiones + 1):
		for x in range(subdivisiones + 1):
			var pos_x := x * paso - mitad
			var pos_z := z * paso - mitad

			# Distancia normalizada al centro para dar forma de isla (orillas bajan al agua)
			var dist := Vector2(pos_x, pos_z).length() / mitad
			var relieve := (sin(pos_x * 0.45) * cos(pos_z * 0.45)) * 0.6
			var altura: float = (relieve * clampf(dist * 1.5, 0.0, 1.0)) - pow(clampf(dist, 0.0, 1.3), 2.5) * altura_maxima

			vertices.append(Vector3(pos_x, altura, pos_z))
			uvs.append(Vector2(float(x) / subdivisiones, float(z) / subdivisiones))

	# 2. Unir vértices en triángulos (2 triángulos por cada cuadro)
	var fila := subdivisiones + 1
	for z in range(subdivisiones):
		for x in range(subdivisiones):
			var i0 := z * fila + x
			var i1 := i0 + 1
			var i2 := (z + 1) * fila + x
			var i3 := i2 + 1

			indices.append_array([i0, i1, i2, i1, i3, i2])

	# 3. Calcular normales por producto cruz para que la luz y sombras se vean bien
	var normales := PackedVector3Array()
	normales.resize(vertices.size())
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		var normal := (c - a).cross(b - a).normalized()
		normales[indices[i]] += normal
		normales[indices[i + 1]] += normal
		normales[indices[i + 2]] += normal
	for i in range(normales.size()):
		normales[i] = normales[i].normalized()

	# 4. Construir el ArrayMesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	$MeshInstance3D.mesh = malla
	# 5. Generar colisión exacta de la isla para que el personaje no la atraviese
	$CollisionShape3D.shape = malla.create_trimesh_shape()
