// Pruebas de las reglas. Uso: node lab/pruebas.mjs
import assert from 'node:assert/strict';
import test from 'node:test';
import * as D from './descenso/reglas.js';
import * as C from './cascada/reglas.js';
import { NIVELES } from './cascada/niveles.js';
import * as T from './taller/reglas.js';
import * as K from './colonia/reglas.js';
import { crearAzar, entero } from './azar.js';

const PARTIDAS = 8000;

function jugar(semilla, sigue) {
  const p = D.nuevaPartida(semilla);
  while (!p.fin) (p.hondo === 0 || sigue(p) ? D.bajar : D.subir)(p);
  return p;
}
const victorias = sigue => {
  let n = 0;
  for (let s = 0; s < PARTIDAS; s++) n += jugar(s, sigue).gano;
  return n / PARTIDAS;
};

test('descenso: la misma semilla da la misma partida', () => {
  const corre = s => {
    const p = D.nuevaPartida(s);
    const salida = [];
    while (!p.fin) salida.push(p.hondo < 4 ? D.bajar(p) : D.subir(p));
    return salida;
  };
  assert.deepEqual(corre(7), corre(7));
  assert.notDeepEqual(corre(7), corre(8));
});

test('descenso: el derrumbe quita lo que llevas, no lo guardado', () => {
  let vistos = 0;
  for (let s = 0; s < 200; s++) {
    const p = D.nuevaPartida(s);
    D.bajar(p); D.bajar(p);
    const guardado = D.subir(p);
    assert.equal(p.guardado, guardado);
    while (p.bajada === 2 && !p.fin) {
      const lleva = p.lleva;
      const r = D.bajar(p);
      if (r.derrumbe) { assert.equal(r.perdidos, lleva); assert.equal(p.guardado, guardado); vistos++; }
    }
    assert.equal(p.lleva, 0);
  }
  assert.ok(vistos > 150);
});

test('descenso: el riesgo que se muestra es el que se sortea', () => {
  const casos = {};
  for (let s = 0; s < 20000; s++) {
    const p = D.nuevaPartida(s);
    while (p.bajada === 1 && !p.fin) {
      const r = Math.round(D.riesgo(p) * 100);
      const c = casos[r] ||= { total: 0, caidas: 0 };
      c.total++;
      if (D.bajar(p).derrumbe) c.caidas++;
    }
  }
  assert.equal(casos[0].caidas, 0);
  for (const [r, c] of Object.entries(casos)) {
    if (c.total > 2000) assert.ok(Math.abs(c.caidas / c.total - r / 100) < 0.03, `${r}%: salió ${c.caidas / c.total}`);
  }
});

test('descenso: hay que decidir; ni siempre seguir ni siempre subir', () => {
  const seguir = victorias(() => true);
  const prudente = victorias(p => p.hondo < 2);
  const sensato = victorias(p => {
    const r = D.riesgo(p);
    return (1 - r) * (4 + p.hondo) * 1.12 > r * p.lleva;
  });
  console.log(`  ganan: siempre seguir ${pct(seguir)}, subir enseguida ${pct(prudente)}, sensato ${pct(sensato)}`);
  assert.ok(seguir < 0.05 && prudente < 0.05);
  assert.ok(sensato > 0.65 && sensato < 0.85);
});

const pct = x => `${Math.round(x * 100)}%`;

// ---------- Cascada ----------

const NIVEL = texto => C.leer(texto);

test('cascada: la chispa avanza, enciende y se detiene en la orilla', () => {
  const r = C.encender(NIVEL('f1 .. f2\n.. .. ..\n.. .. f1'), 0);
  assert.deepEqual([r.encendidas, r.total, r.gano], [3, 3, true]);
  assert.equal(C.encender(NIVEL('f1 .. f2\n.. .. ..\n.. .. f1'), 2).encendidas, 2);
});

test('cascada: la roca detiene la primera chispa y deja pasar la segunda', () => {
  assert.equal(C.encender(NIVEL('f1 #0 f1'), 0).encendidas, 1);
  // La esquina manda una chispa directa a la roca y otra que da la vuelta y llega después.
  const r = C.encender(NIVEL('f1 .. f2\ne0 .. #0\n.. .. f1'), 3);
  assert.equal(r.sucesos.filter(s => s.que === 'rompe').length, 1);
  assert.equal(r.gano, true);
});

test('cascada: el rotor gira con cada toque y la reacción siempre termina', () => {
  const r = C.encender(NIVEL('r1 f3'), 0);  // se disparan una a otra
  assert.equal(r.gano, true);
  assert.ok(r.turnos < 40);
  const giros = r.sucesos.filter(s => s.que === 'gira').map(s => s.dir);
  assert.deepEqual(giros, [2, 3]);
});

