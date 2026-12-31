// Pruebas de Escolta. Uso: node lab/escolta/pruebas.mjs
import assert from 'node:assert/strict';
import test from 'node:test';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';
import * as R from './reglas.js';
import { TRAMOS } from './niveles.js';
import { JUGADORES, jugar } from './jugadores.mjs';
import { crearAzar } from '../azar.js';

const [ARRIBA, DERECHA, ABAJO, IZQUIERDA] = R.RUMBOS;

if (!isMainThread) {
  // Cada hilo mide a un jugador sobre muchas partidas.
  const { nombre, desde, cuantas } = workerData;
  const s = { ganadas: 0, turnos: 0, caidos: 0, conBuena: 0, conMaestra: 0, vistos: 0, caminos: {} };
  for (let n = desde; n < desde + cuantas; n++) {
    const p = jugar(n, nombre, (q, camino) => {
      if (nombre !== 'calculador') return;
      const m = R.medirTurno(q);
      s.vistos++;
      s.conBuena += m.buenas > 0;
      s.conMaestra += m.maestras > 0;
      const c = camino.map(r => R.RUMBOS.indexOf(r)).join('');
      s.caminos[c] = (s.caminos[c] || 0) + 1;
    });
    s.ganadas += p.gano;
    s.turnos += p.turnos;
    s.caidos += p.caidos;
  }
  parentPort.postMessage(s);
} else {
  const medir = (nombre, cuantas, desde = 1) => new Promise((listo, falla) => {
    const hilo = new Worker(new URL(import.meta.url), { workerData: { nombre, desde, cuantas } });
    hilo.once('message', s => listo({ nombre, cuantas, ...s, gana: s.ganadas / cuantas }));
    hilo.once('error', falla);
  });

  // Un tablero a mano, para probar una regla a la vez.
  const armar = cambios => ({
    ...R.nuevaPartida(1), ruta: [[2, 5], [2, 4], [2, 3], [2, 2]].map(([x, y]) => ({ x, y })), nave: { x: 0, y: 5 }, rocas: [], enemigos: [], ...cambios,
  });
  const canon = (id, x, y, ataque) => ({ id, tipo: 'canon', x, y, ataque });

  test('la misma semilla da la misma partida', () => {
    const corre = s => JSON.stringify(jugar(s, 'torpe'));
    assert.equal(corre(7), corre(7));
    assert.notEqual(corre(7), corre(8));
  });

  test('el primer turno enseña: un empujón salva la carga y tira a un enemigo', () => {
    const p = R.nuevaPartida(1);
    assert.equal(R.resolver(p).carga, 1);
    assert.equal(R.mover(p, ARRIBA), 'empujar');
    const r = R.confirmar(p);
    assert.equal(r.carga, 0);
    assert.equal(r.caidos.length, 1);
  });

  test('al empujar a un enemigo, su ataque se va con él', () => {
    const p = armar({ enemigos: [canon(1, 0, 4, DERECHA)] });
    const antes = R.trayectorias(p.enemigos[0])[0][0];
    R.mover(p, ARRIBA);
    assert.deepEqual(R.trayectorias(p.enemigos[0])[0][0], { x: antes.x, y: antes.y - 1 });
  });

  test('no se empuja contra otra cosa, contra el borde ni al carguero', () => {
    const p = armar({ nave: { x: 1, y: 4 }, enemigos: [canon(1, 1, 3, ARRIBA), canon(2, 1, 2, ARRIBA), canon(3, 0, 4, ARRIBA)] });
    assert.equal(R.queHace(p, ARRIBA), null);
    assert.equal(R.queHace(p, IZQUIERDA), null);
    p.nave = { x: 1, y: 5 };
    assert.equal(R.queHace(p, DERECHA), null);
    assert.equal(R.queHace(p, ABAJO), null);
    assert.equal(R.queHace(p, ARRIBA), 'mover');
  });

  test('deshacer devuelve el turno exactamente a como estaba', () => {
    const p = R.nuevaPartida(3);
    const antes = JSON.stringify(p);
    R.mover(p, ARRIBA); R.mover(p, DERECHA); R.mover(p, ARRIBA);
    while (R.deshacer(p));
    assert.equal(JSON.stringify(p), antes);
    R.confirmar(p);
    assert.equal(R.deshacer(p), false);
  });

  test('el carguero rodea tu nave, y embiste lo demás a cambio de una caja', () => {
    const p = armar({ nave: { x: 2, y: 4 } });
    const r = R.resolver(p);
    assert.deepEqual([r.barco, r.posNave, r.carga], [{ x: 2, y: 4 }, { x: 2, y: 5 }, 0]);
    const q = armar({ rocas: [{ x: 2, y: 4 }] });
    assert.equal(R.confirmar(q).carga, 1);
    assert.equal(q.rocas.length, 0);
    assert.deepEqual(R.carguero(q), { x: 2, y: 4 });
  });

  test('el mortero salta, el cañón no; el erizo se gasta y el doble pega a ambos lados', () => {
    const roca = { x: 1, y: 4 };
    const c = armar({ rocas: [{ ...roca }], enemigos: [canon(1, 0, 4, DERECHA)] });
    assert.deepEqual(R.resolver(c).golpes.map(g => g.a), ['roca']);
    const m = armar({ rocas: [{ ...roca }], enemigos: [{ id: 1, tipo: 'mortero', x: 0, y: 4, ataque: { dx: 2, dy: 0 } }] });
    assert.deepEqual(R.resolver(m).golpes.map(g => g.a), ['carga']);
    const e = armar({ enemigos: [{ id: 9, tipo: 'erizo', x: 4, y: 1, ataque: { dx: 0, dy: 0 } }, canon(8, 4, 2, DERECHA)] });
    assert.deepEqual(R.resolver(e).caidos, [8]);
    R.confirmar(e);
    assert.ok(!e.enemigos.some(x => x.id === 9));
    const d = armar({ enemigos: [{ id: 1, tipo: 'doble', x: 3, y: 4, ataque: DERECHA }, canon(2, 4, 4, ARRIBA)] });
    assert.deepEqual(R.resolver(d).golpes.map(g => g.a).sort(), [2, 'carga']);
  });

  test('lo anunciado es lo que pasa: el azar nunca cambia el turno ya decidido', () => {
    for (let s = 1; s <= 20; s++) {
      const azar = crearAzar(s);
      const p = R.nuevaPartida(s);
      while (!p.fin) {
        for (const r of JUGADORES.azaroso(p, azar)) R.mover(p, r);
        const visto = R.resolver(p);
        const carga = p.carga;
        p.azar = crearAzar(Math.floor(azar() * 1e9));
        const r = R.confirmar(p);
        assert.deepEqual([r.barco, r.golpes, r.carga], [visto.barco, visto.golpes, visto.carga]);
        assert.equal(p.carga, Math.max(0, carga - visto.carga) + r.recupera);
      }
    }
  });

  test('el tablero siempre es válido: nada encimado, fuera ni sobre la siguiente casilla', () => {
    for (let s = 1; s <= 30; s++) jugar(s, 'torpe', p => {
      const cosas = [R.carguero(p), p.nave, ...p.rocas, ...p.enemigos];
      assert.equal(new Set(cosas.map(c => `${c.x},${c.y}`)).size, cosas.length);
      assert.ok(cosas.every(c => R.dentro(c.x, c.y)));
      const s2 = p.ruta[p.avance + 1];
      assert.ok(!p.enemigos.some(e => e.x === s2.x && e.y === s2.y));
    });
    for (const t of TRAMOS) for (let i = 1; i < t.ruta.length; i++) {
      assert.equal(Math.abs(t.ruta[i][0] - t.ruta[i - 1][0]) + Math.abs(t.ruta[i][1] - t.ruta[i - 1][1]), 1);
    }
  });

  test('equilibrio: calcular ayuda mucho, no hay truco fijo y casi siempre hay salida', async () => {
    const [atento, atento2, torpe, calculador, ...trucos] = await Promise.all([
      medir('atento', 45), medir('atento', 45, 1001), medir('torpe', 60), medir('calculador', 36),
      ...['quieto', 'escudo', 'perseguidor', 'azaroso'].map(n => medir(n, 20)),
    ]);
    const gana = (atento.ganadas + atento2.ganadas) / 90;
    const pct = n => `${Math.round(n * 100)}%`;
    console.log(`# atento ${pct(gana)} · torpe ${pct(torpe.gana)} · calculador ${pct(calculador.gana)} · ${trucos.map(t => `${t.nombre} ${pct(t.gana)}`).join(' · ')}`);
    console.log(`# turnos con salida ${pct(calculador.conBuena / calculador.vistos)}, con salida que tira a un enemigo ${pct(calculador.conMaestra / calculador.vistos)}`);
    assert.ok(gana > 0.62 && gana < 0.9, `atento ${gana}`);
    assert.ok(torpe.gana < gana - 0.2, `torpe ${torpe.gana}`);
    for (const t of trucos) assert.ok(t.gana < 0.15, `${t.nombre} ${t.gana}`);
    assert.ok(calculador.conBuena / calculador.vistos > 0.92);
    assert.ok(calculador.conMaestra / calculador.vistos > 0.55);
    const masUsado = Math.max(...Object.values(calculador.caminos)) / calculador.vistos;
    console.log(`# jugada más repetida: ${pct(masUsado)} de los turnos, entre ${Object.keys(calculador.caminos).length} distintas`);
    assert.ok(masUsado < 0.2);
  });
}
