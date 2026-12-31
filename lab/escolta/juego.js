import * as R from './reglas.js';
import { TRAMOS } from './niveles.js';
import { variante, semilla, empezarRegistro, anotar, cerrarRegistro, preguntar, tono } from '../comun.js';

const $ = id => document.getElementById(id);
const lienzo = $('tablero');
const g = lienzo.getContext('2d');
const VE_RESULTADO = variante() === 'A';  // lo único que cambia entre A y B
const T_AVANCE = 0.28;                    // segundos de cada parte del turno
const T_GOLPES = 0.5;
const T_TRAMO = 1.1;
const INFO = {
  canon: { nombre: 'cañón', color: '#ff3355', nota: 'Cañón: pega en lo primero que haya en su línea.' },
  mortero: { nombre: 'mortero', color: '#ff9a3d', nota: 'Mortero: cae en la casilla marcada.' },
  erizo: { nombre: 'erizo', color: '#c77dff', nota: 'Erizo: estalla hacia los 4 lados.' },
  doble: { nombre: 'doble', color: '#ff8ad8', nota: 'Doble: dispara a los dos lados.' },
};
const AVISOS = [
  'Empuja al cañón rojo: su disparo se va con él.',
  'NUEVO ' + INFO.mortero.nota,
  'NUEVO ' + INFO.erizo.nota,
  'NUEVO ' + INFO.doble.nota,
];
const NOMBRES = ['arriba', 'derecha', 'abajo', 'izquierda'];

let partida = R.nuevaPartida(1);
let jugando = false;
let escena = foto();    // lo que se dibuja: durante la animación va un turno atrás
let turno = null;       // {r, t, golpeado}: el turno que se está mostrando
let camino = [];        // pasos de este turno
let deshechos = 0;
let sitios = new Map(); // dónde está dibujada cada cosa, para que se deslice
let chispas = [];
let choque = 0;         // cuánto tiembla el tablero

function foto() {
  const p = partida;
  return {
    ruta: p.ruta, avance: p.avance, carga: p.carga, barco: { ...R.carguero(p) }, nave: { ...p.nave }, averiada: p.averiada,
    enemigos: p.enemigos.map(e => ({ ...e })), rocas: p.rocas.map(r => ({ ...r })),
  };
}

// ---------- Partida ----------

function empezar() {
  const s = semilla();
  partida = R.nuevaPartida(s);
  empezarRegistro('escolta', s);
  camino = [];
  deshechos = 0;
  turno = null;
  chispas = [];
  sitios = new Map();
  escena = foto();
  $('aviso').textContent = AVISOS[0];
  $('velo').hidden = true;
  jugando = true;
  pintar();
}

const libre = () => jugando && !turno;

function paso(rumbo) {
  if (!libre()) return false;
  const que = R.mover(partida, rumbo);
  if (!que) {
    tono(110, 0.06);
    if (!partida.pasos) avisar('Sin pasos. Pulsa LISTO o DESHACER.');
    else avisar('No se puede: algo estorba.');
    return false;
  }
  camino.push(NOMBRES[R.RUMBOS.indexOf(rumbo)]);
  tono(que === 'empujar' ? 180 : 420, que === 'empujar' ? 0.1 : 0.04, que === 'empujar' ? 'sawtooth' : 'square');
  if (que === 'empujar') choque = 0.3;
  escena = foto();
  pintar();
  return true;
}

function deshacer() {
  if (!libre() || !R.deshacer(partida)) return;
  camino.pop();
  deshechos++;
  tono(260, 0.05);
  escena = foto();
  pintar();
}

function confirmar() {
  if (!libre()) return;
  const antes = foto();
  const tramo = partida.tramo;
  // Cuántas jugadas buenas había al empezar el turno: sirve para saber si fue difícil o se le pasó.
  const inicio = { ...partida, ...(partida.previos[0] || {}) };
  const { total, buenas, maestras } = R.medirTurno({
    ...inicio, nave: { ...inicio.nave }, enemigos: inicio.enemigos.map(e => ({ ...e })), rocas: inicio.rocas.map(c => ({ ...c })),
  });
  const r = R.confirmar(partida);
  anotar({
    que: 'turno', tramo: tramo + 1, pasos: camino, deshechos, jugadas: total, buenas, maestras,
    perdio: r.carga, tiro: r.caidos.length, recupero: r.recupera, naveGolpeada: r.nave, choco: !!r.embestida, carga: partida.carga,
    enemigos: antes.enemigos.map(e => ({ tipo: e.tipo, x: e.x, y: e.y, ...e.ataque })), nave: antes.nave,
  });
  camino = [];
  deshechos = 0;
  const cierre = r.tramoListo ? T_TRAMO : 0;
  turno = { r, t: 0, golpeado: false, dura: T_AVANCE + T_GOLPES + cierre };
  // El carguero avanza y tu nave se aparta; los demás siguen donde estaban.
  escena = { ...antes, barco: r.barco, nave: r.posNave, avance: antes.avance + 1 };
  tono(90, 0.2, 'triangle', 0.08);
  pintar();
}