test('cascada: cada nivel tiene una sola solución y no se fabrican casi-aciertos', () => {
  assert.equal(NIVELES.length, 12);
  let casis = 0;
  let errores = 0;
  NIVELES.forEach(({ mapa }, n) => {
    const nivel = C.leer(mapa);
    assert.equal(C.soluciones(nivel).length, 1, `nivel ${n + 1}`);
    nivel.casillas.forEach((c, i) => {
      if (!C.esPieza(c)) return;
      const r = C.encender(nivel, i);
      if (!r.gano) { errores++; if (r.encendidas === r.total - 1) casis++; }
    });
    // La dificultad sube poco a poco: basta ver la pieza sola, luego elegir entre varias, y al final engaña.
    const solas = C.sinQuienLesApunte(nivel);
    assert.equal(solas.includes(C.soluciones(nivel)[0]), n < 10, `nivel ${n + 1}`);
    if (n < 10) assert.equal(solas.length, [1, 1, 1, 1, 2, 2, 2, 3, 2, 3][n], `nivel ${n + 1}`);
  });
  console.log(`  errores que quedan a una pieza: ${casis} de ${errores}`);
  assert.ok(casis / errores < 0.35);
});

// ---------- Taller ----------

const mesaDe = texto => texto.trim().split(/\s+/).map(t => (t === '.' ? null : { tipo: t, ronda: 1 }));

test('taller: cada pieza da lo que dice su texto', () => {
  const da = (texto, ronda = 1) => T.producir(mesaDe(texto), ronda);
  assert.deepEqual(da('pila . . . . . . . .')[0], 4);
  assert.deepEqual([1, 2, 5].map(r => da('semilla . . . . . . . .', r)[0]), [1, 3, 9]);
  assert.equal(da('. pila . pila colmena . . . .')[4], 6);
  assert.deepEqual([da('. . . . sola . . . .')[4], da('. pila . . sola . . . .')[4], da('. pila . pila sola pila . pila .')[4]], [6, 4, 0]);
  assert.deepEqual(da('gemela gemela gemela . . . . . .').slice(0, 3), [6, 10, 6]);
  assert.deepEqual(da('impulso pila impulso . . . . . .').slice(0, 3), [0, 8, 0]);
  assert.deepEqual(da('doble pila doble . . . . . .').slice(0, 3), [0, 8, 0]);
  assert.deepEqual(da('vampiro pila . . . . . . .').slice(0, 2), [3, 3]);
  assert.deepEqual(da('impulso . . . pila . . . .')[4], 4);  // en diagonal no cuenta
});

test('taller: las conexiones dibujadas coinciden con lo que de verdad cambia', () => {
  const azar = crearAzar(9);
  for (let n = 0; n < 400; n++) {
    const mesa = Array.from({ length: 9 }, () => (azar() < 0.3 ? null : { tipo: T.TIPOS[entero(azar, 0, 7)], ronda: 1 }));
    const antes = T.producir(mesa, 3);
    const lineas = T.efectos(mesa);
    mesa.forEach((p, de) => {
      if (!p) return;
      const sin = T.producir(mesa.map((q, i) => (i === de ? null : q)), 3);
      mesa.forEach((q, a) => {
        if (q && a !== de && sin[a] !== antes[a]) assert.ok(lineas.some(l => l.de === de && l.a === a), `${p.tipo} cambia a ${q.tipo} sin línea`);
      });
    });
  }
});

test('taller: se nota cuando una Lupa ayuda y cuando se desperdicia', () => {
  assert.equal(T.aporte(mesaDe('doble pila . . . . . . .'), 1, 0), 4);
  assert.equal(T.aporte(mesaDe('. doble doble . . impulso . . .'), 1, 2), 0);  // la de la partida real
  assert.equal(T.aporte(mesaDe('doble sola . . . . . . .'), 1, 0), 2);         // 4 × 2 contra 6
});

// Todas las jugadas, con lo que rendirían de aquí al final si no se pusiera nada más.
function jugadas(p, oferta = p.oferta) {
  return oferta.flatMap(tipo => p.mesa.flatMap((c, casilla) => {
    if (c) return [];
    const mesa = [...p.mesa];
    mesa[casilla] = { tipo, ronda: p.ronda };
    let vale = 0;
    for (let r = p.ronda; r <= T.RONDAS; r++) vale += T.suma(T.producir(mesa, r));
    return [{ tipo, casilla, vale }];
  }));
}
const mejor = lista => lista.reduce((a, b) => (b.vale > a.vale ? b : a));

