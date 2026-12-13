// Спільні будівельні блоки звітів (оформлення за вимогами методички).
const fs = require('fs');
const path = require('path');
const {
  Document, Packer, Paragraph, TextRun, ImageRun, AlignmentType, Footer, PageNumber,
  Table, TableRow, TableCell, WidthType, BorderStyle, ShadingType, HighlightColor,
  LevelFormat, PageBreak,
} = require('docx');

const FONT = 'Times New Roman';
const BODY = 28; // 14 pt
const LINE = 300; // 1,25
const CM = 567;
const PAGE_W = 11906 - 2 * 2 * CM; // A4 мінус поля 2 см

const run = (text, o = {}) => new TextRun({ text, font: FONT, size: BODY, ...o });

/** Звичайний абзац: двостороннє вирівнювання, відступ першого рядка 1 см. */
function p(text, o = {}) {
  const children = Array.isArray(text) ? text : [run(text, o.run)];
  return new Paragraph({
    children,
    alignment: o.align ?? AlignmentType.JUSTIFIED,
    indent: o.noIndent ? undefined : { firstLine: CM },
    spacing: { line: LINE, before: o.before ?? 0, after: o.after ?? 0 },
    keepNext: o.keepNext,
  });
}

/** Текст із **жирними** фрагментами. */
function rich(text, o = {}) {
  const parts = text.split(/(\*\*[^*]+\*\*|`[^`]+`)/).filter(Boolean).map((t) => {
    if (t.startsWith('**')) return run(t.slice(2, -2), { bold: true });
    if (t.startsWith('`')) return run(t.slice(1, -1), { font: 'Courier New', size: 24 });
    return run(t);
  });
  return p(parts, o);
}

/** Заголовок: по центру, жирний. */
function h(text, o = {}) {
  return new Paragraph({
    children: [run(text, { bold: true })],
    alignment: AlignmentType.CENTER,
    spacing: { line: LINE, before: o.before ?? 240, after: o.after ?? 120 },
    keepNext: true,
    pageBreakBefore: o.pageBreak,
  });
}

/** Підзаголовок завдання: жирний, з відступом. */
function h2(text) {
  return new Paragraph({
    children: [run(text, { bold: true })],
    alignment: AlignmentType.JUSTIFIED,
    indent: { firstLine: CM },
    spacing: { line: LINE, before: 200, after: 60 },
    keepNext: true,
  });
}

/** Маркований / нумерований список. */
function li(text, o = {}) {
  const parts = text.split(/(\*\*[^*]+\*\*|`[^`]+`)/).filter(Boolean).map((t) => {
    if (t.startsWith('**')) return run(t.slice(2, -2), { bold: true });
    if (t.startsWith('`')) return run(t.slice(1, -1), { font: 'Courier New', size: 24 });
    return run(t);
  });
  return new Paragraph({
    children: parts,
    numbering: { reference: o.numbered ? `num-${o.numbered}` : 'bullets', level: o.level ?? 0 },
    alignment: AlignmentType.JUSTIFIED,
    spacing: { line: LINE, before: 0, after: 0 },
  });
}

/** Підпис до рисунка / лістингу. */
function caption(text, o = {}) {
  return new Paragraph({
    children: [run(text, { italics: o.italics ?? false })],
    alignment: o.align ?? AlignmentType.CENTER,
    spacing: { line: LINE, before: o.before ?? 60, after: o.after ?? 120 },
    keepNext: o.keepNext,
  });
}

/** Виділене місце, куди потрібно вставити скриншот з консолі Firebase. */
function placeholder(text) {
  return new Paragraph({
    children: [run(`[ВСТАВТЕ СКРИНШОТ: ${text}]`, { bold: true, highlight: HighlightColor.YELLOW })],
    alignment: AlignmentType.CENTER,
    spacing: { line: LINE, before: 240, after: 60 },
    keepNext: true,
  });
}