const quien = id => INFO[escena.enemigos.find(e => e.id === id).tipo].nombre;
const cajas = n => `${n} caja${n > 1 ? 's' : ''}`;

function contar(r) {
  const partes = [];
  const contra = [...new Set(r.golpes.filter(x => x.a === 'carga').map(x => quien(x.de)))];
  const golpes = r.golpes.filter(x => x.a === 'carga').length;
  if (r.embestida) partes.push(golpes ? `Choque y ${golpes} golpe${golpes > 1 ? 's' : ''}: -${cajas(r.carga)}.` : 'El carguero chocó: -1 caja.');
  else if (golpes) partes.push(contra.length > 1 ? `${golpes} golpes: -${cajas(golpes)}.` : `Te dio un ${contra[0]}: -${cajas(golpes)}.`);
  if (r.caidos.length === 1 && !r.carga) {
    const x = r.golpes.find(y => y.a === r.caidos[0]);
    partes.push(`¡${quien(x.de)} tiró a ${quien(x.a)}!`.replace(/[a-z]/, l => l.toUpperCase()));
  } else if (r.caidos.length) partes.push(r.caidos.length === 1 ? 'Cae 1.' : r.carga ? `Caen ${r.caidos.length}.` : `¡Caen ${r.caidos.length} a la vez!`);
  if (r.caidos.length && !r.carga && partida.caidos === r.caidos.length && !r.recupera) partes.push(`Cada ${R.POR_CAJA} reparan una caja.`);
  if (r.recupera) partes.push(`Reparas ${r.recupera}.`);
  if (r.nave && partes.length < 2) partes.push(`Nave averiada: ${R.PASOS_AVERIADA} pasos.`);
  return partes.join(' ') || 'Nadie salió golpeado.';
}

// Momento en que caen los golpes: un solo efecto, más fuerte si cayeron varios enemigos.
function caenGolpes() {
  const { r } = turno;
  turno.golpeado = true;
  escena.carga = Math.max(0, escena.carga - r.carga);
  const rotos = new Set(r.golpes.filter(x => x.a === 'roca').map(x => `${x.x},${x.y}`));
  for (const x of r.golpes) if (x.a !== 'carga' && x.a !== 'nave') estallar(x, x.a === 'roca' ? '#6a7096' : '#ffe14d', x.a === 'roca' ? 6 : 16);
  if (r.carga) estallar(r.barco, '#ff3355', 14);
  if (r.nave) estallar(r.posNave, '#3dff8b', 8);
  $('aviso').textContent = contar(r);
  escena.enemigos = escena.enemigos.map(e => ({ ...e, caido: r.caidos.includes(e.id) || e.tipo === 'erizo' || (r.embestida && e.id === r.embestida.id) }));
  escena.rocas = escena.rocas.filter(c => !rotos.has(`${c.x},${c.y}`) && !(c.x === r.barco.x && c.y === r.barco.y));
  choque = Math.min(1, r.carga * 0.6 + r.caidos.length * 0.35);
  if (r.carga) tono(80, 0.35, 'sawtooth', 0.09);
  r.caidos.forEach((_, i) => { tono(520 + i * 180, 0.12, 'square', 0.06, i * 0.09); tono(780 + i * 180, 0.12, 'square', 0.05, 0.06 + i * 0.09); });
  if (r.tramoListo) [523, 659, 784].forEach((f, i) => tono(f, 0.14, 'square', 0.05, 0.3 + i * 0.1));
  pintar();
}

