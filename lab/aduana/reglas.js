// Aduana: una puerta deja pasar a unos extraterrestres y a otros no. Hay que descubrir por qué.
// Probar cuesta una pila; equivocarse al demostrarlo cuesta varias. Reglas sin dibujo; el azar, con semilla.
import { crearAzar, entero } from '../azar.js';

export const PILAS = 21;
export const COSTO_ERROR = 3;
export const EN_SALA = 12;            // candidatos para probar en cada puerta
export const EN_GRUPO = 6;            // desconocidos que hay que clasificar al demostrar
const MAX_IGUALES = 7;                // de la sala, cuántos pueden pasar o no pasar como mucho
export const PUERTAS = ['uno', 'compara', 'dos', 'excepcion'];
// Reglas falsas que a simple vista parecen tan probables como la buena. Al comparar solo cabe una.
const SENUELOS = { uno: 2, compara: 1, dos: 2, excepcion: 2 };
export const AVISOS = {
  uno: 'LA REGLA MIRA UN SOLO RASGO',
  compara: 'COMPARA DOS CANTIDADES',
  dos: 'HACEN FALTA DOS RASGOS',
  excepcion: 'UNA REGLA CON UNA EXCEPCIÓN',
};

// ---------- Criaturas ----------

export const FORMAS = ['redondo', 'cuadrado', 'triangular'];
export const PIELES = ['liso', 'de rayas', 'de puntos'];  // cada piel tiene además su color

// Todas las combinaciones posibles. A cada criatura se la nombra por su lugar en esta lista.
export const TODAS = [];
for (let forma = 0; forma < 3; forma++) {
  for (let piel = 0; piel < 3; piel++) {
    for (let ojos = 1; ojos <= 3; ojos++) {
      for (let antenas = 0; antenas <= 3; antenas++) TODAS.push({ forma, piel, ojos, antenas });
    }
  }
}

const cuantas = (n, cosa) => `${n} ${cosa}${n === 1 ? '' : 's'}`;
export function describir(id) {
  const c = TODAS[id];
  const antenas = c.antenas ? cuantas(c.antenas, 'antena') : 'sin antenas';
  return `${FORMAS[c.forma]}, ${PIELES[c.piel]}, ${cuantas(c.ojos, 'ojo')}, ${antenas}`;
}

// ---------- Hipótesis: todo lo que alguien razonable podría sospechar ----------

// Un rasgo. "simple" son los que se usan para armar reglas; los demás solo sirven de sospecha.
const RASGOS = [];
const rasgo = (de, texto, simple, cumple) => RASGOS.push({ de, texto, simple, cumple });
[['son redondos', 'no son redondos'], ['son cuadrados', 'no son cuadrados'], ['son triangulares', 'no son triangulares']]
  .forEach(([si, no], n) => {
    rasgo('forma', si, true, c => c.forma === n);
    rasgo('forma', no, false, c => c.forma !== n);
  });
[['son lisos', 'no son lisos'], ['tienen rayas', 'no tienen rayas'], ['tienen puntos', 'no tienen puntos']]
  .forEach(([si, no], n) => {
    rasgo('piel', si, true, c => c.piel === n);
    rasgo('piel', no, false, c => c.piel !== n);
  });
for (let n = 1; n <= 3; n++) rasgo('ojos', `tienen ${cuantas(n, 'ojo')}`, true, c => c.ojos === n);
rasgo('ojos', 'tienen 2 ojos o más', false, c => c.ojos >= 2);
rasgo('ojos', 'tienen 1 o 2 ojos', false, c => c.ojos <= 2);
rasgo('ojos', 'tienen 1 o 3 ojos', false, c => c.ojos !== 2);
rasgo('antenas', 'no tienen antenas', true, c => c.antenas === 0);
rasgo('antenas', 'tienen antenas', true, c => c.antenas > 0);
for (let n = 1; n <= 3; n++) {
  rasgo('antenas', `tienen ${cuantas(n, 'antena')}`, false, c => c.antenas === n);
  rasgo('antenas', `no tienen ${cuantas(n, 'antena')}`, false, c => c.antenas !== n);
}
rasgo('antenas', 'tienen 2 antenas o más', false, c => c.antenas >= 2);
rasgo('antenas', 'tienen 1 antena o ninguna', false, c => c.antenas <= 1);

