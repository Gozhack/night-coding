// Escolta: un carguero avanza solo por su ruta y tú lo cuidas sin armas, a empujones.
// Orden de cada turno: 1) das hasta 3 pasos, 2) el carguero avanza, 3) caen todos los
// ataques a la vez, 4) los enemigos se mueven y anuncian el siguiente ataque.
// Todo el azar está en el punto 4: cuando decides, ya está todo a la vista.
import { crearAzar, entero } from '../azar.js';
import { TRAMOS } from './niveles.js';

export const ANCHO = 5;
export const ALTO = 6;
export const PASOS = 3;
export const PASOS_AVERIADA = 2;  // el turno después de que golpean tu nave
export const CARGA = 4;           // cajas del carguero; cada golpe tira una
export const POR_CAJA = 2;       // enemigos caídos que devuelven una caja
const INTENTOS = 60;              // planes que se comparan antes de elegir el siguiente turno
const ALCANCE = 2;                // casillas que se mueve un enemigo entre turnos

export const RUMBOS = [{ dx: 0, dy: -1 }, { dx: 1, dy: 0 }, { dx: 0, dy: 1 }, { dx: -1, dy: 0 }];
const SALTOS = [];  // el mortero cae a 2 o 3 casillas
for (let dx = -3; dx <= 3; dx++) for (let dy = -3; dy <= 3; dy++) {
  const lejos = Math.abs(dx) + Math.abs(dy);
  if (lejos === 2 || lejos === 3) SALTOS.push({ dx, dy });
}
const ATAQUES = { canon: RUMBOS, doble: RUMBOS.slice(0, 2), mortero: SALTOS, erizo: [{ dx: 0, dy: 0 }] };

export const dentro = (x, y) => x >= 0 && y >= 0 && x < ANCHO && y < ALTO;
const es = (a, x, y) => a.x === x && a.y === y;

export function nuevaPartida(semilla) {
  const p = { azar: crearAzar(semilla), tramo: -1, carga: CARGA, turnos: 0, siguienteId: 1, caidos: 0, restos: 0, fin: false, gano: false };
  abrirTramo(p);
  return p;
}

function abrirTramo(p) {
  const t = TRAMOS[++p.tramo];
  p.ruta = t.ruta.map(([x, y]) => ({ x, y }));
  p.avance = 0;
  p.nave = { x: t.nave[0], y: t.nave[1] };
  p.rocas = t.rocas.map(([x, y]) => ({ x, y }));
  p.enemigos = [];
  p.pasos = PASOS;
  p.averiada = false;
  p.previos = [];
  if (t.abre[0].ataque) p.enemigos = t.abre.map(e => ({ ...e, ataque: { ...e.ataque }, id: p.siguienteId++ }));
  else planear(p, t.abre.map(e => e.tipo));
}

export const carguero = p => p.ruta[p.avance];
export const faltan = p => p.ruta.length - 1 - p.avance;

// ---------- Tus pasos ----------

const roca = (p, x, y) => p.rocas.find(r => es(r, x, y));
const enemigo = (p, x, y) => p.enemigos.find(e => es(e, x, y));
const ocupada = (p, x, y) => !dentro(x, y) || es(carguero(p), x, y) || es(p.nave, x, y) || !!roca(p, x, y) || !!enemigo(p, x, y);

// Qué pasaría al dar un paso: 'mover', 'empujar' o null si algo estorba.
export function queHace(p, { dx, dy }) {
  const x = p.nave.x + dx;
  const y = p.nave.y + dy;
  if (p.fin || p.pasos < 1 || !dentro(x, y) || es(carguero(p), x, y)) return null;
  if (!roca(p, x, y) && !enemigo(p, x, y)) return 'mover';
  return ocupada(p, x + dx, y + dy) ? null : 'empujar';
}

function pisar(p, { dx, dy }) {
  const cosa = roca(p, p.nave.x + dx, p.nave.y + dy) || enemigo(p, p.nave.x + dx, p.nave.y + dy);
  if (cosa) { cosa.x += dx; cosa.y += dy; }
  p.nave.x += dx;
  p.nave.y += dy;
  p.pasos--;
  return cosa;
}

export function mover(p, rumbo) {
  const que = queHace(p, rumbo);
  if (!que) return null;
  p.previos.push({ nave: { ...p.nave }, pasos: p.pasos, enemigos: p.enemigos.map(e => ({ ...e })), rocas: p.rocas.map(r => ({ ...r })) });
  pisar(p, rumbo);
  return que;
}

export function deshacer(p) {
  if (p.fin || !p.previos.length) return false;
  Object.assign(p, p.previos.pop());
  return true;
}

// ---------- Ataques ----------

