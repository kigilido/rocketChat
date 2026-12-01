/**
 * Generates the printable Rocket Chat brand guide.
 *
 * The colour, mark, typography and rule data is imported from
 * `src/config/brand.ts` — the exact module the website renders from — so the
 * PDF and the /brand page can never disagree. Re-run from the `web` folder with:
 *
 *   bun run scripts/build-brand-pdf.ts
 */

import { createWriteStream } from "node:fs";
import { readdirSync, statSync } from "node:fs";
import { join, resolve } from "node:path";

import PDFDocument from "pdfkit";

import {
  BRAND_COLORS,
  BRAND_GRADIENT,
  BRAND_MARKS,
  BRAND_RULES,
  BRAND_TYPOGRAPHY,
  type BrandColorGroup,
  type BrandMark,
} from "../src/config/brand";

const ROOT = resolve(import.meta.dir, "..");
const PUBLIC_DIR = join(ROOT, "public");
const BRAND_DIR = join(PUBLIC_DIR, "brand");
const OUT_PATH = join(PUBLIC_DIR, "rocket-chat-brand-guide.pdf");

const PAGE_W = 612;
const PAGE_H = 792;
const MARGIN = 54;
const CONTENT_W = PAGE_W - MARGIN * 2;

const INK = {
  canvas: "#0A0B10",
  surface: "#14161F",
  elevated: "#1C1F2B",
  primary: "#F4F6FB",
  secondary: "#9AA0B2",
  tertiary: "#5C6072",
  lime: "#C6FF4D",
  cyan: "#4DE1FF",
  danger: "#FF5C72",
} as const;

const FONT = {
  regular: "Helvetica",
  bold: "Helvetica-Bold",
  oblique: "Helvetica-Oblique",
  mono: "Courier",
  monoBold: "Courier-Bold",
} as const;

type Doc = InstanceType<typeof PDFDocument>;

const TOTAL_PAGES = 10;
let pageNumber = 0;
/** Incremented by the `pageAdded` listener, including any page PDFKit adds on its own. */
let actualPages = 0;

const GENERATED_ON = new Date().toLocaleDateString("en-US", {
  year: "numeric",
  month: "long",
  day: "numeric",
});

/** Paints the near-black canvas that every page sits on. */
function paintCanvas(doc: Doc): void {
  doc.save().rect(0, 0, PAGE_W, PAGE_H).fill(INK.canvas).restore();
}

/** Faint lime graticule echoing the app's scanner backdrop. */
function paintScannerGrid(doc: Doc, opacity: number): void {
  doc.save().opacity(opacity).lineWidth(0.5).strokeColor(INK.lime);
  for (let x = 0; x <= PAGE_W; x += 28) doc.moveTo(x, 0).lineTo(x, PAGE_H).stroke();
  for (let y = 0; y <= PAGE_H; y += 28) doc.moveTo(0, y).lineTo(PAGE_W, y).stroke();
  doc.restore();
}

/** The lime-to-cyan signature, as a reusable fill. */
function accentGradient(doc: Doc, x: number, y: number, w: number, h: number) {
  return doc.linearGradient(x, y, x + w, y + h).stop(0, INK.lime).stop(1, INK.cyan);
}

function footer(doc: Doc): void {
  const y = PAGE_H - 38;
  doc.save().opacity(0.28).lineWidth(0.5).strokeColor(INK.secondary)
    .moveTo(MARGIN, y - 12).lineTo(PAGE_W - MARGIN, y - 12).stroke().restore();

  doc.font(FONT.mono).fontSize(7).fillColor(INK.tertiary)
    .text("ROCKET CHAT / BRAND KIT", MARGIN, y, { width: CONTENT_W / 2, lineBreak: false });

  doc.font(FONT.mono).fontSize(7).fillColor(INK.tertiary).text(
    `${String(pageNumber).padStart(2, "0")} / ${String(TOTAL_PAGES).padStart(2, "0")}`,
    PAGE_W / 2,
    y,
    { width: CONTENT_W / 2, align: "right", lineBreak: false },
  );
}

