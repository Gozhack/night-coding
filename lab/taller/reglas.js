// Taller: en cada ronda eliges 1 de 3 piezas y la pones en una mesa de 3×3.
// Después la máquina funciona una vez y cada pieza da energía según sus vecinas
// (arriba, abajo y a los lados). Reglas sin dibujo.
import { crearAzar, entero } from '../azar.js';

export const LADO = 3;
export const RONDAS = 8;
export const META = 180;

export const PIEZAS = {
  pila: { nombre: 'PILA', texto: 'Da 4.' },
  semilla: { nombre: 'SEMILLA', texto: 'Da 1 y crece 2 cada ronda.' },
  colmena: { nombre: 'COLMENA', texto: 'Da 3 por cada vecina.' },
  sola: { nombre: 'ERMITAÑA', texto: 'Da 6, pero 2 menos por cada vecina.' },
  gemela: { nombre: 'GEMELA', texto: 'Da 2, y 4 más por cada vecina gemela.' },
  impulso: { nombre: 'IMPULSO', texto: 'Cada vecina da 2 más.' },
  doble: { nombre: 'LUPA', texto: 'Cada vecina da el doble, una sola vez.' },
  vampiro: { nombre: 'VAMPIRO', texto: 'Da 3 por vecina y le quita 1 a cada una.' },
};
export const TIPOS = Object.keys(PIEZAS);

export function vecinas(i) {
  const x = i % LADO;
  const y = Math.floor(i / LADO);
  return [[x, y - 1], [x + 1, y], [x, y + 1], [x - 1, y]]
    .filter(([a, b]) => a >= 0 && b >= 0 && a < LADO && b < LADO).map(([a, b]) => b * LADO + a);
}

// Energía de cada casilla en esta ronda. Orden: lo propio, luego sumas y restas, al final los dobles.
export function producir(mesa, ronda) {
  return mesa.map((p, i) => {
    if (!p) return 0;
    const cerca = vecinas(i).map(v => mesa[v]).filter(Boolean);
    const cuenta = tipo => cerca.filter(v => v.tipo === tipo).length;
    const propio = {
      pila: 4,
      semilla: 1 + 2 * (ronda - p.ronda),
      colmena: 3 * cerca.length,
      sola: Math.max(0, 6 - 2 * cerca.length),
      gemela: 2 + 4 * cuenta('gemela'),
      impulso: 0,
      doble: 0,
      vampiro: 3 * cerca.length,
    }[p.tipo];
    // Impulso y Lupa ayudan a otras: ellas mismas no dan nada, ni con ayuda.
    if (p.tipo === 'impulso' || p.tipo === 'doble') return 0;
    return Math.max(0, propio + 2 * cuenta('impulso') - cuenta('vampiro')) * (cuenta('doble') ? 2 : 1);
  });
}

// Qué pieza afecta a cuál, para dibujar las conexiones.
export function efectos(mesa) {
  const lista = [];
  mesa.forEach((p, de) => {
    for (const a of p ? vecinas(de) : []) {
      const otra = mesa[a];
      if (!otra) continue;
      const recibe = otra.tipo !== 'impulso' && otra.tipo !== 'doble';
      if ((p.tipo === 'impulso' || p.tipo === 'doble') && recibe) lista.push({ de, a, bueno: true });
      if (p.tipo === 'gemela' && otra.tipo === 'gemela') lista.push({ de, a, bueno: true });
      if (p.tipo === 'vampiro' && recibe) lista.push({ de, a, bueno: false });
      if (otra.tipo === 'sola') lista.push({ de, a, bueno: false });
      if (otra.tipo === 'colmena' || otra.tipo === 'vampiro') lista.push({ de, a, bueno: true });
    }
  });
  return lista;
}

// Cuánta energía de esta ronda existe gracias a una pieza: lo que daría de menos la máquina sin ella.
export function aporte(mesa, ronda, i) {
  return suma(producir(mesa, ronda)) - suma(producir(mesa.map((p, j) => (j === i ? null : p)), ronda));
}

export const suma = lista => lista.reduce((a, b) => a + b, 0);

export function nuevaPartida(semilla) {
  const p = { azar: crearAzar(semilla), ronda: 1, mesa: Array(LADO * LADO).fill(null), energia: 0, aportes: Array(LADO * LADO).fill(0), oferta: [], fin: false, gano: false };
  p.oferta = ofrecer(p.azar);
  return p;
}

// Tres piezas distintas. La oferta depende solo de la semilla, no de lo que elijas.
function ofrecer(azar) {
  const bolsa = [...TIPOS];
  return [0, 1, 2].map(() => bolsa.splice(entero(azar, 0, bolsa.length - 1), 1)[0]);
}

export function colocar(p, tipo, casilla) {
  if (p.fin || p.mesa[casilla] || !p.oferta.includes(tipo)) return null;
  p.mesa[casilla] = { tipo, ronda: p.ronda };
  const dan = producir(p.mesa, p.ronda);
  p.energia += suma(dan);
  p.mesa.forEach((c, i) => { if (c) p.aportes[i] += aporte(p.mesa, p.ronda, i); });
  if (p.ronda === RONDAS) {
    p.fin = true;
    p.gano = p.energia >= META;
  } else {
    p.ronda++;
    p.oferta = ofrecer(p.azar);
  }
  return dan;
}
