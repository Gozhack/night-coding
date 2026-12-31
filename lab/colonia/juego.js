import * as Reglas from './reglas.js';
import { variante, empezarRegistro, anotar, cerrarRegistro, preguntar, tono } from '../comun.js';

const $ = id => document.getElementById(id);
const lienzo = $('colonia');
const g = lienzo.getContext('2d');
const VE_METAS = variante() === 'A';  // lo único que cambia entre A y B
const { PUESTOS, PIEZAS_COHETE, COSTO_MEJORA } = Reglas;
const CADA_FOTO = 15;                 // segundos entre apuntes de cómo va la colonia
const DESPEGUE = 3;                   // segundos que dura la animación final
const INFO = {
  mina: { nombre: 'MINERAL', receta: 'PICA LA ROCA', falta: '' },
  horno: { nombre: 'METAL', receta: 'USA 2 MINERAL', falta: 'FALTA MINERAL' },
  cohete: { nombre: 'COHETE', receta: 'USA 1 METAL', falta: 'FALTA METAL' },
};

let colonia = Reglas.nuevaPartida();
let jugando = false;
let metaActual = 0;
let toques = { mina: 0, horno: 0, cohete: 0 };
let siguienteFoto = CADA_FOTO;
let flotantes = [];   // {x, y, texto, color, vida}
let golpe = { mina: 0, horno: 0, cohete: 0 };
let despegue = null;  // segundos desde que despegó

// ---------- Partida ----------

function empezar() {
  colonia = Reglas.nuevaPartida();
  empezarRegistro('colonia', 0);
  metaActual = 0;
  toques = { mina: 0, horno: 0, cohete: 0 };
  siguienteFoto = CADA_FOTO;
  flotantes = [];
  despegue = null;
  $('velo').hidden = true;
  jugando = true;
  pintar();
}

function trabajar(puesto) {
  if (!jugando) return;
  const hechos = Reglas.tocar(colonia, puesto);
  toques[puesto]++;
  golpe[puesto] = 1;
  flotar(puesto, hechos ? `+${hechos}` : INFO[puesto].falta, hechos ? '#ffffff' : '#ff3355');
  tono(hechos ? { mina: 220, horno: 330, cohete: 440 }[puesto] : 110, 0.05);
  revisar();
}

// Construir, mandar, quitar y mejorar: si se pudo, se apunta y suena.
function ordenar(que, puesto) {
  if (!jugando || !Reglas[que](colonia, puesto)) return;
  anotar({ que, puesto, ...foto() });
  if (que === 'construir') [330, 440].forEach((f, i) => tono(f, 0.08, 'square', 0.05, i * 0.07));
  else if (que === 'mejorar') [523, 659, 784].forEach((f, i) => tono(f, 0.1, 'square', 0.05, i * 0.07));
  else tono(que === 'mandar' ? 520 : 260, 0.05);
  revisar();
}

const foto = () => ({
  t: Math.round(colonia.tiempo), mineral: colonia.mineral, metal: colonia.metal, piezas: colonia.piezas,
  libres: colonia.libres, robots: { ...colonia.robots }, toques: { ...toques },
  parados: PUESTOS.filter(q => colonia.parado[q]),
});

function revisar() {
  while (VE_METAS && metaActual < Reglas.METAS.length - 1 && Reglas.METAS[metaActual].va(colonia) >= Reglas.METAS[metaActual].de) {
    metaActual++;
    tono(660, 0.12, 'square', 0.05, 0.1);
  }
  if (colonia.fin && jugando) {
    jugando = false;
    despegue = 0;
    cerrarRegistro({ final: 'gano', tiempo: Math.round(colonia.tiempo), aMano: colonia.aMano, porRobots: colonia.porRobots, ...foto() });
    for (let i = 0; i < 14; i++) tono(70 + i * 9, 0.25, 'sawtooth', 0.06, i * 0.16);
    setTimeout(terminar, DESPEGUE * 1000);
  }
  pintar();
}

