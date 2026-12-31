import * as Reglas from './reglas.js';
import { crearAzar } from '../azar.js';
import { variante, semilla, empezarRegistro, anotar, cerrarRegistro, preguntar, tono } from '../comun.js';

const $ = id => document.getElementById(id);
const lienzo = $('mapa');
const g = lienzo.getContext('2d');
const HAY_BRUJULA = variante() === 'A';  // lo único que cambia entre A y B
const { ANCHO, ALTO, RUINAS, SONDAS, LADOS, indice, vista } = Reglas;
const PUNTOS = ['NORTE', 'ESTE', 'SUR', 'OESTE'];

// La primera vez que aparece un terreno, el juego dice qué significa. En orden de importancia.
const LECCIONES = {
  borde: 'BORDE DE CRÁTER: EN SU CENTRO HAY UNA RUINA.',
  calzada: 'UNA CALZADA: CADA PUNTA LLEGA A UNA RUINA.',
  rio: 'EL RÍO BAJA HACIA UNA RUINA. MIRA A DÓNDE CORRE.',
  ceniza: 'CENIZA: SUS RAYAS BRILLAN HACIA UN CRÁTER.',
  montana: 'MONTAÑAS: AL LADO NACE UN RÍO.',
  musgo: 'MUSGO: HAY AGUA PEGADA A ÉL.',
};
const YA_VISTO = {
  borde: 'ES EL BORDE DE UN CRÁTER.', calzada: 'LA CALZADA PASA POR AQUÍ.', rio: 'EL RÍO PASA POR AQUÍ.',
  ceniza: 'CENIZA: HAY UN CRÁTER CERCA.', montana: 'MONTAÑAS: AL LADO NACE UN RÍO.', musgo: 'MUSGO: HAY AGUA AL LADO.',
};
const HALLAZGO = { rio: 'DONDE TERMINA EL RÍO.', calzada: 'EN LA PUNTA DE LA CALZADA.', crater: 'EN EL CENTRO DEL CRÁTER.' };

let partida;
let jugando = false;
let aprendidas = new Set();
let apunta = null;       // casilla bajo el dedo, el ratón o las flechas
let reveladas = [];      // segundo en que se abrió cada casilla
let exploradas = [];     // las que abrió el jugador, sin contar la revelación final
let nave = { x: 0, y: 0 };
let ondas = [];          // {x, y, desde, ruina}
let ahora = performance.now() / 1000;

// ---------- Partida ----------

function empezar() {
  const s = semilla();
  partida = Reglas.nuevaPartida(s);
  empezarRegistro('sonda', s);
  aprendidas = new Set(['rio']);
  apunta = null;
  ondas = [];
  reveladas = partida.vistas.map(v => (v ? ahora : Infinity));
  exploradas = [...partida.vistas];
  nave = { x: partida.ultima.x, y: -2 };
  pintarTerreno();
  $('velo').hidden = true;
  $('fin').hidden = true;
  $('salir').disabled = false;
  $('mensaje').textContent = LECCIONES.rio;
  jugando = true;
  marcador();
}

