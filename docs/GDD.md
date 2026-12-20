# Alchimia — Documento de Diseño del Juego (GDD)

> Documento vivo. Se construye sección por sección entre el creador y Claude.
> Estado: **revisado completo con el creador el 15 dic 2026**. Las secciones marcadas con *(por definir)* aún no se han definido.

---

## 1. Visión

**Título:** Alchimia and the Four Elements *(decidido el 15 dic)*

**Género:** Metroidvania ligero 2D de plataformas, vista lateral, un jugador, para PC.

**Motor:** Godot 4.7 (GDScript).

**Sensación buscada:** cálida, de cuento. El jugador acompaña a Erek en la recuperación de los elementos y disfruta de la historia. Las escenas cinemáticas (cutscenes) son parte central de la experiencia y de la ambientación.

**Referencia principal:** *Hollow Knight* (mundo conectado, exploración, poderes que abren caminos). Con un tono mucho más cálido y colorido.

**Pilares del juego (lo que más debe destacar):**
1. **La historia** y su ambientación (cutscenes, personajes, mundo).
2. **Los puzzles con elementos** y las **esencias** que el jugador recolecta.
3. Combate y exploración como apoyo.

**Público y dificultad:** jóvenes y todo público, niños incluidos. Los puzzles pueden ser difíciles, pero el juego debe ser accesible.

**Duración:** juego completo de **4 capítulos** (Agua, Tierra, Fuego y Aire). Se empieza con el **Capítulo 1 (Agua)** como lanzamiento inicial y se ajusta el resto según la respuesta del público y los testers.

**Tono del mundo:** empieza feliz y colorido. Se oscurece a medida que Claytor domina el reino y roba los elementos.

---|---|
| Alchimia Adventure | Nombre original del proyecto en Unity. Corto y claro. |
| Alchimia and the Four Elements | Descriptivo, deja claro el tema. Largo. |
| **Alchimia: The Four Elements** *(propuesta de Claude)* | Mezcla ambos. "Alchimia" es único (fácil de buscar) y encaja con un formato por capítulos, p. ej. *Capítulo 1: La Esencia del Agua*. |

*Decisión pendiente del creador.*

---

## 2. Historia y personajes

### Resumen de la historia
Alchimia es un reino feliz sostenido por cuatro elementos:
- **Agua:** da agua a todo el reino y sus animales.
- **Tierra:** mantiene la fauna, los hogares y los bosques.
- **Fuego:** da calor a las personas y es clave para crear armas y hechizos.
- **Aire:** mantiene el hábitat limpio y respirable.

Una noche, el brujo **Claytor** y sus súbditos entran al reino para robar los elementos y conquistarlo. El rey y su hijo intentan detenerlo, pero llegan tarde. La fuerza del robo dispersa los elementos (y sus esencias) por el reino. Claytor solo logra quedarse con el **Aire**.

Dispersión de los elementos:
| Elemento | Dónde terminó |
|---|---|
| Agua | Afueras del bosque |
| Tierra | Cuevas |
| Fuego | Volcán |
| Aire | Claytor lo tiene |

**Erek** sale en una misión para recuperarlos antes de que Claytor los encuentre. En cada zona enfrenta animales transformados y controlados por el elemento, y cada elemento recuperado le otorga un poder.

### Apertura del juego
Comienza con una **cutscene** que muestra el reino feliz y en paz, hasta que llega Claytor, roba los elementos y estos se dispersan, dejándole solo el Aire. Después empieza el control del jugador.

### Personajes

**Erek (protagonista, príncipe)**
- Muy **inseguro, pero valiente**.
- Arco: de príncipe inseguro a **rey de Alchimia** al final de la historia.
- Armas ya en arte: espada y arco.

**Rey Chris** (en el arte original se llama *Darville*, es el mismo personaje; "Chris" es el nombre oficial)
- Queda **herido pero a salvo en el castillo** tras el ataque.
- **No es narrador.** Es un personaje más: aparece en cutscenes y diálogos con retrato (la despedida en la entrada del castillo, y quizá en otros capítulos) y hace avanzar la historia.
- Es **hermano de Claytor** (secreto, ver abajo).

