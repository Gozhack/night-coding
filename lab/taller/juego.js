import * as Reglas from './reglas.js';
import { COLOR, dibujarIcono } from './iconos.js';
import { variante, semilla, empezarRegistro, anotar, cerrarRegistro, preguntar, tono } from '../comun.js';

const $ = id => document.getElementById(id);
const lienzo = $('mesa');
const g = lienzo.getContext('2d');
const DESCRIBE = variante() === 'A';  // lo único que cambia entre A y B
const PASO = 0.13;                    // segundos entre una pieza y la siguiente al contar energía

let partida = Reglas.nuevaPartida(1);
let conocidas = new Set();  // variante B: lo aprendido se conserva entre partidas de la misma visita
let elegida = null;         // tipo de la oferta
let vistas = 0;             // cuántas veces cambió de pieza antes de colocar
let dan = [];               // energía de cada casilla en la última ronda
let conteo = null;          // {inicio, orden, antes, sonados} mientras la máquina funciona
let revisada = null;        // casilla tocada para releer qué hace
let ocupado = true;

const conocida = tipo => DESCRIBE || conocidas.has(tipo);
const { PIEZAS, META, RONDAS, LADO } = Reglas;

// ---------- Partida ----------

function empezar() {
  const s = semilla();
  partida = Reglas.nuevaPartida(s);
  empezarRegistro('taller', s, 2);
  elegida = conteo = revisada = null;
  dan = [];
  vistas = 0;
  ocupado = false;
  $('velo').hidden = true;
  decir('Elige una pieza y ponla en la mesa.');
  pintar();
}

function elegir(tipo) {
  if (ocupado) return;
  if (elegida !== tipo) vistas++;
  elegida = tipo;
  revisada = null;
  tono(420, 0.05);
  decir('Toca una casilla libre.');
  pintar();
}

function tocar(casilla) {
  if (ocupado) return;
  const puesta = partida.mesa[casilla];
  if (puesta) {  // releer una pieza ya colocada; siempre es conocida
    revisada = casilla;
    return decir(`${PIEZAS[puesta.tipo].nombre}: ${PIEZAS[puesta.tipo].texto}`);
  }
  if (!elegida) return decir('Primero elige una de las tres piezas.');
  const { ronda, oferta, energia } = partida;
  const tipo = elegida;
  const nueva = !conocida(tipo);
  dan = Reglas.colocar(partida, tipo, casilla);
  anotar({ ronda, oferta, tipo, casilla, da: Reglas.suma(dan), energia: partida.energia, vistas, nueva });
  conocidas.add(tipo);
  elegida = null;
  revisada = casilla;
  vistas = 0;
  ocupado = true;
  // Primero la recién puesta, luego las demás.
  const orden = [casilla, ...partida.mesa.flatMap((p, i) => (p && i !== casilla ? [i] : []))].filter(i => dan[i] > 0);
  conteo = { inicio: performance.now() / 1000 + 0.25, orden, antes: energia, sonados: 0 };
  tono(200, 0.08);
  decir(nueva ? `¡DESCUBIERTA! ${PIEZAS[tipo].nombre}: ${PIEZAS[tipo].texto}` : '', nueva ? 'bien' : '');
  pintar();
}

function alTerminarConteo() {
  const antes = conteo.antes;
  conteo = null;
  if (antes < META && partida.energia >= META && !partida.fin) {
    decir('¡META LOGRADA! ¿Hasta dónde llega tu máquina?', 'bien');
    [523, 659, 784].forEach((f, i) => tono(f, 0.14, 'square', 0.05, i * 0.08));
  }
  pintar();
  if (partida.fin) setTimeout(terminar, 900); else ocupado = false;
}

function terminar() {
  cerrarRegistro({ final: partida.gano ? 'gano' : 'perdio', energia: partida.energia, meta: META, da: Reglas.suma(dan) });
  $('titulo').textContent = partida.gano ? '¡LO LOGRASTE!' : 'NO ALCANZÓ';
  $('texto').textContent = `Tu máquina juntó ${partida.energia} de ${META}.`;
  $('repaso').textContent = repasar();
  $('jugar').textContent = 'OTRA MÁQUINA';
  $('terminar').hidden = false;
  $('velo').hidden = false;
  if (partida.gano) [523, 659, 784, 1046].forEach((f, i) => tono(f, 0.16, 'square', 0.05, i * 0.09));
}

