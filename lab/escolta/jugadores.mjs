// Jugadores simulados para medir la dificultad. Todos eligen caminos de hasta 3 pasos.
import * as R from './reglas.js';
import { crearAzar } from '../azar.js';

const valor = (p, r) => -10 * r.carga + 3 * r.caidos.length - 2.5 * r.nave;

function opciones(p) {
  const lista = [];
  R.recorrer(p, (q, camino) => lista.push({ camino, valor: valor(q, R.resolver(q)) }));
  return lista;
}
const mejorDe = (lista, azar) => {
  const alto = Math.max(...lista.map(o => o.valor));
  const iguales = lista.filter(o => o.valor === alto);
  return iguales[Math.floor(azar() * iguales.length)].camino;
};

const lejos = (a, b) => Math.abs(a.x - b.x) + Math.abs(a.y - b.y);
const alAzar = (lista, azar) => lista[Math.floor(azar() * lista.length)];

// Va paso a paso hacia algo y lo empuja si puede. No mira qué pasará después.
function haciaAlgo(p, buscar, azar) {
  const camino = [];
  const q = { ...p, nave: { ...p.nave }, enemigos: p.enemigos.map(e => ({ ...e })), rocas: p.rocas.map(r => ({ ...r })), previos: [] };
  while (q.pasos) {
    const meta = buscar(q);
    if (!meta) break;
    const antes = lejos(q.nave, meta);
    if (!antes) break;
    const puede = R.RUMBOS.filter(r => R.queHace(q, r));
    const acerca = puede.filter(r => lejos({ x: q.nave.x + r.dx, y: q.nave.y + r.dy }, meta) < antes);
    const r = alAzar(acerca.length ? acerca : puede, azar);
    if (!r) break;
    camino.push(r);
    R.mover(q, r);
  }
  return camino;
}
const amenaza = q => {
  const s = q.ruta[q.avance + 1];
  return q.enemigos.filter(e => R.trayectorias(e).some(l => l.some(c => c.x === s.x && c.y === s.y)))
    .sort((a, b) => lejos(a, q.nave) - lejos(b, q.nave))[0];
};

export const JUGADORES = {
  // Mira cómo quedaría cada jugada posible del turno. No planea turnos futuros.
  calculador: (p, azar) => mejorDe(opciones(p), azar),
  // Mira igual el turno completo, pero se le pasa por alto la mitad de las jugadas, como a una persona.
  atento: (p, azar) => mejorDe(opciones(p).filter((o, i) => !i || azar() < 0.5), azar),
  // Va por el enemigo que apunta a la carga y lo empuja hacia donde caiga.
  torpe: (p, azar) => haciaAlgo(p, amenaza, azar),
  // Trucos fijos: ninguno debería bastar.
  quieto: () => [],
  escudo: (p, azar) => haciaAlgo(p, q => q.ruta[q.avance + 1], azar),
  perseguidor: (p, azar) => haciaAlgo(p, q => [...q.enemigos].sort((a, b) => lejos(a, q.nave) - lejos(b, q.nave))[0], azar),
  azaroso: (p, azar) => alAzar(opciones(p), azar).camino,
};

export function jugar(semilla, nombre, mirar) {
  const p = R.nuevaPartida(semilla);
  const azar = crearAzar(semilla ^ 0x5bd1e995);
  while (!p.fin && p.turnos < 150) {
    const camino = JUGADORES[nombre](p, azar);
    mirar?.(p, camino);
    for (const r of camino) R.mover(p, r);
    R.confirmar(p);
  }
  return p;
}