/** Starts a fresh dark page and returns the y cursor to begin writing at. */
function newPage(doc: Doc, opts: { grid?: boolean } = {}): number {
  doc.addPage();
  pageNumber += 1;
  paintCanvas(doc);
  if (opts.grid) paintScannerGrid(doc, 0.04);
  footer(doc);
  return MARGIN;
}

/** Section eyebrow + title block. Returns the y cursor below it. */
function sectionHeading(doc: Doc, y: number, eyebrow: string, title: string, blurb?: string): number {
  doc.font(FONT.mono).fontSize(8).fillColor(INK.lime).text(eyebrow.toUpperCase(), MARGIN, y, {
    width: CONTENT_W,
    characterSpacing: 1.6,
  });

  let cursor = doc.y + 8;
  doc.font(FONT.bold).fontSize(26).fillColor(INK.primary).text(title, MARGIN, cursor, {
    width: CONTENT_W,
    lineGap: 1,
  });
  cursor = doc.y + 8;

  if (blurb) {
    doc.font(FONT.regular).fontSize(10.5).fillColor(INK.secondary).text(blurb, MARGIN, cursor, {
      width: CONTENT_W * 0.86,
      lineGap: 3.2,
    });
    cursor = doc.y + 6;
  }

  doc.save().lineWidth(1.5)
    .strokeColor(accentGradient(doc, MARGIN, cursor + 8, 92, 0))
    .moveTo(MARGIN, cursor + 9).lineTo(MARGIN + 92, cursor + 9).stroke().restore();

  return cursor + 26;
}

/** Rounded panel used for cards throughout the document. */
function panel(doc: Doc, x: number, y: number, w: number, h: number, fill = INK.surface): void {
  doc.save().roundedRect(x, y, w, h, 10).fill(fill).restore();
  doc.save().opacity(0.1).lineWidth(0.6).strokeColor(INK.primary)
    .roundedRect(x, y, w, h, 10).stroke().restore();
}

/* ------------------------------------------------------------------ */
/* Pages                                                               */
/* ------------------------------------------------------------------ */

function coverPage(doc: Doc): void {
  doc.addPage();
  pageNumber = 1;
  paintCanvas(doc);
  paintScannerGrid(doc, 0.06);

  // Soft accent bloom behind the icon.
  doc.save().opacity(0.13).circle(PAGE_W / 2, 236, 118).fill(INK.lime).restore();
  doc.save().opacity(0.1).circle(PAGE_W / 2 + 34, 262, 96).fill(INK.cyan).restore();

  doc.image(join(BRAND_DIR, "app-icon-v2-512.png"), PAGE_W / 2 - 68, 168, { width: 136 });

  const titleY = 356;
  doc.font(FONT.bold).fontSize(52).fillColor(accentGradient(doc, MARGIN, titleY, CONTENT_W, 56))
    .text("Rocket Chat", MARGIN, titleY, { width: CONTENT_W, align: "center", characterSpacing: -1.4 });

  doc.font(FONT.regular).fontSize(19).fillColor(INK.secondary)
    .text("Brand Kit", MARGIN, doc.y + 4, { width: CONTENT_W, align: "center", characterSpacing: 5 });

  doc.save().lineWidth(2)
    .strokeColor(accentGradient(doc, PAGE_W / 2 - 40, 470, 80, 0))
    .moveTo(PAGE_W / 2 - 40, 470).lineTo(PAGE_W / 2 + 40, 470).stroke().restore();

  doc.font(FONT.regular).fontSize(11).fillColor(INK.secondary).text(
    "Marks, colour, typography and usage rules for the Rocket Chat iOS app and website. Every asset referenced here ships in the accompanying kit.",
    MARGIN + 62,
    494,
    { width: CONTENT_W - 124, align: "center", lineGap: 4 },
  );

  const chips = ["3 MARKS", "11 COLOURS", "22 FILES"];
  const chipW = 108;
  const chipGap = 12;
  const chipsX = (PAGE_W - (chipW * chips.length + chipGap * (chips.length - 1))) / 2;
  chips.forEach((chip, i) => {
    const x = chipsX + i * (chipW + chipGap);
    doc.save().opacity(0.16).roundedRect(x, 578, chipW, 30, 15).fill(INK.lime).restore();
    doc.font(FONT.mono).fontSize(8.5).fillColor(INK.lime)
      .text(chip, x, 589, { width: chipW, align: "center", characterSpacing: 1 });
  });

  doc.font(FONT.mono).fontSize(8).fillColor(INK.tertiary).text(
    `GENERATED ${GENERATED_ON.toUpperCase()}`,
    MARGIN,
    PAGE_H - 74,
    { width: CONTENT_W, align: "center", characterSpacing: 1.2 },
  );
  doc.font(FONT.mono).fontSize(7.5).fillColor(INK.tertiary).text(
    "INTERNAL REFERENCE — NOT FOR PUBLIC DISTRIBUTION",
    MARGIN,
    PAGE_H - 60,
    { width: CONTENT_W, align: "center", characterSpacing: 1.2 },
  );
}

