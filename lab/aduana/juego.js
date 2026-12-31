import * as Reglas from './reglas.js';
import { variante, semilla, empezarRegistro, anotar, cerrarRegistro, preguntar, tono } from '../comun.js';

const $ = id => document.getElementById(id);
const lienzo = $('escena');
const g = lienzo.getContext('2d');
const AGRUPA = variante() === 'A';  // lo único que cambia entre A y B: cómo se acomodan los probados
const { TODAS, EN_GRUPO, COSTO_ERROR, AVISOS } = Reglas;
const CRUCE = 0.7;                  // segundos que tarda una criatura en llegar y pasar o rebotar
const ENTRE_CRUCES = 650;           // milisegundos entre una y otra al demostrar

let p = null;
let jugando = false;
let respuestas = [];
let revelados = 0;       // en la demostración, cuántas ya cruzaron
let veredicto = null;    // lo que devolvió responder()
let cruces = [];         // {id, pasa, t}
let abierta = 0;         // 0 cerrada, 1 abierta
let espera = null;
let pilasAntes = 0;      // las que había al responder

// ---------- Partida ----------

function empezar() {
  const s = semilla();
  p = Reglas.nuevaPartida(s);
  empezarRegistro('aduana', s);
  $('velo').hidden = true;
  jugando = true;
  abrirPuerta();
}

function abrirPuerta() {
  respuestas = Array(EN_GRUPO).fill(null);
  revelados = 0;
  veredicto = null;
  cruces = [];
  pintar();
}

function probar(id) {
  if (!jugando) return;
  const r = Reglas.probar(p, id);
  if (!r) return;
  anotar({ que: 'probar', puerta: p.actual + 1, id, criatura: Reglas.describir(id), pasa: r.pasa, pilas: p.pilas });
  cruzar(id, r.pasa);
  pintar();
}

function cruzar(id, pasa) {
  cruces = cruces.filter(c => c.pasa && c.t > CRUCE / 2);  // la anterior cede el lugar, salvo que ya esté pasando
  cruces.push({ id, pasa, t: 0 });
  if (pasa) [392, 587].forEach((f, i) => tono(f, 0.09, 'square', 0.05, 0.3 + i * 0.08));
  else tono(130, 0.16, 'sawtooth', 0.05, 0.3);
}

function marcar(i) {
  if (!jugando || p.fase !== 'demostrar') return;
  respuestas[i] = respuestas[i] !== true;
  tono(respuestas[i] ? 520 : 260, 0.05);
  pintar();
}

// Las seis cruzan una por una y ahí se ve quién acertó.
function responder() {
  if (respuestas.includes(null)) return;
  const { grupo, texto } = Reglas.puerta(p);
  veredicto = Reglas.responder(p, respuestas);
  anotar({ que: 'responder', puerta: p.actual + 1, regla: texto, grupo, respuestas: [...respuestas], errores: veredicto.errores, pilas: p.pilas });
  if (p.fin) registrarFin(p.gano ? 'gano' : 'perdio');
  revelar();
}

function revelar() {
  if (revelados < EN_GRUPO) {
    const id = Reglas.puerta(p).grupo[revelados];
    cruzar(id, Reglas.pasa(p, id));
    revelados++;
    espera = setTimeout(revelar, revelados < EN_GRUPO ? ENTRE_CRUCES : CRUCE * 1000);
  } else {
    espera = null;
    const notas = veredicto.errores === 0 ? [523, 659, 784, 1047] : veredicto.alcanza ? [440, 523] : [220, 165, 110];
    notas.forEach((f, i) => tono(f, 0.14, 'square', 0.05, i * 0.09));
  }
  pintar();
}

function accion() {
  if (!jugando || espera) return;
  if (p.fase === 'probar') {
    anotar({ que: 'demostrar', puerta: p.actual + 1, pilas: p.pilas });
    Reglas.demostrar(p);
    cruces = [];
    tono(330, 0.1);
    pintar();
  } else if (p.fase === 'demostrar') responder();
  else if (p.fin) terminar();
  else {
    Reglas.seguir(p);
    abrirPuerta();
  }
}

