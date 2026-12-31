import * as R from './reglas.js';
import { TRAMOS } from './niveles.js';
import { variante, empezarRegistro, anotar, cerrarRegistro, preguntar, tono } from '../comun.js';

const $ = id => document.getElementById(id);
const lienzo = $('espacio');
const g = lienzo.getContext('2d');
const VE_LINEA = variante() === 'A';  // lo único que cambia entre A y B
const LINEA = 60;                     // largo de la línea de salida
const PAUSA = 1100;                   // milisegundos al completar un tramo
const { ANCHO, ALTO } = R;

let p = R.nuevaPartida();
let jugando = false;
let reloj = performance.now();  // hasta qué momento llega ya la simulación
let pausa = 0;                  // milisegundos que faltan para el siguiente tramo
let salto = null;               // el último toque, para el registro
let linea = null;               // de dónde y hacia dónde salió
let perdidasTramo = 0;
let marca = null;               // por dónde se fue la última nave perdida
let anterior = null;            // la partida pasada, para comparar
let aviso = { texto: '', clase: '', hasta: 0 };
let chispas = [];               // {x, y, vx, vy, color, vida}
let flotantes = [];             // {x, y, texto, color, vida}
let ondas = [];                 // {planeta, color, vida, fuerza}
let estela = [];

// ---------- Partida ----------

function empezar() {
  p = R.nuevaPartida();
  empezarRegistro('orbita', 0);
  [chispas, flotantes, ondas] = [[], [], []];
  pausa = 0;
  aviso.hasta = 0;
  prepararTramo();
  $('velo').hidden = true;
  reloj = performance.now();
  jugando = true;
}

function prepararTramo() {
  perdidasTramo = 0;
  marca = null;
  estela = [];
}

function tocar(momento) {
  if (!jugando) return;
  // El toque cuenta en el instante en que ocurrió, no en el siguiente cuadro.
  avanzarHasta(Math.min(momento, performance.now()));
  if (!jugando || pausa || !p.orbita) return;
  const { planeta, angulo, desde } = p.orbita;
  if (!R.soltar(p)) return;
  const { x, y, dx, dy } = p.vuelo;
  linea = { x, y, dx, dy };
  salto = { tramo: p.tramo + 1, de: planeta, angulo: Math.round(angulo * 180 / Math.PI) % 360, giro: Math.round((p.paso - desde) * R.PASO * 100) / 100 };
  tono(300, 0.06);
}

function avanzarHasta(ahora) {
  const ms = R.PASO * 1000;
  if (ahora - reloj > 100) reloj = ahora - 100;  // si la página se detuvo, el juego también
  while (jugando && ahora - reloj >= ms) {
    reloj += ms;
    if (pausa) {
      pausa = Math.max(0, pausa - ms);
      if (!pausa) { R.empezarTramo(p, p.tramo + 1); prepararTramo(); }
      continue;
    }
    const suceso = R.avanzar(p);
    if (suceso) ocurrio(suceso);
  }
}

