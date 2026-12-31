// Busca los 12 niveles y los imprime. Uso: node lab/cascada/generar.mjs > lab/cascada/niveles.js
import { crearAzar, entero } from '../azar.js';
import { leer, encender, sinQuienLesApunte, esPieza } from './reglas.js';

// piezas: bolsa de tipos. rompe y gira: lo que debe pasar en la solución para que la idea nueva importe.
// solas: a cuántas piezas no les apunta nadie. Es el atajo para adivinar, y así se gradúa la dificultad:
// 1 = basta con verla · 2 o 3 = hay que elegir entre ellas · engana = la solución no es ninguna de ellas.
const PLAN = [
  { lado: 3, piezas: 'fff', solas: 1, pista: 'Elige dónde empieza la chispa. Tiene que encender todas las piezas.' },
  { lado: 3, piezas: 'ffff', solas: 1, pista: 'Sigue las flechas: cada pieza que se enciende lanza su propia chispa.' },
  { lado: 4, piezas: 'fffffd', solas: 1, pista: 'Algunas piezas sueltan dos chispas.' },
  { lado: 4, piezas: 'ffffdde', solas: 1 },
  { lado: 4, piezas: 'ffffd#', solas: 2, rompe: 1, pista: 'La roca detiene la primera chispa y se rompe.' },
  { lado: 4, piezas: 'fffdde#', solas: 2, rompe: 1 },
  { lado: 5, piezas: 'ffffdde##', solas: 2, rompe: 2 },
  { lado: 5, piezas: 'ffffddee##', solas: 3, rompe: 2 },
  { lado: 4, piezas: 'fffdr', solas: 2, gira: 1, pista: 'Esta pieza gira cada vez que la toca una chispa, y vuelve a disparar.' },
  { lado: 4, piezas: 'fffdder', solas: 3, gira: 1 },
  { lado: 4, piezas: 'ffddr#', solas: 1, engana: true, gira: 1, rompe: 1 },
  { lado: 5, piezas: 'fffdderr#', solas: 2, engana: true, gira: 2, rompe: 1 },
];

let azar;

const pieza = tipo => tipo + (tipo === '#' ? 0 : entero(azar, 0, tipo === 'd' ? 1 : 3));
const aTexto = (casillas, lado) => Array.from({ length: lado }, (_, y) => casillas.slice(y * lado, (y + 1) * lado).join(' ')).join('\n');

function alAzar({ lado, piezas }) {
  const casillas = Array(lado * lado).fill('..');
  [...piezas].forEach((tipo, i) => { casillas[i] = pieza(tipo); });
  for (let i = casillas.length - 1; i > 0; i--) {
    const j = entero(azar, 0, i);
    [casillas[i], casillas[j]] = [casillas[j], casillas[i]];
  }
  return casillas;
}

// Un cambio pequeño: girar una pieza o cambiar dos casillas de lugar.
function mutar(casillas) {
  const copia = [...casillas];
  const i = entero(azar, 0, copia.length - 1);
  const j = entero(azar, 0, copia.length - 1);
  if (copia[i] !== '..' && azar() < 0.5) copia[i] = pieza(copia[i][0]);
  else [copia[i], copia[j]] = [copia[j], copia[i]];
  return copia;
}

// Más puntos = mejor. Desde 100 el nivel ya cumple todo; lo demás mide qué tan interesante es:
// cadena larga y errores que dan resultados distintos, para que cada uno enseñe algo.
// A propósito NO se premia que los errores queden "a una pieza": serían casi-aciertos fabricados.
function valorar(plan, texto) {
  const nivel = leer(texto);
  const pruebas = nivel.casillas.flatMap((c, i) => (esPieza(c) ? [encender(nivel, i)] : []));
  const mejor = pruebas.reduce((a, b) => (b.encendidas > a.encendidas ? b : a));
  const buenas = pruebas.filter(r => r.gano).length;
  let puntos = 50 * mejor.encendidas / mejor.total;
  if (!buenas) return puntos;
  puntos += 10 / buenas;
  const cuenta = que => mejor.sucesos.filter(s => s.que === que).length;
  const rotores = nivel.casillas.filter(c => c?.tipo === 'r').length;
  const solas = sinQuienLesApunte(nivel);
  const cumple = [
    buenas === 1,
    !plan.rompe || cuenta('rompe') >= plan.rompe,
    !plan.gira || cuenta('gira') >= rotores + plan.gira,
    solas.length === plan.solas,
    solas.includes(nivel.casillas.findIndex((c, i) => esPieza(c) && encender(nivel, i).gano)) === !plan.engana,
  ];
  puntos += cumple.filter(Boolean).length * 8;
  if (!cumple.every(Boolean)) return puntos;
  const otras = pruebas.filter(r => !r.gano).map(r => r.encendidas);
  const casis = otras.filter(n => n === mejor.total - 1).length;
  return 100 + mejor.turnos / 2 + new Set(otras).size * 4 - casis * 3;
}

function buscar(plan, n) {
  azar = crearAzar(3100 + n);  // cada nivel con su semilla: cambiar uno no mueve los demás
  let mejor = { puntos: 0 };
  for (let intento = 0; intento < 25 || (mejor.puntos < 100 && intento < 600); intento++) {
    let casillas = alAzar(plan);
    let puntos = valorar(plan, aTexto(casillas, plan.lado));
    for (let paso = 0; paso < 1500; paso++) {
      const otra = mutar(casillas);
      const p = valorar(plan, aTexto(otra, plan.lado));
      if (p >= puntos) [casillas, puntos] = [otra, p];
    }
    if (puntos > mejor.puntos) mejor = { puntos, texto: aTexto(casillas, plan.lado) };
  }
  if (mejor.puntos < 100) throw new Error(`sin nivel ${n + 1}`);
  return { pista: plan.pista || '', mapa: mejor.texto };
}

const niveles = PLAN.map(buscar);

console.log('// Generado por generar.mjs: no se edita a mano. Cada nivel tiene una sola solución.');
console.log('export const NIVELES = [');
for (const n of niveles) console.log(`  { pista: ${JSON.stringify(n.pista)}, mapa: \`\n${n.mapa}\` },`);
console.log('];');