**Claytor (antagonista)**
- Brujo que vive en las afueras del reino.
- **Es hermano del rey Chris**, o sea, **tío de Erek**.
- **Revelación hacia el final** (Capítulo 4, en el castillo de Claytor): la trama no lo anuncia antes. Sus padres lo **desterraron** por su intención de conquistar el reino y sus alrededores.
- Motivación: poder, conquista y, en el fondo, el rechazo de su familia.

**Súbditos de Claytor:** lo acompañan en el ataque.

**Más personajes:** no hay otros por ahora. Queda como expansión futura (aliados, comerciantes, compañero).

### Esencias
- Cada elemento tiene sus **esencias**, que el jugador **recolecta**.
- **Usos confirmados:**
  - Rellenar/llenar elementos en **puzzles**.
  - **Abrir puertas** elementales.
  - Otros usos por definir.
- **Esencia de alquimia (Capítulo 1):** dorada y sin elemento. La sueltan enemigos y cofres y se usa en las rocas y piedras de ofrenda del camino principal, para que nada del Capítulo 1 pida el Agua. Las esencias de cada elemento quedan para su capítulo.

## 3. Poderes y elementos

### Identidad visual de los elementos
Cada elemento tiene **colores fijos** en todo el juego (UI, poderes, cutscenes), basados en los íconos reales en `arte/original/Elements/`:
| Elemento | Colores |
|---|---|
| Agua | Turquesa/menta + azul, con blanco |
| Tierra | Naranja/terracota + magenta/vino |
| Fuego | Rojo + amarillo |
| Aire | Verde azulado (teal) + blanco |

*Pendiente:* las esencias actuales (azul, verde, rojo, amarillo) no coinciden con estos colores; conviene recolorearlas.

Prompts de arte de cada elemento en [`ARTE_PROMPTS.md`](ARTE_PROMPTS.md).

### Reglas generales (confirmadas por el creador)
- **Elemento** = la fuente de poder de cada zona (lo que Erek recupera de cada jefe/zona). Cada elemento le da un **poder** a Erek.
- **Esencia** = coleccionable de cada elemento. Se consigue de **todas** estas formas: enemigos, escondidas en el mapa y como recompensa de puzzles.
- **Usos de las esencias:** llenar/activar cosas en puzzles, **abrir puertas**. Los poderes **no se mejoran con esencias**: se desbloquean al obtener el elemento de cada jefe.
- **Los elementos NO se combinan entre sí.** Cada elemento sirve para **avanzar por el mapa según lo que pida cada obstáculo**.
- **Selección de poder:** **rueda de elementos** con *toggle* para elegir cada uno. Solo aparecen los ya desbloqueados.
- **Armas:** la espada y el arco **se combinan con los elementos** para hacerse más grandes y poderosos.

### Poderes (propuesta de Claude, **aprobada por el creador**)
Principio de diseño: cada poder hace **dos cosas** al menos, una de **combate** y una de **exploración/puzzle**, y abre zonas del mapa que antes estaban bloqueadas.

#### Agua (Capítulo 1)
| Poder | Combate | Exploración / puzzle |
|---|---|---|
| **Chorro de agua** (se obtiene al vencer al Gólem) | No es un disparo aparte: con el elemento Agua activado, el ataque del arma equipada usa agua. Espada: golpe que empuja. Arco: flecha de agua que empuja. Sin el elemento activado, todo es normal | Apaga antorchas y fuegos, activa interruptores (con la espada de cerca o con la flecha de lejos), hace crecer plantas |
| **Respiración acuática** | Pelear bajo el agua | Nadar y bucear: abre zonas sumergidas del bosque |
| **Riego** | — | Hace brotar enredaderas/plataformas vegetales en puntos marcados |
| *Espada/Flechas de agua* | Golpe que empuja, flecha que apaga y activa | Alcance largo para puzzles |