function lanzar({ x, y }) {
  if (!jugando) return;
  const abiertos = Reglas.rastros(partida);
  const antes = HAY_BRUJULA ? PUNTOS[Reglas.brujula(partida)] : null;
  const nuevas = Reglas.lanzar(partida, x, y);
  if (!nuevas) {
    $('mensaje').textContent = 'AHÍ YA NO HAY NIEBLA. NO GASTASTE SONDA.';
    anotar({ que: 'sinNiebla', x, y });
    tono(110, 0.08);
    return;
  }
  const ruinas = nuevas.filter(c => c.tipo === 'ruina');
  anotar({
    que: 'sonda', x, y, nuevas: nuevas.length, vio: [...new Set(nuevas.map(c => c.tipo))], ruinas: ruinas.map(r => r.por),
    rastros: abiertos.length, seguia: abiertos.some(r => nuevas.some(c => c.x === r.x && c.y === r.y)), senal: antes,
  });
  for (const c of nuevas) {
    reveladas[indice(c.x, c.y)] = ahora + (c.x === x && c.y === y ? 0.12 : 0.24);
    exploradas[indice(c.x, c.y)] = true;
  }
  ondas.push({ x, y, desde: ahora, ruina: false });
  for (const r of ruinas) ondas.push({ x: r.x, y: r.y, desde: ahora + 0.25, ruina: true });
  $('mensaje').textContent = contar(nuevas, ruinas);
  tono(520, 0.06);
  tono(260, 0.12, 'triangle', 0.08, 0.1);
  if (ruinas.length) [523, 659, 784, 1047].forEach((f, i) => tono(f, 0.14, 'square', 0.05, 0.25 + i * 0.08));
  if (partida.fin) terminar();
  marcador();
}

function contar(nuevas, ruinas) {
  const tipos = Object.keys(LECCIONES).filter(t => nuevas.some(c => c.tipo === t));
  if (ruinas.length > 1) return `¡${ruinas.length} RUINAS DE UNA VEZ!`;
  if (ruinas.length) {
    const [r] = ruinas;
    const sigue = r.brazos.some(b => b.tipo === 'calzada' && !vista(partida, r.x + LADOS[b.lado][0], r.y + LADOS[b.lado][1]));
    if (sigue) aprendidas.add('calzada');
    return `¡RUINA! ${sigue ? 'SALE UNA CALZADA HACIA OTRA.' : HALLAZGO[r.por]}`;
  }
  const leccion = tipos.find(t => !aprendidas.has(t));
  if (leccion) {
    aprendidas.add(leccion);
    return LECCIONES[leccion];
  }
  return tipos.length ? YA_VISTO[tipos[0]] : 'SOLO LLANO. AQUÍ NO HAY PISTAS.';
}

function terminar() {
  jugando = false;
  apunta = null;
  const { gano, halladas, sondas, ultima } = partida;
  cerrarRegistro({ final: gano ? 'gano' : 'perdio', halladas, sondas });
  // La niebla se abre desde la última sonda hasta cubrir todo el planeta.
  reveladas = reveladas.map((t, i) => (t < Infinity ? t : ahora + 0.7 + 0.09 * Math.hypot(i % ANCHO - ultima.x, Math.floor(i / ANCHO) - ultima.y)));
  $('mensaje').textContent = gano
    ? `¡LAS ${RUINAS}! ${sondas > 1 ? `SOBRARON ${sondas} SONDAS` : sondas ? 'SOBRÓ 1 SONDA' : 'CON LA ÚLTIMA SONDA'}.`
    : RUINAS - halladas > 1 ? `FALTARON ${RUINAS - halladas}. MIRA CUÁLES.` : 'FALTÓ 1. MIRA CUÁL.';
  $('salir').disabled = true;
  $('fin').hidden = false;
  if (gano) [523, 659, 784, 1047, 1319].forEach((f, i) => tono(f, 0.2, 'square', 0.05, 0.7 + i * 0.11));
  else [330, 262].forEach((f, i) => tono(f, 0.25, 'triangle', 0.08, 0.5 + i * 0.2));
  // Quien venía tocando rápido no debe pulsar estos botones sin querer.
  for (const id of ['otra', 'terminar']) $(id).disabled = true;
  setTimeout(() => { for (const id of ['otra', 'terminar']) $(id).disabled = false; }, 700);
}

function marcador() {
  $('ruinas').textContent = `${partida.halladas}/${RUINAS}`;
  $('sondas').textContent = partida.sondas;
  $('senal').hidden = !HAY_BRUJULA || !jugando;
  if (HAY_BRUJULA && jugando) $('senal').textContent = `RUINA MÁS CERCANA: AL ${PUNTOS[Reglas.brujula(partida)]}`;
}

