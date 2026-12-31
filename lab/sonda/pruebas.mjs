// Pruebas de Sonda. Uso: node lab/sonda/pruebas.mjs
import assert from 'node:assert/strict';
import test from 'node:test';
import * as S from './reglas.js';
import { crearAzar, entero } from '../azar.js';

const MAPAS = 1000;
const PARTIDAS = 1000;
const { ANCHO, ALTO, LADOS } = S;
const pct = n => `${(100 * n).toFixed(1)}%`;
const elegir = (azar, lista) => lista[entero(azar, 0, lista.length - 1)];
const casillas = Array.from({ length: ANCHO * ALTO }, (_, i) => [i % ANCHO, Math.floor(i / ANCHO)]);
const posibles = (p, minimo) => casillas.filter(([x, y]) => S.porRevelar(p, x, y).length >= minimo);

// ---------- Jugadores simulados: solo usan lo que se ve en pantalla ----------

// Torpe: manda casi siempre a lo oscuro; una de cada tres veces toca donde se corta un camino.
function torpe(p, azar) {
  const abiertos = S.rastros(p);
  if (abiertos.length && azar() < 0.33) {
    const { x, y } = elegir(azar, abiertos);
    return [x, y];
  }
  return elegir(azar, posibles(p, Math.max(...casillas.map(([x, y]) => S.porRevelar(p, x, y).length)) >= 4 ? 4 : 1));
}

// Barre: cubre lo más posible sin mirar el terreno.
function barre(p, azar) {
  const mejor = Math.max(...casillas.map(([x, y]) => S.porRevelar(p, x, y).length));
  return elegir(azar, posibles(p, mejor));
}

// Atento: da valor a cada casilla en niebla según las pistas visibles y elige la zona que más junta.
// El azar final imita que nadie calcula perfecto.
const atento = conBrujula => (p, azar) => {
  const valor = casillas.map(([x, y]) => (S.vista(p, x, y) ? 0 : 0.3));
  const sumar = (x, y, v) => { if (S.dentro(x, y) && !S.vista(p, x, y)) valor[S.indice(x, y)] += v; };
  for (const { x, y, lado } of S.rastros(p)) {
    const [dx, dy] = LADOS[lado];
    sumar(x, y, 2);
    sumar(x + dx, y + dy, 1.6);
    sumar(x + 2 * dx, y + 2 * dy, 1);
    sumar(x + dy, y + dx, 0.5);
    sumar(x - dy, y - dx, 0.5);
  }
  for (const [x, y] of casillas) {
    if (!S.vista(p, x, y)) continue;
    const c = p.celdas[S.indice(x, y)];
    if (c.tipo === 'borde') sumar(x + c.hacia[0], y + c.hacia[1], 6);
    if (c.tipo === 'ceniza') {
      const [dx, dy] = c.hacia.map(Math.sign);
      sumar(x + dx, y + dy, 1.2);
      sumar(x + 2 * dx, y + 2 * dy, 1.2);
    }
    const aguaVista = LADOS.some(([dx, dy]) => S.vista(p, x + dx, y + dy) && p.celdas[S.indice(x + dx, y + dy)].tipo === 'rio');
    if (c.tipo === 'musgo' && !aguaVista) for (const [dx, dy] of LADOS) sumar(x + dx, y + dy, 0.9);
    if (c.tipo === 'montana') for (const [dx, dy] of LADOS) sumar(x + dx, y + dy, 0.4);
  }
  if (conBrujula) {
    const lado = S.brujula(p);
    for (const [x, y] of casillas) {
      if (S.rumbo(p.ultima, { x, y }) === lado) sumar(x, y, 2.4 / Math.max(2, Math.hypot(x - p.ultima.x, y - p.ultima.y)));
    }
  }
  let mejor = null;
  for (const [x, y] of posibles(p, 1)) {
    const v = S.zona(x, y).reduce((s, [a, b]) => s + valor[S.indice(a, b)], 0) + azar() * 0.8;
    if (!mejor || v > mejor.v) mejor = { v, x, y };
  }
  return [mejor.x, mejor.y];
};

// Solo brújula: camina tres pasos hacia donde apunta, sin mirar el terreno.
function soloBrujula(p, azar) {
  const [dx, dy] = LADOS[S.brujula(p)];
  for (const n of [3, 2, 1, 4, 5]) {
    const [x, y] = [p.ultima.x + dx * n, p.ultima.y + dy * n];
    if (S.dentro(x, y) && S.porRevelar(p, x, y).length >= (n > 1 ? 3 : 1)) return [x, y];
  }
  return barre(p, azar);
}

function medir(jugador) {
  let ganadas = 0, sondas = 0, halladas = 0;
  for (let s = 0; s < PARTIDAS; s++) {
    const p = S.nuevaPartida(s);
    const azar = crearAzar(s + 1e6);
    while (!p.fin) assert.ok(S.lanzar(p, ...jugador(p, azar)));
    ganadas += p.gano;
    halladas += p.halladas;
    sondas += S.SONDAS - p.sondas;
  }
  return { gana: ganadas / PARTIDAS, sondas: sondas / PARTIDAS, halladas: halladas / PARTIDAS };
}

// ---------- Reglas ----------

test('la misma semilla da el mismo mapa', () => {
  assert.deepEqual(S.crearMapa(7), S.crearMapa(7));
  assert.notDeepEqual(S.crearMapa(7), S.crearMapa(8));
});