function acabarTurno() {
  const { r } = turno;
  turno = null;
  if (partida.fin) return terminar(r);
  if (r.tramoListo) {
    sitios = new Map();
    $('aviso').textContent = AVISOS[partida.tramo];
  }
  escena = foto();
  pintar();
}

function terminar(r) {
  jugando = false;
  const { gano, carga, caidos, turnos, tramo } = partida;
  const culpable = r.golpes.find(x => x.a === 'carga');
  cerrarRegistro({ final: gano ? 'gano' : 'perdio', carga, caidos, turnos, tramo: tramo + 1 });
  const cayeron = caidos === 1 ? 'Un enemigo cayó' : `${caidos} enemigos cayeron`;
  $('titulo').textContent = gano ? '¡LLEGÓ!' : 'SIN CARGA';
  $('texto').textContent = gano
    ? `El carguero salió con ${carga} de ${R.CARGA} cajas. ${cayeron} por golpes de los suyos.`
    : `Perdiste la última caja en el tramo ${tramo + 1} de ${TRAMOS.length} por ${culpable ? `un ${quien(culpable.de)}` : 'un choque'}. ${cayeron} por golpes de los suyos.`;
  $('jugar').textContent = 'OTRA VEZ';
  $('terminar').hidden = false;
  $('velo').hidden = false;
  if (gano) [523, 659, 784, 1046].forEach((f, i) => tono(f, 0.2, 'square', 0.05, i * 0.12));
  else [220, 165, 110].forEach((f, i) => tono(f, 0.25, 'sawtooth', 0.05, i * 0.15));
  // Quien venía tocando rápido no debe pulsar estos botones sin querer.
  for (const id of ['jugar', 'terminar']) $(id).disabled = true;
  setTimeout(() => { for (const id of ['jugar', 'terminar']) $(id).disabled = false; }, 700);
}

// ---------- Controles ----------

const avisar = texto => { $('aviso').textContent = texto; };

$('jugar').onclick = empezar;
$('terminar').onclick = () => preguntar('escolta');
$('deshacer').onclick = () => { $('deshacer').blur(); deshacer(); };
$('listo').onclick = () => { $('listo').blur(); confirmar(); };
$('salir').onclick = () => {
  if (!jugando) return;
  jugando = false;
  turno = null;
  cerrarRegistro({ final: 'dejo', carga: partida.carga, caidos: partida.caidos, turnos: partida.turnos, tramo: partida.tramo + 1 });
  preguntar('escolta');
};

const TECLAS = { ArrowUp: 0, ArrowRight: 1, ArrowDown: 2, ArrowLeft: 3, w: 0, d: 1, s: 2, a: 3 };
addEventListener('keydown', e => {
  if (!libre() || e.repeat || e.ctrlKey || e.metaKey || e.altKey) return;
  if (e.key in TECLAS) paso(R.RUMBOS[TECLAS[e.key]]);
  else if (e.key === 'z' || e.key === 'Backspace') deshacer();
  else if ((e.key === 'Enter' || e.key === ' ') && document.activeElement.tagName !== 'BUTTON') confirmar();
  else return;
  e.preventDefault();
});

// Camino más corto por casillas vacías, sin empujar nada.
function ruta(x, y) {
  const p = partida;
  const clave = c => `${c.x},${c.y}`;
  const estorba = new Set([R.carguero(p), ...p.enemigos, ...p.rocas].map(clave));
  const vistas = new Set([clave(p.nave)]);
  let frente = [{ ...p.nave, pasos: [] }];
  for (let n = 0; n < p.pasos; n++) {
    const sigue = [];
    for (const c of frente) for (const r of R.RUMBOS) {
      const d = { x: c.x + r.dx, y: c.y + r.dy, pasos: [...c.pasos, r] };
      if (!R.dentro(d.x, d.y) || estorba.has(clave(d)) || vistas.has(clave(d))) continue;
      if (d.x === x && d.y === y) return d.pasos;
      vistas.add(clave(d));
      sigue.push(d);
    }
    frente = sigue;
  }
  return null;
}