#### Tierra (Cuevas) — *propuesta por rediseñar al llegar al Capítulo 2*
| Poder | Combate | Exploración / puzzle |
|---|---|---|
| **Escudo de roca** | Reduce el daño, golpe cargado | Rompe paredes agrietadas |
| **Bloque de roca** | Bloquea proyectiles | Crea una plataforma, o pesa sobre un interruptor de presión |
| **Excavar** | — | Atraviesa tierra blanda, abre atajos |

#### Fuego (Volcán) — *propuesta por rediseñar al llegar al Capítulo 3*
| Poder | Combate | Exploración / puzzle |
|---|---|---|
| **Llama** | Daño alto, quema enemigos | Quema telarañas, maderas y enredaderas; enciende antorchas |
| **Luz** | — | Ilumina salas oscuras y cuevas |
| **Calor** | — | Derrite hielo, activa mecanismos y forjas |

#### Aire (Castillo de Claytor, último)
Claytor lo tiene desde el inicio, así que lo **usa contra Erek** en el jefe final.
| Poder | Combate | Exploración / puzzle |
|---|---|---|
| **Doble salto** | Esquivar | Alcanza repisas altas |
| **Planeo** | Esquivar | Cruza vacíos grandes |
| **Ráfaga** | Empuja enemigos | Mueve molinos, plataformas y objetos; disipa niebla tóxica |

> Nota: el Aire como último poder es una decisión de **historia** (Claytor lo tiene). Erek ya tiene salto, dash, espada y arco desde el Capítulo 1 (el dash es base, no del Aire); el doble salto y el planeo llegan tarde, así que el diseño de los niveles anteriores debe poder resolverse **sin** ellos.

### Energía elemental (decidido)
- Los poderes, golpes y flechas elementales **usan una barra propia de energía que se recarga**. La barra y cada habilidad **se van activando conforme Erek obtiene cada elemento**: el Capítulo 1 no las usa hasta vencer al Gólem.
- Las **esencias NO se gastan en disparar**; así el jugador nunca se queda sin poder en medio de un puzzle.

### Esencias (decidido)
- Cada elemento tiene su tipo de esencia.
- Las esencias se usan para **llenar y activar cosas en puzzles** y para **abrir puertas elementales**, que piden cierta cantidad o tipo de esencia.
- **No hay mejora de poderes por niveles.** Las habilidades se desbloquean al obtener el elemento de cada jefe.
- Se consiguen en enemigos, escondidas en el mapa y como recompensa de puzzles.

### Piezas de puzzle y mecánicas del mapa
Hay **dos ideas que conviven**:
- **Mecánicas del mapa con E (ya en el juego):** palancas, válvulas, runas, árboles de color y pilares ya no se activan con la espada ni con flechas. Erek se acerca, sale una tecla pequeña sobre la pieza más cercana y pulsa **E**. Las dianas siguen siendo solo de flecha.
- **Piezas coleccionables (nombre y detalle por definir):** objetos que se **encuentran y se usan dentro de la misma sala o zona del puzzle** (llenar un altar, activar una ranura) y no se guardan como moneda. Son un sistema aparte de las esencias, para que gastar esencias nunca deje al jugador atascado.

### Preguntas abiertas de esta sección
- Nombre de las piezas de puzzle (ej.: "orbes", "gotas", "runas", "núcleos").
- Detalles exactos de la **rueda de elementos** (teclas, mando/gamepad).

## 4. Mapa del mundo y conexiones

### Decisiones del creador
- **Metroidvania con regreso a zonas anteriores:** con cada poder nuevo, el jugador puede volver a zonas ya visitadas para abrir caminos y secretos.
- **Castillo de Claytor:** está **pasando el Volcán** y **se abre al tener los 3 elementos** (Agua, Tierra, Fuego).
- **Sin viajes rápidos por portales.** Quizá el poder del Aire ofrezca otra forma de moverse por el mundo (por definir).
- **Sin castillo hub.** Se guarda en checkpoints conforme se avanza; el Rey Chris puede aparecer en algunos capítulos.
- **Tamaño:** se empieza por el Capítulo 1 y se expande según el desarrollo y la respuesta del público.

### Propuestas de Claude (**aprobadas por el creador**)

