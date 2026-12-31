import { leer, encender, primerEfecto, direcciones, esPieza, DIR } from './reglas.js';
import { NIVELES } from './niveles.js';
import { variante, empezarRegistro, anotar, cerrarRegistro, preguntar, tono } from '../comun.js';

const $ = id => document.getElementById(id);
const lienzo = $('tablero');
const g = lienzo.getContext('2d');
const VE_EFECTO = variante() === 'A';  // lo único que cambia entre A y B
const TURNO = 0.13;                    // segundos que tarda una chispa en avanzar una casilla
const FALLOS_PARA_SALTAR = 4;
const TIPO = { f: '#38bdf8', d: '#3dff8b', e: '#ff9a3d', r: '#ff3d9a' };

let numero = 0;
let nivel = leer(NIVELES[0].mapa);
let elegida = null;
let reaccion = null;   // {r, inicio, sonados, cierre}
let fallos = 0;
let aLaPrimera = 0;
let resueltos = 0;
let falladas = new Set();  // piezas que ya se probaron en este nivel
let miradas = 0;       // cuántas piezas eligió antes de encender
let jugando = false;

// ---------- Partida ----------

function empezar() {
  numero = aLaPrimera = resueltos = 0;
  empezarRegistro('cascada', 0, 2);
  $('velo').hidden = true;
  jugando = true;
  cargar();
}

function cargar() {
  nivel = leer(NIVELES[numero].mapa);
  fallos = miradas = 0;
  falladas = new Set();
  elegida = reaccion = null;
  decir(NIVELES[numero].pista);
  pintarBotones();
}

function elegir(i) {
  if (!jugando || reaccion || !esPieza(nivel.casillas[i])) return;
  if (elegida === i) return lanzar();  // tocarla otra vez también enciende
  elegida = i;
  miradas++;
  tono(420, 0.05);
  pintarBotones();
}

function lanzar() {
  if (elegida === null || reaccion) return;
  const r = encender(nivel, elegida);
  anotar({ nivel: numero + 1, pieza: elegida, encendidas: r.encendidas, total: r.total, gano: r.gano, miradas, intento: fallos + 1 });
  reaccion = { r, inicio: performance.now() / 1000, sonados: 0, cierre: false };
  miradas = 0;
  decir('');
  pintarBotones();
}

function alTerminarReaccion() {
  const { r } = reaccion;
  if (r.gano) {
    resueltos++;
    if (!fallos) aLaPrimera++;
    decir('¡TODAS ENCENDIDAS!', 'bien');
    [523, 659, 784, 1046].forEach((f, i) => tono(f, 0.14, 'square', 0.05, i * 0.08));
    setTimeout(avanzar, 1300);
  } else {
    fallos++;
    falladas.add(elegida);
    decir(`ENCENDISTE ${r.encendidas} DE ${r.total}`, 'mal');
    tono(150, 0.25, 'sawtooth', 0.06);
    // Se queda un momento para poder ver qué faltó; la pieza elegida se conserva.
    setTimeout(() => { reaccion = null; pintarBotones(); }, 1100);
  }
}

function avanzar() {
  if (!jugando) return;
  if (numero + 1 < NIVELES.length) {
    numero++;
    cargar();
  } else acabar('completo');
}

function acabar(final) {
  if (!jugando) return;
  jugando = false;
  cerrarRegistro({ final, nivel: numero + 1, resueltos, aLaPrimera });
  if (final === 'dejo') return preguntar('cascada');
  $('titulo').textContent = '¡LISTO!';
  $('texto').textContent = `Resolviste ${resueltos} de ${NIVELES.length}, ${aLaPrimera} a la primera.`;
  $('jugar').textContent = 'JUGAR DE NUEVO';
  $('terminar').hidden = false;
  $('velo').hidden = false;
}

function decir(texto, clase = '') {
  $('pista').textContent = texto;
  $('pista').className = clase;
}

function pintarBotones() {
  $('nivel').textContent = `NIVEL ${numero + 1}/${NIVELES.length}`;
  $('encender').disabled = elegida === null || reaccion !== null;
  $('saltar').hidden = fallos < FALLOS_PARA_SALTAR || reaccion !== null;
}

