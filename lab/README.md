# Laboratorio de prototipos

Ocho juegos pequeños para entender qué hace entretenido a un juego. Cada uno prueba **una sola sensación** y dura de 1 a 5 minutos. Son experimentos: los que gusten se rehacen después en Godot.

- [TEORIA.md](TEORIA.md): qué dicen los estudios y los diseñadores.
- [RESULTADOS.md](RESULTADOS.md): cómo va cada prototipo y qué se ha aprendido.

## Los juegos

| Juego | Sensación | Qué haces |
|---|---|---|
| [Descenso](descenso/) | Arriesgar | Bajas un paso más o subes con lo que llevas |
| [Cascada](cascada/) | Resolver | Buscas la chispa que enciende todas las piezas |
| [Taller](taller/) | Combinar | Armas una máquina con ocho piezas |
| [Colonia](colonia/) | Automatizar | Repartes robots para construir un cohete |
| [Órbita](orbita/) | Dominar con las manos | Sueltas la nave para que otro planeta la atrape |
| [Sonda](sonda/) | Explorar | Lees el terreno bajo la niebla para hallar ruinas |
| [Escolta](escolta/) | Anticipar | Empujas a los enemigos para que se golpeen entre ellos |
| [Aduana](aduana/) | Descubrir | Averiguas la regla secreta de una puerta |

## Jugar

Hace falta Python 3; no se instala nada. Desde la raíz del repo:

```bash
python3 lab/servidor.py
```

El servidor muestra la dirección para la computadora y la del teléfono, que debe estar en el mismo Wi-Fi. Cualquiera en esa red puede abrirla mientras el servidor esté encendido: úsalo solo en una red de confianza y ciérralo con Ctrl+C.

## Versiones A y B

En el menú eliges de J1 a J8. Los impares juegan la versión A, que trae una ayuda, y los pares la B. Entre ambas cambia **una sola cosa**, descrita en [RESULTADOS.md](RESULTADOS.md). Para forzar una versión, agrega `?v=A` o `?v=B` a la dirección del juego. En los juegos con azar, `?semilla=7` repite siempre la misma partida.

## Datos de las partidas

Se guardan en `lab/datos/partidas.jsonl`, solo en la computadora que corre el servidor. Git ignora esa carpeta y el servidor no la entrega. Cada registro lleva el alias (J1 a J8), las decisiones, los tiempos y las respuestas de las tres preguntas; no pide nombre ni correo.

## Pruebas

Necesitan Node 22:

```bash
node lab/pruebas.mjs
for j in orbita sonda escolta aduana; do node lab/$j/pruebas.mjs; done
```

Revisan las reglas y miden la dificultad con jugadores simulados. No sustituyen probar con personas.

## Agregar un juego

1. Crea `lab/<juego>/` con `index.html`, `reglas.js` (sin pantalla), `juego.js` y `pruebas.mjs`.
2. Usa `comun.js` (registro, preguntas y sonido), `comun.css` y `azar.js` (azar con semilla).
3. Agrégalo al menú en `lab/index.html` y a las tablas de este archivo y de `RESULTADOS.md`.