// ---------- Controles ----------

$('texto').textContent = `Hay ${RUINAS} ruinas bajo la niebla y tienes ${SONDAS} sondas. Toca el mapa para soltar una: el terreno te dice hacia dónde seguir.`;
$('jugar').onclick = empezar;
$('otra').onclick = empezar;
$('terminar').onclick = () => preguntar('sonda');
$('salir').onclick = () => {
  if (!jugando) return;
  jugando = false;
  cerrarRegistro({ final: 'dejo', halladas: partida.halladas, sondas: partida.sondas });
  preguntar('sonda');
};

function medidas() {
  // Casillas de un número entero de pixeles, para que no queden rendijas entre ellas.
  const densidad = devicePixelRatio || 1;
  const entero = n => Math.floor(n * densidad) / densidad;
  const lado = entero(Math.min(lienzo.clientWidth / ANCHO, lienzo.clientHeight / ALTO));
  return { lado, x0: entero((lienzo.clientWidth - lado * ANCHO) / 2), y0: entero((lienzo.clientHeight - lado * ALTO) / 2) };
}
function casillaEn(e) {
  const { lado, x0, y0 } = medidas();
  const caja = lienzo.getBoundingClientRect();
  const x = Math.floor((e.clientX - caja.left - x0) / lado);
  const y = Math.floor((e.clientY - caja.top - y0) / lado);
  return jugando && Reglas.dentro(x, y) ? { x, y } : null;
}
// Se apunta al apoyar, se corrige arrastrando y se lanza al soltar. Fuera del mapa se cancela.
let apoyado = false;
lienzo.onpointerdown = e => { if (e.isPrimary && e.button === 0) { apoyado = true; apunta = casillaEn(e); } };
lienzo.onpointermove = e => { if (e.isPrimary) apunta = casillaEn(e); };
lienzo.onpointerup = e => {
  if (!e.isPrimary || !apoyado) return;
  apoyado = false;
  const destino = casillaEn(e);
  apunta = e.pointerType === 'mouse' ? destino : null;
  if (destino) lanzar(destino);
};
lienzo.onpointercancel = lienzo.onpointerleave = () => { apoyado = false; apunta = null; };
lienzo.oncontextmenu = e => e.preventDefault();
addEventListener('keydown', e => {
  if (!jugando || e.target.tagName === 'BUTTON') return;
  const lado = ['ArrowUp', 'ArrowRight', 'ArrowDown', 'ArrowLeft'].indexOf(e.key);
  if (lado >= 0) {
    const desde = apunta || partida.ultima;
    const [x, y] = [desde.x + LADOS[lado][0], desde.y + LADOS[lado][1]];
    if (Reglas.dentro(x, y)) apunta = { x, y };
    e.preventDefault();
  } else if ((e.key === 'Enter' || e.key === ' ') && apunta && !e.repeat) {
    lanzar(apunta);
    e.preventDefault();
  }
});

// ---------- Terreno: 12 x 12 pixeles por casilla ----------

const PX = 12;
const NIEBLA = '#10142a';
const terreno = document.createElement('canvas');
[terreno.width, terreno.height] = [ANCHO * PX, ALTO * PX];
const t = terreno.getContext('2d');
const COLOR = {
  suelo: '#3a3a60', grano: '#4a4b78', agua: '#38bdf8', orilla: '#1c6fa8', piedra: '#e0b970', junta: '#8a6a3c', tierra: '#5a4a48',
  monte: '#8490c4', sombra: '#5b6799', nieve: '#ffffff', hoja: '#3dff8b', tallo: '#1f8f5a', oro: '#ffe14d', oroOscuro: '#a8801c',
  cresta: '#ff9a3d', crestaOscura: '#8c4326', hoyo: '#241f38', polvo: '#2d2946',
};
const MONTE = ['............', '.....n......', '....nnn.....', '....mms.....', '...mmmss..n.', '...mmmss.nn.', '..mmmmsssms.', '..mmmmssmms.', '.mmmmmssmmss', '.mmmmmssmmss', 'mmmmmmssmmss', '............'];
const RUINA = ['............', '.....oo.....', '...oooooo...', '.oooooooooo.', '.dddddddddd.', '..oo.oo.oo..', '..oo.oo.oo..', '..oo.oo.oo..', '..od.od.od..', '.oooooooooo.', 'oooooooooooo', '............'];
const LETRA = { n: 'nieve', m: 'monte', s: 'sombra', o: 'oro', d: 'oroOscuro' };