function tocar(x, y) {
  const p = partida;
  if (!R.dentro(x, y)) return;
  const dx = x - p.nave.x;
  const dy = y - p.nave.y;
  if (!dx && !dy) return;
  const e = p.enemigos.find(q => q.x === x && q.y === y);
  if (Math.abs(dx) + Math.abs(dy) === 1) paso(R.RUMBOS.find(r => r.dx === dx && r.dy === dy));
  else if (e) avisar(INFO[e.tipo].nota);
  else if (p.rocas.some(c => c.x === x && c.y === y)) avisar('Roca: detiene un golpe y se rompe. También se empuja.');
  else {
    const pasos = ruta(x, y);
    if (pasos) pasos.forEach(paso);
    else avisar(p.pasos ? 'Queda muy lejos para este turno.' : 'Sin pasos. Pulsa LISTO o DESHACER.');
  }
}

// Tocar una casilla o deslizar el dedo hacia un lado.
let apoyo = null;
lienzo.onpointerdown = e => { apoyo = { x: e.offsetX, y: e.offsetY }; };
lienzo.onpointercancel = () => { apoyo = null; };
lienzo.onpointerup = e => {
  if (!apoyo || !libre()) return;
  const dx = e.offsetX - apoyo.x;
  const dy = e.offsetY - apoyo.y;
  const { lado, x0, y0 } = medidas();
  if (Math.max(Math.abs(dx), Math.abs(dy)) > 28) {
    const horizontal = Math.abs(dx) > Math.abs(dy);
    paso(R.RUMBOS.find(r => (horizontal ? r.dx === Math.sign(dx) : r.dy === Math.sign(dy))));
  } else tocar(Math.floor((apoyo.x - x0) / lado), Math.floor((apoyo.y - y0) / lado));
  apoyo = null;
};

function pintar() {
  const p = partida;
  const t = turno ? turno.r : null;
  $('carga').textContent = `${escena.carga}/${R.CARGA}`;
  $('tramo').textContent = `${jugando && turno?.r.tramoListo && !p.fin ? p.tramo : p.tramo + 1}/${TRAMOS.length}`;
  $('pasos').textContent = `PASOS ${t ? 0 : p.pasos}`;
  $('caidos').textContent = `REPARA ${p.restos}/${R.POR_CAJA}`;
  $('salida').textContent = `SALIDA: ${escena.ruta.length - 1 - escena.avance}`;
  $('deshacer').disabled = !libre() || !p.previos.length;
  $('listo').disabled = !libre();
  if (!VE_RESULTADO) return;
  const r = t || R.resolver(p);
  const partes = [];
  if (r.carga) partes.push(`-${cajas(r.carga)}`);
  if (r.caidos.length) partes.push(`${r.caidos.length === 1 ? 'cae' : 'caen'} ${r.caidos.length}`);
  if (r.nave) partes.push('te dan');
  $('pronostico').textContent = (partes.length > 2 ? '' : 'ASÍ QUEDA: ') + (partes.join(', ') || 'sin golpes');
  $('pronostico').className = r.carga ? 'mal' : r.caidos.length ? 'bien' : '';
}
$('pronostico').hidden = !VE_RESULTADO;

// ---------- Dibujo ----------

const NAVE = '....v....|...vvv...|...vwv...|..vvwvv..|.vvvvvvv.|vvvvvvvvv|vv.vvv.vv|v..a.a..v';
const CANON = '.........|..eeeee..|.eeeeeee.|.eoeeeoe.|.eeeeeee.|.eeeeeee.|..eeeee..|..n...n..';
const MORTERO = '..nnnnn..|.ennnnne.|.eeeeeee.|eeoeeeoee|eeeeeeeee|.eeeeeee.|..eeeee..|.nn...nn.';
const ERIZO = 'e...e...e|.e.eee.e.|..eeeee..|.eeoeoee.|eeeeeeeee|.eeeeeee.|..eeeee..|.e.eee.e.|e...e...e';
const DOBLE = '.........|...eee...|..eeeee..|eeeoeoeee|eeeeeeeee|..eeeee..|...eee...|...n.n...';
const ROCA = '..mmmm...|.mmmmmmm.|mmlmmmmmm|mmmmmmlmm|mlmmmmmmm|mmmmmlmm.|.mmmmmm..';
const TINTA = { v: '#3dff8b', w: '#e8ecff', a: '#ffe14d', n: '#333d66', o: '#07070f', m: '#5b6799', l: '#9aa6d6' };
const FORMAS = { canon: CANON, mortero: MORTERO, erizo: ERIZO, doble: DOBLE };