// Casillas a las que apunta un enemigo, en orden. Cada lista es un disparo: pega en lo primero que
// encuentra. Se guardan ya calculadas porque planear un turno las pide miles de veces.
const calculadas = {};
export function trayectorias(e) {
  if (!e.ataque) return [];
  const clave = (((e.ataque.dx + 3) * 7 + e.ataque.dy + 3) * ANCHO + e.x) * ALTO + e.y;
  return (calculadas[e.tipo] ||= [])[clave] ||= trazar(e);
}

function trazar({ tipo, x: ex, y: ey, ataque: { dx, dy } }) {
  if (tipo === 'mortero') return dentro(ex + dx, ey + dy) ? [[{ x: ex + dx, y: ey + dy }]] : [];
  if (tipo === 'erizo') return RUMBOS.map(r => [{ x: ex + r.dx, y: ey + r.dy }]).filter(([c]) => dentro(c.x, c.y));
  const linea = signo => {
    const celdas = [];
    for (let x = ex + dx * signo, y = ey + dy * signo; dentro(x, y); x += dx * signo, y += dy * signo) celdas.push({ x, y });
    return celdas;
  };
  return (tipo === 'doble' ? [linea(1), linea(-1)] : [linea(1)]).filter(l => l.length);
}

// Cómo terminaría el turno si confirmas ahora. No cambia nada: es lo mismo que muestra la variante A.
export function resolver(p) {
  const atras = carguero(p);
  const barco = p.ruta[p.avance + 1];
  // El carguero nunca frena: a tu nave la rodea y cambian de lugar; lo demás lo embiste.
  const nave = es(p.nave, barco.x, barco.y) ? atras : p.nave;
  const embestida = roca(p, barco.x, barco.y) || enemigo(p, barco.x, barco.y) || null;
  const golpes = [];  // {de, a: 'carga' | 'nave' | 'roca' | id de enemigo, x, y}
  for (const e of p.enemigos) {
    if (e === embestida) continue;
    for (const linea of trayectorias(e)) {
      for (const { x, y } of linea) {
        const a = es(barco, x, y) ? 'carga' : es(nave, x, y) ? 'nave' : roca(p, x, y) ? 'roca' : enemigo(p, x, y)?.id;
        if (a === undefined) continue;
        golpes.push({ de: e.id, a, x, y });
        break;
      }
    }
  }
  return {
    barco, posNave: nave, embestida, golpes,
    carga: golpes.filter(g => g.a === 'carga').length + (embestida ? 1 : 0),
    nave: golpes.some(g => g.a === 'nave'),
    caidos: [...new Set(golpes.filter(g => typeof g.a === 'number').map(g => g.a))],
  };
}

// Aplica el turno. Devuelve lo mismo que resolver(), y además si se acabó el tramo.
export function confirmar(p) {
  if (p.fin) return null;
  const r = resolver(p);
  p.avance++;
  p.nave = { ...r.posNave };
  p.turnos++;
  p.carga = Math.max(0, p.carga - r.carga);
  p.caidos += r.caidos.length;
  // Los restos de los enemigos reparan la carga, si todavía queda algo que salvar.
  p.restos += p.carga ? r.caidos.length : 0;
  r.recupera = 0;
  while (p.restos >= POR_CAJA) {
    p.restos -= POR_CAJA;
    if (p.carga < CARGA) { p.carga++; r.recupera++; }
  }
  p.rocas = p.rocas.filter(c => c !== r.embestida && !r.golpes.some(g => g.a === 'roca' && es(c, g.x, g.y)));
  // El erizo se gasta al estallar.
  p.enemigos = p.enemigos.filter(e => e !== r.embestida && !r.caidos.includes(e.id) && e.tipo !== 'erizo');
  p.averiada = r.nave;
  p.pasos = r.nave ? PASOS_AVERIADA : PASOS;
  p.previos = [];
  r.tramoListo = p.carga > 0 && faltan(p) === 0;
  if (!p.carga) p.fin = true;
  else if (r.tramoListo && p.tramo === TRAMOS.length - 1) p.fin = p.gano = true;
  else if (r.tramoListo) abrirTramo(p);
  else {
    const t = TRAMOS[p.tramo];
    planear(p, p.enemigos.length < t.tope ? [t.llegan[entero(p.azar, 0, t.llegan.length - 1)]] : []);
  }
  return r;
}

// ---------- Los enemigos planean ----------

// Recorre todas las formas de usar tus pasos. Llama a ver(p, camino) en cada final posible.
export function recorrer(p, ver, camino = []) {
  ver(p, camino);
  for (const r of RUMBOS) {
    if (!queHace(p, r)) continue;
    const cosa = pisar(p, r);
    recorrer(p, ver, [...camino, r]);
    p.nave.x -= r.dx;
    p.nave.y -= r.dy;
    p.pasos++;
    if (cosa) { cosa.x -= r.dx; cosa.y -= r.dy; }
  }
}