// Qué pieza valió más y cuál no sirvió: una pista para la siguiente máquina.
function repasar() {
  const puestas = partida.mesa.flatMap((p, i) => (p ? [{ tipo: p.tipo, valor: partida.aportes[i] }] : []));
  const nombrar = tipo => (puestas.filter(p => p.tipo === tipo).length > 1 ? `una ${PIEZAS[tipo].nombre}` : PIEZAS[tipo].nombre);
  const mejor = puestas.reduce((a, b) => (b.valor > a.valor ? b : a));
  const peor = puestas.reduce((a, b) => (b.valor < a.valor ? b : a));
  const bien = `La que más aportó: ${nombrar(mejor.tipo)}. Sin ella, ${mejor.valor} menos.`;
  if (peor.valor > 0) return bien;
  return `${bien} ${peor.valor < 0 ? `Te estorbó: ${nombrar(peor.tipo)}. Sin ella, ${-peor.valor} más.` : `No sirvió: ${nombrar(peor.tipo)}.`}`;
}

// ---------- Textos y tarjetas ----------

function decir(texto, clase = '') {
  $('mensaje').textContent = texto;
  $('mensaje').className = clase;
}

function pintar() {
  const energia = conteo ? conteo.antes + Reglas.suma(conteo.orden.slice(0, conteo.sonados).map(i => dan[i])) : partida.energia;
  const faltan = META - energia;
  $('energia').textContent = `${energia}/${META}`;
  // Durante el conteo la ronda que se ve es la que está funcionando, no la siguiente.
  const ronda = conteo && !partida.fin ? partida.ronda - 1 : partida.ronda;
  $('ronda').textContent = ronda === RONDAS ? '¡ÚLTIMA!' : `RONDA ${ronda}/${RONDAS}`;
  $('da').textContent = dan.length ? `DIO ${Reglas.suma(dan)}` : '';
  $('faltan').textContent = faltan > 0 ? `TE FALTAN ${faltan}` : 'META LOGRADA';
  $('faltan').className = faltan > 0 ? '' : 'alcanza';
  if (!conteo) pintarOferta();
  for (const b of $('piezas').children) {
    b.disabled = conteo !== null || partida.fin;
    b.setAttribute('aria-pressed', String(b.dataset.tipo === elegida));
  }
}

let ofertaPintada = '';
function pintarOferta() {
  const clave = partida.oferta.map(t => t + conocida(t)).join();
  if (clave === ofertaPintada) return;
  ofertaPintada = clave;
  $('piezas').replaceChildren(...partida.oferta.map(tipo => {
    const boton = document.createElement('button');
    boton.dataset.tipo = tipo;
    const icono = document.createElement('canvas');
    icono.width = icono.height = 90;
    dibujarIcono(icono.getContext('2d'), tipo, 0, 0, 90);
    const texto = document.createElement('span');
    const nombre = document.createElement('b');
    nombre.textContent = PIEZAS[tipo].nombre;
    texto.append(nombre, conocida(tipo) ? PIEZAS[tipo].texto : 'Colócala para descubrir qué hace.');
    boton.append(icono, texto);
    boton.onclick = () => elegir(tipo);
    return boton;
  }));
}

$('texto').textContent = `Arma una máquina con ${RONDAS} piezas. Funciona después de cada pieza que pones, y las vecinas se afectan entre sí. Junta ${META} de energía.`;
$('jugar').onclick = empezar;
$('terminar').onclick = () => preguntar('taller');
lienzo.onpointerdown = e => {
  const m = medidas();
  const x = Math.floor((e.offsetX - m.x) / m.lado);
  const y = Math.floor((e.offsetY - m.y) / m.lado);
  if (x >= 0 && y >= 0 && x < LADO && y < LADO) tocar(y * LADO + x);
};

// ---------- Dibujo ----------

function medidas() {
  const lado = Math.min(lienzo.clientWidth - 24, lienzo.clientHeight - 24, 480) / LADO;
  return { lado, x: (lienzo.clientWidth - lado * LADO) / 2, y: (lienzo.clientHeight - lado * LADO) / 2 };
}
const centro = i => [i % LADO + 0.5, Math.floor(i / LADO) + 0.5];

function cuadro() {
  const densidad = devicePixelRatio || 1;
  const ancho = Math.round(lienzo.clientWidth * densidad);
  const alto = Math.round(lienzo.clientHeight * densidad);
  if (lienzo.width !== ancho || lienzo.height !== alto) [lienzo.width, lienzo.height] = [ancho, alto];
  const ahora = performance.now() / 1000;
  avanzarConteo(ahora);
  const m = medidas();
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.fillStyle = '#07070f';
  g.fillRect(0, 0, ancho, alto);
  g.setTransform(densidad * m.lado, 0, 0, densidad * m.lado, densidad * m.x, densidad * m.y);  // 1 unidad = 1 casilla
  dibujar(ahora);
  requestAnimationFrame(cuadro);
}

