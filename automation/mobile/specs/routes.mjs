import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPORTS_DIR = path.resolve(__dirname, '../../.reports');
const STATE_PATH = path.join(REPORTS_DIR, 'run-state.json');

export const IC80XX_ROUTES = {
  home: { module: 'home', path: '/' },
  learn: { module: 'learn', path: '/learn' },
  pinout_explorer: { module: 'learn', path: '/learn/pinout' },
  internal_diagram: { module: 'learn', path: '/learn/internals' },
  instruction_ref: { module: 'learn', path: '/learn/instructions' },
  modes_guide: { module: 'learn', path: '/learn/modes' },
  quiz_hub: { module: 'learn', path: '/learn/quiz' },
  lab: { module: 'lab', path: '/lab' },
  asm_debugger: { module: 'lab', path: '/lab/asm' },
  timer_lab: { module: 'lab', path: '/lab/timer' },
  uart_lab: { module: 'lab', path: '/lab/uart' },
  interrupt_lab: { module: 'lab', path: '/lab/interrupts' },
  bus_timing: { module: 'lab', path: '/lab/bus-timing' },
  i8085_lab: { module: 'lab', path: '/lab/8085' },
  i8255_lab: { module: 'lab', path: '/lab/8255' },
  i8253_lab: { module: 'lab', path: '/lab/8253' },
  scenarios: { module: 'lab', path: '/lab/scenarios' },
  saved_experiments: { module: 'lab', path: '/lab/saved' },
  calculators: { module: 'lab', path: '/calculators' },
  settings: { module: 'settings', path: '/settings' },
  feature_flags: { module: 'settings', path: '/settings/feature-flags' },
  about: { module: 'settings', path: '/settings/about' },
};

export function saveRunState(state) {
  mkdirSync(REPORTS_DIR, { recursive: true });
  writeFileSync(STATE_PATH, JSON.stringify(state, null, 2), 'utf8');
}

export function loadRunState() {
  if (!existsSync(STATE_PATH)) return null;
  try {
    return JSON.parse(readFileSync(STATE_PATH, 'utf8'));
  } catch (_) {
    return null;
  }
}
