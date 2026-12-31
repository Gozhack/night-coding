// Sonda: revela un planeta en niebla y encuentra sus ruinas leyendo el terreno.
// Reglas sin dibujo; el mapa sale completo de la semilla.
//
// Lo que siempre se cumple, y el jugador puede aprender:
//   - un río nace junto a montañas y baja hasta una ruina
//   - una calzada une dos ruinas
//   - cada cráter tiene una ruina en el centro, y su ceniza apunta hacia él
//   - el musgo solo crece pegado al agua
import { crearAzar, entero } from '../azar.js';

export const ANCHO = 9;
export const ALTO = 12;
export const RUINAS = 5;
export const SONDAS = 10;
export const LADOS = [[0, -1], [1, 0], [0, 1], [-1, 0]];  // norte, este, sur, oeste
const ZONA = [[0, 0], ...LADOS];                          // lo que revela una sonda
const SEPARACION = 4;                                     // pasos mínimos entre dos ruinas

// Cada mapa mezcla distinto; siempre suman 5 ruinas.
const MEZCLAS = [
  { crateres: 1, rios: 2, calzadas: 2 },
  { crateres: 2, rios: 1, calzadas: 2 },
  { crateres: 2, rios: 2, calzadas: 1 },
];

export const indice = (x, y) => y * ANCHO + x;
export const dentro = (x, y) => x >= 0 && y >= 0 && x < ANCHO && y < ALTO;
const opuesto = lado => (lado + 2) % 4;
const pasos = (a, b) => Math.abs(a.x - b.x) + Math.abs(a.y - b.y);

// ---------- Mapa ----------

export function crearMapa(semilla) {
  const azar = crearAzar(semilla);
  const mezcla = MEZCLAS[entero(azar, 0, MEZCLAS.length - 1)];
  for (;;) {
    const mapa = intentar(azar, mezcla);
    if (mapa) return mapa;
  }
}

function intentar(azar, mezcla) {
  const celdas = Array.from({ length: ANCHO * ALTO }, () => ({ tipo: 'llano' }));
  const ruinas = [];
  const en = (x, y) => celdas[indice(x, y)];
  const vecinas = (x, y) => LADOS.map(([dx, dy]) => [x + dx, y + dy]).filter(([a, b]) => dentro(a, b));
  const cabeRuina = (x, y) => ruinas.every(r => pasos(r, { x, y }) >= SEPARACION);
  const suelto = ({ tipo }) => tipo === 'llano' || tipo === 'ceniza';
  const ponerRuina = (x, y, por) => {
    celdas[indice(x, y)] = { tipo: 'ruina', por, brazos: [] };
    ruinas.push({ x, y, por });
  };

  for (let n = 0; n < mezcla.crateres; n++) {
    const x = entero(azar, 1, ANCHO - 2);
    const y = entero(azar, 1, ALTO - 2);
    if (ruinas.some(r => Math.max(Math.abs(r.x - x), Math.abs(r.y - y)) < 5)) return null;
    for (let dy = -2; dy <= 2; dy++) {
      for (let dx = -2; dx <= 2; dx++) {
        if (!dentro(x + dx, y + dy)) continue;
        const lejos = Math.max(Math.abs(dx), Math.abs(dy));
        celdas[indice(x + dx, y + dy)] = { tipo: lejos === 2 ? 'ceniza' : 'borde', hacia: [-dx, -dy] };
      }
    }
    ponerRuina(x, y, 'crater');
  }

  // Camino que suele seguir derecho. No toca otros caminos ni ruinas, para que se lea sin confusión.
  const caminar = (x, y, largo, desdeRuina) => {
    const camino = [{ x, y }];
    let lado = entero(azar, 0, 3);
    while (camino.length < largo) {
      const giro = azar();
      if (camino.length > 1) lado = giro < 0.68 ? lado : (lado + (giro < 0.84 ? 1 : 3)) % 4;
      const previa = camino.at(-1);
      const sig = { x: previa.x + LADOS[lado][0], y: previa.y + LADOS[lado][1], lado };
      if (!dentro(sig.x, sig.y)) return null;
      const saleDelCrater = desdeRuina && camino.length === 1 && en(sig.x, sig.y).tipo === 'borde';
      if (!suelto(en(sig.x, sig.y)) && !saleDelCrater) return null;
      const roza = vecinas(sig.x, sig.y).some(([a, b]) => {
        if (a === previa.x && b === previa.y) return false;
        return camino.some(c => c.x === a && c.y === b) || ['rio', 'calzada', 'ruina', 'montana'].includes(en(a, b).tipo);
      });
      if (roza) return null;
      camino.push(sig);
    }
    return camino;
  };
  const intentarCamino = (origen, minimo, maximo, desdeRuina) => {
    for (let n = 0; n < 60; n++) {
      const { x, y } = origen();
      if (!desdeRuina && !suelto(en(x, y))) continue;
      const camino = caminar(x, y, entero(azar, minimo, maximo), desdeRuina);
      if (camino && cabeRuina(camino.at(-1).x, camino.at(-1).y)) return camino;
    }
    return null;
  };

  const rios = [];
  for (let n = 0; n < mezcla.rios; n++) {
    const camino = intentarCamino(() => ({ x: entero(azar, 0, ANCHO - 1), y: entero(azar, 0, ALTO - 1) }), 6, 8, false);
    if (!camino) return null;
    camino.forEach((c, i) => {
      const sig = camino[i + 1];
      if (!sig) return;
      const brazos = i ? [opuesto(c.lado), sig.lado] : [sig.lado];
      celdas[indice(c.x, c.y)] = { tipo: 'rio', brazos, sale: sig.lado, caudal: (i + 1) / camino.length };
    });
    const fin = camino.at(-1);
    ponerRuina(fin.x, fin.y, 'rio');
    en(fin.x, fin.y).brazos.push({ lado: opuesto(fin.lado), tipo: 'rio' });
    for (const [a, b] of vecinas(camino[0].x, camino[0].y)) if (suelto(en(a, b))) celdas[indice(a, b)] = { tipo: 'montana' };
    rios.push(camino);
  }

  for (let n = 0; n < mezcla.calzadas; n++) {
    const camino = intentarCamino(() => ruinas[entero(azar, 0, ruinas.length - 1)], 5, 7, true);
    if (!camino) return null;
    const [inicio, fin] = [camino[0], camino.at(-1)];
    for (let i = 1; i < camino.length - 1; i++) {
      celdas[indice(camino[i].x, camino[i].y)] = { tipo: 'calzada', brazos: [opuesto(camino[i].lado), camino[i + 1].lado] };
    }
    en(inicio.x, inicio.y).brazos.push({ lado: camino[1].lado, tipo: 'calzada' });
    ponerRuina(fin.x, fin.y, 'calzada');
    en(fin.x, fin.y).brazos.push({ lado: opuesto(fin.lado), tipo: 'calzada' });
  }

  for (let y = 0; y < ALTO; y++) {
    for (let x = 0; x < ANCHO; x++) {
      if (en(x, y).tipo === 'llano' && vecinas(x, y).some(([a, b]) => en(a, b).tipo === 'rio')) celdas[indice(x, y)] = { tipo: 'musgo' };
    }
  }
  // La nave empieza viendo un río a tres pasos de su ruina: el primer envío enseña a leer.
  const inicio = rios[0].at(-4);
  return { celdas, ruinas, inicio: { x: inicio.x, y: inicio.y } };
}