// Qué tan bueno es el turno que le toca a quien juega: de todas las jugadas, cuántas salvan la
// carga y cuántas además tiran a un enemigo.
export function medirTurno(p) {
  let total = 0, buenas = 0, maestras = 0;
  recorrer(p, q => {
    const r = resolver(q);
    total++;
    if (r.carga) return;
    buenas++;
    if (r.caidos.length) maestras++;
  });
  return { total, buenas, maestras };
}

const elegir = (azar, lista) => lista[Math.floor(azar() * lista.length)];

function revolver(azar, lista) {
  const l = [...lista];
  for (let i = l.length - 1; i > 0; i--) {
    const j = Math.floor(azar() * (i + 1));
    [l[i], l[j]] = [l[j], l[i]];
  }
  return l;
}

function proponer(p, nuevos) {
  const q = { ...p, enemigos: [] };
  const barco = carguero(p);
  const objetivo = p.ruta[p.avance + 1];
  // Primero se reserva el lugar de todos; luego cada uno se acomoda en orden al azar.
  const cola = p.enemigos.map(e => ({ ...e }));
  q.enemigos = cola;
  for (const tipo of nuevos) {
    const orilla = [];
    for (let x = 0; x < ANCHO; x++) for (let y = 0; y < ALTO; y++) {
      const borde = x === 0 || y === 0 || x === ANCHO - 1 || y === ALTO - 1;
      if (borde && !ocupada(q, x, y) && !es(objetivo, x, y) && Math.abs(x - barco.x) + Math.abs(y - barco.y) > 1) orilla.push({ x, y });
    }
    if (orilla.length) cola.push({ tipo, ...elegir(p.azar, orilla), ataque: null, nuevo: true });
  }
  for (const e of revolver(p.azar, cola)) {
    const aCarga = [], aNave = [], otras = [];
    for (let x = 0; x < ANCHO; x++) for (let y = 0; y < ALTO; y++) {
      const lejos = Math.abs(x - e.x) + Math.abs(y - e.y);
      if (lejos > ALCANCE || es(objetivo, x, y) || (lejos && ocupada(q, x, y))) continue;
      const antes = { x: e.x, y: e.y };
      e.x = x; e.y = y;
      for (const ataque of ATAQUES[e.tipo]) {
        e.ataque = ataque;
        const metas = trayectorias(e).map(l => l.find(c => es(objetivo, c.x, c.y) || es(q.nave, c.x, c.y) || roca(q, c.x, c.y) || enemigo(q, c.x, c.y)));
        if (!metas.length || metas.some(c => c && enemigo(q, c.x, c.y))) continue;
        const lista = metas.some(c => c && es(objetivo, c.x, c.y)) ? aCarga : metas.some(c => c && es(q.nave, c.x, c.y)) ? aNave : otras;
        lista.push({ x, y, ataque });
      }
      Object.assign(e, antes);
    }
    // Casi siempre van por la carga; a veces, por tu nave.
    const lista = [p.azar() < 0.6 ? aCarga : aNave, aCarga, aNave, otras].find(l => l.length);
    e.ataque = null;
    if (lista) Object.assign(e, elegir(p.azar, lista));
  }
  return cola;
}

// Compara varios planes y se queda con el que deja la decisión más interesante: que no hacer
// nada cueste, que haya salida y que alguna salida use a un enemigo contra otro.
function planear(p, nuevos) {
  const meta = TRAMOS[p.tramo].buenas;
  let mejor = null;
  for (let i = 0; i < INTENTOS; i++) {
    const enemigos = proponer(p, nuevos).map((e, n) => ({ ...e, id: e.id ?? -1 - n }));
    const q = { ...p, enemigos, nave: { ...p.nave }, rocas: p.rocas.map(r => ({ ...r })) };
    const nada = resolver(q);
    const base = (nada.carga ? 0 : 1) + nada.caidos.length * 0.5;
    if (mejor && base >= mejor.costo) continue;
    const m = medirTurno(q);
    const costo = base + Math.abs(m.buenas / m.total - meta) + (m.buenas ? 0 : 3) + (m.maestras ? 0 : 1);
    if (!mejor || costo < mejor.costo) mejor = { costo, enemigos };
    if (mejor.costo < 0.1) break;
  }
  p.enemigos = mejor.enemigos.map(e => ({ ...e, id: e.id < 0 ? p.siguienteId++ : e.id, ataque: e.ataque && { ...e.ataque } }));
}