function ocurrio(s) {
  if (s.que === 'vuelve') return;
  const planetas = R.planetasDe(p);
  estela = [];
  const apunte = { que: 'salto', ...salto, fin: s.que, naves: p.naves };
  if (s.que === 'pierde') {
    perdidasTramo++;
    marca = { ...linea, x2: s.x, y2: s.y };
    const cuanto = s.ajuste && Math.abs(s.ajuste.tarde).toFixed(2);
    // El número es el real: cuánto antes o después había que soltar para llegar al planeta señalado.
    avisar(!s.ajuste ? 'AHÍ NO HABÍA PLANETA' : s.ajuste.tarde > 0 ? `TARDE POR ${cuanto} s` : `TEMPRANO POR ${cuanto} s`, 'mal', 3500);
    if (s.ajuste) ondas.push({ planeta: s.ajuste.planeta, color: '#ff3355', vida: 1, fuerza: 1 });
    anotar({ ...apunte, tarde: s.ajuste && Math.round(s.ajuste.tarde * 1000), haciaPlaneta: s.ajuste?.planeta, cristalesPerdidos: s.perdidos.length });
    tono(140, 0.18, 'sawtooth');
    if (p.fin) acabar();
    return;
  }
  marca = null;
  const nivel = s.desvio < 0.25 ? 2 : s.desvio < 0.6 ? 1 : 0;  // qué tan al centro llegó
  const c = R.lugar(planetas[s.planeta], p.paso);
  anotar({ ...apunte, a: s.planeta, desvio: Math.round(s.desvio * 100) / 100, cristales: s.lleva.length });
  estallar(s.x, s.y, 5 + nivel * 7, ['#9aa6d6', '#38bdf8', '#ffe14d'][nivel]);
  ondas.push({ planeta: s.planeta, color: ['#9aa6d6', '#38bdf8', '#ffe14d'][nivel], vida: 1, fuerza: nivel });
  flotar(c.x, c.y - 26, ['LLEGÓ', 'BIEN', 'AL CENTRO'][nivel], ['#e8ecff', '#38bdf8', '#ffe14d'][nivel]);
  for (let i = 0; i <= nivel; i++) tono(392 * 1.26 ** i, 0.09, 'square', 0.05, i * 0.06);
  if (s.lleva.length) {
    flotar(c.x, c.y + 6, s.lleva.length > 1 ? `+${s.lleva.length} NAVES` : '+1 NAVE', '#3dff8b');
    avisar(s.lleva.length > 1 ? `+${s.lleva.length} NAVES` : '+1 NAVE POR EL CRISTAL', 'bien', 2500);
    [784, 988, 1175].forEach((f, i) => tono(f, 0.1, 'square', 0.05, 0.15 + i * 0.07));
  }
  if (s.que !== 'estacion') return;
  estallar(c.x, c.y, 24, '#3dff8b');
  [523, 659, 784, 1047].forEach((f, i) => tono(f, 0.14, 'square', 0.05, 0.1 + i * 0.09));
  if (p.fin) { acabar(); return; }
  pausa = PAUSA;
  const extra = s.lleva.length ? ` +${s.lleva.length} NAVE${s.lleva.length > 1 ? 'S' : ''}` : '';
  avisar((perdidasTramo ? `TRAMO ${p.tramo + 1} LISTO.` : `TRAMO ${p.tramo + 1} SIN FALLAR.`) + extra, 'bien', PAUSA);
}

const porciento = (a, b) => Math.round(100 * a / Math.max(1, b));

function resumen() {
  return { tramo: p.tramo + 1, naves: p.naves, saltos: p.saltos, aciertos: p.aciertos, cristales: p.cristales };
}

function acabar() {
  jugando = false;
  cerrarRegistro({ final: p.gano ? 'gano' : 'perdio', ...resumen() });
  if (!p.gano) [220, 185, 147].forEach((f, i) => tono(f, 0.2, 'square', 0.05, 0.2 + i * 0.15));
  setTimeout(() => {
    $('titulo').textContent = p.gano ? '¡LLEGASTE!' : 'SIN NAVES';
    $('texto').textContent = p.gano
      ? `Cruzaste los ${TRAMOS.length} tramos y te ${p.naves === 1 ? 'sobró 1 nave' : `sobraron ${p.naves} naves`}.`
      : `Llegaste al tramo ${p.tramo + 1} de ${TRAMOS.length}.`;
    const acierto = porciento(p.aciertos, p.saltos);
    $('repaso').textContent = `Acertaste ${acierto}% de tus ${p.saltos} saltos.` + (anterior ? ` Antes: ${anterior.acierto}%, tramo ${anterior.tramo}.` : '');
    $('repaso').hidden = false;
    anterior = { acierto, tramo: p.tramo + 1 };
    $('jugar').textContent = 'OTRA VEZ';
    $('terminar').hidden = false;
    $('velo').hidden = false;
    // Quien venía tocando rápido no debe pulsar estos botones sin querer.
    for (const id of ['jugar', 'terminar']) $(id).disabled = true;
    setTimeout(() => { for (const id of ['jugar', 'terminar']) $(id).disabled = false; }, 700);
  }, 900);
}

