// Pruebas de Órbita. Uso: node lab/orbita/pruebas.mjs   (DETALLE=1 muestra las rutas y saltos de cada tramo)
import assert from 'node:assert/strict';
import test from 'node:test';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';
import * as R from './reglas.js';
import { TRAMOS } from './niveles.js';
import { crearAzar } from '../azar.js';

const pct = x => `${Math.round(x * 100)}%`;
// La habilidad son dos errores: el del dedo (milisegundos, siempre igual) y el de puntería (grados), que se
// corrige al repetir desde el mismo planeta porque ya se vio adónde salió. Con la línea (A) se apunta mejor.
// La puntería es una suposición nuestra; el error del dedo solo se mide también, sin ella.
const JUGADORES = {
  'atento con línea (A)': { dedo: 40, punteria: 4 },
  'atento sin línea (B)': { dedo: 40, punteria: 9 },
  'torpe con línea (A)': { dedo: 120, punteria: 4 },
  'torpe sin línea (B)': { dedo: 120, punteria: 9 },
  'solo dedo, 40 ms': { dedo: 40, punteria: 0 },
  'solo dedo, 80 ms': { dedo: 80, punteria: 0 },
  'solo dedo, 120 ms': { dedo: 120, punteria: 0 },
};
const ATENTO = 55;   // error total que supone cada quien al planear la ruta, en milisegundos
const TORPE = 125;
const GRANO = 3;     // el jugador simulado planea cada 3 pasos (25 ms); la partida corre completa
const PARTIDAS = Number(process.env.PARTIDAS) || 150;

// ---------- Jugadores simulados ----------

// Lo que prevé el jugador se guarda para no repetir la cuenta: redondea el ángulo y, si algo se mueve, el momento.
const vistos = new Map();
function prever(tramo, planeta, angulo, paso, tomados, radio) {
  const vuelta = 2 * Math.PI;
  const movil = tramo.planetas.find(q => q.mueve);
  const partes = movil ? 480 : 1440;
  const parte = Math.round(((angulo % vuelta + vuelta) % vuelta) / vuelta * partes) % partes;
  const fase = movil ? Math.round(paso % (movil.mueve.dura / R.PASO) / 9) * 9 : 0;
  const clave = ((((TRAMOS.indexOf(tramo) * 8 + planeta) * 2048 + parte) * 2048 + fase) * 4) + (tomados[0] ? 1 : 0) + (tomados[1] ? 2 : 0);
  let r = vistos.get(clave);
  if (!r) vistos.set(clave, r = R.volar(tramo, { planeta, angulo: parte / partes * vuelta, radio }, fase, tomados, movil ? 6 : 4));
  return r;
}

// Qué pasaría al soltar en cada momento a partir de ahora.
function futuro(tramo, orbita, paso, tomados, largo) {
  const giro = R.giroPorPaso(tramo.planetas[orbita.planeta]);
  const radio = tramo.planetas[orbita.planeta].r;
  const lista = [];
  for (let k = 0; k < largo; k += GRANO) {
    lista.push(prever(tramo, orbita.planeta, orbita.angulo + giro * k, paso + k, tomados, radio));
  }
  return lista;
}

// Momentos seguidos que llevan a lo mismo. Con cristal también vale para quien solo quiere llegar.
function ventanas(lista) {
  const metas = new Map();
  lista.forEach(r => { if (r.que === 'atrapa') for (const c of [-1, ...r.lleva]) metas.set(`${r.planeta},${c}`, [r.planeta, c]); });
  const salida = [];
  for (const [planeta, cristal] of metas.values()) {
    let desde = -1;
    for (let i = 0; i <= lista.length; i++) {
      const r = lista[i];
      const sirve = r && r.que === 'atrapa' && r.planeta === planeta && (cristal < 0 || r.lleva.includes(cristal));
      if (sirve && desde < 0) desde = i;
      if (!sirve && desde >= 0) { salida.push({ planeta, cristal, desde, hasta: i - 1 }); desde = -1; }
    }
  }
  return salida;
}