const STATUS_LABEL: Record<BrandMark["status"], { text: string; color: string }> = {
  retired: { text: "RETIRED", color: INK.secondary },
  current: { text: "CURRENT — IN THE APP", color: INK.lime },
  web: { text: "WEBSITE MARK", color: INK.cyan },
};

function markPage(doc: Doc, mark: BrandMark, index: number): void {
  let y = newPage(doc);
  y = sectionHeading(doc, y, `01.${index + 1} — Logo`, mark.name);

  // Art plate.
  const plateH = 210;
  panel(doc, MARGIN, y, CONTENT_W, plateH, INK.canvas);
  doc.save().opacity(0.5).lineWidth(0.6).strokeColor(INK.lime)
    .roundedRect(MARGIN, y, CONTENT_W, plateH, 10).stroke().restore();

  const artSize = 148;
  doc.image(join(BRAND_DIR, `${mark.id === "web" ? "web-rocket" : `app-icon-${mark.id}`}-512.png`),
    PAGE_W / 2 - artSize / 2, y + (plateH - artSize) / 2, { width: artSize });

  const status = STATUS_LABEL[mark.status];
  doc.font(FONT.mono).fontSize(7.5).fillColor(status.color)
    .text(status.text, MARGIN + 16, y + 16, { width: CONTENT_W - 32, characterSpacing: 1.2 });
  doc.font(FONT.mono).fontSize(7.5).fillColor(INK.tertiary)
    .text(mark.era.toUpperCase(), MARGIN + 16, y + plateH - 24, {
      width: CONTENT_W - 32,
      align: "right",
      characterSpacing: 1,
    });

  y += plateH + 22;

  doc.font(FONT.regular).fontSize(10.5).fillColor(INK.primary)
    .text(mark.description, MARGIN, y, { width: CONTENT_W, lineGap: 3.4 });
  y = doc.y + 16;

  // Rationale card.
  const rationaleH = doc.font(FONT.regular).fontSize(10)
    .heightOfString(mark.rationale, { width: CONTENT_W - 36, lineGap: 3.4 }) + 46;
  panel(doc, MARGIN, y, CONTENT_W, rationaleH);
  doc.font(FONT.bold).fontSize(9).fillColor(INK.lime)
    .text("WHY IT LOOKS THIS WAY", MARGIN + 18, y + 16, { width: CONTENT_W - 36, characterSpacing: 0.8 });
  doc.font(FONT.regular).fontSize(10).fillColor(INK.secondary)
    .text(mark.rationale, MARGIN + 18, y + 32, { width: CONTENT_W - 36, lineGap: 3.4 });
  y += rationaleH + 22;

  doc.font(FONT.mono).fontSize(8).fillColor(INK.tertiary)
    .text("INCLUDED RENDITIONS", MARGIN, y, { width: CONTENT_W, characterSpacing: 1.2 });
  y = doc.y + 10;

  const pillW = 62;
  mark.sizes.forEach((size, i) => {
    const x = MARGIN + i * (pillW + 8);
    doc.save().opacity(0.08).roundedRect(x, y, pillW, 24, 6).fill(INK.primary).restore();
    doc.save().opacity(0.14).lineWidth(0.6).strokeColor(INK.primary)
      .roundedRect(x, y, pillW, 24, 6).stroke().restore();
    doc.font(FONT.mono).fontSize(8.5).fillColor(INK.primary)
      .text(`${size.label}px`, x, y + 8, { width: pillW, align: "center" });
  });
}

