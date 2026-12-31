// Tramos de Órbita. Medida del mundo: 360 x 480. r es el radio de la órbita; giro 1 va como el reloj.
// El primer planeta es la salida y el último la estación. Cada tramo estrena una sola idea.
const P = (x, y, r = 34, giro = 1, mueve) => ({ x, y, r, giro, mueve });
const C = (x, y) => ({ x, y });

export const TRAMOS = [
  { pista: 'TOCA PARA SOLTARTE',
    planetas: [P(110, 390, 42), P(245, 265, 42), P(110, 100, 42)],
    cristales: [] },
  { pista: 'CRISTAL: +1 NAVE',
    planetas: [P(80, 400, 38), P(75, 225, 36), P(285, 335, 22), P(240, 75, 34)],
    cristales: [C(165, 350)] },
  { pista: 'ROSA: GIRA AL REVÉS',
    planetas: [P(280, 410, 34), P(80, 345, 34, -1), P(275, 200, 32), P(70, 80, 32)],
    cristales: [C(96, 236)] },
  { pista: 'DOS RUTAS: TÚ ELIGES',           // larga y ancha, o directa con cristal
    planetas: [P(60, 415, 34), P(220, 400, 44), P(290, 245, 44, -1), P(200, 95, 44), P(50, 60, 30)],
    cristales: [C(36, 272)] },
  { pista: 'CHICO: RÁPIDO. GRANDE: LENTO',
    planetas: [P(290, 415, 32), P(110, 365, 56), P(300, 220, 18), P(70, 75, 32)],
    cristales: [C(275, 333)] },
  { pista: 'OTRA VEZ DOS RUTAS',
    planetas: [P(180, 420, 32), P(60, 320, 40, -1), P(75, 150, 40), P(305, 300, 18, -1), P(260, 65, 32)],
    cristales: [C(245, 345), C(300, 190)] },
  { pista: 'ESTE SE MUEVE',
    planetas: [P(180, 420, 34), P(180, 250, 32, 1, { x: 95, y: 0, dura: 7 }), P(180, 65, 32)],
    cristales: [C(172, 150)] },
  { pista: 'SUBE Y BAJA',
    planetas: [P(70, 415, 32), P(270, 360, 32, -1), P(60, 230, 18), P(275, 190, 32, 1, { x: 0, y: 45, dura: 6 }), P(80, 65, 30)],
    cristales: [C(47, 339)] },
  { pista: 'YA CONOCES TODO',
    planetas: [P(290, 420, 30), P(75, 385, 32, -1), P(180, 235, 24, 1, { x: 70, y: 0, dura: 6 }), P(300, 110, 28, -1), P(65, 60, 30)],
    cristales: [C(276, 294)] },
  { pista: 'ÚLTIMO TRAMO',
    planetas: [P(60, 420, 32), P(290, 400, 32, -1), P(70, 240, 22, -1), P(255, 235, 32, 1, { x: 50, y: 0, dura: 5 }), P(290, 70, 26), P(80, 70, 28)],
    cristales: [C(45, 344), C(183, 83)] },
];