// Qué tan probable es cada desenlace si apunta al centro de la ventana y se equivoca un poco.
const pesosDe = error => {
  const ancho = Math.ceil(3 * error / 1000 / R.PASO / GRANO);
  const pesos = [];
  for (let d = -ancho; d <= ancho; d++) pesos.push([d, Math.exp(-0.5 * (d * GRANO * R.PASO * 1000 / error) ** 2)]);
  const total = pesos.reduce((s, [, w]) => s + w, 0);
  return pesos.map(([d, w]) => [d, w / total]);
};

// Para cada tramo, naves que espera perder desde cada planeta con el mejor plan posible para su pulso.
// quiere: cuánto valen los cristales para él (1: una nave; 0: ni los mira).
function planear(n, error, quiere) {
  const tramo = TRAMOS[n];
  const meta = tramo.planetas.length - 1;
  const total = 1 << tramo.cristales.length;
  const pesos = pesosDe(error);
  const margen = pesos.length;
  const opciones = [];
  for (let e = 0; e < meta * total; e++) {
    const planeta = e % meta;
    const tomados = tramo.cristales.map((_, i) => Boolean(Math.floor(e / meta) >> i & 1));
    const vuelta = Math.ceil(2 * Math.PI / Math.abs(R.giroPorPaso(tramo.planetas[planeta])));
    const quieto = tramo.planetas.every(q => !q.mueve);
    const lista = futuro(tramo, { planeta, angulo: 0 }, 0, tomados, (quieto ? vuelta : 720) + 2 * margen * GRANO);
    const mejores = new Map();
    for (const v of ventanas(lista)) {
      const centro = Math.round((v.desde + v.hasta) / 2);
      if (centro < margen / 2 || centro + margen / 2 >= lista.length) continue;
      const clave = `${v.planeta},${v.cristal}`;
      if (!mejores.has(clave) || mejores.get(clave).ancho < v.hasta - v.desde) mejores.set(clave, { ...v, ancho: v.hasta - v.desde, centro });
    }
    opciones.push([...mejores.values()].map(v => {
      const casos = new Map();
      for (const [d, w] of pesos) {
        const r = lista[v.centro + d] || { que: 'pierde' };
        const clave = r.que === 'pierde' ? 'pierde' : `${r.planeta},${r.lleva.reduce((s, i) => s | 1 << i, 0)}`;
        casos.set(clave, (casos.get(clave) || 0) + w);
      }
      return { ...v, casos: [...casos] };
    }));
  }
  // cuesta[planeta + meta * cristales tomados]
  const cuesta = new Array(meta * total).fill(5);
  const saldo = new Array(meta * total).fill(0);   // naves de verdad: perdidas menos ganadas
  const saltos = new Array(meta * total).fill(0);
  const plan = [];
  for (let vuelta = 0; vuelta < 80; vuelta++) {
    for (let e = 0; e < cuesta.length; e++) {
      const mascara = Math.floor(e / meta);
      let mejor = Infinity;
      for (const o of opciones[e]) {
        let c = 0.02, real = 0, s = 1;  // a igual riesgo, prefiere menos saltos
        for (const [clave, w] of o.casos) {
          if (clave === 'pierde') { c += w * (1 + cuesta[e]); real += w * (1 + saldo[e]); s += w * saltos[e]; continue; }
          const [a, lleva] = clave.split(',').map(Number);
          const bits = lleva.toString(2).replaceAll('0', '').length;
          const sig = a + meta * (mascara | lleva);
          c += w * ((a === meta ? 0 : cuesta[sig]) - quiere * bits);
          real += w * ((a === meta ? 0 : saldo[sig]) - bits);
          s += w * (a === meta ? 0 : saltos[sig]);
        }
        if (c < mejor) { mejor = c; plan[e] = o; [cuesta[e], saldo[e], saltos[e]] = [c, real, s]; }
      }
    }
  }
  return { plan, opciones, saldo: saldo[0], saltos: saltos[0], elige: (planeta, tomados) => plan[planeta + meta * tomados.reduce((s, t, i) => s | (t ? 1 << i : 0), 0)] };
}