test('taller: elegir importa y ninguna pieza gana siempre', () => {
  const azar = crearAzar(4);
  const uno = lista => lista[entero(azar, 0, lista.length - 1)];
  const jugadores = {
    'al azar': p => uno(jugadas(p)),
    'compara 4 jugadas': p => mejor([0, 1, 2, 3].map(() => uno(jugadas(p)))),
    'las compara todas': p => mejor(jugadas(p)),
  };
  for (const t of T.TIPOS) jugadores[`siempre ${t}`] = p => mejor(jugadas(p, p.oferta.includes(t) ? [t] : p.oferta));
  const r = {};
  for (const [nombre, elige] of Object.entries(jugadores)) {
    const totales = [];
    let ganadas = 0;
    for (let s = 0; s < 500; s++) {
      const p = T.nuevaPartida(s);
      while (!p.fin) { const j = elige(p); T.colocar(p, j.tipo, j.casilla); }
      totales.push(p.energia);
      ganadas += p.gano;
    }
    totales.sort((a, b) => a - b);
    r[nombre] = { gana: ganadas / 500, media: totales[250] };
    console.log(`  taller, ${nombre}: gana ${pct(r[nombre].gana)}, energía típica ${r[nombre].media}`);
  }
  assert.ok(r['al azar'].gana < 0.25);
  assert.ok(r['compara 4 jugadas'].gana > 0.55 && r['compara 4 jugadas'].gana < 0.85);
  for (const t of T.TIPOS) assert.ok(r[`siempre ${t}`].media < r['las compara todas'].media, t);
});

// ---------- Colonia ----------

test('colonia: cada puesto gasta y da lo que dice, y nada sale de la nada', () => {
  const p = K.nuevaPartida();
  assert.equal(K.tocar(p, 'horno'), 0);
  for (let i = 0; i < 12; i++) K.tocar(p, 'mina');
  assert.equal(K.tocar(p, 'horno'), 1);
  assert.deepEqual([p.mineral, p.metal], [10, 1]);
  assert.equal(K.tocar(p, 'cohete'), 1);
  assert.deepEqual([p.metal, p.piezas], [0, 1]);
  assert.equal(K.construir(p), true);
  assert.deepEqual([p.mineral, p.libres, K.construir(p)], [0, 1, false]);
  assert.equal(K.mandar(p, 'cohete'), true);
  assert.equal(K.mandar(p, 'mina'), false);
  for (let i = 0; i < 50; i++) K.avanzar(p, 0.1);
  assert.equal(p.parado.cohete, true);  // no hay metal: se ve parado
  K.quitar(p, 'cohete');
  K.mandar(p, 'mina');
  for (let i = 0; i < 101; i++) K.avanzar(p, 0.1);
  assert.equal(p.mineral, 10);
});

// Juega solo: da toques donde hace falta y reparte los robots según lo que gasta cada puesto.
function jugarColonia({ toques, cada, quiere, mejora = true }) {
  const p = K.nuevaPartida();
  let porTocar = 0;
  let espera = 0;
  while (!p.fin && p.tiempo < 3600) {
    K.avanzar(p, 0.1);
    const completa = K.totalRobots(p) >= quiere;
    for (porTocar += toques / 10; porTocar >= 1; porTocar--) {
      if (completa && p.metal) K.tocar(p, 'cohete');
      else if (p.mineral >= (quiere ? K.costoRobot(p) + 2 : 2)) K.tocar(p, 'horno');
      else K.tocar(p, 'mina');
    }
    if ((espera += 0.1) < cada) continue;
    espera = 0;
    while (K.totalRobots(p) < quiere && K.construir(p));
    if (mejora) for (const q of K.PUESTOS) if (p.robots[q] > 1) K.mejorar(p, q);
    const n = K.totalRobots(p);
    const pide = [2, n > 3 ? 1 : 0, n >= Math.min(quiere, 8) ? 1 : 0].map((v, i) => v / (p.mejoras[K.PUESTOS[i]] ? 2 : 1));
    const total = pide.reduce((a, b) => a + b);
    const quiero = pide.map(v => Math.floor(n * v / total));
    quiero[0] = n - quiero[1] - quiero[2];
    K.PUESTOS.forEach((q, i) => { while (p.robots[q] > quiero[i]) K.quitar(p, q); });
    K.PUESTOS.forEach((q, i) => { while (p.robots[q] < quiero[i] && K.mandar(p, q)); });
  }
  return p;
}

test('colonia: se termina en unos 5 minutos, y automatizar es lo que lo logra', () => {
  const jugadores = {
    'todo a mano': { toques: 4, cada: 2, quiere: 0 },
    'tranquilo, sin mejoras': { toques: 1, cada: 6, quiere: 8, mejora: false },
    'tranquilo': { toques: 1, cada: 6, quiere: 8 },
    'atento': { toques: 3, cada: 2, quiere: 12 },
  };
  const r = {};
  for (const [nombre, j] of Object.entries(jugadores)) {
    r[nombre] = jugarColonia(j).tiempo / 60;
    console.log(`  colonia, ${nombre}: ${r[nombre].toFixed(1)} min`);
  }
  assert.ok(r['todo a mano'] > 7);
  assert.ok(r['tranquilo, sin mejoras'] < 5.5 && r.tranquilo < r['tranquilo, sin mejoras']);
  assert.ok(r.atento > 2 && r.atento < r.tranquilo);
});