**Orden de las zonas: guiado, con libertad dentro**
Las zonas principales se visitan en orden fijo (**Agua → Tierra → Fuego → Castillo de Claytor**) porque la historia y los poderes dependen de ese orden. Dentro de cada zona y al volver a las anteriores, el jugador explora con libertad.
Esto encaja con el plan de lanzar **por capítulos** y es más fácil de equilibrar.

```
[Bosque / Agua] ── [Cuevas / Tierra] ── [Volcán / Fuego] ── [Castillo de Claytor / Aire]
```

**Diseño por salas modulares**
Cada sala es una escena independiente con conexiones marcadas (puertas/salidas). Así el mapa **crece sin rehacer nada**: se añaden salas nuevas y se conectan.

**Tamaño del Capítulo 1:** **22 salas principales**, la **arena del Gólem** y **4 salas secretas**. Las salas planas tienen **dos caminos**: el de siempre, con su puzzle, y un camino alto con cofre de premio. Cada sala tiene algo propio de su zona. Si funciona con el público, cada zona siguiente puede ser igual o un poco más grande.

**Bloqueos para el futuro:** en cada zona se dejan **puertas y caminos marcados con el símbolo de un elemento** que aún no se tiene. Esto da pistas visuales y motiva el regreso.

**Mapa en pantalla:** un mapa que **se revela al explorar** salas (estilo *Hollow Knight*, pero simple). Muestra dónde está Erek, las salas visitadas y no visitadas, cuánto falta para el final del capítulo y qué salas tienen puertas de elementos aún cerradas. **Se hace en el Capítulo 1** para ir dándole forma al juego.

---

### Capítulo 1: Zona del Agua — **Bosque Cristalino** (nombre aprobado)

**Ambiente:** bosque cálido y colorido con ríos, cascadas y lagos. Sus habitantes fueron **transformados por el elemento Agua**: animales y plantas del bosque que **evolucionaron** de forma especial (más grandes, brillantes o con rasgos acuáticos) porque el elemento dañó su hábitat.

**Enemigos disponibles en el arte** (se les puede dar un giro "evolucionado por el agua"):
| Enemigo | Idea de "evolución" (propuesta) |
|---|---|
| Mandrágora (planta) | Brota con raíces que beben agua, se ve más húmeda y brillante |
| Avispa | Versión que vuela cerca del agua, tipo "libélula" |
| Lobo | Lobo del río, rápido, con rasgos de agua |
| Sátiro | Guardián del bosque, más grande o con arma de agua |
| Rata | Enemigo pequeño de alcantarilla/orilla del río |
| Mini elemento de agua | Espíritu del agua que dispara proyectiles |

**Jefe: Gólem de Agua**
Gólem azul grande, con **3 fases** de pelea (**aprobado**; se podrá ampliar si funciona bien). El detalle de cada fase está en la Sección 5.

### Obtención del poder del Agua (**aprobado**)
Para que el jugador pueda usar el agua **dentro** del capítulo (y no solo al final):
- **Cambio del 22 nov:** ya **no hay chispa antes del jefe**. Hasta el Gólem el jugador resuelve todo con espada, arco y entorno.
- **Al vencer al Gólem:** recupera el **elemento completo** (cinemática): sus armas pueden atacar con agua cuando el elemento está activado (sin disparo aparte), y desbloquea **Respiración acuática** y **Riego**.
- Después, el jugador puede **volver a salas ya visitadas** para abrir zonas sumergidas y secretos.

## 5. Zonas: salas, puzzles, enemigos y jefes

### Capítulo 1: Bosque Cristalino (**recorrido de 5 sectores aprobado por el creador**)
El creador delega en Claude el diseño de los puzzles concretos. **Monedas:** se usan para **comprar** en una **tienda en el camino** (un comerciante en algunas salas o checkpoints; dónde y qué vende, por definir).

**Recorrido en cinco sectores** (decidido el 22 nov: 22 salas principales, la arena del jefe y 4 secretas; lista en `docs/CAPITULO1_SALAS.md`):