function avanzarConteo(ahora) {
  if (!conteo) return;
  const tocan = Math.min(conteo.orden.length, Math.floor((ahora - conteo.inicio) / PASO) + 1);
  while (conteo.sonados < tocan) {
    // Sube con cada pieza: una máquina grande se oye más larga y más aguda.
    tono(262 * 2 ** ([0, 2, 4, 7, 9][conteo.sonados % 5] / 12 + Math.floor(conteo.sonados / 5)), 0.1);
    conteo.sonados++;
    pintar();
  }
  if (ahora > conteo.inicio + conteo.orden.length * PASO + 0.35) alTerminarConteo();
}

function dibujar(ahora) {
  partida.mesa.forEach((p, i) => {
    const [x, y] = centro(i);
    g.fillStyle = p ? '#161c38' : '#0d0f20';
    g.fillRect(x - 0.46, y - 0.46, 0.92, 0.92);
    const invita = !p && elegida;
    g.lineWidth = 0.02;
    g.strokeStyle = invita ? '#ffe14d' : i === revisada ? '#e8ecff' : '#262d52';
    g.setLineDash(p ? [] : [0.07, 0.05]);
    g.strokeRect(x - 0.45, y - 0.45, 0.9, 0.9);
    g.setLineDash([]);
  });
  partida.mesa.forEach((p, i) => { if (p) dibujarPieza(p, i, ahora); });
  dibujarConexiones(ahora);
}

function dibujarPieza(p, i, ahora) {
  const [x, y] = centro(i);
  const turno = conteo ? conteo.orden.indexOf(i) : -1;
  const pasado = turno < 0 ? 1 : ahora - conteo.inicio - turno * PASO;
  const golpe = pasado > 0 && pasado < 0.25 ? (1 - pasado / 0.25) * 0.08 : 0;
  const lado = 0.46 + golpe;
  dibujarIcono(g, p.tipo, x - lado / 2, y - 0.09 - lado / 2, lado);
  // Lo que da, siempre a la vista: nadie tiene que sumar de cabeza.
  if (p.tipo === 'impulso' || p.tipo === 'doble') return dibujarAyuda(x, y, i);
  const texto = `+${dan[i] ?? 0}`;
  g.fillStyle = pasado < 0 ? '#5b6799' : golpe ? '#ffffff' : dan[i] ? COLOR[p.tipo] : '#5b6799';
  g.font = '0.24px Arcade, monospace';
  g.textAlign = 'center';
  g.fillText(texto, x, y + 0.38);
}

// Impulso y Lupa no dan energía propia: se ve cuánta dan sus vecinas gracias a ellas.
function dibujarAyuda(x, y, i) {
  // La mesa ya avanzó de ronda, salvo al terminar.
  const ayuda = Reglas.aporte(partida.mesa, partida.fin ? partida.ronda : partida.ronda - 1, i);
  g.fillStyle = ayuda > 0 ? '#3dff8b' : ayuda < 0 ? '#ff3355' : '#9aa6d6';
  g.font = '0.17px Arcade, monospace';
  g.textAlign = 'center';
  g.fillText(ayuda < 0 ? `QUITA ${-ayuda}` : `AYUDA ${ayuda}`, x, y + 0.36);
}

// Puntos que viajan de la pieza que afecta a la afectada: verde ayuda, rojo quita.
function dibujarConexiones(ahora) {
  for (const { de, a, bueno } of Reglas.efectos(partida.mesa)) {
    const [x0, y0] = centro(de);
    const [x1, y1] = centro(a);
    const dx = x1 - x0;
    const dy = y1 - y0;
    // Cada sentido va por su carril para que ida y vuelta no se encimen.
    const carril = 0.08;
    const punto = k => [x0 + dx * k - dy * carril, y0 + dy * k + dx * carril];
    g.strokeStyle = g.fillStyle = bueno ? '#3dff8b' : '#ff3355';
    g.lineWidth = 0.025;
    g.beginPath();
    g.moveTo(...punto(0.42));
    g.lineTo(...punto(0.58));
    g.stroke();
    const [x, y] = punto(0.42 + 0.16 * ((ahora * 1.2) % 1));
    g.fillRect(x - 0.035, y - 0.035, 0.07, 0.07);
  }
}

pintar();
requestAnimationFrame(cuadro);