function registrarFin(final) {
  cerrarRegistro({ final, puerta: p.actual + 1, pilas: p.pilas, resultados: p.resultados });
}

const plural = (n, cosa, cosas = `${cosa}s`) => `${n} ${n === 1 ? cosa : cosas}`;

function terminar() {
  jugando = false;
  $('titulo').textContent = p.gano ? '¡CRUZASTE!' : 'SIN PILAS';
  $('texto').textContent = p.gano
    ? `Pasaste las ${p.puertas.length} puertas. Pilas de sobra: ${p.pilas}.`
    : `Las pilas no alcanzaron para pagar los errores de la puerta ${p.actual + 1}.`;
  $('recuento').hidden = false;
  $('recuento').replaceChildren(...p.resultados.map((r, i) => {
    const fila = document.createElement('span');
    for (const t of [`${i + 1}.`, plural(r.pruebas, 'prueba'), plural(r.errores, 'error', 'errores')]) {
      fila.append(Object.assign(document.createElement('span'), { textContent: t }));
    }
    return fila;
  }));
  $('jugar').textContent = 'OTRA VEZ';
  $('terminar').hidden = false;
  $('velo').hidden = false;
  // Quien venía tocando rápido no debe pulsar estos botones sin querer.
  for (const id of ['jugar', 'terminar']) $(id).disabled = true;
  setTimeout(() => { for (const id of ['jugar', 'terminar']) $(id).disabled = false; }, 700);
}

$('jugar').onclick = empezar;
$('accion').onclick = accion;
$('terminar').onclick = () => preguntar('aduana');
$('salir').onclick = () => {
  if (!jugando) return;
  jugando = false;
  clearTimeout(espera);
  registrarFin('dejo');  // si la partida ya había terminado, no hace nada
  preguntar('aduana');
};

// ---------- Pantalla ----------

function pintar() {
  const { tipo, texto, sala, grupo, probados } = Reglas.puerta(p);
  const { fase } = p;
  const explicado = fase === 'explicar' && !espera;
  $('cual').textContent = `${p.actual + 1}/${p.puertas.length}`;
  if (fase !== 'explicar') pilasAntes = p.pilas;
  $('pilas').textContent = explicado ? p.pilas : pilasAntes;  // mientras cruzan, aún no se cobra
  $('aviso').textContent = AVISOS[tipo];
  pintarProbados(probados);

  const foco = [...$('sala').children].indexOf(document.activeElement);  // para seguir con el teclado
  $('sala').className = fase === 'probar' ? 'sala' : 'sala grupo';
  $('sala').replaceChildren(...(fase === 'probar' ? sala.map(botonSala) : grupo.map(botonGrupo)));
  if (foco >= 0) [...$('sala').children].slice(foco).find(b => b.matches('button:enabled'))?.focus();

  const faltan = respuestas.filter(r => r === null).length;
  const aguanta = Reglas.erroresQueAguanta(p);
  $('guia').textContent = fase === 'probar' ? (p.pilas ? 'PRUEBA: -1' : 'YA NO HAY PILAS') : fase === 'demostrar' ? 'TÓCALOS' : '';
  $('costo').textContent = fase === 'probar' ? `CADA ERROR: -${COSTO_ERROR}` : fase === 'demostrar' ? `AGUANTAS ${plural(aguanta, 'ERROR', 'ERRORES')}` : '';
  $('accion').textContent = fase === 'probar' ? 'YA SÉ LA REGLA'
    : fase === 'demostrar' ? (faltan ? `FALTAN ${faltan}` : 'QUE CRUCEN')
    : !explicado ? 'CRUZANDO...' : p.fin ? 'VER RESULTADO' : 'SIGUIENTE PUERTA';
  $('accion').disabled = fase === 'demostrar' && faltan > 0 || fase === 'explicar' && !explicado;

  $('explica').hidden = !explicado;
  if (explicado) explicar(texto);
}