// ---------- Controles ----------

$('zona').onpointerdown = e => { if (e.isPrimary && e.button === 0) tocar(e.timeStamp); };
addEventListener('keydown', e => {
  if (!jugando || e.repeat || e.target === $('salir') || (e.key !== ' ' && e.key !== 'Enter')) return;
  e.preventDefault();
  tocar(e.timeStamp);
});
$('jugar').onclick = empezar;
$('terminar').onclick = () => preguntar('orbita');
$('salir').onclick = () => {
  if (!jugando) return;
  jugando = false;
  cerrarRegistro({ final: 'dejo', ...resumen() });
  preguntar('orbita');
};
$('texto').textContent = `Tu nave gira sola: toca para soltarla y que otro planeta la atrape. Llega a la estación en ${TRAMOS.length} tramos con ${R.NAVES} naves.`;

const poner = (nodo, texto) => { if (nodo.textContent !== texto) nodo.textContent = texto; };
const avisar = (texto, clase, dura) => { aviso = { texto, clase, hasta: performance.now() + dura }; };

function pintar(ahora) {
  poner($('naves'), String(p.naves));
  poner($('tramo'), `${p.tramo + 1}/${TRAMOS.length}`);
  const vigente = ahora < aviso.hasta;
  poner($('aviso'), vigente ? aviso.texto : TRAMOS[p.tramo].pista);
  $('aviso').className = vigente ? aviso.clase : '';
}

// ---------- Dibujo ----------

const COLOR = { normal: ['#38bdf8', '#1f7fb5', '#155a85'], reves: ['#ff7ad9', '#c2449f', '#7d2a68'] };
const NAVE = 'rr.....|.www...|.wwvww.|wwwvvww|.wwvww.|.www...|rr.....';
const CRISTAL = '..v..|.vwv.|vwvvv|.vvv.|..v..';
const ESTACION = '......w......|......w......|.....ggg.....|bbb.ggggg.bbb|bbb.gvvvg.bbb|bbbwgvvvgwbbb|bbb.gvvvg.bbb|bbb.ggggg.bbb|.....ggg.....|......w......|......w......';
const TINTA = { r: '#ff9a3d', w: '#e8ecff', v: '#ffe14d', g: '#3dff8b', b: '#38bdf8' };

function mapa(texto, x, y, px, tinta = TINTA) {
  const filas = texto.split('|');
  filas.forEach((fila, j) => [...fila].forEach((c, i) => {
    if (c === '.') return;
    g.fillStyle = tinta[c];
    g.fillRect(x + (i - fila.length / 2) * px, y + (j - filas.length / 2) * px, px + 0.2, px + 0.2);
  }));
}

// Los planetas se dibujan una vez, con cuadros grandes, y se guardan. Los que giran al revés llevan franjas.
const guardados = {};
function dibujoPlaneta(q) {
  const clave = `${q.r},${q.giro}`;
  if (guardados[clave]) return guardados[clave];
  const px = 3;
  const n = Math.round(q.r * 0.58 / px);
  const c = document.createElement('canvas');
  c.width = c.height = (2 * n + 1) * px;
  const h = c.getContext('2d');
  const tonos = q.giro > 0 ? COLOR.normal : COLOR.reves;
  for (let j = -n; j <= n; j++) for (let i = -n; i <= n; i++) {
    if (i * i + j * j > (n + 0.3) ** 2) continue;
    const sombra = i + j > n * 0.7 ? 1 : 0;
    const dibujo = q.giro > 0 ? (i * 7 + j * 13 + i * j * 3 + 400) % 11 === 0 : (j + 40) % 3 === 0;
    h.fillStyle = tonos[Math.min(2, sombra + (dibujo ? 1 : 0))];
    h.fillRect((i + n) * px, (j + n) * px, px, px);
  }
  return guardados[clave] = c;
}

