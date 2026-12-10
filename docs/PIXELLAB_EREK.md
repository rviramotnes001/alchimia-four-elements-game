# Erek nuevo (Pixellab) — lista de generación

Objetivo: Erek con el mismo nivel de detalle "nítido" que los enemigos de Pixellab. En el juego se dibuja a
**escala 0.5 exacta** (igual que la rata y la avispa), así que todo se genera al **doble** del tamaño que
ocupa en pantalla. El mundo (tiles, árboles) se queda como está.

## Referencias para que salga el mismo personaje
- Sprite actual: `art/Player/Player (Erek).png` (32x32).
- Retratos: `art/Portraits/erek_portrait.png`, `erek_bust.png` (cara, peinado y colores).
- Descripción (úsala igual en todas las animaciones):
  > Young adventurer boy, spiky golden-blond hair, red tunic with a brown belt, dark teal hooded cape,
  > brown trousers and boots, determined friendly face. Side view platformer character, facing right,
  > crisp 1px dark outline, rich but natural colors, pixel art, transparent background.
- Primero crear el **personaje base** (pose quieto) y aprobarlo; después generar cada animación a partir
  de ese personaje para que no cambie de cara ni de colores.

## Tamaños
| Grupo | Lienzo | Notas |
|---|---|---|
| Base (quieto, correr, saltar, daño, morir, nadar) | **64 x 64** | Erek mide ~52–56 px de la cabeza a los pies, pies en la fila de abajo, centrado. |
| Espada, dash, arco | **128 x 128** si Pixellab lo permite (si no, 96 x 96) | Erek del MISMO tamaño (~52–56 px) y con los pies en el mismo punto (centro abajo); el resto del lienzo es para el arma y el movimiento. |

Siempre mirando a la **derecha** (el juego lo voltea). Fondo transparente. Nombres como los actuales:
`<anim>/<anim>_00.png, _01.png...` (carpeta nueva `art/Player/hd/`, no reemplazar lo viejo).

## Animaciones (en este orden)

### Fase 1 — prueba (para decidir si seguimos)
| Animación | Cuadros | Lienzo | Descripción |
|---|---|---|---|
| `idle` | 6 (loop) | 64 | Respira, capa se mueve un poco, espada envainada. |
| `run` | 8 (loop) | 64 | Carrera, capa ondeando. |
| `swing1` | 12 | 128 | Primer tajo horizontal de espada (rápido). |

### Fase 2 — movimiento y combate
| Animación | Cuadros | Lienzo | Descripción |
|---|---|---|---|
| `jump` | 2 | 64 | Impulso hacia arriba. |
| `apex` | 1 | 64 | Punto más alto, cuerpo recogido. |
| `fall` | 2 (loop) | 64 | Cayendo, capa hacia arriba. |
| `land` | 2 | 64 | Aterriza, rodillas flexionadas. |
| `swing2` | 12 | 128 | Segundo tajo, de revés. |
| `swing3` | 12 | 128 | Golpe final fuerte, de arriba abajo con salto corto. |
| `transition_after` | 6 | 128 | Guarda la espada y vuelve a la pose quieto (sirve para los 3 tajos). |
| `dash` | 6 | 128 | Embestida hacia adelante, cuerpo inclinado, estela. |
| `hurt` | 4 | 64 | Recibe un golpe, retrocede. |

### Fase 3 — arco y resto
| Animación | Cuadros | Lienzo | Descripción |
|---|---|---|---|
| `bow_attack` | 8 | 128 | Saca el arco, tensa y dispara (de pie). La flecha sale a la altura del pecho. |
| `bow_attack_air` | 7 | 128 | Igual, en el aire. |
| `dead` | 10 | 64 | Cae derrotado. |
| `swim` | 8 (loop) | 64 | Nadando (se usa después del Gólem). |

## Cuando estén listas
Cópialas a `art/Player/hd/<anim>/` y avísame: las conecto, ajusto la escala 0.5, el ancla de los pies, los
cuadros activos de cada tajo (cuándo hace daño la espada), la salida de la flecha y el dash. Lo viejo
se queda guardado.
