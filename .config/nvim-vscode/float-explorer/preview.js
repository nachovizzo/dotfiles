// What the preview shows for a file or folder
const vscode = require('vscode');
const fs = require('fs');
const { highlight } = require('./highlight');
const { iconFor } = require('./icons');

const MAX_BYTES = 256 * 1024; // of text
const MAX_LINES = 1000;
const MAX_IMAGE_BYTES = 10 * 1024 * 1024;
const PLAIN_AFTER_MS = 80; // show text without colors if they take longer than this
const IMAGES = {
  png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', gif: 'image/gif', webp: 'image/webp',
  svg: 'image/svg+xml', bmp: 'image/bmp', ico: 'image/x-icon',
};

const { Directory, File } = vscode.FileType;

async function readStart(uri, size) {
  if (uri.scheme !== 'file') return Buffer.from(await vscode.workspace.fs.readFile(uri)).subarray(0, MAX_BYTES);
  const file = await fs.promises.open(uri.fsPath);
  try {
    const buffer = Buffer.alloc(Math.min(size, MAX_BYTES));
    const { bytesRead } = await file.read(buffer, 0, buffer.length, 0);
    return buffer.subarray(0, bytesRead);
  } finally {
    await file.close();
  }
}

async function folder(uri) {
  const entries = (await vscode.workspace.fs.readDirectory(uri)).map(([name, type]) => ({ name, dir: !!(type & Directory) }));
  if (!entries.length) return { note: 'Empty folder' };
  entries.sort((a, b) => b.dir - a.dir || a.name.toLowerCase().localeCompare(b.name.toLowerCase()));
  return { entries: entries.slice(0, MAX_LINES).map((entry) => ({ ...entry, icon: iconFor(entry.name, entry.dir, false) })) };
}

async function contents(uri, name, show, cancelled) {
  const { type, size } = await vscode.workspace.fs.stat(uri);
  if (type & Directory) return folder(uri);
  if (!(type & File)) return { note: 'Not a regular file' };
  const mime = IMAGES[name.split('.').pop().toLowerCase()];
  if (mime && size <= MAX_IMAGE_BYTES) {
    return { image: `data:${mime};base64,${Buffer.from(await vscode.workspace.fs.readFile(uri)).toString('base64')}` };
  }
  // With the changes that are not saved yet, if it is open
  const document = vscode.workspace.textDocuments.find((other) => other.uri.toString() === uri.toString());
  let text = document?.getText();
  if (text === undefined) {
    const buffer = await readStart(uri, size);
    if (buffer.subarray(0, 8000).includes(0)) return { note: 'Binary file' };
    text = buffer.toString('utf8');
  }
  if (!text) return { note: 'Empty file' };
  const all = text.replace(/^\uFEFF/, '').split(/\r?\n/);
  const lines = all.slice(0, MAX_LINES);
  const more = all.length > lines.length || (!document && size > MAX_BYTES);
  const timer = setTimeout(() => show({ lines: lines.map((line) => [[line.slice(0, 400)]]), more }), PLAIN_AFTER_MS);
  const colored = await highlight(lines, name, document?.languageId, cancelled);
  clearTimeout(timer);
  return colored && { lines: colored, more };
}

// Calls show() with the preview, maybe twice: first without colors
exports.preview = async (uri, show, cancelled) => {
  const name = uri.path.split('/').pop();
  const path = vscode.workspace.asRelativePath(uri);
  const { tabSize } = vscode.workspace.getConfiguration('editor', uri);
  const send = (data) => { if (data && !cancelled()) show({ path, tabSize, ...data }); };
  try {
    send(await contents(uri, name, send, cancelled));
  } catch (error) {
    send({ note: error.message });
  }
};