function evolutionPage(doc: Doc): void {
  let y = newPage(doc);
  y = sectionHeading(
    doc,
    y,
    "02 — Evolution",
    "What changed, and why",
    "The concept never moved. Only the weight did. Both files ship in the kit so the history is preserved, but only the current mark should appear anywhere public.",
  );

  const cardW = (CONTENT_W - 56) / 2;
  const cardH = 250;

  const drawStage = (x: number, file: string, label: string, note: string, tint: string) => {
    panel(doc, x, y, cardW, cardH, INK.canvas);
    doc.save().opacity(0.45).lineWidth(0.6).strokeColor(tint)
      .roundedRect(x, y, cardW, cardH, 10).stroke().restore();
    doc.image(join(BRAND_DIR, file), x + cardW / 2 - 56, y + 30, { width: 112 });
    doc.font(FONT.bold).fontSize(11.5).fillColor(INK.primary)
      .text(label, x + 14, y + 168, { width: cardW - 28, align: "center" });
    doc.font(FONT.regular).fontSize(9.5).fillColor(INK.secondary)
      .text(note, x + 14, doc.y + 5, { width: cardW - 28, align: "center", lineGap: 2.5 });
  };

  drawStage(MARGIN, "app-icon-v1-256.png", "Solid bubble, heavy frame", "Strokes fill in below 128px", INK.secondary);
  drawStage(MARGIN + cardW + 56, "app-icon-v2-256.png", "Outlined bubble, corner ticks", "Holds its shape at 64px", INK.lime);

  // Arrow between the two stages.
  const ax = MARGIN + cardW + 20;
  const ay = y + cardH / 2;
  doc.save().lineWidth(1.6).strokeColor(INK.lime)
    .moveTo(ax, ay).lineTo(ax + 16, ay).stroke()
    .moveTo(ax + 10, ay - 5).lineTo(ax + 16, ay).lineTo(ax + 10, ay + 5).stroke().restore();

  y += cardH + 26;

  const notes: [string, string][] = [
    ["Stroke weight", "Heavy brackets thinned to hairlines, so the glow no longer bleeds into the bubble at small sizes."],
    ["Frame coverage", "Full enclosure reduced to four corner ticks, freeing the centre and letting the bubble carry the mark."],
    ["Gradient placement", "Moved off the frame and onto the bubble itself, giving the accent one clear job instead of two."],
  ];

  notes.forEach(([title, body]) => {
    doc.save().circle(MARGIN + 3, y + 6, 3).fill(INK.lime).restore();
    doc.font(FONT.bold).fontSize(10).fillColor(INK.primary)
      .text(title, MARGIN + 16, y, { width: 120, lineBreak: false });
    doc.font(FONT.regular).fontSize(10).fillColor(INK.secondary)
      .text(body, MARGIN + 146, y, { width: CONTENT_W - 146, lineGap: 3 });
    y = doc.y + 12;
  });
}

