// Los cuatro tramos del viaje. Cada uno trae un enemigo nuevo y una ruta distinta.
// ruta: casillas [columna, fila] del carguero; empieza en la primera y sale por la última.
// abre: enemigos del primer turno. Si traen x, y y ataque, el turno está armado a mano para enseñar.
// llegan: tipos que pueden llegar después. tope: cuántos enemigos puede haber a la vez.
// buenas: qué parte de las jugadas posibles debería salvar la carga (más baja = más difícil).
export const TRAMOS = [
  {
    ruta: [[2, 5], [2, 4], [2, 3], [2, 2], [2, 1], [2, 0]],
    nave: [0, 5], rocas: [[4, 2]],
    abre: [
      { tipo: 'canon', x: 0, y: 4, ataque: { dx: 1, dy: 0 } },
      { tipo: 'canon', x: 4, y: 3, ataque: { dx: 0, dy: -1 } },
    ],
    llegan: ['canon'], tope: 2, buenas: 0.45,
  },
  {
    ruta: [[1, 5], [1, 4], [1, 3], [2, 3], [3, 3], [3, 2], [3, 1]],
    nave: [2, 4], rocas: [[0, 2]],
    abre: [{ tipo: 'mortero' }, { tipo: 'canon' }],
    llegan: ['mortero', 'canon'], tope: 2, buenas: 0.35,
  },
  {
    ruta: [[4, 4], [3, 4], [2, 4], [2, 3], [2, 2], [1, 2], [0, 2]],
    nave: [3, 3], rocas: [[1, 4], [4, 1]],
    abre: [{ tipo: 'erizo' }, { tipo: 'canon' }],
    llegan: ['erizo', 'canon', 'mortero'], tope: 3, buenas: 0.3,
  },
  {
    ruta: [[0, 5], [0, 4], [1, 4], [1, 3], [2, 3], [3, 3], [3, 2], [3, 1]],
    nave: [1, 5], rocas: [[2, 1], [4, 4]],
    abre: [{ tipo: 'doble' }, { tipo: 'mortero' }, { tipo: 'canon' }],
    llegan: ['doble', 'canon', 'mortero', 'erizo'], tope: 3, buenas: 0.25,
  },
];