function pintarTerreno() {
  const azar = crearAzar(1);  // solo decora: no dice nada del mapa
  for (let y = 0; y < ALTO; y++) for (let x = 0; x < ANCHO; x++) pintarCasilla(x * PX, y * PX, partida.celdas[indice(x, y)], azar);
}

function pintarCasilla(ox, oy, c, azar) {
  // Recortada a su casilla: si se saliera, delataría lo que hay bajo la niebla vecina.
  const caja = (x, y, w, h, color) => {
    const [a, b] = [Math.max(0, x), Math.max(0, y)];
    t.fillStyle = COLOR[color];
    t.fillRect(ox + a, oy + b, Math.max(0, Math.min(PX, x + w) - a), Math.max(0, Math.min(PX, y + h) - b));
  };
  const dibujo = filas => filas.forEach((fila, y) => [...fila].forEach((l, x) => { if (l !== '.') caja(x, y, 1, 1, LETRA[l]); }));
  // Tramo del centro a un lado, de cierto grueso.
  const tramo = (lado, grueso, color) => {
    const a = 6 - Math.floor(grueso / 2);
    const [dx, dy] = LADOS[lado];
    caja(dx > 0 ? a : dx < 0 ? 0 : a, dy > 0 ? a : dy < 0 ? 0 : a, dx ? 12 - a : grueso, dy ? 12 - a : grueso, color);
  };
  const calzada = lados => {
    for (const l of lados) tramo(l, 6, 'tierra');
    for (const l of lados) tramo(l, 4, 'piedra');
    for (const l of lados) for (const n of [2, 5]) {
      const [dx, dy] = LADOS[l];
      caja(dx ? 6 + dx * n - (dx < 0 ? 1 : 0) : 4, dy ? 6 + dy * n - (dy < 0 ? 1 : 0) : 4, dx ? 1 : 4, dy ? 1 : 4, 'junta');
    }
  };
  const rio = (lados, grueso) => {
    for (const l of lados) tramo(l, grueso + 2, 'orilla');
    for (const l of lados) tramo(l, grueso, 'agua');
  };

  caja(0, 0, PX, PX, c.tipo === 'ceniza' ? 'polvo' : c.tipo === 'borde' || c.por === 'crater' ? 'hoyo' : 'suelo');
  if (c.tipo !== 'borde' && c.tipo !== 'ceniza' && c.por !== 'crater') {
    for (let n = 0; n < 5; n++) caja(Math.floor(azar() * 12), Math.floor(azar() * 12), 1, 1, 'grano');
  }
  if (c.tipo === 'musgo') {
    for (const [x, y] of [[1, 2], [7, 1], [4, 6], [9, 7], [1, 9], [6, 10]]) {
      caja(x, y, 3, 1, 'tallo');
      caja(x + 1, y - 1, 1, 1, 'hoja');
    }
  }
  if (c.tipo === 'montana') dibujo(MONTE);
  if (c.tipo === 'rio') rio(c.brazos, c.caudal < 0.4 ? 2 : c.caudal < 0.7 ? 4 : 6);
  if (c.tipo === 'calzada') calzada(c.brazos);
  if (c.tipo === 'ceniza') {
    // Rayas que van de apagado a brillante conforme se acercan al cráter.
    const largo = Math.max(...c.hacia.map(Math.abs));
    const [dx, dy] = c.hacia.map(v => v / largo);
    for (const corre of [-3, 0, 3]) {
      for (let n = -4; n <= 4; n++) {
        const x = Math.round(5.5 + dx * n - dy * corre);
        const y = Math.round(5.5 + dy * n + dx * corre);
        if (x >= 0 && y >= 0 && x < 12 && y < 12) caja(x, y, 1, 1, n > 1 ? 'cresta' : n > -2 ? 'crestaOscura' : 'sombra');
      }
    }
  }
  if (c.tipo === 'borde') {
    const [hx, hy] = c.hacia;
    // La cresta queda del lado de afuera; las esquinas van recortadas para que se lea redondo.
    if (hx && hy) {
      for (let n = 0; n < 12; n++) {
        const y = hy > 0 ? 11 - n : n;
        caja(hx > 0 ? n : 9 - n, y, 3, 1, 'cresta');
        caja(hx > 0 ? n + 3 : 8 - n, y, 1, 1, 'crestaOscura');
        if (n) caja(hx > 0 ? 0 : 12 - n, y, n, 1, 'polvo');
      }
    } else {
      caja(hx < 0 ? 9 : 0, hy < 0 ? 9 : 0, hx ? 3 : 12, hy ? 3 : 12, 'cresta');
      caja(hx < 0 ? 8 : hx > 0 ? 3 : 0, hy < 0 ? 8 : hy > 0 ? 3 : 0, hx ? 1 : 12, hy ? 1 : 12, 'crestaOscura');
    }
  }
  if (c.tipo === 'ruina') {
    rio(c.brazos.filter(b => b.tipo === 'rio').map(b => b.lado), 6);
    calzada(c.brazos.filter(b => b.tipo === 'calzada').map(b => b.lado));
    dibujo(RUINA);
  }
}

