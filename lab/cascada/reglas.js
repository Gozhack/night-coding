// Cascada: eliges una pieza, suelta chispas y debe encender todas las demás.
// Reglas sin dibujo. Las chispas avanzan una casilla por turno.
//
// Un nivel es texto: cada casilla son dos letras, tipo y dirección (0 arriba, 1 derecha,
// 2 abajo, 3 izquierda). ". " vacía · f flecha · d doble · e esquina · r rotor · "#0" roca.

export const DIR = [[0, -1], [1, 0], [0, 1], [-1, 0]];
const SALIDAS = { f: [0], d: [0, 2], e: [0, 1], r: [0] };
const TOQUES_ROTOR = 4;  // después de una vuelta completa se detiene

export function leer(texto) {
  const filas = texto.trim().split('\n').map(f => f.trim().split(/\s+/));
  return {
    ancho: filas[0].length, alto: filas.length,
    casillas: filas.flat().map(c => (c[0] === '.' ? null : { tipo: c[0], dir: Number(c[1]) })),
  };
}

export const direcciones = pieza => (SALIDAS[pieza.tipo] || []).map(d => (d + pieza.dir) % 4);
export const esPieza = c => c !== null && c.tipo !== '#';

// Suelta la primera chispa en `inicio`. Devuelve si ganó y la película para dibujarla.
export function encender(nivel, inicio) {
  const { ancho, alto } = nivel;
  const casillas = nivel.casillas.map(c => c && { ...c });
  const encendidas = new Set();
  const toques = {};
  const vuelos = [];   // {x0, y0, x1, y1, t0, t1}
  const sucesos = [];  // {t, i, que: 'enciende' | 'rompe' | 'gira', dir}
  let chispas = [];
  let t = 0;

  const disparar = i => {
    const c = casillas[i];
    if (c.tipo !== 'r' && encendidas.has(i)) return;
    toques[i] = (toques[i] || 0) + 1;
    if (c.tipo === 'r' && toques[i] > TOQUES_ROTOR) return;
    if (!encendidas.has(i)) sucesos.push({ t, i, que: 'enciende' });
    encendidas.add(i);
    for (const dir of direcciones(c)) {
      const x = i % ancho;
      const y = Math.floor(i / ancho);
      const vuelo = { x0: x, y0: y, x1: x, y1: y, t0: t, t1: t };
      vuelos.push(vuelo);
      chispas.push({ x, y, dir, vuelo });
    }
    if (c.tipo === 'r') {
      c.dir = (c.dir + 1) % 4;
      sucesos.push({ t, i, que: 'gira', dir: c.dir });
    }
  };

  disparar(inicio);
  while (chispas.length) {
    t++;
    const golpes = [];
    const siguen = [];
    for (const s of chispas) {
      s.x += DIR[s.dir][0];
      s.y += DIR[s.dir][1];
      Object.assign(s.vuelo, { x1: s.x, y1: s.y, t1: t });
      if (s.x < 0 || s.y < 0 || s.x >= ancho || s.y >= alto) continue;
      const i = s.y * ancho + s.x;
      if (casillas[i]) golpes.push(i); else siguen.push(s);
    }
    chispas = siguen;
    for (const i of golpes.sort((a, b) => a - b)) {
      if (!casillas[i]) continue;  // la rompió otra chispa en este mismo turno
      if (casillas[i].tipo === '#') {
        casillas[i] = null;
        sucesos.push({ t, i, que: 'rompe' });
      } else disparar(i);
    }
  }
  const total = nivel.casillas.filter(esPieza).length;
  return { gano: encendidas.size === total, encendidas: encendidas.size, total, vuelos, sucesos, turnos: t };
}

export function soluciones(nivel) {
  return nivel.casillas.flatMap((c, i) => (esPieza(c) && encender(nivel, i).gano ? [i] : []));
}

// Primer efecto: hasta dónde llegan las chispas de una pieza, sin contar lo que sigue.
export function primerEfecto(nivel, i) {
  return direcciones(nivel.casillas[i]).map(dir => {
    let x = i % nivel.ancho;
    let y = Math.floor(i / nivel.ancho);
    let choca = null;
    while (choca === null) {
      x += DIR[dir][0];
      y += DIR[dir][1];
      if (x < 0 || y < 0 || x >= nivel.ancho || y >= nivel.alto) break;
      if (nivel.casillas[y * nivel.ancho + x]) choca = y * nivel.ancho + x;
    }
    return { dir, x, y, choca };
  });
}

// Piezas a las que nadie apunta al empezar. Si solo hay una, el nivel se resuelve de un vistazo.
export function sinQuienLesApunte(nivel) {
  const apuntadas = new Set(nivel.casillas.flatMap((c, i) => (esPieza(c) ? primerEfecto(nivel, i).map(e => e.choca) : [])));
  return nivel.casillas.flatMap((c, i) => (esPieza(c) && !apuntadas.has(i) ? [i] : []));
}