const planes = (error, quiere) => TRAMOS.map((_, n) => planear(n, error, quiere));

// Con solo = n juega nada más ese tramo.
function jugar(semilla, { dedo, punteria }, plan, solo = null, naves = R.NAVES) {
  const azar = crearAzar(semilla);
  const normal = () => Math.sqrt(-2 * Math.log(1 - azar())) * Math.cos(2 * Math.PI * azar());
  const intentos = {};
  const p = R.nuevaPartida();
  p.naves = naves;
  if (solo !== null) R.empezarTramo(p, solo);
  while (!p.fin && p.saltos < 400) {
    const tramo = TRAMOS[p.tramo];
    for (let i = 0; i < 60; i++) R.avanzar(p);         // medio segundo para mirar
    const quiero = plan[p.tramo].elige(p.orbita.planeta, p.tomados);
    const vuelta = Math.ceil(2 * Math.PI / Math.abs(R.giroPorPaso(tramo.planetas[p.orbita.planeta])));
    const lista = futuro(tramo, p.orbita, p.paso, p.tomados, tramo.planetas.some(q => q.mueve) ? 600 : vuelta + 60);
    const anchas = ventanas(lista).filter(v => v.planeta === quiero.planeta && v.cristal === quiero.cristal && v.desde > 2);
    if (!anchas.length) { for (let i = 0; i < 480; i++) R.avanzar(p); continue; }
    const v = anchas.reduce((a, b) => (b.hasta - b.desde > a.hasta - a.desde ? b : a));
    const sitio = `${p.tramo},${p.orbita.planeta}`;
    const veces = intentos[sitio] = (intentos[sitio] || 0) + 1;
    const mira = normal() * punteria / veces * Math.PI / 180 / Math.abs(R.giroPorPaso(tramo.planetas[p.orbita.planeta]));
    const espera = Math.max(1, Math.round((v.desde + v.hasta) / 2 * GRANO + normal() * dedo / 1000 / R.PASO + mira));
    for (let i = 0; i < espera; i++) R.avanzar(p);
    R.soltar(p);
    let r;
    while (!(r = R.avanzar(p)));
    if (p.fin) break;
    if (r.que === 'pierde') while (!p.orbita) R.avanzar(p);
    if (r.que === 'estacion' && solo !== null) { p.gano = true; break; }
    if (r.que === 'estacion') R.empezarTramo(p, p.tramo + 1);
  }
  return p;
}

function medir(error, plan, partidas = PARTIDAS) {
  const r = { gana: 0, segundos: 0, cristales: 0, saltos: 0, tramos: 0 };
  for (let s = 0; s < partidas; s++) {
    const p = jugar(s, error, plan);
    r.gana += p.gano;
    r.segundos += p.pasos * R.PASO;
    r.cristales += p.cristales;
    r.saltos += p.saltos;
    r.tramos += p.tramo + 1;
  }
  for (const k in r) r[k] /= partidas;
  return r;
}

