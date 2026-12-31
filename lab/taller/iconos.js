// Dibujos de 9×9: # color de la pieza, o claro, x oscuro.
export const COLOR = {
  pila: '#38bdf8', semilla: '#3dff8b', colmena: '#ffb02e', sola: '#c9d2f5',
  gemela: '#ff7ac6', impulso: '#ffe14d', doble: '#a78bfa', vampiro: '#ff3355',
};
const DIBUJO = {
  pila: '...###...|.#######.|.#ooooo#.|.#oo#oo#.|.#o###o#.|.#oo#oo#.|.#ooooo#.|.#######.|.........',
  semilla: '.........|.##...##.|.###.###.|..##.##..|...###...|....#....|....#....|..ooooo..|.ooooooo.',
  colmena: '...###...|..#oxo#..|.#######.|#oxoxoxo#|#########|#oxoxoxo#|.#######.|..#oxo#..|...###...',
  sola: '....#....|...###...|..#####..|.#######.|#########|.#ooooo#.|.#oxxoo#.|.#oxxoo#.|.#oxxoo#.',
  gemela: '.........|.##...##.|####.####|#ox#.#xo#|#########|####.####|.##...##.|.##...##.|.........',
  impulso: '.....##..|....##...|...##....|..######.|.######..|....##...|...##....|..##.....|..#......',
  doble: '..####...|.#oooo#..|#oo##oo#.|#o####o#.|#oo##oo#.|.#oooo#..|..####x..|......##.|.......##',
  vampiro: '#.......#|##.....##|#########|#ox###xo#|#########|.#######.|.#o###o#.|..o...o..|.........',
};

// Se dibuja una vez en grande, con píxeles exactos, y luego solo se copia.
const PX = 12;
const hechos = {};
function preparar(tipo) {
  const lienzo = document.createElement('canvas');
  lienzo.width = lienzo.height = 9 * PX;
  const g = lienzo.getContext('2d');
  DIBUJO[tipo].split('|').forEach((fila, j) => [...fila].forEach((c, i) => {
    if (c === '.') return;
    g.fillStyle = { '#': COLOR[tipo], o: '#fff6e8', x: '#0b1026' }[c];
    g.fillRect(i * PX, j * PX, PX, PX);
  }));
  return lienzo;
}

export function dibujarIcono(g, tipo, x, y, lado) {
  g.drawImage(hechos[tipo] ||= preparar(tipo), x, y, lado, lado);
}