function drawSwatchGrid(doc: Doc, group: BrandColorGroup, startY: number): number {
  let y = startY;

  doc.font(FONT.bold).fontSize(13).fillColor(INK.primary)
    .text(group.title, MARGIN, y, { width: CONTENT_W });
  doc.font(FONT.regular).fontSize(9.5).fillColor(INK.secondary)
    .text(group.description, MARGIN, doc.y + 3, { width: CONTENT_W * 0.92, lineGap: 2.6 });
  y = doc.y + 12;

  const cols = 3;
  const gutter = 12;
  const cardW = (CONTENT_W - gutter * (cols - 1)) / cols;
  const cardH = 138;

  group.colors.forEach((color, i) => {
    const col = i % cols;
    const row = Math.floor(i / cols);
    const x = MARGIN + col * (cardW + gutter);
    const cardY = y + row * (cardH + gutter);

    panel(doc, x, cardY, cardW, cardH);

    // Colour block with a flat top and square bottom corners handled by clipping.
    doc.save().roundedRect(x, cardY, cardW, 54, 10).clip()
      .rect(x, cardY, cardW, 54).fill(color.hex).restore();
    doc.save().rect(x, cardY + 34, cardW, 20).fill(color.hex).restore();

    doc.font(FONT.bold).fontSize(9.5).fillColor(INK.primary)
      .text(color.name, x + 12, cardY + 64, { width: cardW - 24, lineBreak: false });
    doc.font(FONT.monoBold).fontSize(9).fillColor(INK.lime)
      .text(color.hex, x + 12, cardY + 78, { width: cardW - 24, lineBreak: false });
    doc.font(FONT.mono).fontSize(7.5).fillColor(INK.tertiary)
      .text(`rgb(${color.rgb})`, x + 12, cardY + 90, { width: cardW - 24, lineBreak: false });
    doc.font(FONT.regular).fontSize(8).fillColor(INK.secondary)
      .text(color.usage, x + 12, cardY + 103, { width: cardW - 24, height: 22, lineGap: 1.5, ellipsis: true });
  });

  const rows = Math.ceil(group.colors.length / cols);
  return y + rows * (cardH + gutter) + 10;
}

function colourPageOne(doc: Doc): void {
  let y = newPage(doc);
  y = sectionHeading(
    doc,
    y,
    "03 — Colour",
    "The palette",
    "Eleven colours, no more. Every value is lifted straight from the app's theme file, so the app, the website and this document cannot drift apart.",
  );

  // Gradient band.
  const bandH = 82;
  doc.save().roundedRect(MARGIN, y, CONTENT_W, bandH, 10)
    .fill(accentGradient(doc, MARGIN, y, CONTENT_W, bandH)).restore();

  doc.font(FONT.bold).fontSize(13).fillColor(INK.canvas)
    .text(BRAND_GRADIENT.name, MARGIN + 18, y + 22, { width: CONTENT_W - 36 });
  doc.font(FONT.mono).fontSize(8).fillColor(INK.canvas)
    .text(BRAND_GRADIENT.css, MARGIN + 18, y + 42, { width: CONTENT_W - 36 });
  doc.font(FONT.regular).fontSize(8.5).fillColor(INK.canvas)
    .text("Primary actions and highlights only — never a page background.", MARGIN + 18, y + 56, {
      width: CONTENT_W - 36,
    });

  y += bandH + 22;
  y = drawSwatchGrid(doc, BRAND_COLORS[0], y);
  drawSwatchGrid(doc, BRAND_COLORS[1], y + 4);
}

function colourPageTwo(doc: Doc): void {
  let y = newPage(doc);
  y = sectionHeading(doc, y, "03 — Colour, continued", "Text and status");

  y = drawSwatchGrid(doc, BRAND_COLORS[2], y);
  y = drawSwatchGrid(doc, BRAND_COLORS[3], y + 4);

  const noteH = 76;
  panel(doc, MARGIN, y + 6, CONTENT_W, noteH, INK.elevated);
  doc.font(FONT.bold).fontSize(9).fillColor(INK.cyan)
    .text("SOURCE OF TRUTH", MARGIN + 18, y + 22, { width: CONTENT_W - 36, characterSpacing: 0.8 });
  doc.font(FONT.regular).fontSize(9.5).fillColor(INK.secondary).text(
    "These values live in the iOS app's Theme file. If a colour is ever retuned there, this document and the website must be regenerated from it — not edited by hand.",
    MARGIN + 18,
    y + 38,
    { width: CONTENT_W - 36, lineGap: 3 },
  );
}