| Sector | Salas | Qué pasa | Poder / progreso |
|---|---|---|---|
| **A. Camino de entrada** | A1–A3 | Tutorial: moverse, saltar, atacar con la espada. Primeros enemigos (mandrágora). Primer checkpoint. | Sin poderes |
| **B. Claro Cristalino** (centro del bosque) | B1–B4 | Punto central de la zona; conecta con los otros 3 sectores. Primera palanca y compuerta (sin poderes). | Sin poderes |
| **C. Río y Cascadas** | C1–C5 | Puzzles de agua: válvulas, compuertas y caudal (todos con E). Enemigos: lobo y avispa. | Primera **pieza de puzzle** + esencias |
| **D. Raíces del Gran Árbol** | D1–D5 | Zona de plantas y sátiros. Mini-jefe. Puzzle de llenar la **piedra elemental** (tu arte *Big Element Rock*). | Segunda **pieza de puzzle** |
| **E. Lago del Gólem** | E1–E5 + arena | El camino al jefe se abre al activar las piedras elementales. Pelea contra el **Gólem de Agua** (3 fases). | **Respiración acuática + Riego** |

**Después del jefe:** cutscene de recuperar el elemento y el jugador **sigue explorando**: vuelve a las salas ya visitadas con los nuevos poderes para abrir los nichos del Agua, las salas sumergidas, las enredaderas y los secretos que quedaron marcados (salas secretas S1 y S4 incluidas).

**Salas secretas (se abren al volver):** unas 3 o 4 con esencias, mejoras de vida y piezas coleccionables.

### Tipos de puzzle del capítulo (catálogo)
**Regla:** nada del camino principal del Capítulo 1 pide el Agua. Las piezas de puzzle (palancas, válvulas, runas, árboles de color, pilares) se activan con **E**; las dianas, con flecha.

**Antes del jefe (sin poderes, solo espada, arco, salto y dash):**
1. **Palancas y compuertas:** abrir rejas y puertas; algunas palancas tienen tiempo (C5, 8 s).
2. **Válvulas y caudal:** abrir y cerrar compuertas para subir o bajar el nivel del agua y alcanzar plataformas (C5, la presa).
3. **Runas y árboles de color, murales y pilares:** secuencias y números que abren una puerta (D4, B4).
4. **Piedra elemental:** meter esencias de alquimia para que se abra una puerta (B4 y E2).
5. **Plataformas:** que se hunden, que van y vienen, y raíces que se rompen.

**Después del jefe (piden el Agua):**
6. **Interruptor a distancia** con el chorro de agua.
7. **Antorchas** que se apagan con agua (C4, D1, E1, E4).
8. **Cascada bloqueada:** desviar el agua para revelar un pasaje.
9. **Enredaderas y plantas secas:** hacerlas brotar con Riego (nichos con planta seca).
10. **Zonas sumergidas:** nadar con Respiración acuática.

Los puzzles aumentan en dificultad por sector: A (ninguno), B (uno sencillo con palanca y compuerta), C (dos o tres), D (combinados con combate), E (final).

### Objetos recolectables (según el arte disponible)
Esencias de alquimia (doradas), monedas, frutas, pociones de vida, cofres, llaves y checkpoints. Las esencias de Agua llegan con el elemento.

### Jefe: Gólem de Agua
Antes de la pelea hay un **diálogo con retratos** (Erek y el Gólem) cuando Erek se acerca. La arena es fija: la cámara se queda quieta y salen muros a los lados mientras el Gólem vive. Sale una gota de agua de apoyo; las gotas siempre sueltan flechas o corazón. El Gólem solo daña con sus ataques, no al tocarlo. El patrón de cada fase es **fijo** y se repite en orden, para que el jugador lo aprenda.
- **Fase 1 (más de 66 % de vida):** ola, salto sobre el jugador (cae del otro lado y lanza dos ondas pequeñas) y ola. Entre ataques camina y golpea de cerca.
- **Fase 2 (66 % o menos):** géiseres, escupitajo, embestida, ola y salto. Si choca con un muro en la embestida queda **aturdido y expuesto**.
- **Fase 3 (33 % o menos):** más rápido; ola doble, géiseres, escupitajo, marea, embestida y salto. Se sobrecalienta tras la embestida.
- Contraataca si lo spamean y no persigue a quien está acorralado.
- Al vencerlo, Erek recupera el elemento Agua: se activan el chorro de agua, la respiración acuática y el riego.