function medidas() {
  const lado = Math.floor(Math.min((lienzo.clientWidth - 4) / R.ANCHO, (lienzo.clientHeight - 4) / R.ALTO));
  return { lado, x0: Math.floor((lienzo.clientWidth - lado * R.ANCHO) / 2), y0: Math.floor((lienzo.clientHeight - lado * R.ALTO) / 2) };
}

function mapa(texto, cx, cy, px, color = '#fff') {
  const filas = texto.split('|');
  filas.forEach((fila, j) => [...fila].forEach((c, i) => {
    if (c === '.') return;
    g.fillStyle = TINTA[c] || color;
    g.fillRect(cx + (i - 4.5) * px, cy + (j - filas.length / 2) * px, px + 0.3, px + 0.3);
  }));
}

function estallar({ x, y }, color, cuantas) {
  for (let i = 0; i < cuantas; i++) {
    const a = Math.random() * 6.28;
    const v = 0.8 + Math.random() * 2;
    chispas.push({ x: x + 0.5, y: y + 0.5, vx: Math.cos(a) * v, vy: Math.sin(a) * v, color, vida: 0.55 });
  }
}

// Posición dibujada: se acerca a la real en vez de saltar.
function sitio(clave, { x, y }, dt) {
  const s = sitios.get(clave) || { x, y };
  const k = Math.min(1, dt * 16);
  s.x += (x - s.x) * k;
  s.y += (y - s.y) * k;
  sitios.set(clave, s);
  return s;
}

let antes = performance.now();
function cuadro(ahora) {
  const dt = Math.min((ahora - antes) / 1000, 0.1);
  antes = ahora;
  if (turno && jugando) {
    turno.t += dt;
    if (!turno.golpeado && turno.t >= T_AVANCE) caenGolpes();
    if (turno.t >= turno.dura) acabarTurno();
  }
  dibujar(ahora / 1000, dt);
  requestAnimationFrame(cuadro);
}

function dibujar(t, dt) {
  const densidad = devicePixelRatio || 1;
  const ancho = Math.round(lienzo.clientWidth * densidad);
  const alto = Math.round(lienzo.clientHeight * densidad);
  if (lienzo.width !== ancho || lienzo.height !== alto) [lienzo.width, lienzo.height] = [ancho, alto];
  const { lado, x0, y0 } = medidas();
  choque = Math.max(0, choque - dt * 3);
  const tiembla = () => (Math.random() - 0.5) * choque * 8;
  g.setTransform(densidad, 0, 0, densidad, 0, 0);
  g.fillStyle = '#070b1c';
  g.fillRect(0, 0, lienzo.clientWidth, lienzo.clientHeight);
  g.setTransform(densidad, 0, 0, densidad, (x0 + tiembla()) * densidad, (y0 + tiembla()) * densidad);
  const px = lado / 13;
  const centro = c => [(c.x + 0.5) * lado, (c.y + 0.5) * lado];
  const golpeando = turno?.golpeado;

  for (let x = 0; x < R.ANCHO; x++) for (let y = 0; y < R.ALTO; y++) {
    g.fillStyle = (x + y) % 2 ? '#0d1128' : '#10152f';
    g.fillRect(x * lado + 1, y * lado + 1, lado - 2, lado - 2);
  }
  dibujarRuta(lado, centro, t);
  if (!golpeando) for (const e of escena.enemigos) dibujarAmenaza(e, lado, centro, t);

  for (const c of escena.rocas) mapa(ROCA, ...centro(c), px);
  // Las casillas a donde puedes dar el siguiente paso.
  if (libre()) for (const r of R.RUMBOS) {
    const que = R.queHace(partida, r);
    if (!que) continue;
    const [x, y] = centro({ x: partida.nave.x + r.dx, y: partida.nave.y + r.dy });
    g.strokeStyle = '#3dff8b';
    g.lineWidth = 2;
    if (que === 'mover') g.strokeRect(x - 4, y - 4, 8, 8);
    else {  // empujar: esquinas alrededor de lo que se mueve
      const m = lado / 2 - 4;
      for (const [sx, sy] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) {
        g.beginPath();
        g.moveTo(x + sx * m, y + sy * (m - 9)); g.lineTo(x + sx * m, y + sy * m); g.lineTo(x + sx * (m - 9), y + sy * m);
        g.stroke();
      }
    }
  }
  dibujarBarco(centro(sitio('barco', escena.barco, dt)), lado, escena.carga, 1);
  for (const e of escena.enemigos) {
    if (e.caido) continue;
    const [x, y] = centro(sitio(e.id, e, dt));
    if (e.tipo === 'canon' || e.tipo === 'doble') {
      g.fillStyle = '#9aa6d6';
      const { dx, dy } = e.ataque || { dx: 0, dy: 0 };
      for (const s of e.tipo === 'doble' ? [1, -1] : [1]) g.fillRect(x + s * dx * px * 4.5 - px * 1.3, y + s * dy * px * 4.5 - px * 1.3, px * 2.6, px * 2.6);
    }
    mapa(FORMAS[e.tipo], x, y, px, INFO[e.tipo].color);
  }
  const [nx, ny] = centro(sitio('nave', escena.nave, dt));
  g.globalAlpha = escena.averiada && Math.sin(t * 12) > 0.3 ? 0.5 : 1;
  mapa(NAVE, nx, ny, px);
  g.globalAlpha = 1;

  if (turno) dibujarGolpes(lado, centro);
  else if (VE_RESULTADO && jugando) dibujarResultado(R.resolver(partida), lado, centro);

  chispas = chispas.filter(c => (c.vida -= dt) > 0);
  for (const c of chispas) {
    c.x += c.vx * dt;
    c.y += c.vy * dt;
    g.fillStyle = c.color;
    g.fillRect(c.x * lado - 3, c.y * lado - 3, 6, 6);
  }
  if (golpeando && turno.r.tramoListo && turno.t > T_AVANCE + T_GOLPES * 0.6) letrero('¡TRAMO LISTO!', R.ANCHO * lado / 2, R.ALTO * lado / 2, '#3dff8b', 30);
}

