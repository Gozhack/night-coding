import * as Reglas from './reglas.js';
import { variante, semilla, empezarRegistro, anotar, cerrarRegistro, preguntar, tono } from '../comun.js';

const $ = id => document.getElementById(id);
const lienzo = $('cueva');
const g = lienzo.getContext('2d');
const VE_NUMERO = variante() === 'A';  // lo único que cambia entre A y B
const SALA = 120;                      // alto de cada sala, en unidades del dibujo
const COLOR = { roca: '#1c2140', borde: '#333d66', hueco: '#0a0d1c', grieta: '#ff9a3d', cristal: '#38bdf8', brillo: '#c9f2ff' };

let partida = Reglas.nuevaPartida(1);
let salas = [];        // lo que se ve en cada sala: {cristales, grietas acumuladas, geoda}
let sala = 0;          // sala donde se ve al explorador; en un derrumbe se queda ahí
let hondoVisto = 0;    // la misma, animada
let chispas = [];
let derrumbe = 0;      // segundos que quedan de derrumbe
let ocupado = true;    // durante una animación no se aceptan toques
let aviso = '';

// ---------- Partida ----------

function empezar() {
  const s = semilla();
  partida = Reglas.nuevaPartida(s);
  empezarRegistro('descenso', s, 2);
  salas = [];
  sala = hondoVisto = 0;
  chispas = [];
  aviso = '';
  $('velo').hidden = true;
  ocupado = false;
  pintarTextos();
}

function decidir(accion) {
  if (ocupado || partida.fin || (accion === 'subir' && partida.hondo === 0)) return;
  const antes = { accion, bajada: partida.bajada, hondo: partida.hondo, lleva: partida.lleva, grietas: partida.grietas, riesgo: Reglas.riesgo(partida) };
  ocupado = true;
  if (accion === 'subir') {
    const guardados = Reglas.subir(partida);
    anotar({ ...antes, guardados });
    aviso = `+${guardados} GUARDADOS`;
    sala = 0;
    [523, 659, 784].forEach((f, i) => tono(f, 0.12, 'square', 0.05, i * 0.07));
    seguirCuando(650, () => { salas = []; });
    return;
  }
  const r = Reglas.bajar(partida);
  anotar({ ...antes, derrumbe: r.derrumbe, cristales: r.cristales });
  aviso = '';
  if (r.derrumbe) {
    aviso = `DERRUMBE: PERDISTE ${r.perdidos}`;
    derrumbe = 1.3;
    for (let i = 0; i < 6; i++) tono(120 - i * 12, 0.2, 'sawtooth', 0.09, i * 0.08);
    navigator.vibrate?.(200);
    seguirCuando(1500, () => { salas = []; sala = hondoVisto = 0; });
    return;
  }
  sala = partida.hondo;
  salas.push({ cristales: r.cristales, grietas: partida.grietas, geoda: r.geoda });
  tono(180, 0.06);
  setTimeout(() => {
    chispear(r.cristales, r.geoda);
    // Cuanto más llevas, más agudo: también se oye lo que está en juego.
    tono(300 + Math.min(partida.lleva, 100) * 6, 0.1);
    if (r.geoda) tono(1200, 0.2, 'square', 0.05, 0.08);
  }, 260);
  seguirCuando(380);
}

function seguirCuando(ms, alTerminar = () => {}) {
  pintarTextos();
  setTimeout(() => {
    alTerminar();
    ocupado = false;
    if (partida.fin) terminar(); else pintarTextos();
  }, ms);
}

function terminar() {
  ocupado = true;
  cerrarRegistro({ final: partida.gano ? 'gano' : 'perdio', guardado: partida.guardado, meta: Reglas.META, bajadas: partida.bajada });
  pintarTextos();
  $('titulo').textContent = partida.gano ? '¡LO LOGRASTE!' : 'NO ALCANZÓ';
  $('texto').textContent = `Guardaste ${partida.guardado} de ${Reglas.META} cristales.`;
  $('jugar').textContent = 'OTRA PARTIDA';
  $('terminar').hidden = false;
  $('velo').hidden = false;
}

