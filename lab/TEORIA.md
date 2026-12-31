# ¿Qué hace entretenido a un juego?

Resumen de lo que dicen los diseñadores y los estudios, para decidir qué experimentar.

**Qué tan firme es cada idea:** 🟢 bastante apoyada · 🟡 con apoyo parcial o en disputa · 🔵 marco de diseño: sirve para pensar, no es un resultado medido.
**(resumen)** = no pude leer el estudio original, solo su resumen o lo que otros cuentan de él.

## Lo esencial en cinco frases

1. Un juego engancha cuando **aprendes algo, decides algo y quieres ver qué pasa**.
2. La **curiosidad** es la pista más prometedora para que alguien siga jugando por gusto.
3. "Ni fácil ni difícil" es una buena brújula, pero **no una ley**: el experimento más grande que leí encontró que se juega más si es más fácil.
4. Los efectos vistosos ayudan **si dejan claro qué hiciste**; de más, estorban.
5. Puntos y medallas hacen que la gente haga **más**, no que le guste más.

## 1. Por qué jugamos

### Tres necesidades 🟢
Sentirse **capaz**, **elegir** y **conectar** con otros. En cuatro estudios, sentirse capaz y libre se asoció con disfrutar más, y las tres cosas predijeron querer seguir jugando.
*Ejemplo:* en Grid-Runner eliges la ruta (libertad) y notas que ya esquivas mejor (capacidad).
*Cuidado:* son asociaciones medidas con cuestionarios, y hay [críticas](https://arxiv.org/html/2405.12639v1) a cómo se usa la teoría en juegos.
Fuente: [Ryan, Rigby y Przybylski, 2006](https://www.rochester.edu/warner/lida/wp-content/uploads/2022/11/02bfe513dd59366750000000.pdf).

### Aprender patrones es lo divertido 🔵
Para Raph Koster, la diversión es lo que sentimos al captar un patrón. Cuando el juego ya no enseña nada, aburre.
*Ejemplo:* Signal enseña la secuencia, pero no hay un truco nuevo que descubrir.
Fuente: [Koster, diez años después](https://gamedeveloper.com/design/raph-koster-s-theory-of-fun-ten-years-on) (resumen).

### Ocho tipos de diversión 🔵
Sensación, fantasía, historia, reto, compañía, descubrimiento, expresión y pasatiempo. La lista no es completa, pero obliga a decir **qué** diversión buscas. El marco MDA propone empezar por la emoción y de ahí bajar a las reglas.
Fuente: [Hunicke, LeBlanc y Zubek](https://users.cs.northwestern.edu/%7Ehunicke/MDA.pdf).

## 2. La dificultad

### El punto medio 🟡
Hay resultados en las dos direcciones:

| Estudio | Qué encontró |
|---|---|
| [Tres juegos reales, 2025](https://doi.org/10.1038/s41598-025-14628-2): ~1.8 millones de votos | Gustan más los niveles de dificultad intermedia. También importa que sean **como los esperabas** y que ganes |
| [Dos experimentos, 2013](https://www.stat.cmu.edu/~brian/463-663/project-part-one/Optimizing%20Challenge.pdf): 10,000 y 70,000 personas | **Mientras más fácil, más jugaban.** Pero también aprendían más lento. Era un juego de matemáticas |
| [Frecuencia de éxito, 2021](https://pmc.ncbi.nlm.nih.gov/articles/PMC8482356): 101 y 70 personas | Jugaron más con ~63 % de aciertos y disfrutaron más con ~77 % |
| [Juego de tablero contra una IA](https://osf.io/8wtve/wiki): 309 personas (resumen) | No halló la curva esperada |

*Cómo lo uso:* empezar fácil, avisar qué tan difícil es lo que viene y dejar que un jugador atento gane unas 3 de cada 4 veces. Es un punto de partida, no un número mágico.

### Ganar por poco 🟡
Quienes ganaron por un margen pequeño fueron los que más quisieron seguir.
Fuente: [Carnegie Mellon](https://hcii.cmu.edu/news/chi-preview-researchers-hcii-believe-difficulty-can-be-overrated-games) (resumen; juego educativo).

## 3. La curiosidad y lo incierto

### No saber si saldrá bien 🟢
En un experimento con 1,699 personas, la curiosidad fue lo que mejor predijo el disfrute y **lo único** que predijo cuánto siguieron jugando. Ayudó que el efecto dependiera de si la acción salía bien.
*Cuidado:* es un solo juego de acción.
Fuente: [Kao y otros, 2024](https://publikationen.bibliothek.kit.edu/1000171104/152952099).

### De dónde sale la incertidumbre 🔵
- **Tus manos:** ¿lo lograré? (Void-Tap, Lander)
- **Lo complejo:** demasiadas opciones para calcularlas todas.
- **Azar antes de decidir:** te toca una situación y tú la resuelves. Suele sentirse justo.
- **Azar después de decidir:** decides y luego se sortea. Emociona, pero puede sentirse injusto.
- **Lo oculto** y **las otras personas**.

Fuentes: [Fuentes de incertidumbre](https://gamedeveloper.com/design/sources-of-uncertainty), a partir de ideas de Greg Costikyan.

## 4. El ciclo que se repite

**Acción → el juego responde → entiendes algo → quieres probar otra vez.** Daniel Cook llama a cada vuelta un "átomo de habilidad"; unos se apoyan en otros. Si una vuelta no enseña ni sorprende, ahí se cae el interés. 🔵
Fuente: [La química del diseño de juegos](https://www.gamedeveloper.com/pc/feature-the-chemistry-of-game-design-) (resumen).

### Efectos vistosos 🟡
Con 3,018 personas, un nivel medio o alto de efectos superó a no tener ninguno **y** al exceso ([Kao, 2020](https://doi.org/10.1016/j.entcom.2020.100359), resumen). En el estudio de 2024, exagerarlos **bajó** la sensación de ser capaz, quizá porque ya no quedaba claro qué había causado cada cosa.
*Cómo lo uso:* un efecto por acción, más fuerte cuando sale mejor.

## 5. Gamificación: puntos, niveles y medallas 🟡

En una tarea de etiquetar imágenes, puntos, niveles y tablas de posiciones hicieron que la gente etiquetara más, pero no que le gustara más ni que se sintiera más capaz.
Fuente: [Mekler y otros, 2017](https://glassmanlab.seas.harvard.edu/annotated_works/mekler17.pdf).
*Cómo lo uso:* los prototipos **no llevan medallas**. Si solo gustan con premios, la idea no sirve.

## 6. Lo "adictivo" y dónde ponemos el límite

- **El "casi" 🟡:** en Candy Crush, perder por poco dio las mayores ganas de seguir y también la mayor frustración ([2016](https://link.springer.com/article/10.1007/s10899-016-9633-7), 60 jugadores, resumen). [Otra revisión](https://pubmed.ncbi.nlm.nih.gov/31522339/) no encontró el efecto en sus experimentos (resumen).
- **Patrones oscuros 🔵:** diseños que hacen perder tiempo, dinero o amistades a propósito: esperas artificiales, citas obligadas, pagar para saltar ([panorama](https://arxiv.org/html/2412.05039v1), resumen).

**Nuestra regla:** que quieran volver, no que les cueste irse. Sin rachas que castigan, sin "casis" trucados, sin esperas y con un final claro. Los porcentajes que mostramos son los reales.

## 7. Nuestros cuatro juegos vistos así

Es mi lectura, no un resultado medido.

| Juego | Lo que ya hace bien | Lo que le falta |
|---|---|---|
| **Void-Tap** | Reto de manos claro y respuesta inmediata | Pocas decisiones: casi siempre solo esquivas |
| **Grid-Runner** | Eliges ruta; la racha tienta a arriesgar | Los niveles cambian en cantidad, no en ideas nuevas |
| **Signal** | Objetivo clarísimo y tensión creciente | Un error acaba todo y hay que repetir lo fácil |
| **Lander** | Finales apretados: frenar justo a tiempo | Poca sorpresa entre un nivel y otro |

A los cuatro les falta **curiosidad**: después de unas partidas ya sabes todo lo que puede pasar. Los experimentos buscan justo eso.

## 8. Cómo se prueba un juego

- **Observa, no expliques.** Si tienes que explicar, eso es lo que hay que arreglar.
- **4 o 5 personas** bastan para ver cerca del 80 % de los problemas más comunes. Para medir opiniones harían falta [unas 100](https://gamesuserresearch.com/?p=1520).
- **Arregla entre una persona y la siguiente** si el problema y la solución son evidentes. Así se afinó el tutorial de Age of Empires II ([método RITE](https://jpattonassociates.com/wp-content/uploads/2015/04/rite_method.pdf)).
- **Cree más en lo que hacen que en lo que dicen.** La mejor señal es que pidan otra partida sin que se la ofrezcas.

## Glosario

- **Mecánica:** una regla ("si se derrumba, pierdes lo que llevas").
- **Dinámica:** lo que pasa cuando alguien juega con ella ("me arriesgo más si voy perdiendo").
- **Ciclo principal:** lo que haces una y otra vez.
- **Flow:** estar tan metido que se te pasa el tiempo.
- **Playtest:** ver a alguien jugar para aprender qué falla.
- **A/B:** dos versiones que cambian en una sola cosa.