// ---------- Dibujo ----------

let antes = performance.now();
function cuadro(ms) {
  const dt = Math.min((ms - antes) / 1000, 0.1);
  antes = ms;
  ahora = performance.now() / 1000;
  if (partida) dibujar(dt);
  requestAnimationFrame(cuadro);
}

function dibujar(dt) {
  const densidad = devicePixelRatio || 1;
  const ancho = Math.round(lienzo.clientWidth * densidad);
  const alto = Math.round(lienzo.clientHeight * densidad);
  if (lienzo.width !== ancho || lienzo.height !== alto) [lienzo.width, lienzo.height] = [ancho, alto];
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.fillStyle = '#07070f';
  g.fillRect(0, 0, ancho, alto);
  for (let i = 0; i < 70; i++) {
    g.fillStyle = i % 4 ? '#333d66' : '#9aa6d6';
    g.fillRect((i * 197) % ancho, (i * 353) % alto, 2 * densidad, 2 * densidad);
  }
  const { lado, x0, y0 } = medidas();
  const e = lado / PX * densidad;
  g.setTransform(e, 0, 0, e, x0 * densidad, y0 * densidad);  // desde aquí se dibuja en pixeles de terreno
  g.imageSmoothingEnabled = false;
  g.fillStyle = NIEBLA;
  g.fillRect(0, 0, ANCHO * PX, ALTO * PX);

  for (let y = 0; y < ALTO; y++) {
    for (let x = 0; x < ANCHO; x++) {
      const i = indice(x, y);
      const edad = ahora - reveladas[i];
      if (edad > 0) {  // lo oculto ni se dibuja
        g.drawImage(terreno, x * PX, y * PX, PX, PX, x * PX, y * PX, PX, PX);
        if (partida.celdas[i].tipo === 'rio') corriente(x, y, partida.celdas[i]);
        if (!exploradas[i]) { g.fillStyle = 'rgba(7, 7, 15, .45)'; g.fillRect(x * PX, y * PX, PX, PX); }
      }
      if (edad < 0.3) niebla(x, y, edad > 0 ? 1 - edad / 0.3 : 1);
    }
  }
  if (!jugando) for (const r of partida.ruinas) {
    const i = indice(r.x, r.y);
    if (!exploradas[i] && ahora > reveladas[i] && ahora % 0.9 < 0.55) marco(r.x * PX - 1, r.y * PX - 1, PX + 2, PX + 2, '#ffffff', 1.5);
  }
  if (jugando) marcaUltima();
  if (HAY_BRUJULA && jugando) flechas();
  if (apunta && jugando) mira();
  dibujarOndas();
  dibujarNave(dt);
}

