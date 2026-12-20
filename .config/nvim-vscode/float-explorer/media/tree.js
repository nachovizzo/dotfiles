/* global INITIAL, SIDE, drawIcon, drawPreview, scrollPreview */
const vscode = acquireVsCodeApi();
const tree = document.getElementById('tree');
const previewPane = document.getElementById('preview'); // only in the popup
const divider = document.getElementById('divider'); // between both
const promptBar = document.getElementById('prompt');
const label = promptBar.querySelector('label');
const input = document.getElementById('input');
const messageBar = document.getElementById('message');

let rows = [];
let icons = [];
let cursor = 0;
let query = '';
let prompt; // the open prompt: { onInput, onDone }
let pending = ''; // first key of a two-key command
let pendingTimer;
let previewing = false; // next to the tree, or in the window that the sidebar opens
let previewed; // id of the row in the preview
let previewTimer;
let busy = false; // a file operation is running, so the rows are out of date

const send = (type, data) => {
  busy = ['create', 'rename', 'delete'].includes(type);
  vscode.postMessage({ type, id: rows[cursor]?.id, ...data });
};
const foldable = (row) => row?.kind === 'dir' || row?.kind === 'section';
// Rows that can be renamed or deleted: not the sections or the open editors
const editable = (row) => row && (row.kind === 'dir' || row.kind === 'file') && row.parent !== 'editors';
const matches = (row) => query && row.name.toLowerCase().includes(query.toLowerCase());

// ---- Rendering

function formatSize(bytes) {
  if (bytes < 1000) return `${bytes} B`;
  const units = ['kB', 'MB', 'GB', 'TB'];
  let unit = -1;
  do { bytes /= 1000; unit++; } while (bytes >= 1000 && unit < units.length - 1);
  return `${bytes.toFixed(bytes < 10 ? 2 : 1)} ${units[unit]}`;
}

function span(className, text = '') {
  const element = document.createElement('span');
  element.className = className;
  element.textContent = text;
  return element;
}

const iconOf = (row) => drawIcon(icons[row.icon], foldable(row) ? (row.open ? '▾' : '▸') : '');

// The lines of each row, as in coc-explorer: one class per level of indentation. Only the last row of a
// folder has a branch. The first level is not indented
function guides() {
  const more = []; // by depth: whether the same folder has another row further down
  const lines = [];
  for (let i = rows.length - 1; i >= 0; i--) {
    const { depth } = rows[i];
    lines[i] = Array.from({ length: Math.max(0, depth - 1) }, (_, j) => {
      if (more[j + 2]) return 'pass';
      return j + 2 === depth ? 'end' : '';
    });
    more[depth] = true;
    more.length = depth + 1;
  }
  return lines;
}

function render() {
  const lines = guides();
  tree.replaceChildren(...rows.map((row, index) => {
    const element = document.createElement('div');
    element.className = `row ${row.kind}${index === cursor ? ' cursor' : ''}${row.link ? ' link' : ''}`;
    element.setAttribute('role', 'treeitem');
    element.setAttribute('aria-selected', String(index === cursor));
    if (foldable(row)) element.setAttribute('aria-expanded', String(row.open));
    const name = span(`name${matches(row) ? ' match' : ''}`, row.name + (row.modified ? ' [+]' : ''));
    if (row.detail) name.append(' (', span('detail', row.detail), ')');
    const section = row.kind === 'section';
    element.append(span('bar', section ? (row.open ? '▾' : '▸') : ''), ...lines[index].map((line) => span(`indent ${line}`)));
    if (!section) element.append(iconOf(row));
    element.append(name);
    if (row.size !== undefined) element.append(span('size', formatSize(row.size)));
    // A click folds, but only selects a file: that takes a double click to open
    element.addEventListener('click', (event) => {
      moveTo(index);
      if (event.detail === (foldable(row) ? 1 : 2)) activate();
    });
    return element;
  }));
  tree.children[cursor]?.scrollIntoView({ block: 'nearest' });
}

function moveTo(index) {
  cursor = Math.max(0, Math.min(rows.length - 1, index));
  render();
  updatePreview();
}

// ---- Preview

// Wait a little, to skip the files that the cursor only goes past
function updatePreview(wait = 40) {
  const row = rows[cursor];
  if (!previewing || !row || row.id === previewed) return;
  clearTimeout(previewTimer);
  previewTimer = setTimeout(() => {
    previewed = row.id;
    vscode.postMessage({ type: 'preview', id: row.id });
  }, wait);
}

function setPreviewing(on) {
  previewing = on;
  previewed = undefined;
  clearTimeout(previewTimer);
  if (previewPane) {
    previewPane.hidden = divider.hidden = !on;
    document.body.classList.toggle('previewing', on);
    if (on) setTreeWidth(treeWidth);
  }
  updatePreview(0);
}