function typographyPage(doc: Doc): void {
  let y = newPage(doc);
  y = sectionHeading(
    doc,
    y,
    "04 — Typography",
    "Type",
    "There is no licensed typeface to buy or embed. The brand uses each platform's system face, which keeps it fast, native, and accessible by default.",
  );

  const faces = [
    { ...BRAND_TYPOGRAPHY.primary, sample: "Aa", mono: false },
    { ...BRAND_TYPOGRAPHY.web, sample: "Aa", mono: false },
    { ...BRAND_TYPOGRAPHY.mono, sample: "Aa", mono: true },
  ];

  const cardW = (CONTENT_W - 24) / 3;
  const cardH = 168;

  faces.forEach((face, i) => {
    const x = MARGIN + i * (cardW + 12);
    panel(doc, x, y, cardW, cardH);
    doc.font(face.mono ? FONT.monoBold : FONT.bold).fontSize(face.mono ? 34 : 42)
      .fillColor(INK.primary)
      .text(face.sample, x + 14, y + 18, { width: cardW - 28, lineBreak: false });
    doc.font(FONT.bold).fontSize(10.5).fillColor(INK.primary)
      .text(face.name, x + 14, y + 76, { width: cardW - 28 });
    doc.font(FONT.mono).fontSize(7.5).fillColor(INK.lime)
      .text(face.detail, x + 14, doc.y + 3, { width: cardW - 28, lineGap: 2 });
    doc.font(FONT.regular).fontSize(8.5).fillColor(INK.secondary)
      .text(face.note, x + 14, doc.y + 6, { width: cardW - 28, lineGap: 2.4 });
  });

  y += cardH + 24;

  // Specimens.
  doc.font(FONT.mono).fontSize(8).fillColor(INK.tertiary)
    .text("SPECIMENS", MARGIN, y, { width: CONTENT_W, characterSpacing: 1.2 });
  y = doc.y + 12;

  const specimens: { label: string; font: string; size: number; text: string; color: string }[] = [
    { label: "Display / Bold", font: FONT.bold, size: 22, text: "Scan a plate. Start a conversation.", color: INK.primary },
    { label: "Body / Regular", font: FONT.regular, size: 12, text: "ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789", color: INK.secondary },
    { label: "Mono / Plate reading", font: FONT.monoBold, size: 20, text: "7 X K R 2 9 4", color: INK.lime },
  ];

  specimens.forEach((spec) => {
    doc.font(FONT.mono).fontSize(7).fillColor(INK.tertiary)
      .text(spec.label.toUpperCase(), MARGIN, y, { width: CONTENT_W, characterSpacing: 1 });
    doc.font(spec.font).fontSize(spec.size).fillColor(spec.color)
      .text(spec.text, MARGIN, doc.y + 5, { width: CONTENT_W, lineGap: 2 });
    y = doc.y + 16;
  });

  const noteH = 62;
  panel(doc, MARGIN, y, CONTENT_W, noteH, INK.elevated);
  doc.font(FONT.bold).fontSize(9).fillColor(INK.cyan)
    .text("A NOTE ON THIS DOCUMENT", MARGIN + 18, y + 16, { width: CONTENT_W - 36, characterSpacing: 0.8 });
  doc.font(FONT.regular).fontSize(9).fillColor(INK.secondary).text(
    "The specimens above are set in a stand-in face. SF Pro cannot be embedded in a redistributable PDF under Apple's licence — on an Apple device the brand resolves to the real SF Pro automatically.",
    MARGIN + 18,
    y + 31,
    { width: CONTENT_W - 36, lineGap: 2.8 },
  );
}