// Puntas que corren aguas abajo: hasta en una imagen quieta se ve hacia dónde va el río.
function corriente(x, y, c) {
  const entra = c.brazos.find(b => b !== c.sale);
  g.fillStyle = '#ffffff';
  for (const fase of [0, 0.5]) {
    const n = (ahora * 0.6 + fase) % 1;
    if (entra === undefined && n < 0.5) continue;  // aquí nace: nada llega de atrás
    const lado = n < 0.5 ? (entra + 2) % 4 : c.sale;
    const [dx, dy] = LADOS[lado];
    const corre = Math.round((n - 0.5) * 12);
    const [cx, cy] = [x * PX + 6 + dx * corre, y * PX + 6 + dy * corre];
    for (const [atras, a] of [[0, 0], [1, 1], [1, -1], [2, 2], [2, -2]]) {
      g.fillRect(cx - dx * atras + dy * a - 0.5, cy - dy * atras + dx * a - 0.5, 1, 1);
    }
  }
}

function niebla(x, y, cuanto) {
  const orilla = PX * (1 - cuanto) / 2;
  g.fillStyle = NIEBLA;
  g.fillRect(x * PX + orilla, y * PX + orilla, PX * cuanto + 0.05, PX * cuanto + 0.05);
  if (cuanto < 1) return;
  g.fillStyle = '#1c2344';
  for (let n = 0; n < 4; n++) {
    const corre = Math.floor(ahora * 1.5 + n * 5 + x * 7 + y * 3) % 9;
    g.fillRect(x * PX + corre, y * PX + 1 + n * 3, 3, 1);
  }
  g.fillStyle = '#262f58';
  g.fillRect(x * PX + PX / 2 - 0.5, y * PX + PX / 2 - 0.5, 1, 1);
}

function marco(x, y, w, h, color, grueso) {
  g.strokeStyle = color;
  g.lineWidth = grueso;
  g.strokeRect(x, y, w, h);
}

function marcaUltima() {
  const { x, y } = partida.ultima;
  const [a, b] = [x * PX, y * PX];
  g.fillStyle = '#ffffff';
  for (const [i, j] of [[0, 0], [9, 0], [0, 11], [9, 11]]) g.fillRect(a + i, b + j, 3, 1);
  for (const [i, j] of [[0, 0], [11, 0], [0, 9], [11, 9]]) g.fillRect(a + i, b + j, 1, 3);
}

// Brújula: tres puntas que salen de la última sonda hacia la ruina oculta más cercana.
function flechas() {
  const [dx, dy] = LADOS[Reglas.brujula(partida)];
  const { x, y } = partida.ultima;
  for (let n = 0; n < 3; n++) {
    const lejos = 10 + n * 5;
    const [a, b] = [(x + 0.5) * PX + dx * lejos, (y + 0.5) * PX + dy * lejos];
    g.globalAlpha = 0.4 + 0.6 * Math.max(0, Math.sin(ahora * 5 - n * 0.9));
    g.beginPath();
    g.moveTo(a - dy * 4, b + dx * 4);
    g.lineTo(a + dx * 3.5, b + dy * 3.5);
    g.lineTo(a + dy * 4, b - dx * 4);
    g.lineJoin = 'miter';
    g.strokeStyle = '#07070f'; g.lineWidth = 3; g.stroke();
    g.strokeStyle = '#ffe14d'; g.lineWidth = 1.6; g.stroke();
  }
  g.globalAlpha = 1;
}