// ---- Width of the tree next to the preview

let treeWidth = INITIAL.treeWidth; // set with the mouse, or undefined to fit the names

// The names are only measured here, so that the width stays the same while folders open and close
function setTreeWidth(width) {
  treeWidth = width;
  document.body.classList.toggle('resized', width !== undefined);
  if (width === undefined) {
    document.body.style.setProperty('--tree-width', 'max-content');
    // Rows end with some space already. The scrollbar may take a part of it later
    width = Math.max(0, ...[...tree.children].map((row) => row.scrollWidth)) + 10;
    // With only folders to measure, leave room for the usual names inside
    return document.body.style.setProperty('--tree-width', `max(${width}px, 32ch)`);
  }
  document.body.style.setProperty('--tree-width', `${width}px`);
}

divider?.addEventListener('pointerdown', (event) => {
  if (event.button !== 0) return;
  const offset = event.clientX - tree.getBoundingClientRect().right;
  let moved = false;
  const move = ({ clientX }) => {
    if (!moved && clientX === event.clientX) return;
    moved = true;
    setTreeWidth(clientX - offset);
  };
  const stop = () => {
    divider.removeEventListener('pointermove', move);
    divider.classList.remove('dragging');
    if (!moved) return;
    setTreeWidth(Math.round(tree.getBoundingClientRect().width)); // within its limits
    vscode.postMessage({ type: 'treeWidth', width: treeWidth });
  };
  divider.setPointerCapture(event.pointerId);
  divider.classList.add('dragging');
  divider.addEventListener('pointermove', move);
  divider.addEventListener('lostpointercapture', stop, { once: true });
});
divider?.addEventListener('mousedown', (event) => event.preventDefault()); // keep the focus in the tree
divider?.addEventListener('dblclick', () => {
  setTreeWidth(undefined);
  vscode.postMessage({ type: 'treeWidth' });
});

function togglePreview() {
  if (SIDE) return send('quick');
  setPreviewing(!previewing);
  vscode.postMessage({ type: 'previewing', on: previewing });
}

function show(state) {
  busy = false;
  const id = state.cursor ?? rows[cursor]?.id;
  ({ rows, icons } = state);
  document.body.style.setProperty('--line-height', `${state.lineHeight}px`);
  document.body.style.setProperty('--letter-spacing', `${state.letterSpacing}px`);
  const index = rows.findIndex((row) => row.id === id);
  moveTo(index >= 0 ? index : cursor);
  messageBar.hidden = !state.error;
  messageBar.textContent = state.error || '';
}

// ---- Prompt at the bottom

function ask(text, value, { onInput, onDone }) {
  prompt = { onInput, onDone };
  label.textContent = text;
  input.value = value;
  messageBar.hidden = true;
  promptBar.hidden = false;
  input.focus();
  // Select the name without its extension
  const dot = value.lastIndexOf('.');
  input.setSelectionRange(0, dot > 0 ? dot : value.length);
}

function closePrompt(value) {
  const { onDone } = prompt;
  prompt = undefined;
  promptBar.hidden = true;
  tree.focus();
  onDone(value);
}

input.addEventListener('input', () => prompt?.onInput?.(input.value));
input.addEventListener('blur', () => { if (prompt && document.hasFocus()) input.focus(); });

// ---- Commands

const fold = (row, open) => send('fold', { id: row.id, kind: row.kind, open });

function open(how) {
  if (rows[cursor]?.kind === 'file') send('open', { how });
}

function activate() {
  if (foldable(rows[cursor])) fold(rows[cursor], !rows[cursor].open);
  else open();
}

function collapse() {
  const row = rows[cursor];
  if (foldable(row) && row.open) return fold(row, false);
  const parent = rows.find((other) => other.id === row?.parent);
  if (parent) fold(parent, false);
}

function find(step, from = cursor + step) {
  for (let i = 0; i < rows.length; i++) {
    const index = (((from + i * step) % rows.length) + rows.length) % rows.length;
    if (matches(rows[index])) return moveTo(index);
  }
  render();
}

function search() {
  const start = cursor;
  const update = (value) => { query = value; find(1, start); };
  update('');
  ask('/', '', { onInput: update, onDone: (value) => { if (value === undefined) { query = ''; moveTo(start); } } });
}

// New files go into the folder under the cursor if it is open, or else next to the cursor
function create(suffix) {
  const row = rows[cursor];
  const folder = foldable(row) && row.open ? row.id : row?.parent;
  if (!folder || folder === 'editors') return;
  ask(suffix ? 'New folder: ' : 'New file (end with / for a folder): ', '', {
    onDone: (value) => { if (value?.trim()) send('create', { folder, name: value.trim().replace(/\/+$/, '/') + (value.trim().endsWith('/') ? '' : suffix) }); },
  });
}