function explicar(texto) {
  const { errores, costo, alcanza } = veredicto;
  const linea = (etiqueta, contenido, clase) => Object.assign(document.createElement(etiqueta), { textContent: contenido, className: clase });
  $('explica').replaceChildren(
    linea('p', errores ? `${EN_GRUPO - errores} DE ${EN_GRUPO} BIEN` : `¡${EN_GRUPO} DE ${EN_GRUPO}! LA ENTENDISTE`, errores ? '' : 'bien'),
    linea('b', texto, ''),
    linea('p', !errores ? 'SIN GASTAR PILAS' : `${plural(errores, 'ERROR', 'ERRORES')}: -${costo} PILAS${alcanza ? '' : `, TENÍAS ${pilasAntes}`}`, errores ? 'mal' : 'bien'),
  );
}

function pintarProbados(probados) {
  const caja = $('probados');
  const ultima = probados.length > 2 ? probados.at(-1) : null;
  const titulo = t => Object.assign(document.createElement('p'), { textContent: t });
  const fila = ids => {
    const f = document.createElement('div');
    f.className = 'fila';
    f.append(...ids.map(id => ficha(id, Reglas.pasa(p, id), id === ultima)));
    return f;
  };
  if (AGRUPA) {
    caja.replaceChildren(
      titulo('PASARON'), fila(probados.filter(id => Reglas.pasa(p, id))),
      titulo('NO PASARON'), fila(probados.filter(id => !Reglas.pasa(p, id))));
  } else {
    caja.classList.add('seguido');
    caja.replaceChildren(titulo('PROBADOS, EN ORDEN'), fila(probados));
  }
}

function ficha(id, pasa, nueva) {
  const f = document.createElement('div');
  f.className = `ficha ${pasa ? 'si' : 'no'}${nueva ? ' nueva' : ''}`;
  f.setAttribute('role', 'img');
  f.setAttribute('aria-label', `${Reglas.describir(id)}: ${pasa ? 'pasó' : 'no pasó'}`);
  const marca = dibujito(MARCA[pasa]);
  marca.className = 'marca';
  f.append(retrato(id, 2), marca);
  return f;
}

function botonSala(id) {
  if (Reglas.puerta(p).probados.includes(id)) return Object.assign(document.createElement('div'), { className: 'vacio' });
  const b = document.createElement('button');
  b.setAttribute('aria-label', `Probar: ${Reglas.describir(id)}`);
  b.disabled = !Reglas.sePuedeProbar(p, id);
  b.onclick = () => probar(id);
  b.append(retrato(id, 3));
  return b;
}

function botonGrupo(id, i) {
  const b = document.createElement('button');
  const cruzo = i < revelados;
  const fallo = cruzo && !veredicto.aciertos[i];
  const r = respuestas[i];
  const dice = r === null ? '¿?' : r ? 'PASA' : 'NO PASA';
  b.className = (r === null ? '' : r ? 'si' : 'no') + (fallo ? ' fallo' : '');
  b.disabled = p.fase !== 'demostrar';
  b.setAttribute('aria-label', `${Reglas.describir(id)}: ${dice}`);
  b.onclick = () => marcar(i);
  const nota = document.createElement('small');
  nota.textContent = cruzo ? (fallo ? 'ERROR' : 'BIEN') : dice;
  b.append(retrato(id, 3), nota);
  return b;
}

// ---------- Criaturas en pixeles ----------

