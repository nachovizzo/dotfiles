// Runs inside VS Code's window, loaded by "custom-ui-style.external.imports" in settings.json. It does what the
// stylesheet there cannot:
//  - hides the macOS traffic lights in Zen mode
//  - gives the stylesheet the zoom of the window as --zoom: the traffic lights keep their size, the rest does not
// The extension copies this file into VS Code, so run "Custom UI Style: Reload" after editing it.

// VS Code does not mark Zen mode in the page, but nothing else hides all of these
const ZEN = '.nostatusbar.noactivitybar.nosidebar';
const LEFT = 11; // where macOS puts them by default
const SIZE = 16;

// VS Code has no command for this, so send its main process the same message as the workbench would
// (see ChannelClient in src/vs/base/parts/ipc/common/ipc.ts)
function callNativeHost(method, options) {
  const bytes = [];
  const size = (n) => {
    for (; n > 127; n >>>= 7) bytes.push((n & 127) | 128);
    bytes.push(n);
  };
  const write = (value) => {
    if (Array.isArray(value)) {
      bytes.push(4);
      size(value.length);
      value.forEach(write);
    } else if (typeof value === 'number') {
      bytes.push(6);
      size(value);
    } else {
      const isString = typeof value === 'string';
      const data = new TextEncoder().encode(isString ? value : JSON.stringify(value));
      bytes.push(isString ? 1 : 5);
      size(data.length);
      bytes.push(...data);
    }
  };
  // An id that the workbench itself never gets to. It ignores the answer
  write([100, 2000000000, 'nativeHost', method]);
  write([window.vscodeWindowId, options]);
  window.vscode.ipcRenderer.send('vscode:message', new Uint8Array(bytes));
}

function start(workbench) {
  let last;
  const update = () => {
    const zoom = window.outerWidth / window.innerWidth || 1;
    document.documentElement.style.setProperty('--zoom', zoom.toFixed(3));

    const fullscreen = workbench.classList.contains('fullscreen');
    const top = Math.max(2, Math.round(18 * zoom - SIZE / 2)); // in the middle of the tabs
    const state = fullscreen ? 'fullscreen' : `${workbench.matches(ZEN)} ${top}`;
    if (state === last) return;
    last = state;
    if (fullscreen) return; // macOS handles them there
    // VS Code centers them in the given height
    callNativeHost('updateWindowControls', {
      height: SIZE + 2 * top,
      horizontalInset: workbench.matches(ZEN) ? -200 : LEFT,
    });
  };
  new MutationObserver(update).observe(workbench, { attributeFilter: ['class'] });
  // Resizing and zooming, with a second look because the window may still report its old size
  new ResizeObserver(() => {
    update();
    setTimeout(update, 200);
  }).observe(workbench);
  update();
}

if (window.vscode?.process.platform === 'darwin') {
  const find = () => document.querySelector('.monaco-workbench');
  if (find()) start(find());
  else {
    new MutationObserver((_, observer) => {
      if (!find()) return;
      observer.disconnect();
      start(find());
    }).observe(document.body, { childList: true, subtree: true });
  }
}