function terminar() {
  const s = Math.round(colonia.tiempo);
  const parte = Math.round(100 * colonia.porRobots / (colonia.porRobots + colonia.aMano));
  $('titulo').textContent = '¡DESPEGÓ!';
  $('texto').textContent = `Lo lograste en ${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')} con ${Reglas.totalRobots(colonia)} robots. Ellos hicieron el ${parte}% del trabajo.`;
  $('jugar').textContent = 'OTRA COLONIA';
  $('terminar').hidden = false;
  $('velo').hidden = false;
  // Quien venía tocando rápido no debe pulsar estos botones sin querer.
  for (const id of ['jugar', 'terminar']) $(id).disabled = true;
  setTimeout(() => { for (const id of ['jugar', 'terminar']) $(id).disabled = false; }, 700);
}

// ---------- Controles ----------

function crearBoton(padre, clase, alPulsar, etiqueta) {
  const b = document.createElement('button');
  b.className = clase;
  if (etiqueta) b.setAttribute('aria-label', etiqueta);
  b.onclick = alPulsar;
  padre.append(b);
  return b;
}

const controles = {};
for (const q of PUESTOS) {
  const fila = document.createElement('div');
  fila.className = 'puesto';
  $('puestos').append(fila);
  // Se responde al apoyar el dedo, no al soltarlo: así cuentan los toques rápidos.
  const trabajo = crearBoton(fila, 'trabajo', e => { if (e.detail === 0) trabajar(q); });
  trabajo.onpointerdown = () => trabajar(q);
  trabajo.innerHTML = '<b></b><small></small>';
  const menos = crearBoton(fila, '', () => ordenar('quitar', q), `Quitar un robot de ${INFO[q].nombre}`);
  menos.textContent = '-';
  const cuantos = document.createElement('span');
  fila.append(cuantos);
  const mas = crearBoton(fila, '', () => ordenar('mandar', q), `Mandar un robot a ${INFO[q].nombre}`);
  mas.textContent = '+';
  const mejora = crearBoton($('mejoras'), '', () => ordenar('mejorar', q), `Doblar el ritmo de ${INFO[q].nombre}`);
  mejora.textContent = INFO[q].nombre;
  controles[q] = { nombre: trabajo.firstChild, nota: trabajo.lastChild, menos, cuantos, mas, mejora };
}
$('construir').onclick = () => ordenar('construir');
$('jugar').onclick = empezar;
$('terminar').onclick = () => preguntar('colonia');
$('salir').onclick = () => {
  if (!jugando) return;
  jugando = false;
  cerrarRegistro({ final: 'dejo', tiempo: Math.round(colonia.tiempo), ...foto() });
  preguntar('colonia');
};
lienzo.onpointerdown = e => {
  const x = (e.offsetX - lienzo.clientWidth / 2) / escala() + ANCHO / 2;
  if (x >= 0 && x < ANCHO) trabajar(PUESTOS[Math.floor(x / (ANCHO / 3))]);
};

const poner = (nodo, texto) => { if (nodo.textContent !== texto) nodo.textContent = texto; };