function rulesPage(doc: Doc): void {
  let y = newPage(doc);
  y = sectionHeading(doc, y, "05 — Usage", "Rules", "Short enough that anyone can follow them.");

  const colW = (CONTENT_W - 20) / 2;

  const measure = (items: readonly string[]) =>
    items.reduce(
      (total, item) =>
        total + doc.font(FONT.regular).fontSize(9.5).heightOfString(item, { width: colW - 46, lineGap: 2.8 }) + 12,
      0,
    );

  const boxH = Math.max(measure(BRAND_RULES.dos), measure(BRAND_RULES.donts)) + 56;

  // Do column.
  doc.save().roundedRect(MARGIN, y, colW, boxH, 10).fillOpacity(0.06).fill(INK.lime).restore();
  doc.save().opacity(0.3).lineWidth(0.8).strokeColor(INK.lime)
    .roundedRect(MARGIN, y, colW, boxH, 10).stroke().restore();
  doc.font(FONT.bold).fontSize(9.5).fillColor(INK.lime)
    .text("DO", MARGIN + 18, y + 18, { width: colW - 36, characterSpacing: 1.4 });

  let dy = y + 40;
  BRAND_RULES.dos.forEach((rule) => {
    doc.save().lineWidth(1.4).strokeColor(INK.lime)
      .moveTo(MARGIN + 19, dy + 5).lineTo(MARGIN + 22, dy + 8.5).lineTo(MARGIN + 27, dy + 2).stroke().restore();
    doc.font(FONT.regular).fontSize(9.5).fillColor(INK.primary)
      .text(rule, MARGIN + 36, dy, { width: colW - 54, lineGap: 2.8 });
    dy = doc.y + 12;
  });

  // Don't column.
  const dx = MARGIN + colW + 20;
  doc.save().roundedRect(dx, y, colW, boxH, 10).fillOpacity(0.06).fill(INK.danger).restore();
  doc.save().opacity(0.3).lineWidth(0.8).strokeColor(INK.danger)
    .roundedRect(dx, y, colW, boxH, 10).stroke().restore();
  doc.font(FONT.bold).fontSize(9.5).fillColor(INK.danger)
    .text("DON'T", dx + 18, y + 18, { width: colW - 36, characterSpacing: 1.4 });

  let ny = y + 40;
  BRAND_RULES.donts.forEach((rule) => {
    doc.save().roundedRect(dx + 19, ny + 4, 9, 2.6, 1.3).fill(INK.danger).restore();
    doc.font(FONT.regular).fontSize(9.5).fillColor(INK.primary)
      .text(rule, dx + 36, ny, { width: colW - 54, lineGap: 2.8 });
    ny = doc.y + 12;
  });

  y += boxH + 24;

  // Clear space diagram.
  doc.font(FONT.mono).fontSize(8).fillColor(INK.tertiary)
    .text("CLEAR SPACE — 25% OF THE MARK'S WIDTH ON EVERY SIDE", MARGIN, y, {
      width: CONTENT_W,
      characterSpacing: 1.1,
    });
  y = doc.y + 14;

  const iconSize = 78;
  const pad = iconSize * 0.25;
  const boxX = MARGIN + 20;
  doc.save().opacity(0.35).lineWidth(0.8).dash(3, { space: 3 }).strokeColor(INK.cyan)
    .rect(boxX - pad, y - pad, iconSize + pad * 2, iconSize + pad * 2).stroke().undash().restore();
  doc.image(join(BRAND_DIR, "app-icon-v2-256.png"), boxX, y, { width: iconSize });

  doc.font(FONT.regular).fontSize(9.5).fillColor(INK.secondary).text(
    "The dashed boundary is the minimum breathing room. Nothing — no type, no rule, no edge of a photograph — may enter it.",
    boxX + iconSize + pad + 28,
    y + 22,
    { width: CONTENT_W - iconSize - pad - 68, lineGap: 3 },
  );
}