$('jugar').onclick = empezar;
$('encender').onclick = lanzar;
$('salir').onclick = () => acabar('dejo');
$('terminar').onclick = () => preguntar('cascada');
$('saltar').onclick = () => { anotar({ nivel: numero + 1, salto: true }); avanzar(); };
lienzo.onpointerdown = e => {
  const m = medidas();
  const x = Math.floor((e.offsetX - m.x) / m.lado);
  const y = Math.floor((e.offsetY - m.y) / m.lado);
  if (x >= 0 && y >= 0 && x < nivel.ancho && y < nivel.alto) elegir(y * nivel.ancho + x);
};

// ---------- Dibujo ----------

function medidas() {
  const lado = Math.min((lienzo.clientWidth - 28) / nivel.ancho, (lienzo.clientHeight - 28) / nivel.alto, 110);
  return { lado, x: (lienzo.clientWidth - lado * nivel.ancho) / 2, y: (lienzo.clientHeight - lado * nivel.alto) / 2 };
}

function cuadro() {
  const densidad = devicePixelRatio || 1;
  const ancho = Math.round(lienzo.clientWidth * densidad);
  const alto = Math.round(lienzo.clientHeight * densidad);
  if (lienzo.width !== ancho || lienzo.height !== alto) [lienzo.width, lienzo.height] = [ancho, alto];
  const m = medidas();
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.fillStyle = '#07070f';
  g.fillRect(0, 0, ancho, alto);
  g.setTransform(densidad * m.lado, 0, 0, densidad * m.lado, densidad * m.x, densidad * m.y);  // 1 unidad = 1 casilla
  dibujar(performance.now() / 1000);
  requestAnimationFrame(cuadro);
}

function dibujar(ahora) {
  const turno = reaccion ? (ahora - reaccion.inicio) / TURNO : -1;
  const estado = nivel.casillas.map(c => c && { ...c, desde: null });
  if (reaccion) avanzarReaccion(turno, estado);
  nivel.casillas.forEach((_, i) => {
    const x = i % nivel.ancho;
    const y = Math.floor(i / nivel.ancho);
    g.fillStyle = '#0d0f20';
    g.fillRect(x + 0.03, y + 0.03, 0.94, 0.94);
  });
  if (VE_EFECTO && elegida !== null && !reaccion) dibujarEfecto();
  estado.forEach((c, i) => {
    if (!c) return;
    const x = i % nivel.ancho + 0.5;
    const y = Math.floor(i / nivel.ancho) + 0.5;
    if (c.tipo === '#') dibujarRoca(x, y); else dibujarPieza(c, x, y, turno, i, ahora);
  });
  if (reaccion) dibujarChispas(turno);
}

// Aplica los sucesos que ya ocurrieron y hace sonar los nuevos.
function avanzarReaccion(turno, estado) {
  const { r } = reaccion;
  let vistos = 0;
  for (const s of r.sucesos) {
    if (s.t > turno) break;
    vistos++;
    if (s.que === 'enciende') estado[s.i].desde = s.t;
    if (s.que === 'gira') estado[s.i].dir = s.dir;
    if (s.que === 'rompe') estado[s.i] = null;
  }
  for (let k = reaccion.sonados; k < vistos; k++) {
    const s = r.sucesos[k];
    if (s.que === 'enciende') {
      // La escala sube con cada pieza encendida: se oye crecer la cadena.
      const orden = r.sucesos.slice(0, k + 1).filter(o => o.que === 'enciende').length;
      tono(262 * 2 ** ([0, 2, 4, 7, 9][orden % 5] / 12 + Math.floor(orden / 5)), 0.12);
    }
    if (s.que === 'rompe') tono(110, 0.15, 'sawtooth', 0.07);
  }
  reaccion.sonados = vistos;
  if (turno > r.turnos + 1 && !reaccion.cierre) {
    reaccion.cierre = true;
    alTerminarReaccion();
  }
}

