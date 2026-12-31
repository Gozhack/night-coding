// Órbita: la nave gira sola alrededor de un planeta y un toque la suelta en línea recta.
// Si entra en la zona de otro planeta, ese la atrapa. Reglas sin dibujo y sin azar.
// Todo avanza en pasos de tiempo iguales: no depende de los cuadros por segundo.
import { TRAMOS } from './niveles.js';

export const ANCHO = 360;
export const ALTO = 480;
export const PASO = 1 / 120;          // segundos
export const NAVES = 6;               // para toda la partida, contando la que vuela
export const ZONA = 12;               // la gravedad alcanza un poco más allá de la órbita
export const TOMA_CRISTAL = 14;       // a esta distancia se recoge un cristal
const VEL_ORBITA = 105;               // puntos por segundo: en un planeta chico, cada vuelta dura menos
export const VEL_VUELO = 210;
const ORILLA = 24;                    // cuánto puede salirse de la pantalla antes de perderse
const ESPERA = 72;                    // pasos entre perder una nave y tener la siguiente
const LEJOS = 60;                     // pasos (medio segundo) que revisa corregir()

export const alcance = planeta => planeta.r + ZONA;
export const giroPorPaso = planeta => planeta.giro * VEL_ORBITA / planeta.r * PASO;

// Dónde está un planeta en cierto paso del tramo. Casi todos están quietos.
export function lugar(planeta, paso) {
  const m = planeta.mueve;
  if (!m) return planeta;
  const s = Math.sin((paso * PASO / m.dura + (m.fase || 0)) * 2 * Math.PI);
  return { x: planeta.x + m.x * s, y: planeta.y + m.y * s };
}

export function nuevaPartida() {
  const p = { tramo: 0, naves: NAVES, pasos: 0, saltos: 0, aciertos: 0, cristales: 0, fin: false, gano: false };
  empezarTramo(p, 0);
  return p;
}

export function empezarTramo(p, n) {
  p.tramo = n;
  p.paso = 0;
  p.tomados = TRAMOS[n].cristales.map(() => false);
  p.vuelo = null;
  p.espera = 0;
  p.orbita = { planeta: 0, angulo: Math.PI / 2, radio: TRAMOS[n].planetas[0].r, desde: 0 };
}

export const planetasDe = p => TRAMOS[p.tramo].planetas;

// Posición y dirección de salida si se soltara en este paso.
export function salida(planetas, { planeta, angulo, radio }, paso) {
  const q = planetas[planeta];
  const c = lugar(q, paso);
  return {
    x: c.x + Math.cos(angulo) * radio, y: c.y + Math.sin(angulo) * radio,
    dx: -Math.sin(angulo) * q.giro, dy: Math.cos(angulo) * q.giro,
  };
}

function despegar(planetas, orbita, paso) {
  const { x, y, dx, dy } = salida(planetas, orbita, paso);
  return { x, y, dx, dy, de: orbita.planeta, paso, lleva: [], orbita };
}

// Un instante del vuelo. Lo usan la partida y las simulaciones: no hay dos físicas.
function revisarVuelo(tramo, v, paso, tomados) {
  const avance = (paso - v.paso) * PASO * VEL_VUELO;
  const x = v.x + v.dx * avance;
  const y = v.y + v.dy * avance;
  const { cristales, planetas } = tramo;
  for (let i = 0; i < cristales.length; i++) {
    const cx = cristales[i].x - x;
    const cy = cristales[i].y - y;
    if (cx * cx + cy * cy <= TOMA_CRISTAL ** 2 && !tomados[i] && !v.lleva.includes(i)) v.lleva.push(i);
  }
  for (let i = 0; i < planetas.length; i++) {
    if (i === v.de) continue;
    const c = lugar(planetas[i], paso);
    const cx = c.x - x;
    const cy = c.y - y;
    const zona = alcance(planetas[i]);
    if (cx * cx + cy * cy > zona * zona) continue;
    // Desvío: 0 si iba directo al centro, 1 si apenas rozó la zona.
    const desvio = Math.min(1, Math.abs(cx * v.dy - cy * v.dx) / zona);
    return { que: 'atrapa', planeta: i, desvio, x, y, angulo: Math.atan2(-cy, -cx), radio: Math.sqrt(cx * cx + cy * cy) };
  }
  if (x < -ORILLA || x > ANCHO + ORILLA || y < -ORILLA || y > ALTO + ORILLA) return { que: 'pierde', x, y };
  return null;
}