function indexPage(doc: Doc): void {
  let y = newPage(doc);
  y = sectionHeading(
    doc,
    y,
    "06 — Index",
    "What ships in the kit",
    "Every file below is in rocket-chat-brand-kit.zip, alongside this document.",
  );

  const files = readdirSync(BRAND_DIR)
    .filter((f) => f.endsWith(".png"))
    .sort();

  const cols = 2;
  const gutter = 20;
  const colW = (CONTENT_W - gutter) / cols;
  const rowH = 19;
  const perCol = Math.ceil(files.length / cols);

  files.forEach((file, i) => {
    const col = Math.floor(i / perCol);
    const row = i % perCol;
    const x = MARGIN + col * (colW + gutter);
    const ry = y + row * rowH;

    if (row % 2 === 0) {
      doc.save().opacity(0.035).roundedRect(x - 6, ry - 4, colW + 12, rowH - 2, 4).fill(INK.primary).restore();
    }

    const kb = Math.max(1, Math.round(statSync(join(BRAND_DIR, file)).size / 1024));
    doc.font(FONT.mono).fontSize(8).fillColor(INK.primary)
      .text(file, x, ry, { width: colW - 52, lineBreak: false });
    doc.font(FONT.mono).fontSize(8).fillColor(INK.tertiary)
      .text(`${kb} KB`, x + colW - 50, ry, { width: 50, align: "right", lineBreak: false });
  });

  y += perCol * rowH + 26;

  const noteH = 84;
  panel(doc, MARGIN, y, CONTENT_W, noteH, INK.elevated);
  doc.font(FONT.bold).fontSize(9).fillColor(INK.lime)
    .text("REGENERATING THIS DOCUMENT", MARGIN + 18, y + 18, { width: CONTENT_W - 36, characterSpacing: 0.8 });
  doc.font(FONT.regular).fontSize(9.5).fillColor(INK.secondary).text(
    "This guide is built from the same data file the website reads, so it is never transcribed by hand. Update the palette or the rules in one place and rebuild to refresh both.",
    MARGIN + 18,
    y + 34,
    { width: CONTENT_W - 36, lineGap: 3 },
  );
  doc.font(FONT.mono).fontSize(8.5).fillColor(INK.cyan)
    .text("bun run scripts/build-brand-pdf.ts", MARGIN + 18, y + 66, { width: CONTENT_W - 36 });
}

/* ------------------------------------------------------------------ */

async function build(): Promise<void> {
  const doc = new PDFDocument({
    size: [PAGE_W, PAGE_H],
    margin: MARGIN,
    autoFirstPage: false,
    info: {
      Title: "Rocket Chat — Brand Kit",
      Author: "Rocket Chat",
      Subject: "Logos, colour palette, typography and usage rules",
      Keywords: "Rocket Chat, brand, logo, palette, typography, style guide",
      CreationDate: new Date(),
    },
  });

  // The footer deliberately sits below the text margin. PDFKit treats a write
  // past the bottom margin as an overflow and silently appends a fresh page, so
  // the bottom margin is cleared on every page and all layout is positioned
  // absolutely instead.
  doc.on("pageAdded", () => {
    doc.page.margins.bottom = 0;
    actualPages += 1;
  });

  const stream = createWriteStream(OUT_PATH);
  const done = new Promise<void>((resolvePromise, rejectPromise) => {
    stream.on("finish", () => resolvePromise());
    stream.on("error", rejectPromise);
  });
  doc.pipe(stream);

  coverPage(doc);
  BRAND_MARKS.forEach((mark, i) => markPage(doc, mark, i));
  evolutionPage(doc);
  colourPageOne(doc);
  colourPageTwo(doc);
  typographyPage(doc);
  rulesPage(doc);
  indexPage(doc);

  doc.end();
  await done;

  const kb = Math.round(statSync(OUT_PATH).size / 1024);
  console.log(`Brand guide written: ${OUT_PATH} (${actualPages} pages, ${kb} KB)`);

  if (actualPages !== TOTAL_PAGES || pageNumber !== TOTAL_PAGES) {
    console.error(
      `Page count mismatch — composed ${pageNumber}, document holds ${actualPages}, expected ${TOTAL_PAGES}. ` +
        "An overflowing text block is spilling onto an extra page.",
    );
    process.exitCode = 1;
  }
}

await build();