// ---------- Partida ----------

export function nuevaPartida(semilla) {
  const { celdas, ruinas, inicio } = crearMapa(semilla);
  const p = { celdas, ruinas, vistas: Array(ANCHO * ALTO).fill(false), sondas: SONDAS, halladas: 0, ultima: inicio, fin: false, gano: false };
  revelar(p, inicio.x, inicio.y);
  return p;
}

export const vista = (p, x, y) => dentro(x, y) && p.vistas[indice(x, y)];
export const zona = (x, y) => ZONA.map(([dx, dy]) => [x + dx, y + dy]).filter(([a, b]) => dentro(a, b));
export const porRevelar = (p, x, y) => zona(x, y).filter(([a, b]) => !vista(p, a, b));

function revelar(p, x, y) {
  const nuevas = porRevelar(p, x, y).map(([a, b]) => ({ x: a, y: b, ...p.celdas[indice(a, b)] }));
  for (const c of nuevas) p.vistas[indice(c.x, c.y)] = true;
  p.halladas += nuevas.filter(c => c.tipo === 'ruina').length;
  return nuevas;
}

// Devuelve las casillas nuevas, o null si ahí no hay nada por descubrir (no gasta sonda).
export function lanzar(p, x, y) {
  if (p.fin || !dentro(x, y) || !porRevelar(p, x, y).length) return null;
  p.sondas--;
  p.ultima = { x, y };
  const nuevas = revelar(p, x, y);
  p.gano = p.halladas === RUINAS;
  p.fin = p.gano || p.sondas === 0;
  return nuevas;
}

// Variante A: hacia qué lado (índice de LADOS) queda la ruina oculta más cercana a la última sonda.
// Solo cuatro rumbos: con ocho bastaba seguir la brújula, sin mirar el terreno, para ganar casi siempre.
export function brujula(p) {
  const ocultas = p.ruinas.filter(r => !vista(p, r.x, r.y));
  if (!ocultas.length) return null;
  const lejos = r => Math.hypot(r.x - p.ultima.x, r.y - p.ultima.y);
  return rumbo(p.ultima, ocultas.reduce((a, b) => (lejos(b) < lejos(a) ? b : a)));
}

export function rumbo(desde, hasta) {
  const [dx, dy] = [hasta.x - desde.x, hasta.y - desde.y];
  if (Math.abs(dx) > Math.abs(dy)) return dx > 0 ? 1 : 3;
  return dy > 0 ? 2 : 0;
}

// Casillas en niebla a las que entra un camino que lleva a una ruina. El río solo cuenta aguas abajo.
export function rastros(p) {
  const salida = [];
  for (let y = 0; y < ALTO; y++) {
    for (let x = 0; x < ANCHO; x++) {
      if (!vista(p, x, y)) continue;
      const c = p.celdas[indice(x, y)];
      const lados = c.tipo === 'rio' ? [c.sale] : c.tipo === 'calzada' ? c.brazos
        : c.tipo === 'ruina' ? c.brazos.filter(b => b.tipo === 'calzada').map(b => b.lado) : [];
      for (const lado of lados) {
        const [a, b] = [x + LADOS[lado][0], y + LADOS[lado][1]];
        if (!vista(p, a, b)) salida.push({ x: a, y: b, lado, tipo: c.tipo === 'rio' ? 'rio' : 'calzada' });
      }
    }
  }
  return salida;
}
