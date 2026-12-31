// Descenso: bajas por una cueva y en cada sala decides si seguir o subir a guardar.
// Reglas sin dibujo. El riesgo que devuelve riesgo() es exactamente el que se sortea.
import { crearAzar, entero } from '../azar.js';

export const BAJADAS = 5;
export const META = 75;
const RIESGO_POR_GRIETA = 0.05;
const RIESGO_MAXIMO = 0.9;

export function nuevaPartida(semilla) {
  return { azar: crearAzar(semilla), bajada: 1, guardado: 0, lleva: 0, hondo: 0, grietas: 0, fin: false, gano: false };
}

// Probabilidad de derrumbe si bajas una sala más. Subir siempre es seguro.
export function riesgo(p) {
  return p.hondo === 0 ? 0 : Math.min(p.grietas * RIESGO_POR_GRIETA, RIESGO_MAXIMO);
}

// Baja una sala. Devuelve {derrumbe, cristales, grietas, perdidos}.
export function bajar(p) {
  if (p.fin) return null;
  if (p.azar() < riesgo(p)) {
    const perdidos = p.lleva;
    cerrarBajada(p, 0);
    return { derrumbe: true, cristales: 0, grietas: 0, perdidos };
  }
  p.hondo++;
  const geoda = p.azar() < 0.12;  // de vez en cuando, una sala rica
  const cristales = (2 + p.hondo + entero(p.azar, 0, 2)) * (geoda ? 2 : 1);
  const suerte = p.azar();
  const grietas = suerte < 0.25 ? 0 : suerte < 0.75 ? 1 : 2;
  p.lleva += cristales;
  p.grietas += grietas;
  return { derrumbe: false, cristales, grietas, geoda, perdidos: 0 };
}

export function subir(p) {
  if (p.fin || p.hondo === 0) return 0;
  const guardados = p.lleva;
  cerrarBajada(p, guardados);
  return guardados;
}

function cerrarBajada(p, guardados) {
  p.guardado += guardados;
  p.lleva = p.hondo = p.grietas = 0;
  p.gano = p.guardado >= META;
  p.fin = p.gano || p.bajada === BAJADAS;
  if (!p.fin) p.bajada++;
}