function pintarTextos() {
  const faltan = Reglas.META - partida.guardado - partida.lleva;
  const ultima = partida.bajada === Reglas.BAJADAS && !partida.fin;
  $('guardado').textContent = `${partida.guardado}/${Reglas.META}`;
  $('bajada').className = ultima ? 'ultima' : '';
  $('bajada').textContent = ultima ? '¡ÚLTIMA!' : `BAJADA ${partida.bajada}/${Reglas.BAJADAS}`;
  $('lleva').textContent = aviso || (partida.hondo ? `LLEVAS ${partida.lleva}` : 'ESTÁS ARRIBA');
  // La cuenta la hace el juego: cuánto falta contando lo que llevas.
  $('meta').textContent = partida.fin ? '' : faltan > 0 ? `TE FALTAN ${faltan}` : 'SI SUBES, GANAS';
  $('meta').className = faltan > 0 ? '' : 'alcanza';
  $('riesgo').textContent = VE_NUMERO && partida.hondo ? `RIESGO ${Math.round(Reglas.riesgo(partida) * 100)}%` : '';
  $('bajar').textContent = partida.hondo ? 'SEGUIR BAJANDO' : 'BAJAR';
  $('bajar').disabled = ocupado;
  $('subir').disabled = ocupado || partida.hondo === 0;
}

$('texto').textContent = `Guarda ${Reglas.META} cristales en ${Reglas.BAJADAS} bajadas. Más hondo hay más, pero la cueva se agrieta. Si se derrumba, pierdes lo que llevas.`;
$('bajar').onclick = () => decidir('bajar');
$('subir').onclick = () => decidir('subir');
$('jugar').onclick = empezar;
$('terminar').onclick = () => preguntar('descenso');
addEventListener('keydown', e => {
  if (e.repeat || !$('velo').hidden) return;
  if (e.key === 'ArrowDown') decidir('bajar');
  if (e.key === 'ArrowUp') decidir('subir');
});

// ---------- Dibujo ----------

function chispear(cantidad, geoda) {
  for (let i = 0; i < Math.min(cantidad * 2, 40); i++) {
    const a = Math.random() * Math.PI * 2;
    const v = 40 + Math.random() * (geoda ? 160 : 90);
    chispas.push({ x: 60, y: sala * SALA, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 40, vida: 0.6 });
  }
}

// Número fijo por sala y posición: las grietas no brincan de un cuadro a otro.
const fijo = (a, b) => { const n = Math.sin(a * 127.1 + b * 311.7) * 43758.5453; return n - Math.floor(n); };

let antes = performance.now();
function cuadro(ahora) {
  const dt = Math.min((ahora - antes) / 1000, 0.05);
  antes = ahora;
  hondoVisto += (sala - hondoVisto) * (1 - Math.exp(-12 * dt));
  derrumbe = Math.max(derrumbe - dt, 0);
  dibujar(ahora / 1000, dt);
  requestAnimationFrame(cuadro);
}

function dibujar(t, dt) {
  const densidad = devicePixelRatio || 1;
  const ancho = lienzo.clientWidth;
  const alto = lienzo.clientHeight;
  if (lienzo.width !== Math.round(ancho * densidad) || lienzo.height !== Math.round(alto * densidad)) {
    lienzo.width = Math.round(ancho * densidad);
    lienzo.height = Math.round(alto * densidad);
  }
  const escala = Math.min(ancho / 380, alto / 330);
  // La cueva tiembla más cuanto más agrietada está.
  const temblor = derrumbe > 0 ? 7 : Math.min(partida.grietas, 12) * 0.12;
  const mover = () => (Math.random() - 0.5) * temblor;
  g.setTransform(densidad, 0, 0, densidad, 0, 0);
  g.fillStyle = COLOR.roca;
  g.fillRect(0, 0, ancho, alto);
  g.translate(ancho / 2 + mover(), alto * 0.52 + mover());
  g.scale(escala, escala);
  g.translate(0, -hondoVisto * SALA);

  const cielo = -SALA / 2;
  g.fillStyle = '#070b1c';
  g.fillRect(-2000, cielo - 1200, 4000, 1200);
  g.fillStyle = COLOR.hueco;
  g.fillRect(-28, cielo, 56, (Math.max(salas.length, 0) + 0.5) * SALA + 12);
  salas.forEach((datos, i) => dibujarSala(datos, i + 1, t));
  // Lo que sigue: roca oscura, sin pistas falsas.
  g.fillStyle = COLOR.borde;
  g.fillRect(-1.5, cielo - 40, 3, hondoVisto * SALA + 60);
  g.fillRect(-60, cielo - 6, 120, 6);
  dibujarExplorador(t);

  chispas = chispas.filter(c => (c.vida -= dt) > 0);
  for (const c of chispas) {
    c.vy += 260 * dt;
    c.x += c.vx * dt;
    c.y += c.vy * dt;
    g.fillStyle = c.vida > 0.3 ? COLOR.brillo : COLOR.cristal;
    g.fillRect(c.x - 2, c.y - 2, 4, 4);
  }
  if (derrumbe > 0) dibujarDerrumbe();
}