function letrero(texto, x, y, color, tam) {
  g.font = `${tam}px Arcade, monospace`;
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  const w = g.measureText(texto).width + 8;
  g.fillStyle = '#07070f';
  g.fillRect(x - w / 2, y - tam * 0.55, w, tam * 1.1);
  g.fillStyle = color;
  g.fillText(texto, x, y + 1);
}

function dibujarRuta(lado, centro, t) {
  const resto = escena.ruta.slice(escena.avance);
  g.fillStyle = '#38bdf8';
  for (let i = 0; i + 1 < resto.length; i++) {
    const [x1, y1] = centro(resto[i]);
    const [x2, y2] = centro(resto[i + 1]);
    for (let k = 0; k < (i + 2 < resto.length ? 4 : 2); k++) g.fillRect(x1 + (x2 - x1) * (k + 0.5) / 4 - 2, y1 + (y2 - y1) * (k + 0.5) / 4 - 2, 4, 4);
  }
  const [sx, sy] = centro(escena.ruta.at(-1));
  g.strokeStyle = '#3dff8b';
  g.lineWidth = 3;
  g.strokeRect(sx - lado / 2 + 3, sy - lado / 2 + 3, lado - 6, lado - 6);
  if (resto.length > 2 || turno) {
    g.fillStyle = '#3dff8b';
    g.font = `${Math.round(lado * 0.21)}px Arcade, monospace`;
    g.textAlign = 'center';
    g.textBaseline = 'middle';
    g.fillText('SALIDA', sx, sy);
  }
  if (turno || resto.length < 2) return;
  // La casilla donde estará el carguero cuando caigan los golpes.
  const [x, y] = centro(resto[1]);
  dibujarBarco([x, y], lado, escena.carga, 0.28 + 0.08 * Math.sin(t * 4));
  g.strokeStyle = '#38bdf8';
  g.lineWidth = 3;
  g.setLineDash([8, 6]);
  g.strokeRect(x - lado / 2 + 5, y - lado / 2 + 5, lado - 10, lado - 10);
  g.setLineDash([]);
}

// El carguero lleva a la vista las cajas que le quedan.
function dibujarBarco([x, y], lado, carga, alfa) {
  const u = lado / 13;
  g.globalAlpha = alfa;
  g.fillStyle = '#9aa6d6';
  g.fillRect(x - 5 * u, y - 5 * u, 10 * u, 10 * u);
  g.fillStyle = '#38bdf8';
  g.fillRect(x - 5 * u, y - 5 * u, 10 * u, u);
  g.fillRect(x - 5 * u, y + 4 * u, 10 * u, u);
  for (let i = 0; i < R.CARGA; i++) {
    g.fillStyle = i < carga ? '#ffe14d' : '#1c2140';
    g.fillRect(x + (i % 2 ? 0.4 : -3.9) * u, y + (i > 1 ? 0.3 : -3.6) * u, 3.5 * u, 3.3 * u);
  }
  g.globalAlpha = 1;
}