/** Лістинг коду: Courier New 9 pt, сірий фон. */
function code(text) {
  const lines = text.replace(/\t/g, '  ').replace(/\s+$/, '').split(/\r?\n/);
  return lines.map((line, i) => new Paragraph({
    children: [new TextRun({ text: line.length ? line : ' ', font: 'Courier New', size: 18 })],
    shading: { type: ShadingType.CLEAR, color: 'auto', fill: 'F3F3F3' },
    spacing: { line: 240, before: i === 0 ? 60 : 0, after: i === lines.length - 1 ? 60 : 0 },
    keepLines: true,
  }));
}

/** Фрагмент файла між рядками, що відповідають start і end (включно). */
function slice(file, start, end) {
  const lines = fs.readFileSync(file, 'utf8').split(/\r?\n/);
  const find = (re, from) => {
    for (let i = from; i < lines.length; i++) if (re.test(lines[i])) return i;
    throw new Error(`${path.basename(file)}: не знайдено ${re}`);
  };
  const a = start ? find(start, 0) : 0;
  const b = end ? find(end, a + 1) : lines.length - 1;
  return lines.slice(a, b + 1).join('\n');
}

const read = (file) => fs.readFileSync(file, 'utf8');

function listing(n, title, text) {
  return [caption(`Лістинг ${n} – ${title}`, { align: AlignmentType.LEFT, keepNext: true, before: 120, after: 0 }), ...code(text)];
}

/** Таблиця з заголовком; widths — у частках ширини сторінки. */
function table(headers, rows, widths) {
  const total = PAGE_W;
  const cols = widths.map((w) => Math.round(w * total));
  cols[cols.length - 1] = total - cols.slice(0, -1).reduce((a, b) => a + b, 0);
  const border = { style: BorderStyle.SINGLE, size: 4, color: '000000' };
  const borders = { top: border, bottom: border, left: border, right: border };
  const cell = (text, i, head) => new TableCell({
    width: { size: cols[i], type: WidthType.DXA },
    borders,
    shading: head ? { type: ShadingType.CLEAR, color: 'auto', fill: 'E7E6E6' } : undefined,
    margins: { top: 40, bottom: 40, left: 80, right: 80 },
    children: [new Paragraph({
      children: [new TextRun({ text, font: FONT, size: 24, bold: head })],
      alignment: head ? AlignmentType.CENTER : AlignmentType.LEFT,
    })],
  });
  return new Table({
    width: { size: total, type: WidthType.DXA },
    columnWidths: cols,
    rows: [
      new TableRow({ tableHeader: true, children: headers.map((t, i) => cell(t, i, true)) }),
      ...rows.map((r) => new TableRow({ children: r.map((t, i) => cell(t, i, false)) })),
    ],
  });
}

/** Рисунки сіткою (cols у рядку, таблиця без рамок). items: [{file, caption}] */
function imageGrid(items, startNo, widthCm = 5.1, cols = 3) {
  const none = { style: BorderStyle.NONE, size: 0, color: 'FFFFFF' };
  const borders = { top: none, bottom: none, left: none, right: none };
  const cw = Math.floor(PAGE_W / cols);
  const rows = [];
  for (let i = 0; i < items.length; i += cols) {
    rows.push(new TableRow({
      cantSplit: true,
      children: [...Array(cols).keys()].map((k) => {
        const it = items[i + k];
        const children = [];
        if (it) {
          const buf = fs.readFileSync(it.file);
          const w = buf.readUInt32BE(16), hh = buf.readUInt32BE(20);
          const wpx = widthCm * 37.8;
          children.push(new Paragraph({
            alignment: AlignmentType.CENTER,
            children: [new ImageRun({ type: 'png', data: buf, transformation: { width: wpx, height: wpx * hh / w } })],
          }));
          children.push(new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 40, after: 120 },
            children: [run(`Рис. ${startNo + i + k} – ${it.caption}`, { size: 22 })],
          }));
        } else children.push(new Paragraph({ children: [] }));
        return new TableCell({ width: { size: cw, type: WidthType.DXA }, borders, children });
      }),
    }));
  }
  return new Table({ width: { size: cw * cols, type: WidthType.DXA }, columnWidths: Array(cols).fill(cw), rows });
}