// Contorno de lo que abriría la sonda; con una X si ahí ya no hay niebla.
function mira() {
  const sirve = Reglas.porRevelar(partida, apunta.x, apunta.y).length > 0;
  const color = sirve ? '#ffffff' : '#ff3355';
  const zona = Reglas.zona(apunta.x, apunta.y);
  g.fillStyle = color;
  for (const [x, y] of zona) {
    LADOS.forEach(([dx, dy]) => {
      if (zona.some(([a, b]) => a === x + dx && b === y + dy)) return;
      g.fillRect(x * PX + (dx > 0 ? PX - 1 : 0), y * PX + (dy > 0 ? PX - 1 : 0), dx ? 1 : PX, dy ? 1 : PX);
    });
    if (!vista(partida, x, y)) { g.globalAlpha = 0.18; g.fillRect(x * PX, y * PX, PX, PX); g.globalAlpha = 1; }
  }
  if (!sirve) for (let n = 2; n < 10; n++) {
    g.fillRect(apunta.x * PX + n, apunta.y * PX + n, 1.4, 1.4);
    g.fillRect(apunta.x * PX + 11 - n, apunta.y * PX + n, 1.4, 1.4);
  }
}

function dibujarOndas() {
  ondas = ondas.filter(o => ahora - o.desde < (o.ruina ? 0.9 : 0.45));
  for (const o of ondas) {
    const edad = ahora - o.desde;
    if (edad < 0) continue;
    const [cx, cy] = [(o.x + 0.5) * PX, (o.y + 0.5) * PX];
    const n = edad / (o.ruina ? 0.9 : 0.45);
    g.globalAlpha = 1 - n;
    const radio = 4 + n * (o.ruina ? 34 : 18);
    marco(cx - radio, cy - radio, radio * 2, radio * 2, o.ruina ? '#ffe14d' : '#38bdf8', o.ruina ? 2.5 : 1.2);
    if (o.ruina) {
      g.fillStyle = '#ffe14d';
      for (let k = 0; k < 10; k++) g.fillRect(cx + Math.cos(k * 0.628) * radio * 1.1 - 1, cy + Math.sin(k * 0.628) * radio * 1.1 - 1, 2, 2);
    }
    g.globalAlpha = 1;
  }
}

// La nave espera junto a la última sonda, sin tapar lo que reveló.
function dibujarNave(dt) {
  const { x, y } = partida.ultima;
  // Al terminar se va, para dejar ver el mapa.
  const destino = jugando ? { x: x < ANCHO - 1 ? x + 1 : x - 1, y: y > 0 ? y - 1 : y + 1 } : { x, y: -4 };
  const paso = 1 - Math.exp(-dt * 9);
  nave.x += (destino.x - nave.x) * paso;
  nave.y += (destino.y - nave.y) * paso;
  const cx = Math.round((nave.x + 0.5) * PX);
  const cy = Math.round((nave.y + 0.5) * PX + Math.sin(ahora * 2));
  g.globalAlpha = 0.9;
  g.fillStyle = '#e8ecff'; g.fillRect(cx - 1, cy - 3, 3, 1); g.fillRect(cx - 4, cy - 1, 9, 2);
  g.fillStyle = '#38bdf8'; g.fillRect(cx - 2, cy - 2, 5, 1);
  g.fillStyle = ahora % 0.8 < 0.4 ? '#ff3355' : '#5b6799'; g.fillRect(cx - 3, cy + 1, 1, 1); g.fillRect(cx + 3, cy + 1, 1, 1);
  g.globalAlpha = 1;
}

requestAnimationFrame(cuadro);
