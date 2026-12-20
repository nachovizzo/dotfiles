/* global INITIAL, drawPreview, scrollPreview */
// The preview that the sidebar opens. The tree keeps its cursor: keys that move it are sent there
const vscode = acquireVsCodeApi();
const preview = document.getElementById('preview');
const path = document.getElementById('path');

const FOR_TREE = new Set([
  'j', 'k', 'ArrowDown', 'ArrowUp', 'C-j', 'C-k', 'C-n', 'C-p', 'C-d', 'C-u', 'g', 'G',
  'h', 'l', 'ArrowLeft', 'ArrowRight', 'Enter', 'o', 'e', 's', 'E',
]);
const CLOSE = new Set(['p', 'q', 'Escape', ' ']);

document.body.style.setProperty('--line-height', `${INITIAL.lineHeight}px`);
document.body.style.setProperty('--letter-spacing', `${INITIAL.letterSpacing}px`);

window.addEventListener('keydown', (event) => {
  if (event.metaKey || event.altKey || event.key === 'Shift' || event.key === 'Control') return;
  const key = (event.ctrlKey ? 'C-' : '') + event.key;
  if (key === 'J' || key === 'K') scrollPreview(preview, key === 'J' ? 1 : -1);
  else if (CLOSE.has(key)) vscode.postMessage({ type: 'close' });
  else if (FOR_TREE.has(key)) vscode.postMessage({ type: 'key', key });
  else return;
  event.preventDefault();
  event.stopImmediatePropagation();
}, true);

window.addEventListener('message', ({ data }) => {
  path.textContent = data.preview.path || '';
  drawPreview(preview, data.preview);
});
window.addEventListener('focus', () => preview.focus());
preview.focus();
vscode.postMessage({ type: 'ready' });
