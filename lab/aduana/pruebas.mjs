// Pruebas de Aduana y partidas simuladas. Uso: node lab/aduana/pruebas.mjs
import assert from 'node:assert/strict';
import test from 'node:test';
import * as A from './reglas.js';
import { crearAzar, entero } from '../azar.js';

const PARTIDAS = Number(process.env.PARTIDAS) || 400;
const DESCUIDO = 0.04;
const pct = x => `${Math.round(x * 100)}%`;
const media = lista => lista.reduce((a, b) => a + b, 0) / lista.length;
const uno = (azar, lista) => lista[entero(azar, 0, lista.length - 1)];

// ---------- Jugadores simulados: solo ven lo mismo que una persona ----------

const encaja = (h, vistos) => vistos.every(v => h.pasa[v.id] === v.pasa);
const vistosDe = p => A.puerta(p).probados.map(id => ({ id, pasa: A.pasa(p, id) }));
const sinProbar = p => A.puerta(p).sala.filter(id => A.sePuedeProbar(p, id));

// Prueba al azar, se queda con la primera idea que encaja (primero las de un rasgo)
// y responde en cuanto esa idea acierta dos veces seguidas.
function torpe(p, azar) {
  const orden = A.HIPOTESIS.map(h => ({ h, v: azar() + (h.tipos.includes('uno') ? 0 : 1) }))
    .sort((a, b) => a.v - b.v).map(x => x.h);
  const primera = () => orden.find(h => encaja(h, vistosDe(p)));
  let idea = primera();
  let seguidas = 0;
  while (seguidas < 2 && sinProbar(p).length) {
    const id = uno(azar, sinProbar(p));
    if (A.probar(p, id).pasa === idea.pasa[id]) seguidas++;
    else [idea, seguidas] = [primera(), 0];
  }
  return idea;
}

// Lee el aviso, tiene en mente unas pocas ideas que encajan, prueba a alguno que las separe
// (no calcula cuál es el mejor) y responde cuando equivocarse ya sale más barato que otra prueba.
const atento = enMente => (p, azar) => {
  const { tipo } = A.puerta(p);
  for (;;) {
    let ideas = A.HIPOTESIS.filter(h => h.tipos.includes(tipo) && encaja(h, vistosDe(p)));
    while (ideas.length > enMente) ideas.splice(entero(azar, 0, ideas.length - 1), 1);
    const idea = uno(azar, ideas);
    const dudas = media(ideas.map(h => media(h.pasa.map((x, id) => Number(x !== idea.pasa[id])))));
    const utiles = sinProbar(p).filter(id => ideas.some(h => h.pasa[id] !== ideas[0].pasa[id]));
    if (!utiles.length || dudas * A.EN_GRUPO * A.COSTO_ERROR < 1) return idea;
    A.probar(p, uno(azar, utiles));
  }
};

const moneda = () => null;

// Armar las puertas es lo más lento: todos los jugadores enfrentan las mismas partidas.
const armadas = new Map();
function repartir(semilla) {
  if (!armadas.has(semilla)) armadas.set(semilla, A.nuevaPartida(semilla));
  const p = armadas.get(semilla);
  return { ...p, resultados: [], puertas: p.puertas.map(x => ({ ...x, probados: [...x.muestra] })) };
}

// "descuido": de cada criatura del grupo, la probabilidad de marcarla al revés de lo que se piensa.
function jugar(semilla, jugador, descuido) {
  const p = repartir(semilla);
  const azar = crearAzar(semilla + 1e6);
  while (!p.fin) {
    const idea = jugador(p, azar);
    A.demostrar(p);
    A.responder(p, A.puerta(p).grupo.map(id => (idea ? idea.pasa[id] !== (azar() < descuido) : azar() < 0.5)));
    A.seguir(p);
  }
  return p;
}

function medir(nombre, jugador, descuido = DESCUIDO) {
  const fines = Array.from({ length: PARTIDAS }, (_, s) => jugar(s + 1, jugador, descuido));
  const gana = media(fines.map(p => Number(p.gano)));
  const porPuerta = A.PUERTAS.map((tipo, i) => {
    const r = fines.filter(p => p.resultados[i]).map(p => p.resultados[i]);
    return `${tipo} ${media(r.map(x => x.pruebas)).toFixed(1)}p/${media(r.map(x => x.errores)).toFixed(1)}e`;
  });
  const pruebas = media(fines.map(p => p.resultados.reduce((n, r) => n + r.pruebas, 0)));
  const sobran = media(fines.map(p => p.pilas));
  console.log(`  ${nombre}: gana ${pct(gana)}, ${pruebas.toFixed(1)} pruebas, sobran ${sobran.toFixed(1)} pilas (${porPuerta.join(', ')})`);
  return gana;
}

// ---------- Pruebas ----------

const MUESTRA = Array.from({ length: 60 }, (_, s) => A.nuevaPartida(s + 500));
const PUERTAS = MUESTRA.flatMap(p => p.puertas);