function rename() {
  const row = rows[cursor];
  if (!editable(row)) return;
  ask('Rename to: ', row.name, {
    onDone: (value) => { if (value?.trim() && value.trim() !== row.name) send('rename', { id: row.id, name: value.trim() }); },
  });
}

function remove(confirm) {
  const row = rows[cursor];
  if (!editable(row)) return;
  // Next row that is not inside the deleted folder, or else the previous row
  let after = cursor + 1;
  while (after < rows.length && rows[after].depth > row.depth) after++;
  const next = (rows[after]?.parent === row.parent ? rows[after] : rows[cursor - 1])?.id;
  const run = () => send('delete', { id: row.id, next });
  if (!confirm) return run();
  ask(`Delete ${row.kind === 'dir' ? 'folder ' : ''}${row.name}? (y/N) `, '', {
    onDone: (value) => { if (/^y(es)?$/i.test(value?.trim() || '')) run(); },
  });
}

const halfPage = () => Math.max(1, Math.floor(tree.clientHeight / (tree.children[0]?.offsetHeight || 20) / 2));
const down = () => moveTo(cursor + 1);
const up = () => moveTo(cursor - 1);
const expand = () => (foldable(rows[cursor]) ? fold(rows[cursor], true) : open());
const close = () => send('close');

const KEYS = {
  j: down, ArrowDown: down, 'C-j': down, 'C-n': down,
  k: up, ArrowUp: up, 'C-k': up, 'C-p': up,
  'C-d': () => moveTo(cursor + halfPage()), 'C-u': () => moveTo(cursor - halfPage()),
  gg: () => moveTo(0), G: () => moveTo(rows.length - 1),
  l: expand, ArrowRight: expand, h: collapse, ArrowLeft: collapse,
  Enter: activate, o: activate, e: () => open(), s: () => open('split'), E: () => open('vsplit'),
  a: () => create(''), A: () => create('/'), r: rename, dd: () => remove(false), df: () => remove(true),
  R: () => send('refresh'), '.': () => send('hidden'), p: togglePreview,
  J: () => previewing && scrollPreview(previewPane, 1), K: () => previewing && scrollPreview(previewPane, -1),
  '/': search, n: () => find(1), N: () => find(-1),
  q: close, Escape: close, '  ': close, ' q': close, ' m': () => send('side'),
};
// On the left, Escape and Ctrl+l go back to the editor, and <leader> works like there. VS Code's own command
// for Ctrl+l does not work from a webview
if (SIDE) {
  Object.assign(KEYS, { Escape: () => send('leave'), 'C-l': () => send('leave'), '  ': () => send('popup'), ' b': () => send('leftSide') });
}
const PREFIXES = ['g', 'd', ' '];

// ---- Keyboard. Capture phase, to run before VS Code forwards keys from the webview

function onPromptKey(event) {
  if (event.metaKey || event.isComposing) return;
  // VS Code must not see these keys: Escape would close the popup
  event.stopImmediatePropagation();
  if (event.key !== 'Enter' && event.key !== 'Escape') return;
  event.preventDefault();
  closePrompt(event.key === 'Enter' ? input.value : undefined);
}

// Returns whether the key does something
function press(key, repeat) {
  const first = pending;
  pending = '';
  clearTimeout(pendingTimer);
  // An unknown second key cancels the command, as in Vim: "dj" must not move or delete
  const command = first ? KEYS[first + key] : KEYS[key];
  if (!first && PREFIXES.includes(key)) {
    pending = key;
    pendingTimer = setTimeout(() => { pending = ''; }, 1000);
  } else if (!first && !command) {
    return false;
  }
  // Holding a key down must not repeat a delete
  if (command && (!busy || command === close) && !(first === 'd' && repeat)) command();
  return true;
}

window.addEventListener('keydown', (event) => {
  if (prompt) return onPromptKey(event);
  if (event.metaKey || event.altKey || event.key === 'Shift' || event.key === 'Control') return;
  if (!press((event.ctrlKey ? 'C-' : '') + event.key, event.repeat)) return;
  event.preventDefault();
  event.stopImmediatePropagation();
}, true);

window.addEventListener('message', ({ data }) => {
  if (data.preview) return drawPreview(previewPane, data.preview);
  if (data.key) return press(data.key); // from the preview that the sidebar opened
  if (data.previewing !== undefined) return setPreviewing(data.previewing);
  show(data);
});
window.addEventListener('focus', () => (prompt ? input : tree).focus());
show(INITIAL);
if (previewPane) setPreviewing(INITIAL.previewing);
tree.focus();