/** Титульний аркуш. */
function titlePage({ labNo, topic, student, group, teacher }) {
  const c = (text, o = {}) => new Paragraph({
    children: [run(text, o)], alignment: AlignmentType.CENTER, spacing: { line: LINE, before: o.before ?? 0, after: 0 },
  });
  const r = (text, o = {}) => new Paragraph({
    children: [run(text, o)], alignment: AlignmentType.RIGHT, spacing: { line: LINE, before: o.before ?? 0, after: 0 },
  });
  return [
    c('МІНІСТЕРСТВО ОСВІТИ І НАУКИ УКРАЇНИ', { bold: true }),
    c('НАЦІОНАЛЬНИЙ УНІВЕРСИТЕТ "ЛЬВІВСЬКА ПОЛІТЕХНІКА"', { bold: true }),
    r('Інститут КНІТ', { before: 300 }),
    r('Кафедра ПЗ'),
    c('ЗВІТ', { size: 36, before: 2700 }),
    c(`До лабораторної роботи № ${labNo}`),
    c('З дисципліни: “Кросплатформне програмування”'),
    c(`На тему: “${topic}”`),
    r('Лектор:', { before: 1500, bold: true }),
    r('док. філософ.'),
    r(teacher),
    r('Виконала:', { before: 300, bold: true }),
    r(`ст. групи ${group}`),
    r(student),
    r('Прийняв:', { before: 300, bold: true }),
    r('док. філософ.'),
    r(teacher),
    r('« ____ » ________  2026 р.', { before: 600 }),
    r('∑= _____                               .'),
    c('Львів – 2026', { before: 1500 }),
    new Paragraph({ children: [new PageBreak()] }),
  ];
}

function buildDocument(children) {
  const numbered = [1, 2, 3, 4, 5, 6].map((i) => ({
    reference: `num-${i}`,
    levels: [{
      level: 0, format: LevelFormat.DECIMAL, text: '%1.', alignment: AlignmentType.LEFT,
      style: { paragraph: { indent: { left: CM + 400, hanging: 400 } }, run: { font: FONT, size: BODY } },
    }],
  }));
  return new Document({
    styles: { default: { document: { run: { font: FONT, size: BODY } } } },
    numbering: {
      config: [
        {
          reference: 'bullets',
          levels: [
            { level: 0, format: LevelFormat.BULLET, text: '–', alignment: AlignmentType.LEFT,
              style: { paragraph: { indent: { left: CM + 360, hanging: 360 } }, run: { font: FONT, size: BODY } } },
            { level: 1, format: LevelFormat.BULLET, text: '•', alignment: AlignmentType.LEFT,
              style: { paragraph: { indent: { left: CM + 900, hanging: 360 } }, run: { font: FONT, size: BODY } } },
          ],
        },
        ...numbered,
      ],
    },
    sections: [{
      properties: {
        titlePage: true, // без номера на першій сторінці
        page: {
          size: { width: 11906, height: 16838 },
          margin: { top: 2 * CM, bottom: 2 * CM, left: 2 * CM, right: 2 * CM, footer: CM },
          pageNumbers: { start: 1 },
        },
      },
      footers: {
        default: new Footer({
          children: [new Paragraph({
            alignment: AlignmentType.CENTER,
            children: [new TextRun({ children: [PageNumber.CURRENT], font: FONT, size: 24 })],
          })],
        }),
        first: new Footer({ children: [new Paragraph({ children: [] })] }),
      },
      children,
    }],
  });
}

async function save(doc, file) {
  fs.writeFileSync(file, await Packer.toBuffer(doc));
  console.log('saved', file);
}

module.exports = {
  p, rich, h, h2, li, caption, placeholder, code, slice, read, listing, table, imageGrid,
  titlePage, buildDocument, save,
};