test('la misma semilla da la misma partida', () => {
  const resumen = p => p.puertas.map(({ texto, sala, grupo, muestra }) => ({ texto, sala, grupo, muestra }));
  assert.deepEqual(resumen(A.nuevaPartida(7)), resumen(A.nuevaPartida(7)));
  assert.notDeepEqual(resumen(A.nuevaPartida(7)), resumen(A.nuevaPartida(8)));
});

test('la sala alcanza para descartar todas las demás hipótesis', () => {
  for (const { regla, muestra, sala } of PUERTAS) {
    const vistos = [...muestra, ...sala].map(id => ({ id, pasa: regla.pasa[id] }));
    assert.deepEqual(A.HIPOTESIS.filter(h => encaja(h, vistos)), [regla]);
  }
});

test('la demostración descubre a quien trae una idea equivocada', () => {
  for (const { tipo, regla, grupo, texto } of PUERTAS) {
    for (const h of A.HIPOTESIS) {
      if (h === regla || !A.seExige(tipo, h)) continue;
      const fallas = grupo.filter(id => h.pasa[id] !== regla.pasa[id]).length;
      assert.ok(fallas >= (h.tipos.includes('uno') ? 2 : 1), texto);
    }
    const pasan = grupo.filter(id => regla.pasa[id]).length;
    assert.ok(pasan >= 2 && pasan <= 4, `${texto} ${pasan}`);  // "todos" o "ninguno" no sirve
  }
});

test('no se repiten criaturas y cada grupo de probados cabe en su fila', () => {
  for (const { regla, muestra, sala, grupo } of PUERTAS) {
    assert.equal(new Set([...muestra, ...sala, ...grupo]).size, 2 + A.EN_SALA + A.EN_GRUPO);
    const pasan = [...muestra, ...sala].filter(id => regla.pasa[id]).length;
    assert.ok(pasan <= 8 && 2 + A.EN_SALA - pasan <= 8);
  }
});

test('toda regla posible se puede armar y su frase dice lo que hace', () => {
  for (const tipo of A.PUERTAS) assert.ok(A.REGLAS[tipo].every(h => h.reglas[tipo].startsWith('Pasan') || h.reglas[tipo].startsWith('Los que')));
  const de = (tipo, texto) => A.REGLAS[tipo].find(h => h.reglas[tipo] === texto);
  const cumple = (h, f) => A.TODAS.every((c, id) => h.pasa[id] === f(c));
  assert.ok(cumple(de('uno', 'Pasan los que tienen 2 ojos.'), c => c.ojos === 2));
  assert.ok(cumple(de('compara', 'Pasan los que tienen más ojos que antenas.'), c => c.ojos > c.antenas));
  assert.ok(cumple(de('dos', 'Pasan los que son redondos y además tienen rayas.'), c => c.forma === 0 && c.piel === 1));
  assert.ok(cumple(de('excepcion', 'Pasan los que son redondos, salvo si tienen rayas.'), c => c.forma === 0 && c.piel !== 1));
  assert.ok(cumple(de('excepcion', 'Los que son redondos no pasan, salvo si tienen rayas. El resto pasa.'), c => c.forma !== 0 || c.piel === 1));
});

test('probar cuesta una pila y equivocarse cuesta lo anunciado', () => {
  const p = A.nuevaPartida(3);
  const { sala, grupo, muestra } = A.puerta(p);
  assert.equal(A.probar(p, muestra[0]), null);
  assert.equal(A.probar(p, sala[0]).pasa, A.pasa(p, sala[0]));
  assert.equal(A.probar(p, sala[0]), null);
  assert.equal(p.pilas, A.PILAS - 1);
  assert.equal(A.seguir(p), false);
  A.demostrar(p);
  assert.equal(A.probar(p, sala[1]), null);
  const r = A.responder(p, grupo.map((id, i) => (i ? A.pasa(p, id) : !A.pasa(p, id))));
  assert.equal(r.errores, 1);
  assert.equal(p.pilas, A.PILAS - 1 - A.COSTO_ERROR);
  assert.ok(A.seguir(p) && p.actual === 1 && p.fase === 'probar');
});

test('se pierde solo si las pilas no alcanzan para pagar los errores', () => {
  for (const [pilas, errores, gano] of [[3, 1, true], [2, 1, false], [0, 0, true]]) {
    const p = A.nuevaPartida(4);
    p.actual = 3;
    p.pilas = pilas;
    A.demostrar(p);
    A.responder(p, A.puerta(p).grupo.map((id, i) => (i < errores ? !A.pasa(p, id) : A.pasa(p, id))));
    assert.deepEqual([p.fin, p.gano], [true, gano]);
  }
});

test('gana quien descarta ideas, no quien adivina', () => {
  const buen = medir('atento', atento(4));
  const mal = medir('torpe', torpe);
  const azar = medir('a cara o cruz', moneda);
  medir('atento sin descuidos', atento(4), 0);
  medir('atento muy descuidado', atento(4), 0.1);
  assert.ok(buen > 0.65 && buen < 0.85, `atento ${pct(buen)}`);
  assert.ok(mal < buen - 0.3, `torpe ${pct(mal)}`);
  assert.ok(azar < 0.05);
});