function dibujarPieza(c, x, y, turno, i, ahora) {
  const encendida = c.desde !== null;
  const falto = reaccion?.cierre && !encendida;
  const golpe = encendida ? Math.max(0, 1 - (turno - c.desde) / 3) * 0.08 : 0;
  const medio = 0.36 + golpe;
  g.fillStyle = encendida ? TIPO[c.tipo] : '#1c2444';
  g.fillRect(x - medio, y - medio, medio * 2, medio * 2);
  if (i === elegida || falto) {
    g.lineWidth = 0.06;
    g.strokeStyle = falto ? (Math.sin(ahora * 14) > 0 ? '#ff3355' : '#5b1a2e') : '#ffe14d';
    g.strokeRect(x - 0.42, y - 0.42, 0.84, 0.84);
  }
  g.fillStyle = encendida ? '#07070f' : TIPO[c.tipo];
  for (const d of direcciones(c)) {
    const [dx, dy] = DIR[d];
    const punto = (largo, lado) => g.lineTo(x + dx * largo - dy * lado, y + dy * largo + dx * lado);
    g.beginPath();
    punto(0, -0.06); punto(0.14, -0.06); punto(0.14, -0.16); punto(0.31, 0); punto(0.14, 0.16); punto(0.14, 0.06); punto(0, 0.06);
    g.fill();
  }
  if (falladas.has(i) && !encendida) {  // ya se probó: una X en la esquina
    g.strokeStyle = '#ff3355';
    g.lineWidth = 0.05;
    g.beginPath();
    g.moveTo(x + 0.2, y - 0.32); g.lineTo(x + 0.32, y - 0.2);
    g.moveTo(x + 0.32, y - 0.32); g.lineTo(x + 0.2, y - 0.2);
    g.stroke();
  }
  g.beginPath();
  g.arc(x, y, c.tipo === 'r' ? 0.13 : 0.08, 0, Math.PI * 2);
  g.fill();
  if (c.tipo === 'r') {  // el rotor se distingue por su aro
    g.lineWidth = 0.04;
    g.strokeStyle = g.fillStyle;
    g.beginPath();
    g.arc(x, y, 0.2, 0.3, Math.PI * 1.6);
    g.stroke();
  }
}

function dibujarRoca(x, y) {
  g.fillStyle = '#5b6799';
  g.beginPath();
  for (const [a, b] of [[-0.34, 0.1], [-0.22, -0.28], [0.12, -0.34], [0.36, -0.06], [0.26, 0.3], [-0.16, 0.34]]) g.lineTo(x + a, y + b);
  g.fill();
  g.strokeStyle = '#1c2444';
  g.lineWidth = 0.04;
  g.beginPath();
  g.moveTo(x - 0.1, y - 0.28); g.lineTo(x + 0.02, y - 0.04); g.lineTo(x - 0.08, y + 0.12); g.lineTo(x + 0.06, y + 0.3);
  g.stroke();
}

function dibujarEfecto() {
  const x = elegida % nivel.ancho + 0.5;
  const y = Math.floor(elegida / nivel.ancho) + 0.5;
  g.strokeStyle = '#ffe14d';
  g.lineWidth = 0.05;
  g.setLineDash([0.1, 0.1]);
  for (const e of primerEfecto(nivel, elegida)) {
    g.beginPath();
    g.moveTo(x, y);
    g.lineTo(e.x + 0.5, e.y + 0.5);
    g.stroke();
    if (e.choca !== null) g.strokeRect(e.x + 0.08, e.y + 0.08, 0.84, 0.84);
  }
  g.setLineDash([]);
}

function dibujarChispas(turno) {
  for (const v of reaccion.r.vuelos) {
    if (turno < v.t0 || turno > v.t1) continue;
    const k = (turno - v.t0) / (v.t1 - v.t0);
    const x = v.x0 + (v.x1 - v.x0) * k + 0.5;
    const y = v.y0 + (v.y1 - v.y0) * k + 0.5;
    g.fillStyle = 'rgba(255, 225, 77, .35)';
    g.fillRect(x - 0.13, y - 0.13, 0.26, 0.26);
    g.fillStyle = '#fff6c2';
    g.fillRect(x - 0.07, y - 0.07, 0.14, 0.14);
  }
}

requestAnimationFrame(cuadro);