function pintar() {
  const c = colonia;
  const costo = Reglas.costoRobot(c);
  poner($('mineral'), String(c.mineral));
  poner($('metal'), String(c.metal));
  poner($('avance'), `COHETE ${Math.floor(100 * c.piezas / PIEZAS_COHETE)}%`);
  poner($('libres'), c.libres ? `LIBRES ${c.libres}: USA +` : `ROBOTS ${Reglas.totalRobots(c)}`);
  $('libres').className = c.libres ? 'hay' : '';
  poner($('construir'), `ROBOT NUEVO: ${costo} MINERAL`);
  $('construir').disabled = !jugando || c.mineral < costo;
  for (const q of PUESTOS) {
    const { nombre, nota, menos, cuantos, mas, mejora } = controles[q];
    const ritmo = Reglas.ritmo(c, q);
    poner(nombre, INFO[q].nombre + (ritmo ? ` ${ritmo}/s` : ''));
    poner(nota, c.parado[q] ? INFO[q].falta : INFO[q].receta);
    nota.className = c.parado[q] ? 'parado' : '';
    poner(cuantos, String(c.robots[q]));
    menos.disabled = !c.robots[q];
    mas.disabled = !c.libres;
    mejora.className = c.mejoras[q] ? 'lista' : '';
    mejora.disabled = !jugando || c.mejoras[q] || c.metal < COSTO_MEJORA;
  }
  if (VE_METAS) {
    const m = Reglas.METAS[metaActual];
    poner($('meta'), `META: ${m.texto}` + (m.de > 1 && m.de < PIEZAS_COHETE ? ` ${Math.min(m.va(c), m.de)}/${m.de}` : ''));
  }
}
$('meta').hidden = !VE_METAS;
$('precio').textContent = `DOBLE RITMO: ${COSTO_MEJORA} METAL`;

// ---------- Dibujo ----------

const ANCHO = 360;
const ALTO = 190;
const SUELO = 150;
const CENTRO = { mina: 60, horno: 180, cohete: 300 };
const ROCA = '..mmmm...|.mmmmmmm.|mmcmmmmmm|mmmmmcmmm|mcmmmmmcm|mmmmcmmmm';
const HORNO = '..gg.....|..gg.....|.ggggggg.|ggggggggg|ggfffffgg|ggfffffgg|ggfffffgg';
const COHETE = '....r....|...rrr...|..bbbbb..|..bbbbb..|..bvvvb..|..bvvvb..|..bbbbb..|..bbbbb..|..bbbbb..|..bbbbb..|..bbbbb..|.rbbbbbr.|rrbbbbbrr|rr.ggg.rr';
const TINTA = { m: '#5b6799', c: '#38bdf8', g: '#6a7096', f: '#ff9a3d', r: '#ff3355', b: '#e8ecff', v: '#38bdf8' };

const escala = () => Math.min(lienzo.clientWidth / ANCHO, lienzo.clientHeight / ALTO);

function mapa(texto, x, piso, px, color = c => TINTA[c]) {
  const filas = texto.split('|');
  filas.forEach((fila, j) => [...fila].forEach((c, i) => {
    if (c === '.') return;
    g.fillStyle = color(c, j, filas.length);
    g.fillRect(x + (i - 4.5) * px, piso - (filas.length - j) * px, px + 0.3, px + 0.3);
  }));
}

function flotar(puesto, texto, color) {
  flotantes.push({ x: CENTRO[puesto] + (Math.random() - 0.5) * 30, y: 74, texto, color, vida: 0.7 });
  if (flotantes.length > 14) flotantes.shift();
}

let antes = performance.now();
function cuadro(ahora) {
  const dt = Math.min((ahora - antes) / 1000, 0.1);  // con la página oculta, la colonia se detiene
  antes = ahora;
  if (jugando) {
    Reglas.avanzar(colonia, dt);
    if (colonia.tiempo >= siguienteFoto) {
      anotar({ que: 'foto', ...foto() });
      siguienteFoto += CADA_FOTO;
    }
    revisar();
  }
  if (despegue !== null) despegue += dt;
  dibujar(ahora / 1000, dt);
  requestAnimationFrame(cuadro);
}