### Preguntas abiertas
- Qué se vende en la tienda y a qué precios (Sección 6).

## 6. Reglas de juego (vida, daño, objetos, guardado, controles)

*(Propuesta de Claude **aprobada por el creador**. Valores numéricos provisionales, se ajustan jugando.)*

### Vida y daño
- **Vida en corazones.** Erek empieza con **5 corazones**. Cada golpe enemigo quita 1 (algunos jefes, 2).
- **Invulnerabilidad breve** tras recibir un golpe, con retroceso, para que no sea frustrante.
- **Mejoras de vida:** se encuentran en salas secretas (aumentan un corazón).
- **Curación:** frutas (curan poco), **pociones** (curan más). La poción grande restaura todo.
- **Muerte (decidido):** Erek reaparece en el **último checkpoint** y no pierde esencias ni progreso. **Pierde una parte pequeña de sus monedas**, que quedan en el **lugar donde murió** y puede **recuperar** al volver (estilo *Hollow Knight*, pero con penalización suave). Valor inicial propuesto: se pierde ~**25 %** de las monedas.

### Ataque y energía elemental
- **Espada:** ataque rápido, alcance corto, siempre disponible.
- **Arco:** ataque a distancia con flechas limitadas, que se recogen o compran.
- **Barra de energía elemental:** gasta con cada poder y se **recarga sola** poco a poco (más rápido al golpear enemigos).
- **Ataques elementales:** espada y flechas con efecto del elemento activo, usando la barra.

### Rueda de elementos
- Se abre con una tecla (mantener) y el jugador elige el elemento con el ratón/stick; también se puede **cambiar rápido con una tecla**.
- Muestra solo los elementos desbloqueados.

### Controles (teclado, y mando desde el inicio) — *provisionales, por revisar para que funcionen bien en teclado y en mando de consola*
| Acción | Teclado | Mando |
|---|---|---|
| Mover | A / D o flechas | Stick izq. |
| Saltar | Espacio | A |
| Atacar (espada) | J | X |
| Disparar arco | L | RB |
| Poder elemental | K | B |
| Rueda de elementos | Q (mantener) | LB (mantener) |
| Interactuar / hablar | E | Y |
| Pausa / mapa | Esc / M | Start / Select |

### Guardado
- Hay lugares donde la partida se guarda **automáticamente** (checkpoints) y otros donde el jugador debe guardar **a mano**. Qué puntos son de cada tipo, por definir.
- Un solo archivo de guardado al inicio; más ranuras si hace falta.

### Economía
- **Monedas (bronce, plata, oro):** se ganan de enemigos y cofres; se **gastan en la tienda del camino** (pociones, flechas, etc.; qué vende y a qué precio, por definir).
- **Esencias:** solo para puzzles y puertas elementales (ver Sección 3). No hay mejora de poderes.
- **Piezas de puzzle:** se usan dentro de la zona, no se guardan.
- **Llaves:** abren puertas y cofres específicos.

### Dificultad y accesibilidad
- Un solo nivel de dificultad al inicio, con checkpoints frecuentes.
- **Puzzles con pistas opcionales** (por ejemplo, una piedra de pista que Erek lee con E y comenta en un globo) para que sean difíciles pero no bloqueen a los niños.
- Opciones: volumen, pantalla completa, remapear teclas, subtítulos en cutscenes.

### Idiomas (decidido)
**Español e inglés.** Todos los textos del juego se escriben en un sistema de traducción desde el inicio (no dentro del código), para poder añadir más idiomas después.

### Preguntas abiertas
- Qué se vende en la tienda y a qué precios.

## 7. Orden de progresión

*(Revisada y aprobada por el creador el 15 dic. Es el camino real del jugador en el Capítulo 1 y el esquema de los siguientes.)*

