# Lista de bugs, mejoras e ideas (anotada por el creador, 13 dic 2026)

Estado: [ ] pendiente · [x] hecho · [~] hecho en parte / por revisar a mano.

## Bugs y mejoras
1. [x] Los enemigos sueltan esencias del elemento aunque Erek todavía no tiene elemento.
2. [x] Arriba del juego aparece texto en español: quitarlo. Si el jugador intenta abrir un cofre o hacer algo sin tener el objeto, mostrar un mensaje bonito que salga del objeto o (mejor) de Erek: "tiene forma de...", "me falta esto". Reutilizable para pistas en todo el juego.
3. [x] Los enemigos siempre delante de las decoraciones (p. ej. enemigos z 1, decoraciones z 0).
4. [x] El aviso de "presionar para abrir" tiene una luz que no gusta y se ve muy grande.
5. [x] Interactuar con puzzles sin usar el golpe: un botón propio y una animación, porque al pelear cerca de un puzzle se activa sin querer.
6. [x] Algunas salas tienen un muro que se abre y se vuelve a cerrar y ya no se puede regresar: si se cierra, que haya otra forma de abrirlo.
7. [x] Las pistas de puzzle en varias salas no se ven unidas al mundo: que parezcan parte de la sala.
8. [x] Al usar esencias para obtener una llave, que se vea que Erek la agarra.
9. [x] En una sala, para abrir la puerta/muro y seguir, pide el golpe con agua, pero Erek no lo tiene hasta conseguir el elemento Agua.
10. [x] Mientras Erek está quieto viendo cómo se abre una puerta (cámara), los enemigos no deben atacarlo.
11. [x] En la entrada y salida de las salas se ve dónde termina el tile: que el suelo siga corrido.
12. [x] C5: hacer el puzzle un poco más difícil.

### Cómo quedó (14 dic, rama `bugs-lista`, sin commit)
1. (Ampliado el 14 dic: ver "Esencia de alquimia" en la bitácora; en el Capítulo 1 todo usa esencia dorada sin elemento.) `enemy.gd`: los enemigos solo sueltan esencias del elemento que Erek ya tiene (en el Capítulo 1, ninguna hasta vencer al Gólem). Los cofres siguen dando esencias azules, que hacen falta para B4 y E2.
2. Avisos hechos a mano en español quitados. Nuevo `SpeechBubble` (globo pixelado letra a letra): Erek dice lo que falta ("Esta cerradura tiene forma de raíz...", "me falta la Llave de..."), las estelas hablan en su propio globo y las pistas HINT_* las dice Erek al entrar en la zona. Nombres de llaves traducidos (KEY_* en texts.csv). Lo que queda arriba (checkpoint, Gólem, capítulo completado) ya está traducido.
3. Enemigos en z 4 (encima de Props_f z 3, adornos "delante" z 2 y Props_m z -1); el pasto sube a z 5 para seguir tapándoles los pies.
4. El aviso es una tecla pixelada de 11 px (antes el ícono de 26×27 con texto); en mando, el símbolo de PlayStation dibujado en 5×5. El halo de los cofres con llave pasó a un destello pequeño.
5. Palancas, válvulas, runas, árboles de color y pilares se usan con E: Erek se para junto a la pieza, sale la tecla sobre la más cercana y hace la acción (estado USE). La espada y las flechas ya no las activan; las dianas siguen siendo solo de flecha. La piedra de ofrendas de E2 ya no se golpea: E mete esencias y a los 2 s sin meter más juzga sola. Comprobado por script: las 37 piezas tienen suelo a su alcance. Animación `interact` de Pixellab conectada (14 dic). Decisión propuesta: UNA sola animación genérica de "usar" para todas las piezas de todos los capítulos (lo variado lo hace la pieza: la palanca baja, la válvula gira, la runa brilla); los poderes elementales van con la animación `cast` (K), que ya estaba pendiente. Ver prompts en la sección "Arte para Pixellab".
6. `gate.gd`: si Erek cruza una reja mientras está abierta, se queda abierta para siempre (bandera `gate:<sala>:<nombre>:passed`).
7. Pistas HINT_* habladas por Erek (ver 2). Murales (B4, C3, D2 ofrenda; D3 runas): losas de piedra de Pixellab apoyadas en el suelo (14 dic). El de B4 se movió al suelo bajo la isla Alta3 para no tapar el cofre.

## Arte para Pixellab (lo genera el creador)
- `art/Puzzle/mural_stone.png`: losa de piedra tallada vista de frente, 64×48 px, fondo transparente, base plana apoyada en el suelo (fila de abajo = suelo). Piedra gris azulada como la roca del tileset nuevo, borde irregular, grietas, musgo verde arriba y en una esquina, una cara lisa al centro de ~44×20 px (a media altura) para los símbolos. Sin metal, sin remaches, sin brillo. Estilo pixel art del juego (contorno oscuro, 3-4 tonos).
- `art/Player/hd/use/use_00.png … use_05.png`: Erek, mismo personaje y lienzo de 64×64 que el idle HD, mirando a la derecha, pies en la base. Acción genérica de "usar": da medio paso, estira la mano libre a la altura del pecho y empuja/gira algo, y vuelve a la pose idle. 6 cuadros, sin espada en la mano (la lleva guardada como en idle). Sirve para palanca, válvula, runa, árbol y pilar.
8. Objeto importante (aclarado por el creador: es al RECOGER cualquier cosa importante, venga de donde venga). `Pickup.important` (las llaves y la poción de vida máxima ya lo son siempre; las piezas de puzzle del Capítulo 2 solo necesitan `important = true` e `item_name`). Al recogerlo, `ItemGet`: Erek lo levanta con rayos y chispas, se queda quieto ~1 s y el nombre sale en un globo. La roca de B4 y el guardián ahora sueltan la llave al suelo para recogerla como las demás. Arreglado de paso: las llaves del suelo desaparecían a los 14 s como las monedas (y se perdían si Erek salía de la sala); ahora los objetos importantes no caducan y, si la sala se descarga sin recogerlos, se dan igual. Las llaves salían con el color de la de plata (el id se ponía después de crearlas).
10. `Player.is_frozen()`: mientras la cámara enseña una puerta, hay un diálogo o Erek levanta un objeto, los enemigos (no los jefes) se quedan quietos y Erek no recibe daño.
9. Causa: con un elemento equipado (Fuego/Tierra/Aire, o al probar una sala suelta, que antes desbloqueaba todos) las flechas y golpes llevaban ese elemento, y las palancas normales solo aceptaban golpe sin elemento o de Agua: las dianas (D1, C5, E5) no respondían. Ahora una palanca con `needs_water = false` acepta cualquier golpe. Además la prueba de sala empieza SIN elementos, como el Capítulo 1 real (F6 los desbloquea). Regla confirmada por el creador: en el Capítulo 1 nada del camino pide un elemento; con el Agua (Capítulo 2) se vuelve a resolver lugares opcionales y recoger piezas.
11. Arreglado a mano por el creador (14 dic).
12. El creador decidió dejar C5 como está (14 dic).

## Ideas para el juego
- [x] Efecto al agarrar algo importante (ver punto 8).
- Tutorial que se use: golpear contra un enemigo, el slash para que el jugador sepa para qué es, saltar, nadar, etc.
- Mejor combate de enemigos: que se sientan vivos, que ataquen y se vea la pelea; las técnicas servirán para los capítulos siguientes.
- Plataformas pequeñas: que el colisionador coincida con el tile (en una de las primeras salas Erek choca donde no hay tile).
- Revisar bien las decoraciones y agregar más según la zona.