function dibujarSala(datos, n, t) {
  const y = n * SALA;
  g.fillStyle = COLOR.hueco;
  g.fillRect(-150, y - 40, 300, 82);
  g.fillStyle = COLOR.borde;
  g.fillRect(-150, y + 42, 300, 4);
  // Cristales: ya recogidos, queda la marca; en la sala actual brillan.
  const aqui = n === salas.length && !derrumbe;
  for (let i = 0; i < Math.min(datos.cristales, 14); i++) {
    const x = 48 + (i % 7) * 14;
    const alto = 10 + fijo(n, i) * 14;
    g.fillStyle = aqui ? (Math.sin(t * 4 + i) > 0.6 ? COLOR.brillo : COLOR.cristal) : '#1f3a56';
    g.fillRect(x, y + 42 - alto - (i > 6 ? 6 : 0), 6, alto);
  }
  // Una grieta dibujada por cada grieta real.
  g.strokeStyle = COLOR.grieta;
  g.lineWidth = 2.5;
  for (let i = 0; i < datos.grietas; i++) {
    let x = -140 + fijo(i, 3) * 280;
    let baja = i % 2 ? y + 42 : y - 40;
    const signo = i % 2 ? -1 : 1;
    g.beginPath();
    g.moveTo(x, baja);
    for (let k = 1; k <= 4; k++) {
      x += (fijo(i, k) - 0.5) * 22;
      baja += signo * (5 + fijo(k, i) * 6);
      g.lineTo(x, baja);
    }
    g.stroke();
  }
}

function dibujarExplorador(t) {
  const y = hondoVisto * SALA + (sala ? 14 : -18);
  const paso = Math.abs(sala - hondoVisto) > 0.05 ? Math.sin(t * 30) * 3 : 0;
  g.fillStyle = 'rgba(255, 225, 77, .10)';
  g.beginPath();
  g.arc(0, y, 62, 0, Math.PI * 2);
  g.fill();
  g.fillStyle = '#e8ecff';
  g.fillRect(-12, y - 14, 24, 18);
  g.fillStyle = '#0b1026';
  g.fillRect(-8, y - 9, 16, 8);
  g.fillStyle = '#ffe14d';
  g.fillRect(-5, y - 20, 10, 6);
  g.fillStyle = '#9aa6d6';
  g.fillRect(-9, y + 4, 18, 14);
  g.fillStyle = '#5b6799';
  g.fillRect(-9, y + 18 + paso, 7, 8);
  g.fillRect(2, y + 18 - paso, 7, 8);
}

function dibujarDerrumbe() {
  const avance = 1 - derrumbe / 1.3;
  const y = hondoVisto * SALA;
  for (let i = 0; i < 26; i++) {
    const x = -150 + fijo(i, 1) * 300;
    const lado = 16 + fijo(i, 2) * 26;
    const cae = Math.min(avance * 3 - fijo(i, 4) * 0.8, 1);
    if (cae <= 0) continue;
    g.fillStyle = i % 3 ? '#333d66' : '#4a5585';
    g.fillRect(x - lado / 2, y - 110 + cae * (150 - fijo(i, 5) * 70) - lado, lado, lado);
  }
}

pintarTextos();
requestAnimationFrame(cuadro);
