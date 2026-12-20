// Colors text as the editor does, for the preview: with VS Code's own copy of its TextMate library, the
// grammars of the installed extensions and the rules of the color theme.
//
// VS Code has no API for this. The library is not meant for extensions: if it moves, text has no colors.
// The colors that language servers add on top, like those of clangd, are not here.
const vscode = require('vscode');
const fs = require('fs');
const path = require('path');
const { contributions, languageFor } = require('./icons');

const MAX_COLUMNS = 400; // longer lines are cut
const LINES_AT_ONCE = 100; // then other work gets a turn: Neovim shares this process

let setup; // promise of { registry, INITIAL, colors }, for the current theme
const grammarFiles = new Map(); // scope -> file
const languageScopes = new Map(); // language id -> scope
const injections = new Map(); // scope -> scopes injected into it

const modules = () => path.join(vscode.env.appRoot, 'node_modules.asar');

// JSON with comments and trailing commas, as in themes
function parseJsonc(text) {
  const clean = text.replace(/"(?:[^"\\]|\\.)*"|\/\/[^\n]*|\/\*[\s\S]*?\*\//g, (part) => (part[0] === '"' ? part : ''));
  return JSON.parse(clean.replace(/"(?:[^"\\]|\\.)*"|,(?=\s*[}\]])/g, (part) => (part[0] === '"' ? part : '')));
}

function loadGrammars() {
  if (grammarFiles.size) return;
  for (const [folder, { grammars = [] }] of contributions()) {
    for (const { language, scopeName, path: file, injectTo = [] } of grammars) {
      if (!scopeName || !file) continue;
      grammarFiles.set(scopeName, path.join(folder, file));
      if (language) languageScopes.set(language, scopeName);
      for (const scope of injectTo) injections.set(scope, [...(injections.get(scope) || []), scopeName]);
    }
  }
}

function themeRules(file) {
  const theme = parseJsonc(fs.readFileSync(file, 'utf8'));
  const rules = theme.include ? themeRules(path.join(path.dirname(file), theme.include)) : [];
  return Array.isArray(theme.tokenColors) ? [...rules, ...theme.tokenColors] : rules;
}

// The theme, and the changes to it in the user's settings
function currentRules() {
  const workbench = vscode.workspace.getConfiguration('workbench');
  const { Light, HighContrastLight } = vscode.ColorThemeKind;
  const light = [Light, HighContrastLight].includes(vscode.window.activeColorTheme.kind);
  const automatic = vscode.workspace.getConfiguration('window').get('autoDetectColorScheme');
  const id = workbench.get(automatic ? `preferred${light ? 'Light' : 'Dark'}ColorTheme` : 'colorTheme');
  const rules = [{ settings: { foreground: light ? '#000000' : '#ffffff', background: light ? '#ffffff' : '#000000' } }];
  for (const [folder, { themes = [] }] of contributions()) {
    const theme = themes.find((t) => (t.id || t.label) === id);
    if (!theme) continue;
    rules.push(...themeRules(path.join(folder, theme.path)).filter((rule) => rule.scope));
    break;
  }
  const custom = vscode.workspace.getConfiguration('editor').get('tokenColorCustomizations') || {};
  return [...rules, ...(custom.textMateRules || []), ...(custom[`[${id}]`]?.textMateRules || [])];
}

async function start() {
  const { Registry, INITIAL } = require(path.join(modules(), 'vscode-textmate'));
  const oniguruma = require(path.join(modules(), 'vscode-oniguruma'));
  if (!start.wasm) {
    const wasm = fs.readFileSync(path.join(`${modules()}.unpacked`, 'vscode-oniguruma', 'release', 'onig.wasm'));
    start.wasm = oniguruma.loadWASM(wasm);
  }
  await start.wasm;
  loadGrammars();
  const registry = new Registry({
    onigLib: Promise.resolve({
      createOnigScanner: (patterns) => new oniguruma.OnigScanner(patterns),
      createOnigString: (text) => new oniguruma.OnigString(text),
    }),
    theme: { settings: currentRules() },
    getInjections: (scope) => injections.get(scope),
    async loadGrammar(scope) {
      const file = grammarFiles.get(scope);
      if (!file) return null;
      const text = await fs.promises.readFile(file, 'utf8');
      return file.endsWith('.json') ? parseJsonc(text) : require(path.join(modules(), 'vscode-textmate')).parseRawGrammar(text, file);
    },
  });
  return { registry, INITIAL };
}

// After a change of theme
exports.reset = () => { setup = undefined; };

// Lines of [text, color, font style] parts. Colors are undefined for the default one, and the font style has
// the bits 1 for italic, 2 for bold, 4 for underline and 8 for strikethrough. Stops early, with undefined,
// when cancelled() is true.
exports.highlight = async (lines, fileName, languageId, cancelled) => {
  const cut = lines.map((line) => (line.length > MAX_COLUMNS ? `${line.slice(0, MAX_COLUMNS)}…` : line));
  const plain = cut.map((line) => [[line]]);
  try {
    setup ??= start();
    const { registry, INITIAL } = await setup;
    const scope = languageScopes.get(languageId || languageFor(fileName));
    const grammar = scope && (await registry.loadGrammar(scope));
    if (!grammar) return plain;
    const colors = registry.getColorMap();
    const result = [];
    let state = INITIAL;
    for (const [index, line] of cut.entries()) {
      if (index % LINES_AT_ONCE === 0) {
        await new Promise(setImmediate);
        if (cancelled()) return undefined;
      }
      const { tokens, ruleStack } = grammar.tokenizeLine2(line, state, 200);
      state = ruleStack;
      const parts = [];
      for (let i = 0; i < tokens.length; i += 2) {
        const color = (tokens[i + 1] & 0xff8000) >>> 15;
        parts.push([line.slice(tokens[i], tokens[i + 2]), color > 1 ? colors[color] : undefined, (tokens[i + 1] & 0x7800) >>> 11]);
      }
      result.push(parts);
    }
    return result;
  } catch (error) {
    console.error('Float Explorer: cannot highlight', error);
    return plain;
  }
};
