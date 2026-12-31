// Colonia: trabajas a mano, construyes robots que lo hacen por ti y lanzas un cohete.
// Tres puestos en cadena: MINA (mineral) → HORNO (metal) → COHETE (piezas).
// Un toque es un trabajo; un robot hace uno por segundo. Reglas sin dibujo y sin azar.

export const PIEZAS_COHETE = 500;
export const PUESTOS = ['mina', 'horno', 'cohete'];
export const COSTO_MEJORA = 50;       // metal; el puesto rinde el doble. Una por puesto
const MINERAL_POR_METAL = 2;

export function nuevaPartida() {
  return {
    tiempo: 0, mineral: 0, metal: 0, piezas: 0, fin: false,
    libres: 0, robots: { mina: 0, horno: 0, cohete: 0 }, mejoras: { mina: false, horno: false, cohete: false },
    avance: { mina: 0, horno: 0, cohete: 0 }, parado: { mina: false, horno: false, cohete: false },
    aMano: 0, porRobots: 0,
  };
}

export const totalRobots = p => p.libres + p.robots.mina + p.robots.horno + p.robots.cohete;
export const costoRobot = p => Math.round(10 * 1.22 ** totalRobots(p));
export const ritmo = (p, puesto) => p.robots[puesto] * (p.mejoras[puesto] ? 2 : 1);

// Un trabajo en un puesto. Devuelve si había con qué hacerlo.
function trabajar(p, puesto) {
  if (p.fin) return false;
  if (puesto === 'mina') p.mineral++;
  if (puesto === 'horno') {
    if (p.mineral < MINERAL_POR_METAL) return false;
    p.mineral -= MINERAL_POR_METAL;
    p.metal++;
  }
  if (puesto === 'cohete') {
    if (p.metal < 1) return false;
    p.metal--;
    p.piezas++;
    if (p.piezas >= PIEZAS_COHETE) p.fin = true;
  }
  return true;
}

export function tocar(p, puesto) {
  let hechos = 0;
  for (let n = 0; n < (p.mejoras[puesto] ? 2 : 1); n++) hechos += trabajar(p, puesto);
  p.aMano += hechos;
  return hechos;
}

export function avanzar(p, dt) {
  if (p.fin) return;
  p.tiempo += dt;
  for (const puesto of PUESTOS) {
    p.avance[puesto] += ritmo(p, puesto) * dt;
    p.parado[puesto] = false;
    while (p.avance[puesto] >= 1) {
      if (!trabajar(p, puesto)) {
        p.avance[puesto] = 1;  // espera con el trabajo listo, sin acumular de más
        p.parado[puesto] = true;
        break;
      }
      p.avance[puesto]--;
      p.porRobots++;
    }
  }
}

export function construir(p) {
  const costo = costoRobot(p);
  if (p.fin || p.mineral < costo) return false;
  p.mineral -= costo;
  p.libres++;
  return true;
}

export function mandar(p, puesto) {
  if (p.fin || !p.libres) return false;
  p.libres--;
  p.robots[puesto]++;
  return true;
}

export function quitar(p, puesto) {
  if (p.fin || !p.robots[puesto]) return false;
  p.robots[puesto]--;
  p.libres++;
  return true;
}

export function mejorar(p, puesto) {
  if (p.fin || p.mejoras[puesto] || p.metal < COSTO_MEJORA) return false;
  p.metal -= COSTO_MEJORA;
  return p.mejoras[puesto] = true;
}

// Variante A: la meta a la vista. Son sugerencias; ninguna es obligatoria.
export const METAS = [
  { texto: 'Junta mineral', de: 10, va: p => (totalRobots(p) ? 10 : p.mineral) },
  { texto: 'Construye un robot', de: 1, va: totalRobots },
  { texto: 'Manda el robot con +', de: 1, va: p => totalRobots(p) - p.libres },
  { texto: 'Ten 5 robots', de: 5, va: totalRobots },
  { texto: 'Un robot en Metal', de: 1, va: p => p.robots.horno },
  { texto: 'Compra un doble ritmo', de: 1, va: p => PUESTOS.filter(q => p.mejoras[q]).length },
  { texto: 'Un robot en Cohete', de: 1, va: p => p.robots.cohete },
  { texto: 'Ten 10 robots', de: 10, va: totalRobots },
  { texto: 'Termina el cohete', de: PIEZAS_COHETE, va: p => p.piezas },
];