function estallar(x, y, cuantas, color) {
  for (let i = 0; i < cuantas; i++) {
    const a = i / cuantas * 2 * Math.PI;
    const v = 40 + Math.random() * 70;
    chispas.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, color, vida: 0.6 });
  }
}
const flotar = (x, y, texto, color) => flotantes.push({ x: Math.max(50, Math.min(ANCHO - 50, x)), y, texto, color, vida: 1 });

let antes = performance.now();
function cuadro(ahora) {
  const dt = Math.min((ahora - antes) / 1000, 0.1);
  antes = ahora;
  if (jugando) avanzarHasta(ahora);
  pintar(ahora);
  dibujar(ahora / 1000, dt);
  requestAnimationFrame(cuadro);
}

function dibujar(t, dt) {
  const densidad = devicePixelRatio || 1;
  const ancho = Math.round(lienzo.clientWidth * densidad);
  const alto = Math.round(lienzo.clientHeight * densidad);
  if (lienzo.width !== ancho || lienzo.height !== alto) [lienzo.width, lienzo.height] = [ancho, alto];
  const e = Math.min(ancho / ANCHO, alto / ALTO);
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.fillStyle = '#070b1c';
  g.fillRect(0, 0, ancho, alto);
  g.setTransform(e, 0, 0, e, (ancho - ANCHO * e) / 2, (alto - ALTO * e) / 2);
  g.imageSmoothingEnabled = false;
  for (let i = 0; i < 90; i++) {
    g.fillStyle = i % 5 ? '#262e52' : '#5b6799';
    g.fillRect((i * 197) % 1300 - 470, (i * 83) % 560 - 40, 2, 2);
  }

  const tramo = TRAMOS[p.tramo];
  tramo.planetas.forEach((q, i) => dibujarZona(q, i, t, i === tramo.planetas.length - 1));
  dibujarMarca();
  tramo.cristales.forEach((c, i) => {
    if (!p.tomados[i] && !p.vuelo?.lleva.includes(i)) mapa(CRISTAL, c.x, c.y + Math.sin(t * 3 + i) * 2, 4);
  });
  ondas = ondas.filter(o => (o.vida -= dt * 1.6) > 0);
  for (const o of ondas) {
    const q = tramo.planetas[o.planeta];
    if (!q) continue;
    const c = R.lugar(q, p.paso);
    g.globalAlpha = o.vida;
    g.strokeStyle = o.color;
    g.lineWidth = 2 + o.fuerza * 2;
    g.beginPath();
    g.arc(c.x, c.y, R.alcance(q) + (1 - o.vida) * (6 + o.fuerza * 9), 0, 2 * Math.PI);
    g.stroke();
  }
  g.globalAlpha = 1;
  dibujarNave(t);

  chispas = chispas.filter(c => (c.vida -= dt) > 0);
  for (const c of chispas) {
    c.x += c.vx * dt;
    c.y += c.vy * dt;
    g.globalAlpha = Math.min(1, c.vida * 3);
    g.fillStyle = c.color;
    g.fillRect(c.x - 2, c.y - 2, 4, 4);
  }
  g.textAlign = 'center';
  g.font = '20px Arcade, monospace';
  flotantes = flotantes.filter(f => (f.vida -= dt) > 0);
  for (const f of flotantes) {
    g.globalAlpha = Math.min(1, f.vida * 3);
    const y = f.y - (1 - f.vida) * 24;
    g.fillStyle = '#07070f';
    g.fillText(f.texto, f.x + 2, y + 2);
    g.fillStyle = f.color;
    g.fillText(f.texto, f.x, y);
  }
  g.globalAlpha = 1;
}

