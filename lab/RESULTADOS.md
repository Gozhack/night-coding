# Laboratorio: estado y resultados

Última actualización: 31 de diciembre de 2026. La teoría está en [TEORIA.md](TEORIA.md).

## Dónde vamos

| Prototipo | Sensación | Estado | A (J impar) | B (J par) |
|---|---|---|---|---|
| Descenso | Arriesgar | Jugado. Ajustado después; falta volver a probarlo | Muestra el % de riesgo | Solo grietas |
| Cascada | Resolver | Jugado. 12 niveles nuevos sin probar | Muestra el primer efecto | Sin ayuda |
| Taller | Combinar | Jugado. Ajustado después; falta volver a probarlo | Explica las piezas | Se descubren al ponerlas |
| Colonia | Automatizar | **Sin probar por personas** | Sugiere metas | Rumbo libre |
| Órbita | Dominar con las manos | **Sin probar por personas** | Línea con la dirección de salida | Sin línea |
| Sonda | Explorar | **Sin probar por personas** | Dice hacia dónde queda la ruina más cercana | Solo el terreno |
| Escolta | Anticipar | **Sin probar por personas** | Muestra cómo quedará el turno | Solo los ataques anunciados |
| Aduana | Descubrir | **Sin probar por personas** | Separa a los que pasaron y a los que no | En el orden en que se probaron |

Todo está en la rama `lab/experimentos`. No forma parte del sitio publicado, que sale de `master`. Cómo jugar y cómo está armado: [README.md](README.md).

## Para retomar

1. Abrir el servidor, si no sigue abierto: `python3 lab/servidor.py`. El teléfono debe estar en el mismo Wi-Fi; el servidor muestra la dirección.
2. Jugar como **J2** los cinco sin probar (Órbita, Sonda, Escolta, Aduana y Colonia) y repetir como J1 los que gusten o se atoren.
3. Responder:
   - ¿Entendiste qué hacer sin ayuda? ¿Dónde te atoraste?
   - En Colonia: ¿hubo un momento en que los robots ya trabajaban solos? ¿Se sintió bien o aburrido?
   - De los ocho, ¿cuál abrirías mañana sin que te lo pidan?
4. Si hay ganas: los niveles nuevos de Cascada y otra máquina en Taller.

Después sigue: ajustar los cinco según las partidas, escribir `GUIA-PRUEBAS.md` (una página), probar con 3 a 6 conocidos y elegir cuál rehacer en Godot.

## Qué muestran los datos hasta hoy

Todas las partidas son de **una sola persona**, que además conocía ambas versiones. Son pistas, no conclusiones, y no permiten comparar A con B.

| Prototipo | Partidas | Resultado | Capaz | Curiosidad | Disfrute |
|---|---|---|---|---|---|
| Descenso | 8 | Ganó 4 | 5.0 | 4.7 | 3.7 |
| Cascada | 3 | 12/12, 11/12 y una dejada en el nivel 8 para cambiar a J2 | 4.5 | 4.5 | **4.5** |
| Taller | 3 | Ganó 1 (202, 111 y 160 de 180) | 4.0 | 4.5 | 3.5 |

Las notas van del 1 al 5 y son promedios de 2 o 3 respuestas. Son de las versiones anteriores a los ajustes.

- **Descenso:** siguió bajando por ambición cuando ya había ganado. La tentación funciona. Tenía que sumar de cabeza para saberlo.
- **Cascada:** volvió a jugarla unos 11 minutos después de acabar. Falta saber si fue por gusto. El nivel 12 era un salto brusco.
- **Taller:** la versión explicada recibió mejores notas, pero la otra se jugó después y se perdió. Una Lupa no sirvió en toda una partida y el juego no lo mostraba.

## Dificultad simulada de los cuatro nuevos

Son jugadores simulados con supuestos nuestros, no personas. Sirven para detectar algo roto, no para predecir.

| Prototipo | Atento gana | Torpe gana | Duda principal | Qué ajustar |
|---|---|---|---|---|
| Órbita | 98 % en A, 85 % en B (55 % sin buscar cristales) | 1 a 3 % | Depende del pulso: con 80 ms de error gana 21 % | `NAVES` |
| Sonda | 81 % en A, 72 % en B | 6 % | El simulado ya conoce las pistas del terreno | `SONDAS` |
| Escolta | 79 % | 30 % | A puede jugarse a tanteo; lo difícil está en el tramo 4 | `CARGA` |
| Aduana | 76 % | 1 % | El simulado no olvida nada: a una persona le costará más | `PILAS` |

## Lo que aprendimos al diseñar

- Las cuentas las hace el juego: siempre a la vista cuánto falta y quién aporta.
- La dificultad se mide, no se supone. En Cascada depende de si sirve el atajo de buscar la pieza a la que nadie apunta.
- Sin casi-aciertos fabricados: el generador de Cascada los evita a propósito.
- Los números J1 a J8 confunden a quien prueba solo: únicamente alternan entre dos versiones.

## Cambios por versión

El campo `version` de cada partida evita mezclar datos distintos. Las partidas sin ese campo son de la versión 1.

- **Descenso 2:** "TE FALTAN", "SI SUBES, GANAS" y aviso de la última bajada.
- **Cascada 2:** 12 niveles nuevos con dificultad gradual, pista en el nivel 2 y X en las piezas que fallaron.
- **Taller 2:** la Lupa y el Impulso muestran cuánto ayudan, y hay un repaso al final.
- **Todos:** el tiempo con la página oculta ya no cuenta.

## Regla para elegir, fijada antes de probar

Pasa el prototipo que al menos la mitad repita por gusto y cuyo objetivo se entienda sin explicación. Si ninguno pasa, se cambia la idea en vez de adornarla.

## Notas técnicas

- Pruebas de las reglas: `node lab/pruebas.mjs` (14) y, en cada juego nuevo, `node lab/<juego>/pruebas.mjs` (Órbita 5, Sonda 7, Escolta 10, Aduana 8).
- Niveles de Cascada: `node lab/cascada/generar.mjs > /tmp/niveles.js`, revisar y copiar a `lab/cascada/niveles.js`.
- Las partidas están en `lab/datos/partidas.jsonl`, solo en esta computadora (git las ignora). Para pruebas automáticas, usar una copia de `lab/` y otro puerto.
- Sin comprobar: sonido y fluidez de Taller, Colonia y los cuatro nuevos en un teléfono real.