if (process.env.DETALLE && isMainThread) {
  TRAMOS.forEach((t, n) => {
    const planesN = [ATENTO, TORPE].flatMap(e => [0, 1].map(q => planear(n, e, q)));
    console.log(`\nTRAMO ${n + 1}. Naves que cuesta (sin mirar cristales / contándolos): atento ${planesN[0].saldo.toFixed(2)} / ${planesN[1].saldo.toFixed(2)}, torpe ${planesN[2].saldo.toFixed(2)} / ${planesN[3].saldo.toFixed(2)}; saltos ${planesN.map(p => p.saltos.toFixed(1)).join(' ')}`);
    const ruta = p => { const m = t.planetas.length - 1; let e = 0, s = '0'; for (let i = 0; i < 9; i++) { const o = p.plan[e]; if (!o) return s + '?'; s += `>${o.planeta}${o.cristal < 0 ? '' : '*'}`; if (o.planeta === m) break; e = o.planeta + m * (Math.floor(e / m) | (o.cristal < 0 ? 0 : 1 << o.cristal)); } return s; };
    console.log('  rutas: ' + planesN.map(ruta).join('   '));
    planesN[1].opciones.slice(0, t.planetas.length - 1).forEach((os, i) => console.log(`  ${i}: ` + os.map(o => `${o.planeta}${o.cristal < 0 ? '' : '*' + o.cristal}=±${Math.round((o.ancho + 1) * GRANO * R.PASO * 500)}ms`).join('  ')));
  });
}

// ---------- Medidas: cada una corre en su propio hilo ----------

if (!isMainThread) {
  const { quienes, error, quiere, pulso } = workerData;
  const plan = planes(error, quiere);
  const medidas = quienes.map(q => medir(JUGADORES[q], plan));
  // Tramo por tramo: con 10 naves, cuántas veces lo termina.
  const tramos = pulso && TRAMOS.map((_, n) => {
    let si = 0;
    for (let s = 0; s < 50; s++) si += jugar(s, JUGADORES[pulso], plan, n, 10).gano;
    return si / 50;
  });
  parentPort.postMessage({ medidas, tramos });
} else probar();

function aparte(datos) {
  return new Promise((listo, falla) => new Worker(new URL(import.meta.url), { workerData: datos }).on('message', listo).on('error', falla));
}