function dibujarZona(q, i, t, estacion) {
  const c = R.lugar(q, p.paso);
  const color = estacion ? '#3dff8b' : COLOR[q.giro > 0 ? 'normal' : 'reves'][0];
  if (q.mueve) {  // el carril por donde se mueve
    g.fillStyle = '#5b6799';
    for (let k = -1; k <= 1.001; k += 0.125) g.fillRect(q.x + q.mueve.x * k - 1.5, q.y + q.mueve.y * k - 1.5, 3, 3);
  }
  g.fillStyle = color;
  g.globalAlpha = 0.13;
  g.beginPath();
  g.arc(c.x, c.y, R.alcance(q), 0, 2 * Math.PI);
  g.fill();
  g.globalAlpha = 0.55;
  const puntos = Math.round(q.r * 0.7);
  for (let k = 0; k < puntos; k++) {
    const a = k / puntos * 2 * Math.PI;
    g.fillRect(c.x + Math.cos(a) * q.r - 1, c.y + Math.sin(a) * q.r - 1, 2, 2);
  }
  g.globalAlpha = 1;
  if (estacion) {
    mapa(ESTACION, c.x, c.y, 3, { ...TINTA, v: Math.sin(t * 5) > 0 ? '#ffe14d' : '#8a7a2a' });
    return;
  }
  const dibujo = dibujoPlaneta(q);
  g.drawImage(dibujo, c.x - dibujo.width / 2, c.y - dibujo.height / 2);
  // Tres flechas que recorren la órbita en el sentido del giro.
  for (let k = 0; k < 3; k++) {
    const a = k * 2 * Math.PI / 3 + t * 0.6 * q.giro;
    g.save();
    g.translate(c.x + Math.cos(a) * q.r, c.y + Math.sin(a) * q.r);
    g.rotate(a + q.giro * Math.PI / 2);
    g.beginPath(); g.moveTo(-5, -5); g.lineTo(5, 0); g.lineTo(-5, 5); g.fill();
    g.restore();
  }
}

const punteada = (x, y, dx, dy, largo, paso = 8, lado = 3) => {
  for (let d = 10; d < largo; d += paso) g.fillRect(x + dx * d - lado / 2, y + dy * d - lado / 2, lado, lado);
};

// Por dónde se fue la nave perdida: sirve para corregir el siguiente intento.
function dibujarMarca() {
  if (!marca) return;
  g.fillStyle = '#ff3355';
  g.globalAlpha = 0.75;
  punteada(marca.x, marca.y, marca.dx, marca.dy, Math.sqrt((marca.x2 - marca.x) ** 2 + (marca.y2 - marca.y) ** 2), 14);
  g.fillRect(marca.x - 6, marca.y - 1.5, 12, 3);
  g.fillRect(marca.x - 1.5, marca.y - 6, 3, 12);
  g.globalAlpha = 1;
}

function dibujarNave(t) {
  let n;
  if (p.vuelo) {
    const v = p.vuelo;
    const d = (p.paso - v.paso) * R.PASO * R.VEL_VUELO;
    n = { x: v.x + v.dx * d, y: v.y + v.dy * d, dx: v.dx, dy: v.dy };
  } else if (p.orbita) n = R.salida(R.planetasDe(p), p.orbita, p.paso);
  else return;
  estela.push({ x: n.x, y: n.y });
  if (estela.length > 14) estela.shift();
  estela.forEach((q, i) => {
    g.globalAlpha = i / estela.length * 0.5;
    g.fillStyle = p.vuelo ? '#ff9a3d' : '#9aa6d6';
    g.fillRect(q.x - 2, q.y - 2, 4, 4);
  });
  g.globalAlpha = 1;
  if (VE_LINEA && p.orbita && !pausa) {
    g.fillStyle = '#ffe14d';
    punteada(n.x, n.y, n.dx, n.dy, LINEA);
  }
  g.save();
  g.translate(n.x, n.y);
  g.rotate(Math.atan2(n.dy, n.dx));
  mapa(NAVE, 0, 0, 2.4);
  g.restore();
  p.vuelo?.lleva.forEach((_, i) => mapa(CRISTAL, n.x - n.dx * (16 + i * 14), n.y - n.dy * (16 + i * 14), 2.4));
}

requestAnimationFrame(cuadro);
