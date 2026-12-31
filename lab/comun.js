// Lo que comparten los prototipos: quién juega, registro de la partida, preguntas y sonido.
const PENDIENTES = 'lab.pendientes';
const parametros = new URLSearchParams(location.search);

export const jugador = localStorage.getItem('lab.jugador') || 'J1';

// J impares juegan la variante A y pares la B; ?v=B la fuerza.
export function variante() {
  const forzada = (parametros.get('v') || '').toUpperCase();
  if (forzada === 'A' || forzada === 'B') return forzada;
  return Number(jugador.slice(1)) % 2 ? 'A' : 'B';
}

export const semilla = () => Number(parametros.get('semilla')) || Math.floor(Math.random() * 2 ** 31);

// ---------- Registro ----------

const visita = Date.now().toString(36);  // une las partidas de una misma sentada
let numero = 0;
let actual = null;
let oculta = 0;       // milisegundos con la página fuera de la vista: no cuentan como tiempo de juego
let ocultaDesde = document.hidden ? performance.now() : null;
document.addEventListener('visibilitychange', () => {
  if (document.hidden) ocultaDesde ??= performance.now();
  else if (ocultaDesde !== null) {
    oculta += performance.now() - ocultaDesde;
    ocultaDesde = null;
  }
});
const reloj = () => (ocultaDesde ?? performance.now()) - oculta;

// version: sube cuando cambian las reglas o los niveles, para no mezclar datos distintos.
export function empezarRegistro(juego, semilla, version = 1) {
  actual = { tipo: 'partida', juego, jugador, version, variante: variante(), visita, numero: ++numero, semilla, pasos: [] };
  actual.t0 = reloj();
  actual.ocultaAlEmpezar = oculta;
}

export function anotar(paso) {
  if (actual) actual.pasos.push({ s: segundos(), ...paso });
}

const segundos = () => aSegundos(reloj() - actual.t0);
const aSegundos = ms => Math.round(ms / 100) / 10;

export function cerrarRegistro(resultado) {
  if (!actual) return;
  const { t0, ocultaAlEmpezar, ...partida } = actual;
  enviar({ ...partida, duracion: segundos(), pausa: aSegundos(oculta - ocultaAlEmpezar), ...resultado });
  actual = null;
}

// Si cierran la página a media partida, también es un dato.
addEventListener('pagehide', () => cerrarRegistro({ final: 'abandono' }));
addEventListener('pageshow', e => { if (e.persisted) location.reload(); });

// Primero se guarda en el navegador: si falla la red, se manda en la próxima visita.
function enviar(dato) {
  dato.id = `${visita}-${Math.random().toString(36).slice(2, 8)}`;
  const cola = leerCola();
  cola.push(dato);
  localStorage.setItem(PENDIENTES, JSON.stringify(cola));
  mandar(dato);
}

const leerCola = () => { try { return JSON.parse(localStorage.getItem(PENDIENTES)) || []; } catch { return []; } };

async function mandar(dato) {
  try {
    const r = await fetch('/resultado', { method: 'POST', body: JSON.stringify(dato), keepalive: true });
    if (r.ok) localStorage.setItem(PENDIENTES, JSON.stringify(leerCola().filter(d => d.id !== dato.id)));
  } catch { /* queda pendiente */ }
}
leerCola().forEach(mandar);

// ---------- Preguntas al terminar ----------

const NOTAS = [
  ['capaz', 'Me sentí capaz'],
  ['curiosidad', 'Tuve curiosidad por ver qué seguía'],
  ['disfrute', 'Lo disfruté'],
];

export function preguntar(juego) {
  const notas = {};
  const velo = document.createElement('div');
  velo.className = 'velo';
  velo.innerHTML = '<div class="tarjeta"><p>TRES PREGUNTAS Y LISTO</p></div>';
  const tarjeta = velo.firstChild;
  const listo = document.createElement('button');
  for (const [clave, texto] of NOTAS) {
    const grupo = document.createElement('fieldset');
    grupo.className = 'notas';
    grupo.innerHTML = `<legend>${texto}</legend><div></div><small><span>NADA</span><span>MUCHO</span></small>`;
    for (let n = 1; n <= 5; n++) {
      const boton = document.createElement('button');
      boton.textContent = n;
      boton.setAttribute('aria-pressed', 'false');
      boton.onclick = () => {
        notas[clave] = n;
        for (const b of boton.parentNode.children) b.setAttribute('aria-pressed', String(b === boton));
        listo.disabled = Object.keys(notas).length < NOTAS.length;
      };
      grupo.children[1].append(boton);
    }
    tarjeta.append(grupo);
  }
  listo.className = 'principal';
  listo.textContent = 'ENVIAR';
  listo.disabled = true;
  listo.onclick = () => {
    enviar({ tipo: 'opinion', juego, jugador, variante: variante(), visita, partidas: numero, notas });
    location.href = '/';
  };
  tarjeta.append(listo);
  document.body.append(velo);
}

// ---------- Sonido ----------

let audio;
export function tono(frecuencia, duracion = 0.08, tipo = 'square', volumen = 0.05, espera = 0) {
  try {
    audio ||= new AudioContext();
    if (audio.state === 'suspended') audio.resume();
    const t = audio.currentTime + espera;
    const oscilador = audio.createOscillator();
    const ganancia = audio.createGain();
    oscilador.type = tipo;
    oscilador.frequency.setValueAtTime(frecuencia, t);
    ganancia.gain.setValueAtTime(volumen, t);
    ganancia.gain.exponentialRampToValueAtTime(0.0001, t + duracion);
    oscilador.connect(ganancia).connect(audio.destination);
    oscilador.start(t);
    oscilador.stop(t + duracion);
  } catch { /* sin sonido se puede jugar igual */ }
}
