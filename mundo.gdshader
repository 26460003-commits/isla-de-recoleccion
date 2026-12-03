shader_type spatial;

uniform vec3 color_profundo : source_color = vec3(0.02, 0.25, 0.55);
uniform vec3 color_cresta : source_color = vec3(0.18, 0.68, 0.88);
uniform float velocidad = 2.0;
uniform float altura_ola = 0.12;
uniform float frecuencia = 1.2;

varying float altura_actual;

void vertex() {
	float ola = sin(VERTEX.x * frecuencia + TIME * velocidad) * cos(VERTEX.z * frecuencia + TIME * velocidad);
	VERTEX.y += ola * altura_ola;
	altura_actual = ola;
}

void fragment() {
	float mezcla = clamp(altura_actual * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = mix(color_profundo, color_cresta, mezcla);
	ROUGHNESS = 0.15;
	SPECULAR = 0.8;
}