function probar() {
  const saltarEn = (p, pasos) => { for (let i = 0; i < pasos; i++) R.avanzar(p); R.soltar(p); let r; while (!(r = R.avanzar(p))); return r; };

  test('órbita: los mismos toques dan siempre la misma partida', () => {
    const corre = () => { const p = R.nuevaPartida(); const s = []; for (let n = 0; n < 12 && !p.fin; n++) { while (!p.orbita) R.avanzar(p); s.push(saltarEn(p, 37 + n * 29)); if (s.at(-1).que === 'estacion') R.empezarTramo(p, p.tramo + 1); } return [s, p]; };
    assert.deepEqual(corre(), corre());
  });

  test('órbita: lo previsto coincide con el vuelo real, y la corrección que se muestra es cierta', () => {
    const azar = crearAzar(3);
    let fallos = 0;
    for (let i = 0; i < 600; i++) {
      const p = R.nuevaPartida();
      R.empezarTramo(p, i % TRAMOS.length);
      const espera = 1 + Math.floor(azar() * 700);
      for (let k = 0; k < espera; k++) R.avanzar(p);
      const previsto = R.volar(TRAMOS[p.tramo], p.orbita, p.paso, p.tomados);
      const antes = p.naves;
      R.soltar(p);
      let r;
      while (!(r = R.avanzar(p)));
      assert.equal(r.que === 'pierde', previsto.que === 'pierde');
      assert.deepEqual([r.x, r.y], [previsto.x, previsto.y]);
      assert.equal(p.naves, r.que === 'pierde' ? antes - 1 : antes + r.lleva.length);  // el cristal solo cuenta al llegar
      if (r.que !== 'pierde' || !r.ajuste) continue;
      const otra = espera - Math.round(r.ajuste.tarde / R.PASO);
      if (otra < 1) continue;
      fallos++;
      const q = R.nuevaPartida();
      R.empezarTramo(q, i % TRAMOS.length);
      assert.equal(saltarEn(q, otra).planeta, r.ajuste.planeta, `tramo ${i % TRAMOS.length + 1}, paso ${espera}`);
    }
    assert.ok(fallos > 80);
  });

  test('órbita: al perder una nave, la siguiente sale del mismo planeta sin perder lo ganado', () => {
    const p = R.nuevaPartida();
    p.orbita = { planeta: 1, angulo: Math.PI / 2, radio: 42, desde: 0 };
    let r;
    for (let k = 1; k < 200; k += 5) {
      const q = structuredClone(p);
      r = saltarEn(q, k);
      if (r.que !== 'pierde') continue;
      let pasos = 0;
      while (!q.orbita) { R.avanzar(q); pasos++; }
      assert.equal(q.orbita.planeta, 1);
      assert.ok(pasos * R.PASO < 0.7);
      return;
    }
    assert.fail('ningún toque falló');
  });

  test('órbita: los tramos están bien dibujados', () => {
    TRAMOS.forEach((t, n) => {
      for (let paso = 0; paso < 120 * 42; paso += 12) {
        const c = t.planetas.map(q => R.lugar(q, paso));
        t.planetas.forEach((q, i) => {
          const cabe = c[i].x >= q.r && c[i].x <= R.ANCHO - q.r && c[i].y >= q.r && c[i].y <= R.ALTO - q.r;
          assert.ok(cabe, `tramo ${n + 1}, planeta ${i} se sale`);
          for (let j = 0; j < i; j++) {
            const hueco = Math.hypot(c[i].x - c[j].x, c[i].y - c[j].y) - R.alcance(q) - R.alcance(t.planetas[j]);
            assert.ok(hueco > 0, `tramo ${n + 1}: ${j} y ${i} se enciman`);
          }
        });
      }
    });
  });

  test('órbita: la habilidad decide, los cristales valen la pena y todos los tramos se pueden pasar', async () => {
    const [A, B, TA, TB] = Object.keys(JUGADORES);
    const [busca, pasa, torpes] = await Promise.all([
      aparte({ quienes: [A, B, 'solo dedo, 40 ms', 'solo dedo, 80 ms'], error: ATENTO, quiere: 1, pulso: 'solo dedo, 40 ms' }),
      aparte({ quienes: [A, B], error: ATENTO, quiere: 0 }),
      aparte({ quienes: [TA, TB, 'solo dedo, 120 ms'], error: TORPE, quiere: 1, pulso: 'solo dedo, 120 ms' }),
    ]);
    const mostrar = (nombre, m) => console.log(`  ${nombre}: gana ${pct(m.gana)}, llega al tramo ${m.tramos.toFixed(1)}, ${m.saltos.toFixed(0)} saltos, ${m.cristales.toFixed(1)} cristales, ${Math.round(m.segundos)} s`);
    mostrar(`${A}, busca cristales`, busca.medidas[0]);
    mostrar(`${A}, sin cristales`, pasa.medidas[0]);
    mostrar(`${B}, busca cristales`, busca.medidas[1]);
    mostrar(`${B}, sin cristales`, pasa.medidas[1]);
    mostrar(TA, torpes.medidas[0]);
    mostrar(TB, torpes.medidas[1]);
    mostrar('solo dedo, 40 ms', busca.medidas[2]);
    mostrar('solo dedo, 80 ms', busca.medidas[3]);
    mostrar('solo dedo, 120 ms', torpes.medidas[2]);
    console.log(`  cada tramo con 10 naves, 40 ms: ${busca.tramos.map(pct).join(' ')}`);
    console.log(`  cada tramo con 10 naves, 120 ms: ${torpes.tramos.map(pct).join(' ')}`);
    assert.ok(busca.tramos.every(x => x >= 0.98));
    assert.ok(torpes.tramos.every(x => x >= 0.7));
    const atento = (busca.medidas[1].gana + pasa.medidas[1].gana) / 2;
    assert.ok(atento > 0.58 && atento < 0.85, `atento B: ${atento}`);
    assert.ok(torpes.medidas.every(m => m.gana < 0.2));
    assert.ok(busca.medidas[1].gana > pasa.medidas[1].gana + 0.1);
  });
}