test('el terreno nunca miente', () => {
  for (let s = 0; s < MAPAS; s++) {
    const { celdas, ruinas } = S.crearMapa(s);
    const en = (x, y) => (S.dentro(x, y) ? celdas[S.indice(x, y)] : null);
    assert.equal(ruinas.length, S.RUINAS);
    assert.equal(celdas.filter(c => c.tipo === 'ruina').length, S.RUINAS);
    const seguir = (x, y, lado, tipo) => {
      for (let n = 0; n < 20; n++) {
        x += LADOS[lado][0]; y += LADOS[lado][1];
        const c = en(x, y);
        assert.ok(c, `mapa ${s}: el camino sale del planeta`);
        if (c.tipo === 'ruina') return;
        assert.equal(c.tipo, tipo);
        lado = tipo === 'rio' ? c.sale : c.brazos.find(b => b !== (lado + 2) % 4);
      }
      assert.fail(`mapa ${s}: el camino no termina`);
    };
    for (const [x, y] of casillas) {
      const c = en(x, y);
      const junto = tipo => LADOS.some(([dx, dy]) => en(x + dx, y + dy)?.tipo === tipo);
      if (c.tipo === 'rio') seguir(x, y, c.sale, 'rio');
      if (c.tipo === 'calzada') for (const b of c.brazos) seguir(x, y, b, 'calzada');
      if (c.tipo === 'borde' || c.tipo === 'ceniza') assert.equal(en(x + c.hacia[0], y + c.hacia[1]).por, 'crater');
      if (c.tipo === 'musgo') assert.ok(junto('rio'));
      if (c.tipo === 'montana') assert.ok(junto('rio'));
    }
  }
});

test('el inicio muestra el río, no la ruina', () => {
  for (let s = 0; s < MAPAS; s++) {
    const p = S.nuevaPartida(s);
    assert.equal(p.halladas, 0);
    assert.equal(p.sondas, S.SONDAS);
    assert.ok(S.rastros(p).some(r => r.tipo === 'rio'));
  }
});

test('lanzar gasta una sonda, salvo donde ya no hay nada', () => {
  const p = S.nuevaPartida(3);
  const { x, y } = p.ultima;
  assert.equal(S.lanzar(p, x, y), null);
  assert.equal(S.lanzar(p, -1, 0), null);
  assert.equal(p.sondas, S.SONDAS);
  const [a, b] = posibles(p, 5)[0];
  assert.equal(S.lanzar(p, a, b).length, 5);
  assert.equal(p.sondas, S.SONDAS - 1);
});

test('gana al ver la última ruina y pierde al acabarse las sondas', () => {
  const p = S.nuevaPartida(5);
  for (const r of p.ruinas) if (!S.vista(p, r.x, r.y)) S.lanzar(p, r.x, r.y);
  assert.ok(p.fin && p.gano && p.sondas >= S.SONDAS - S.RUINAS);
  assert.equal(S.brujula(p), null);
  assert.equal(S.lanzar(p, 0, 0), null);
  const q = S.nuevaPartida(5);
  const lejos = () => posibles(q, 1).find(([x, y]) => S.porRevelar(q, x, y).every(([a, b]) => q.celdas[S.indice(a, b)].tipo !== 'ruina'));
  while (!q.fin) S.lanzar(q, ...lejos());
  assert.ok(!q.gano && q.sondas === 0);
});

test('la brújula apunta a la ruina oculta más cercana', () => {
  for (let s = 0; s < 300; s++) {
    const p = S.nuevaPartida(s);
    const azar = crearAzar(s);
    while (!p.fin) {
      const { x, y } = p.ultima;
      const cerca = p.ruinas.filter(r => !S.vista(p, r.x, r.y)).map(r => ({ d: Math.hypot(r.x - x, r.y - y), r })).sort((a, b) => a.d - b.d);
      const [dx, dy] = LADOS[S.brujula(p)];
      // Avanzar hacia donde apunta acerca a alguna de las más cercanas, y ningún otro lado acerca más.
      const acerca = (r, [a, b]) => a * (r.x - x) + b * (r.y - y);
      assert.ok(cerca.filter(c => c.d === cerca[0].d).some(({ r }) => acerca(r, [dx, dy]) === Math.max(...LADOS.map(l => acerca(r, l)))));
      S.lanzar(p, ...torpe(p, azar));
    }
  }
});

test('equilibrio: leer el terreno gana; adivinar no', () => {
  const m = { atentoB: medir(atento(false)), atentoA: medir(atento(true)), torpe: medir(torpe), barre: medir(barre), soloBrujula: medir(soloBrujula) };
  for (const [nombre, r] of Object.entries(m)) console.log(`  ${nombre}: gana ${pct(r.gana)}, halla ${r.halladas.toFixed(2)} ruinas, usa ${r.sondas.toFixed(1)} sondas`);
  assert.ok(m.atentoB.gana > 0.65 && m.atentoB.gana < 0.85);
  assert.ok(m.atentoA.gana >= m.atentoB.gana && m.atentoA.gana < 0.95);
  assert.ok(m.torpe.gana < 0.35 && m.barre.gana < 0.2);
  assert.ok(m.soloBrujula.gana < m.atentoB.gana);
});