// Qué pasaría al soltar en cierto momento. grano > 1 revisa más rápido y con menos detalle.
export function volar(tramo, orbita, paso, tomados, grano = 1) {
  const v = despegar(tramo.planetas, orbita, paso);
  for (let t = paso + grano; ; t += grano) {
    const r = revisarVuelo(tramo, v, t, tomados);
    if (!r) continue;
    r.lleva = v.lleva;
    return r;
  }
}

export function soltar(p) {
  if (p.fin || !p.orbita) return false;
  p.vuelo = despegar(planetasDe(p), p.orbita, p.paso);
  p.orbita = null;
  p.saltos++;
  return true;
}

// Después de fallar: cuánto antes o después había que soltar para llegar al planeta más próximo en el tiempo.
// Positivo: soltó tarde. Nulo si a medio segundo no había ninguno.
export function corregir(p, { orbita, paso }) {
  const tramo = TRAMOS[p.tramo];
  const giro = giroPorPaso(tramo.planetas[orbita.planeta]);
  for (let k = 1; k <= LEJOS; k++) {
    for (const s of [-k, k]) {
      const r = volar(tramo, { ...orbita, angulo: orbita.angulo + giro * s }, paso + s, p.tomados, 2);
      if (r.que === 'atrapa') return { tarde: -s * PASO, planeta: r.planeta };
    }
  }
  return null;
}

// Avanza un paso. Devuelve lo que ocurrió, o null.
export function avanzar(p) {
  if (p.fin) return null;
  p.paso++;
  p.pasos++;
  const tramo = TRAMOS[p.tramo];
  if (p.espera) {
    if (--p.espera) return null;
    p.orbita = p.regreso;
    p.orbita.desde = p.paso;
    return { que: 'vuelve' };
  }
  if (p.orbita) {
    const q = tramo.planetas[p.orbita.planeta];
    p.orbita.angulo += giroPorPaso(q);
    p.orbita.radio += (q.r - p.orbita.radio) * 0.08;  // de la zona cae suavemente a la órbita
    return null;
  }
  const v = p.vuelo;
  const r = revisarVuelo(tramo, v, p.paso, p.tomados);
  if (!r) return null;
  p.vuelo = null;
  if (r.que === 'pierde') {
    const ajuste = corregir(p, v);
    p.naves--;
    if (!p.naves) p.fin = true;
    // La siguiente sale del mismo planeta, media vuelta antes de donde se soltó.
    const q = tramo.planetas[v.de];
    p.regreso = { planeta: v.de, angulo: v.orbita.angulo - q.giro * Math.PI, radio: q.r, desde: 0 };
    p.espera = ESPERA;
    return { ...r, de: v.de, ajuste, perdidos: v.lleva };
  }
  // Los cristales cuentan al llegar: cada uno es una nave más.
  for (const i of v.lleva) p.tomados[i] = true;
  p.naves += v.lleva.length;
  p.cristales += v.lleva.length;
  p.aciertos++;
  p.orbita = { planeta: r.planeta, angulo: r.angulo, radio: r.radio, desde: p.paso };
  const suceso = { ...r, de: v.de, lleva: v.lleva };
  if (r.planeta === tramo.planetas.length - 1) {
    suceso.que = 'estacion';
    if (p.tramo === TRAMOS.length - 1) p.fin = p.gano = true;
  }
  return suceso;
}
