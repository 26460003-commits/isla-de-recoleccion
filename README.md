# Isla de recolección

Proyecto final de Graficación · Godot 4.7 · Exportado a web

**Jugar en el navegador:** https://adriana-jacqueline-moreno.itch.io/isla-de-recoleccion

## Cómo se juega
Recoge las 10 monedas antes de que se acabe el tiempo (75 s). Tienes 3 vidas:
pierdes una si te toca una bola con picos o si caes al agua.

- W, A, S, D: moverte · Shift: correr · Espacio: saltar
- C: ver los puntos de control de las curvas
- R o Enter: jugar otra vez

## Piezas por rol
- **Juego:** `juego.gd` (estados, puntaje, tiempo, vidas), `coleccionable.gd`,
  `obstaculo.gd` (Bézier con De Casteljau y B-spline cúbica cerrada), `hud.gd`
  (HUD con primitivas 2D, colores en HSV y matriz de transformación).
- **Personaje:** `personaje.gd`, `camara.gd`.
- **Mundo (compartido):** `suelo.gd` (ArrayMesh), `arbol_fractal.gd`,
  `mundo.gdshader`, luces y materiales en `mundo.tscn`.