// Lo que un enemigo anuncia: casillas marcadas con su color y cómo llega el ataque.
function dibujarAmenaza(e, lado, centro, t) {
  const { color } = INFO[e.tipo];
  const [ex, ey] = centro(e);
  for (const linea of R.trayectorias(e)) {
    const fin = linea.at(-1);
    const [fx, fy] = centro(fin);
    g.fillStyle = color;
    g.globalAlpha = 0.17;
    for (const c of linea) g.fillRect(c.x * lado + 2, c.y * lado + 2, lado - 4, lado - 4);
    g.globalAlpha = 0.9;
    g.strokeStyle = color;
    g.lineWidth = 3;
    if (e.tipo === 'mortero') {
      for (let k = 2; k < 9; k++) {
        const f = k / 9;
        g.fillRect(ex + (fx - ex) * f - 2, ey + (fy - ey) * f - Math.sin(f * 3.14) * lado * 0.35 - 2, 4, 4);
      }
      const m = lado * 0.36;
      g.strokeRect(fx - m, fy - m, 2 * m, 2 * m);
      g.beginPath();
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { g.moveTo(fx + dx * m * 0.55, fy + dy * m * 0.55); g.lineTo(fx + dx * m * 1.3, fy + dy * m * 1.3); }
      g.stroke();
    } else {
      // Puntas de flecha que avanzan hacia donde va el golpe.
      const dx = Math.sign(fx - ex);
      const dy = Math.sign(fy - ey);
      const puntas = e.tipo === 'erizo' ? [0.75] : linea.flatMap((_, i) => [i + 0.6, i + 1.1]);
      const corre = e.tipo === 'erizo' ? 0 : (t * 0.8 % 0.4);
      const a = lado * 0.1;
      g.beginPath();
      for (const d of puntas) {
        const x = ex + dx * (d + corre) * lado;
        const y = ey + dy * (d + corre) * lado;
        g.moveTo(x - dx * a - dy * a, y - dy * a - dx * a);
        g.lineTo(x, y);
        g.lineTo(x - dx * a + dy * a, y - dy * a + dx * a);
      }
      g.stroke();
    }
    g.globalAlpha = 1;
  }
}

// Durante el turno: por dónde pasó cada golpe hasta donde pegó.
function dibujarGolpes(lado, centro) {
  const f = (turno.t - T_AVANCE) / T_GOLPES;
  if (f < 0 || f > 0.6) return;
  g.globalAlpha = 1 - f;
  g.lineWidth = lado * 0.12;
  for (const e of escena.enemigos) {
    if (e.id === turno.r.embestida?.id) continue;
    const propios = turno.r.golpes.filter(x => x.de === e.id);
    for (const linea of R.trayectorias(e)) {
      const fin = linea.find(c => propios.some(x => x.x === c.x && x.y === c.y)) || linea.at(-1);
      g.strokeStyle = INFO[e.tipo].color;
      g.beginPath();
      g.moveTo(...centro(e));
      g.lineTo(...centro(fin));
      g.stroke();
    }
  }
  g.globalAlpha = 1;
}

// Solo en A: quién recibe cada golpe si confirmas ahora.
function dibujarResultado(r, lado, centro) {
  const tam = Math.max(14, Math.round(lado * 0.26));
  const abajo = lado * 0.33;
  for (const id of r.caidos) {
    const [x, y] = centro(partida.enemigos.find(e => e.id === id));
    letrero('CAE', x, y + abajo, '#ffe14d', tam);
  }
  for (const c of r.golpes) if (c.a === 'roca') letrero('ROMPE', ...centro(c).map((v, i) => v + (i ? abajo : 0)), '#9aa6d6', tam);
  if (r.nave) {
    const [x, y] = centro(r.posNave);
    letrero('GOLPE', x, y + abajo, '#3dff8b', tam);
  }
  if (r.carga) {
    const [x, y] = centro(r.barco);
    letrero(`-${r.carga}`, x, y, '#ff5570', tam * 1.7);
  }
}

pintar();
requestAnimationFrame(cuadro);
