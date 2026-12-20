// Finds the icon of a file or folder in the active file icon theme: an image, or a character of the
// theme's icon font.
const vscode = require('vscode');
const fs = require('fs');
const path = require('path');

const MIME = { '.svg': 'image/svg+xml', '.png': 'image/png', '.woff': 'font/woff', '.woff2': 'font/woff2', '.ttf': 'font/ttf', '.otf': 'font/otf' };

let extensions; // [folder, package.json contributions] of every installed extension
let themeId;
let theme; // the parsed theme, the folder that its paths are relative to, and its icons by id
let languages; // file name or extension -> language id
const dataUris = new Map(); // image or font file -> data URI

// Read from disk: vscode.extensions.all only has the extensions that run in the same process, and
// this one has its own (see extensions.experimental.affinity in settings.json)
function loadExtensions() {
  const userDir = path.dirname(__dirname);
  const builtinDir = path.join(vscode.env.appRoot, 'extensions');
  const list = (read) => {
    try {
      return read();
    } catch {
      return [];
    }
  };
  const folders = [
    ...list(() => fs.readdirSync(builtinDir)).map((name) => path.join(builtinDir, name)),
    ...list(() => JSON.parse(fs.readFileSync(path.join(userDir, 'extensions.json'), 'utf8'))).map((extension) =>
      path.join(userDir, extension.relativeLocation)
    ),
  ];
  extensions = folders.flatMap((folder) =>
    list(() => [[folder, JSON.parse(fs.readFileSync(path.join(folder, 'package.json'), 'utf8')).contributes || {}]])
  );
}

function loadTheme() {
  const id = vscode.workspace.getConfiguration('workbench').get('iconTheme');
  if (id === themeId) return;
  themeId = id;
  theme = undefined;
  if (!extensions) loadExtensions();
  for (const [folder, { iconThemes = [] }] of extensions) {
    const found = iconThemes.find((t) => t.id === id);
    if (!found) continue;
    const file = path.join(folder, found.path);
    try {
      const json = JSON.parse(fs.readFileSync(file, 'utf8'));
      for (const part of [json, json.light || {}]) {
        for (const key of ['fileNames', 'fileExtensions', 'folderNames', 'folderNamesExpanded']) {
          part[key] = Object.fromEntries(Object.entries(part[key] || {}).map(([name, id]) => [name.toLowerCase(), id]));
        }
      }
      theme = { json, folder: path.dirname(file), icons: new Map() };
    } catch (error) {
      console.error(`Float Explorer: cannot read icon theme ${file}`, error);
    }
    return;
  }
}

function languageOf(name, suffixes) {
  if (!extensions) loadExtensions();
  if (!languages) {
    languages = new Map();
    for (const [, contributes] of extensions) {
      for (const language of contributes.languages || []) {
        for (const key of [...(language.filenames || []), ...(language.extensions || [])]) {
          languages.set(key.toLowerCase(), language.id);
        }
      }
    }
  }
  return [name, ...suffixes.map((suffix) => `.${suffix}`)].map((key) => languages.get(key)).find(Boolean);
}

// 'a.test.ts' -> ['test.ts', 'ts']
function suffixesOf(name) {
  const parts = name.split('.');
  return parts.slice(1).map((_, i) => parts.slice(i + 1).join('.'));
}

// Icon ids for a file or folder, best match first. Themes can name icons that they do not define.
function candidates(json, name, dir, open) {
  if (dir) return open ? [json.folderNamesExpanded?.[name], json.folderExpanded, json.folder] : [json.folderNames?.[name], json.folder];
  const suffixes = suffixesOf(name);
  return [
    json.fileNames?.[name],
    ...suffixes.map((suffix) => json.fileExtensions?.[suffix]),
    json.languageIds?.[languageOf(name, suffixes)],
    json.file,
  ];
}

function dataUri(file) {
  if (!dataUris.has(file)) {
    let uri;
    try {
      const mime = MIME[path.extname(file).toLowerCase()];
      if (mime) uri = `data:${mime};base64,${fs.readFileSync(file).toString('base64')}`;
    } catch {
      // missing file
    }
    dataUris.set(file, uri);
  }
  return dataUris.get(file);
}

// Folder and package.json contributions of every installed extension
exports.contributions = () => {
  if (!extensions) loadExtensions();
  return extensions;
};

// Language id from a file name, or undefined
exports.languageFor = (fileName) => languageOf(fileName.toLowerCase(), suffixesOf(fileName.toLowerCase()));

// Icon fonts write characters as CSS escapes, like \\e61d
const unescapeCss = (text) => text.replace(/\\([0-9a-f]{1,6}) ?/gi, (_, hex) => String.fromCodePoint(parseInt(hex, 16)));

// The theme's icon font as a data URI, or undefined
exports.iconFont = () => {
  loadTheme();
  const file = theme?.json.fonts?.[0]?.src?.[0]?.path;
  return file && dataUri(path.join(theme.folder, file));
};

// { image } or { text, color }, or undefined. Equal icons are the same object.
exports.iconFor = (fileName, dir, open) => {
  loadTheme();
  if (!theme) return undefined;
  const name = fileName.toLowerCase();
  const { Light, HighContrastLight } = vscode.ColorThemeKind;
  const light = [Light, HighContrastLight].includes(vscode.window.activeColorTheme.kind);
  const ids = [
    ...(light && theme.json.light ? candidates(theme.json.light, name, dir, open) : []),
    ...candidates(theme.json, name, dir, open),
  ];
  const id = ids.find((i) => theme.json.iconDefinitions?.[i]?.iconPath || theme.json.iconDefinitions?.[i]?.fontCharacter);
  if (!id) return undefined;
  if (!theme.icons.has(id)) {
    const { iconPath, fontCharacter, fontColor } = theme.json.iconDefinitions[id];
    theme.icons.set(
      id,
      iconPath ? { image: dataUri(path.join(theme.folder, iconPath)) } : { text: unescapeCss(fontCharacter), color: fontColor }
    );
  }
  return theme.icons.get(id);
};