### Capítulo 1: Bosque Cristalino
1. **Cutscene de apertura:** el reino feliz, el ataque de Claytor y la dispersión de los elementos.
2. **Despedida:** el Rey Chris, herido, despide a Erek afuera del castillo.
3. **Sector A (A1–A3):** tutorial de movimiento, salto, espada y arco. Primeros enemigos y primer checkpoint.
4. **Sector B (B1–B4):** el Claro Cristalino. Primera palanca y compuerta. En B4, las rocas piden esencias de alquimia para abrir la puerta del santuario.
5. **Sector C (C1–C5):** el río y las cascadas. Válvulas, compuertas y la presa (C5).
6. **Sector D (D1–D5):** las raíces del Gran Árbol. Sátiros, runas y el mini-jefe (el Guardián, que suelta una llave).
7. **Sector E (E1–E5):** las piedras de ofrenda (E2) abren el paso hacia la arena del Gólem. En E4 hay un rincón escondido con pociones antes del jefe.
8. **Pelea contra el Gólem de Agua:** diálogo con retratos y 3 fases.
9. **Cutscene:** Erek recupera el elemento Agua. Se activan el chorro de agua, la **respiración acuática** y el **riego**.
10. **Sigue explorando:** vuelve a las salas ya visitadas para abrir los nichos del Agua, las salas secretas (S1 y S4) y las enredaderas. Se muestra el camino hacia las Cuevas (siguiente capítulo).

### Esquema de los siguientes capítulos *(por detallar)*
- **Capítulo 2 — Cuevas (Tierra):** nuevo poder, nuevo jefe y regresos al bosque.
- **Capítulo 3 — Volcán (Fuego):** idem.
- **Capítulo 4 — Castillo de Claytor (Aire):** se abre con los 3 elementos; combate final; revelación de que Claytor es hermano de Chris; Erek se convierte en rey.
- No hay castillo hub entre capítulos: se guarda conforme se avanza y el Rey Chris puede aparecer en algunos capítulos.

### Qué puede abrir el jugador al volver a una zona
Cada poder nuevo abre una parte del mapa ya visitado (puertas con el símbolo del elemento): zonas sumergidas (Agua), paredes agrietadas (Tierra), maderas y telarañas (Fuego), vacíos grandes (Aire).

## 8. Cutscenes y narrativa

*(Revisada y aprobada por el creador el 15 dic.)*

### Cómo se cuenta la historia
- **Cutscenes principales:** escenas con dibujos/imágenes fijas con efectos de cámara y texto (barato de producir y coherente con un estilo cuento), con música.
- **Diálogos dentro del juego:** conversaciones cortas con retratos (como la del Gólem): barras negras arriba y abajo, retrato grande, nombre y texto que se teclea. El juego espera mientras dura la conversación.
- **Rey Chris:** no es narrador; es un personaje que aparece en cutscenes y diálogos.
- **Lista de cutscenes del Capítulo 1:**
  1. Apertura: el reino feliz y el ataque de Claytor.
  2. Despedida: el Rey Chris herido despide a Erek afuera del castillo (Erek inseguro).
  3. Antes del jefe: diálogo con retratos entre Erek y el Gólem *(ya hecho)*.
  4. Tras el jefe: Erek recupera el Agua y el reino vuelve a un poco de color.

### Arco emocional de Erek
Empieza inseguro y dudando; en cada capítulo se hace más seguro. Al final, ya como rey, acepta el pasado de su familia.

### Decisiones del creador
- **Cutscenes con arte fijo** (imágenes estáticas) que aún **no están generadas**. Se generan con **Google Flow**, usando prompts que mantengan la consistencia. Ver [`ARTE_PROMPTS.md`](ARTE_PROMPTS.md).
- **Solo texto**, sin voces grabadas.
- **Música:** una canción por zona hecha con Suno, más música de menú, jefe, victoria y game over. **Sonidos:** efectos hechos con ElevenLabs. Ver [`AUDIO.md`](AUDIO.md).

### Preguntas abiertas
- Estilo final de las cutscenes (pintado tipo libro de cuentos o pixel art de alta resolución).
