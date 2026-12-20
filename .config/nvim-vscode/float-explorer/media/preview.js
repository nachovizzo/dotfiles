// Draws the preview. Shared by the popup, next to its tree, and the window that the sidebar opens
function element(tag, className, text = '') {
  const result = document.createElement(tag);
  result.className = className;
  result.textContent = text;
  return result;
}

function drawIcon(icon, fallback = '') {
  if (icon?.image) {
    const image = element('img', 'icon');
    image.alt = '';
    image.src = icon.image;
    return image;
  }
  const glyph = element('span', icon ? 'icon glyph' : 'icon', icon ? icon.text : fallback);
  glyph.style.color = icon?.color || '';
  return glyph;
}

function drawLine(parts, index) {
  const line = element('div', 'line');
  const code = element('span', 'code');
  for (const [text, color, style] of parts) {
    const part = element('span', '', text);
    if (color) part.style.color = color;
    if (style & 1) part.style.fontStyle = 'italic';
    if (style & 2) part.style.fontWeight = 'bold';
    if (style & 12) part.style.textDecoration = `${style & 4 ? 'underline' : ''} ${style & 8 ? 'line-through' : ''}`;
    code.append(part);
  }
  line.append(element('span', 'number', String(index + 1)), code);
  return line;
}

function drawEntry({ name, dir, icon }) {
  const row = element('div', `entry${dir ? ' dir' : ''}`);
  row.append(drawIcon(icon, dir ? '▸' : ''), element('span', 'name', name));
  return row;
}

// Number of lines of the license that a file starts with, or 0
function licenseLines(lines) {
  const texts = lines.map((parts) => parts.map(([text]) => text).join(''));
  const end = texts.findIndex((text) => !/^\s*(\/\/|\/\*|\*|#(\s|!|$)|--|%|;|<!--|$)/.test(text));
  return end > 5 && /copyright|license/i.test(texts.slice(0, end).join('\n')) ? end : 0;
}

function drawPreview(target, data) {
  const same = target.dataset.path === data.path;
  target.dataset.path = data.path ?? '';
  let rest; // the lines after the license
  target.style.tabSize = data.tabSize || 4;
  if (data.lines) {
    target.style.setProperty('--digits', String(data.lines.length).length);
    const lines = data.lines.map(drawLine);
    if (data.more) lines.push(element('div', 'hint', '…'));
    const license = licenseLines(data.lines);
    if (license) {
      // At least as high as the pane, so that even a short file can scroll past its license
      rest = element('div', 'rest');
      rest.append(...lines.splice(license));
      lines.push(rest);
    }
    target.replaceChildren(...lines);
  } else if (data.entries) {
    target.replaceChildren(...data.entries.map(drawEntry));
  } else if (data.image) {
    const image = element('img', 'picture');
    image.alt = data.path;
    image.src = data.image;
    target.replaceChildren(image);
  } else {
    target.replaceChildren(element('div', 'hint', data.note || ''));
  }
  if (same) return;
  // Start after the license: it says nothing about the file
  target.scrollTop = 0;
  if (rest) target.scrollTop = rest.getBoundingClientRect().top - target.getBoundingClientRect().top;
}

const scrollPreview = (target, direction) => target.scrollBy({ top: direction * Math.round(target.clientHeight / 3) });
