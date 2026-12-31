// Records reference laps from the prototype into replay.json.
// Run: node game/tests/record_replay.mjs
import { readFileSync, writeFileSync } from 'node:fs';

const html = readFileSync(new URL('../../prototype/index.html', import.meta.url), 'utf8');
const from = html.indexOf('// ---------- Parametri di guida'), to = html.indexOf('// ---------- Autotest');
if (from < 0 || to < 0) throw new Error('prototype markers not found');
const { step, newCar, TRACK, N, wrap } = new Function(
  'localStorage', html.slice(from, to) + '\nreturn { step, newCar, TRACK, N, wrap };')({ getItem: () => null });

// Lap 1 is clean. Later the bot swerves at random to reach the verge and the barrier.
let seed = 5;
const random = () => (seed = seed * 16807 % 2147483647) / 2147483647;
const car = newCar(), samples = [], events = [];
let inputs = '', swerve = 0, swerveSteps = 0;
for (let k = 0; k < 120 * 80; k++) {
  const goal = TRACK[(car.index + 7) % N];
  const error = wrap(Math.atan2(goal[1] - car.y, goal[0] - car.x) - Math.atan2(car.vy, car.vx || 1e-9) - car.slip * 0.5);
  let steer = Math.abs(error) > 0.08 ? Math.sign(error) : 0;
  if (k > 120 * 26) {
    if (swerveSteps-- <= 0) { swerve = random() < 0.35 ? (random() < 0.5 ? -1 : 1) : 0; swerveSteps = 30 + random() * 70; }
    if (swerve) steer = swerve;
  }
  const boost = Math.abs(error) < 0.2 && car.nitro >= 1 && car.boostT === 0;
  inputs += (boost ? 'LSR' : 'lsr')[steer + 1];
  step(car, steer, boost);
  for (const e of car.events) events.push([k, e]);
  if (k % 12 === 11) samples.push([car.x / 10, car.y / 10, car.z / 10, car.a, car.nitro].map(v => +v.toFixed(5)));
}
const counts = {};
for (const [, e] of events) counts[e] = (counts[e] || 0) + 1;
for (const e of ['boost', 'jump', 'land', 'hit', 'lap']) if (!counts[e]) throw new Error(`replay never triggers ${e}`);
writeFileSync(new URL('replay.json', import.meta.url), JSON.stringify({ inputs, samples, events }));
console.log(counts);