export const HIPOTESIS = [];
const porAlcance = new Map();
// Dos frases que dejan pasar a los mismos son la misma hipótesis; "tipos" dice en qué puertas encaja.
function sospecha(tipo, texto, cumple, regla = false) {
  const pasa = TODAS.map(c => Boolean(cumple(c)));
  const clave = pasa.map(Number).join('');
  if (!clave.includes('0') || !clave.includes('1')) return;
  let h = porAlcance.get(clave);
  if (!h) {
    h = { n: HIPOTESIS.length, pasa, tipos: [], reglas: {} };
    porAlcance.set(clave, h);
    HIPOTESIS.push(h);
  }
  if (!h.tipos.includes(tipo)) h.tipos.push(tipo);
  if (regla) h.reglas[tipo] ||= texto;
}

for (const r of RASGOS) sospecha('uno', `Pasan los que ${r.texto}.`, r.cumple, r.simple);
sospecha('compara', 'Pasan los que tienen más ojos que antenas.', c => c.ojos > c.antenas, true);
sospecha('compara', 'Pasan los que tienen menos ojos que antenas.', c => c.ojos < c.antenas, true);
sospecha('compara', 'Pasan los que tienen tantos ojos como antenas.', c => c.ojos === c.antenas, true);
sospecha('compara', 'Pasan todos, menos los que tienen tantos ojos como antenas.', c => c.ojos !== c.antenas, true);
sospecha('compara', 'Pasan todos, menos los que tienen más antenas que ojos.', c => c.ojos >= c.antenas, true);
sospecha('compara', 'Pasan todos, menos los que tienen más ojos que antenas.', c => c.ojos <= c.antenas, true);
RASGOS.forEach((a, i) => RASGOS.forEach((b, j) => {
  if (a.de === b.de) return;
  const simples = a.simple && b.simple;
  if (i < j) sospecha('dos', `Pasan los que ${a.texto} y además ${b.texto}.`, c => a.cumple(c) && b.cumple(c), simples);
  sospecha('excepcion', `Pasan los que ${a.texto}, salvo si ${b.texto}.`, c => a.cumple(c) && !b.cumple(c), simples);
  sospecha('excepcion', `Los que ${a.texto} no pasan, salvo si ${b.texto}. El resto pasa.`, c => !a.cumple(c) || b.cumple(c), simples);
}));

// Reglas que pueden tocar en cada puerta: ni tan raras que casi nadie pase ni al revés.
const parte = h => h.pasa.filter(Boolean).length / TODAS.length;
export const REGLAS = Object.fromEntries(PUERTAS.map(tipo =>
  [tipo, HIPOTESIS.filter(h => h.reglas[tipo] && parte(h) > 0.1 && parte(h) < 0.9)]));
// "Pasan los A, salvo B" y "pasan los A y además C" pueden ser lo mismo: esas solo van como "dos".
REGLAS.excepcion = REGLAS.excepcion.filter(h => !h.reglas.dos);

// ---------- Armar una puerta ----------

function sacar(azar, lista) {
  return lista.splice(entero(azar, 0, lista.length - 1), 1)[0];
}

function mezclar(azar, lista) {
  const resto = [...lista];
  return lista.map(() => sacar(azar, resto));
}

// Elige criaturas que, juntas, contradigan a todas las sospechas falsas las veces pedidas.
// Devuelve null si no lo logró. "faltan" son las veces que falta contradecir a cada una.
function reunir(azar, regla, libres, cuantos, maximo, faltan) {
  const elegidas = [];
  const van = { true: 0, false: 0 };
  while (elegidas.length < cuantos) {
    const opciones = mezclar(azar, libres).filter(c => van[regla.pasa[c]] < maximo).slice(0, 30);
    let mejor = null;
    let puntos = -1;
    for (const c of opciones) {
      let p = 0;
      for (const f of faltan) if (f.h.pasa[c] !== regla.pasa[c]) p++;
      if (p > puntos) [mejor, puntos] = [c, p];
    }
    if (mejor === null) return null;
    elegidas.push(mejor);
    libres.splice(libres.indexOf(mejor), 1);
    van[regla.pasa[mejor]]++;
    for (const f of faltan) if (f.h.pasa[mejor] !== regla.pasa[mejor]) f.veces--;
    faltan = faltan.filter(f => f.veces > 0);
  }
  return faltan.length ? null : mezclar(azar, elegidas);
}