function dibujar(t, dt) {
  const densidad = devicePixelRatio || 1;
  const ancho = Math.round(lienzo.clientWidth * densidad);
  const alto = Math.round(lienzo.clientHeight * densidad);
  if (lienzo.width !== ancho || lienzo.height !== alto) [lienzo.width, lienzo.height] = [ancho, alto];
  const e = escala() * densidad;
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.fillStyle = '#070b1c';
  g.fillRect(0, 0, ancho, alto);
  g.setTransform(e, 0, 0, e, ancho / 2 - ANCHO / 2 * e, alto - ALTO * e);
  for (let i = 0; i < 40; i++) {
    g.fillStyle = i % 4 ? '#333d66' : '#9aa6d6';
    g.fillRect((i * 97) % 1100 - 370, (i * 53) % 260 - 130, 2, 2);
  }
  g.fillStyle = '#1c2140';
  g.fillRect(-2000, SUELO, 4000, 200);
  g.fillStyle = '#333d66';
  g.fillRect(-2000, SUELO, 4000, 3);

  for (const q of PUESTOS) golpe[q] = Math.max(0, golpe[q] - dt * 6);
  mapa(ROCA, CENTRO.mina, SUELO - 38, 7 + golpe.mina);
  const arde = colonia.robots.horno && !colonia.parado.horno || golpe.horno > 0;
  mapa(HORNO, CENTRO.horno, SUELO - 38, 7 + golpe.horno * 0.6, c => (c === 'f' ? (arde ? (Math.sin(t * 16) > 0 ? '#ffe14d' : '#ff9a3d') : '#3a2a3a') : TINTA[c]));
  dibujarCohete(t);
  for (const q of PUESTOS) dibujarRobots(q, t);

  g.textAlign = 'center';
  g.font = '15px Arcade, monospace';
  flotantes = flotantes.filter(f => (f.vida -= dt) > 0);
  for (const f of flotantes) {
    g.globalAlpha = Math.min(1, f.vida * 3);
    g.fillStyle = f.color;
    g.fillText(f.texto, f.x, f.y - (0.7 - f.vida) * 40);
  }
  g.globalAlpha = 1;
}

// Se arma de abajo hacia arriba: lo que falta se ve en sombra.
function dibujarCohete(t) {
  const hecho = colonia.piezas / PIEZAS_COHETE;
  const sube = despegue === null ? 0 : 60 * despegue ** 2;
  const tiembla = despegue === null ? 0 : (Math.random() - 0.5) * 3;
  if (despegue !== null) {
    for (let i = 0; i < 9; i++) {
      g.fillStyle = i % 2 ? '#ffe14d' : '#ff9a3d';
      g.fillRect(CENTRO.cohete - 12 + Math.random() * 20, SUELO - 38 - sube + i * 6, 6, 8);
    }
  }
  mapa(COHETE, CENTRO.cohete + tiembla, SUELO - 38 - sube, 7 + golpe.cohete * 0.4, (c, j, filas) => ((filas - j) / filas <= hecho + 1e-9 ? TINTA[c] : '#161c38'));
}

function dibujarRobots(q, t) {
  const n = colonia.robots[q];
  const caben = 12;
  for (let i = 0; i < Math.min(n, caben); i++) {
    const x = CENTRO[q] - 42 + (i % 6) * 17;
    const fila = Math.floor(i / 6);
    const parado = colonia.parado[q];
    const y = SUELO - 14 + fila * 20 - (parado || !jugando ? 0 : Math.abs(Math.sin(t * 7 + i * 1.3)) * 5);
    // Gris y con ojos cerrados: está parado porque le falta material.
    g.fillStyle = parado ? '#5b6799' : '#3dff8b';
    g.fillRect(x - 6, y - 8, 12, 12);
    g.fillStyle = '#07070f';
    g.fillRect(x - 4, y - 4, 3, parado ? 1 : 4);
    g.fillRect(x + 1, y - 4, 3, parado ? 1 : 4);
    g.fillStyle = '#9aa6d6';
    g.fillRect(x - 5, y + 4, 3, 3);
    g.fillRect(x + 2, y + 4, 3, 3);
  }
  if (n > caben) {
    g.fillStyle = '#e8ecff';
    g.font = '13px Arcade, monospace';
    g.textAlign = 'center';
    g.fillText(`+${n - caben}`, CENTRO[q] + 50, SUELO + 36);
  }
}

pintar();
requestAnimationFrame(cuadro);