const LADO = 15;
const ALTURA = 18;
const COLOR_PIEL = ['#ffe14d', '#38bdf8', '#ff8ad8'];  // liso, rayas, puntos: el dibujo ya los distingue
const OSCURO = '#1c2140';
const ORILLA = [  // cuánto se mete el contorno en cada renglón del cuerpo
  [4, 2, 1, 0, 0, 0, 0, 0, 1, 2, 4],
  [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
  [6, 5, 4, 4, 3, 2, 1, 1, 0, 0, 0],
];
const OJOS = [[], [6], [3, 9], [2, 6, 10]];
const ANTENAS = [[], [7], [4, 10], [3, 7, 11]];
const MARCA = {
  true: '......g|.....gg|g...gg.|gg.gg..|.ggg...|..g....',
  false: 'rr...rr|.rr.rr.|..rrr..|..rrr..|.rr.rr.|rr...rr',
};
const TINTA = { g: '#3dff8b', r: '#ff3355' };

// Llama a poner(x, y, ancho, alto, color) por cada pieza de la criatura.
function trazar(id, poner) {
  const c = TODAS[id];
  const orilla = ORILLA[c.forma];
  const dentro = (x, y) => x >= 1 + orilla[y] && x <= 13 - orilla[y];
  poner(4, 16, 2, 2, COLOR_PIEL[c.piel]);
  poner(9, 16, 2, 2, COLOR_PIEL[c.piel]);
  for (const x of ANTENAS[c.antenas]) {
    let y = 0;
    while (!dentro(x, y)) y++;
    poner(x, 2, 1, 3 + y, '#e8ecff');
    poner(x - 1, 0, 3, 2, '#e8ecff');
  }
  for (let y = 0; y < 11; y++) {
    for (let x = 1; x <= 13; x++) {
      if (!dentro(x, y)) continue;
      const mancha = c.piel === 1 ? y % 3 === 1 : c.piel === 2 && y % 2 === 1 && (x + y) % 4 === 0;
      poner(x, y + 5, 1, 1, mancha ? OSCURO : COLOR_PIEL[c.piel]);
    }
  }
  const alto = (c.forma === 2 ? 7 : 4) + 5;
  for (const x of OJOS[c.ojos]) {
    for (let i = 0; i < 20; i++) {  // cerco oscuro arriba y a los lados, sin salirse del cuerpo
      const [a, b] = [x - 1 + i % 5, alto - 1 + Math.floor(i / 5)];
      if (b < 16 && dentro(a, b - 5)) poner(a, b, 1, 1, OSCURO);
    }
  }
  for (const x of OJOS[c.ojos]) {
    poner(x, alto, 3, 3, '#ffffff');
    poner(x + 1, alto + 1, 1, 1, '#07070f');
  }
}

// Un canvas con pixeles enteros de la pantalla, para que ojos y antenas se cuenten bien.
function lamina(ancho, alto, px, dibujar) {
  const densidad = devicePixelRatio || 1;
  const k = Math.max(1, Math.round(px * densidad));
  const c = document.createElement('canvas');
  c.width = ancho * k;
  c.height = alto * k;
  c.style.cssText = `width:${ancho * k / densidad}px;height:${alto * k / densidad}px`;
  const lapiz = c.getContext('2d');
  dibujar((x, y, an, al, color) => {
    lapiz.fillStyle = color;
    lapiz.fillRect(x * k, y * k, an * k, al * k);
  });
  return c;
}
const retrato = (id, px) => lamina(LADO, ALTURA, px, poner => trazar(id, poner));
function dibujito(mapa) {
  const filas = mapa.split('|');
  return lamina(filas[0].length, filas.length, 1, poner => {
    filas.forEach((f, y) => [...f].forEach((c, x) => { if (c !== '.') poner(x, y, 1, 1, TINTA[c]); }));
  });
}

// ---------- La puerta ----------

const ANCHO = 360;
const ALTO = 150;
const SUELO = 122;
const PUERTA_X = 226;

let antes = performance.now();
function cuadro(ahora) {
  const dt = Math.min((ahora - antes) / 1000, 0.1);
  antes = ahora;
  for (const c of cruces) c.t += dt;
  cruces = cruces.filter(c => c.t < CRUCE + 0.5);
  const pasando = cruces.some(c => c.pasa && c.t > CRUCE * 0.3 && c.t < CRUCE);
  abierta += ((pasando ? 1 : 0) - abierta) * Math.min(1, dt * 16);
  dibujar();
  requestAnimationFrame(cuadro);
}

function dibujar() {
  const densidad = devicePixelRatio || 1;
  const ancho = Math.round(lienzo.clientWidth * densidad);
  const alto = Math.round(lienzo.clientHeight * densidad);
  if (lienzo.width !== ancho || lienzo.height !== alto) [lienzo.width, lienzo.height] = [ancho, alto];
  const e = Math.min(ancho / ANCHO, alto / ALTO);
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.fillStyle = '#070b1c';
  g.fillRect(0, 0, ancho, alto);
  g.setTransform(e, 0, 0, e, ancho / 2 - ANCHO / 2 * e, alto - ALTO * e);
  for (let i = 0; i < 60; i++) {
    g.fillStyle = i % 4 ? '#333d66' : '#9aa6d6';
    g.fillRect((i * 97) % 1100 - 370, (i * 53) % 460 - 345, 2, 2);
  }
  g.fillStyle = '#1c2140';
  g.fillRect(-2000, SUELO, 4000, 200);
  g.fillStyle = '#333d66';
  g.fillRect(-2000, SUELO, 4000, 3);

  const ultimo = cruces.at(-1);
  const decidido = ultimo && ultimo.t > CRUCE * 0.4;
  const luz = decidido ? (ultimo.pasa ? '#3dff8b' : '#ff3355') : '#5b6799';
  // Fondo del marco, hoja que sube y criaturas entre medio.
  g.fillStyle = '#07070f';
  g.fillRect(PUERTA_X, 34, 64, SUELO - 34);
  g.fillStyle = `rgba(61, 255, 139, ${0.35 * abierta})`;
  g.fillRect(PUERTA_X, 34, 64, SUELO - 34);
  for (const c of cruces) dibujarCruce(c);
  const hoja = (SUELO - 34) * (1 - abierta);
  g.fillStyle = '#333d66';
  g.fillRect(PUERTA_X, 34, 64, hoja);
  g.fillStyle = '#5b6799';
  for (let y = 34 + hoja - 12; y > 34; y -= 18) g.fillRect(PUERTA_X, y, 64, 4);
  g.fillStyle = '#5b6799';
  g.fillRect(PUERTA_X - 12, 22, 12, SUELO - 22);
  g.fillRect(PUERTA_X + 64, 22, 12, SUELO - 22);
  g.fillRect(PUERTA_X - 12, 22, 88, 12);
  g.fillStyle = luz;
  g.fillRect(PUERTA_X + 22, 12, 20, 14);

  if (decidido) {
    g.fillStyle = luz;
    g.textAlign = 'center';
    g.font = '30px Arcade, monospace';
    g.fillText(ultimo.pasa ? 'PASA' : 'NO PASA', 100, 32);
  }
}

function dibujarCruce(c) {
  const px = 4;
  const llega = PUERTA_X - 12 - LADO * px;
  const f = c.t / CRUCE;
  let x = Math.min(1, f / 0.4) * (llega - 20) + 20;
  let y = SUELO - ALTURA * px;
  if (f <= 0.4) y -= Math.abs(Math.sin(f * 24)) * 4;
  else if (c.pasa) {
    x = llega + Math.min(1, (f - 0.4) / 0.5) * 78;
    g.globalAlpha = Math.max(0, Math.min(1, (1 - f) * 5));
  } else {
    const rebote = Math.min(1, (f - 0.4) / 0.4);
    x = llega - rebote * 50;
    y -= Math.sin(rebote * Math.PI) * 14;
  }
  trazar(c.id, (a, b, an, al, color) => {
    g.fillStyle = color;
    g.fillRect(x + a * px, y + b * px, an * px + 0.3, al * px + 0.3);
  });
  g.globalAlpha = 1;
}

requestAnimationFrame(cuadro);