// Toda sospecha falsa falla al menos una vez en la demostración; las de un solo rasgo, dos.
// En la primera puerta seis no alcanzan para tanto: ahí se exige contra las de un rasgo y las
// comparaciones, porque el aviso ya dice que la regla mira un solo rasgo.
export const seExige = (tipo, h) => tipo !== 'uno' || h.tipos.includes('uno') || h.tipos.includes('compara');

// Cuánto más seguido aparece en la sala lo que pide una regla que entre todas las criaturas.
const exceso = (h, sala) => sala.filter(c => h.pasa[c]).length / sala.length - parte(h);

export function armarPuerta(azar, tipo) {
  const regla = REGLAS[tipo][entero(azar, 0, REGLAS[tipo].length - 1)];
  const rivales = HIPOTESIS.filter(h => h !== regla);
  for (let intento = 0; intento < 3000; intento++) {
    const libres = TODAS.map((_, id) => id);
    const muestra = [true, false].map(pasa => {
      const id = sacar(azar, libres.filter(c => regla.pasa[c] === pasa));
      libres.splice(libres.indexOf(id), 1);
      return id;
    });
    const vivas = rivales.filter(h => muestra.every(c => h.pasa[c] === regla.pasa[c]));
    const parecidas = REGLAS[tipo].filter(h => h !== regla && vivas.includes(h));
    if (parecidas.length < SENUELOS[tipo]) continue;
    const sala = reunir(azar, regla, libres, EN_SALA, MAX_IGUALES, vivas.map(h => ({ h, veces: 1 })));
    // Que no se adivine sin probar, viendo qué rasgo se repite más: otras reglas se notan igual o más.
    if (!sala || parecidas.filter(h => exceso(h, sala) >= exceso(regla, sala)).length < SENUELOS[tipo]) continue;
    const grupo = reunir(azar, regla, libres, EN_GRUPO, 4, rivales.filter(h => seExige(tipo, h))
      .map(h => ({ h, veces: h.tipos.includes('uno') ? 2 : 1 })));
    if (grupo) return { tipo, regla, texto: regla.reglas[tipo], muestra, sala, grupo, probados: [...muestra] };
  }
  throw new Error(`No se pudo armar la puerta: ${regla.reglas[tipo]}`);
}

// ---------- Partida ----------

export function nuevaPartida(semilla) {
  const azar = crearAzar(semilla);
  return {
    puertas: PUERTAS.map(tipo => armarPuerta(azar, tipo)),
    actual: 0, pilas: PILAS, fase: 'probar', resultados: [], fin: false, gano: false,
  };
}

export const puerta = p => p.puertas[p.actual];
export const pasa = (p, id) => puerta(p).regla.pasa[id];
export const erroresQueAguanta = p => Math.floor(p.pilas / COSTO_ERROR);
export const sePuedeProbar = (p, id) =>
  p.fase === 'probar' && p.pilas > 0 && puerta(p).sala.includes(id) && !puerta(p).probados.includes(id);

export function probar(p, id) {
  if (!sePuedeProbar(p, id)) return null;
  p.pilas--;
  puerta(p).probados.push(id);
  return { pasa: pasa(p, id) };
}

export function demostrar(p) {
  if (p.fase !== 'probar') return false;
  p.fase = 'demostrar';
  return true;
}

// respuestas: un sí o no por cada criatura del grupo, en su orden.
export function responder(p, respuestas) {
  if (p.fase !== 'demostrar' || respuestas.length !== EN_GRUPO) return null;
  const { grupo, probados, muestra, texto } = puerta(p);
  const aciertos = grupo.map((id, i) => pasa(p, id) === respuestas[i]);
  const errores = aciertos.filter(a => !a).length;
  const costo = errores * COSTO_ERROR;
  const alcanza = p.pilas >= costo;
  p.pilas = Math.max(0, p.pilas - costo);
  p.fase = 'explicar';
  p.resultados.push({ texto, pruebas: probados.length - muestra.length, errores, costo });
  if (!alcanza) p.fin = true;
  else if (p.actual === p.puertas.length - 1) p.fin = p.gano = true;
  return { aciertos, errores, costo, alcanza };
}

export function seguir(p) {
  if (p.fase !== 'explicar' || p.fin) return false;
  p.actual++;
  p.fase = 'probar';
  return true;
}
