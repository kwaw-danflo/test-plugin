#!/usr/bin/env node
/**
 * assemble-memo.mjs — event-type-driven assembler for the Truist credit memo.
 *
 * Reads memo-template.html (annotated with <!-- BEGIN id --> / <!-- END id -->
 * markers) and memo-config.json. For a given event type it:
 *   - keeps each section whose `include` list contains the event type,
 *   - emits the kept sections in `order`,
 *   - within each kept section, drops any subsection whose `include` list does
 *     NOT contain the event type,
 *   - renumbers the Section/Exhibit eyebrows so they stay contiguous,
 *   - injects the memo-type label, strips marker comments,
 * and writes a clean HTML skeleton (slots still {{...}}) for the agent to fill.
 *
 * Section selection AND ordering are deterministic here (config is the single
 * source of truth); content stays the agent's job. Content framing per event
 * type ("modes": proposed vs historical covenants, abbreviated borrower, etc.)
 * lives in SKILL.md -> "Event types and section selection", not in this config.
 *
 * Usage:
 *   node assemble-memo.mjs "<Event Type>" [outPath]
 *   node assemble-memo.mjs "Annual Review"                  # -> stdout
 *   node assemble-memo.mjs "Modification" out/skeleton.html # -> file
 *
 * Exit codes: 0 ok · 1 bad/missing event type · 2 missing input files.
 */

import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const TEMPLATE_PATH = resolve(here, "memo-template.html");
const CONFIG_PATH = resolve(here, "memo-config.json");

const die = (code, msg) => { process.stderr.write(msg + "\n"); process.exit(code); };
const warn = (msg) => process.stderr.write(`warning: ${msg}\n`);
// Escape a block id for safe use inside a RegExp (ids are [a-z-], but be defensive).
const esc = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
const beginEnd = (id) =>
  new RegExp(`<!--\\s*BEGIN\\s+${esc(id)}\\s*-->[\\s\\S]*?<!--\\s*END\\s+${esc(id)}\\s*-->`);

// --- args ---------------------------------------------------------------
const eventType = process.argv[2];
const outPath = process.argv[3];
if (!eventType) die(1, 'Usage: node assemble-memo.mjs "<Event Type>" [outPath]');

// --- load inputs --------------------------------------------------------
let template, config;
try { template = readFileSync(TEMPLATE_PATH, "utf8"); }
catch { die(2, `Cannot read template: ${TEMPLATE_PATH}`); }
try { config = JSON.parse(readFileSync(CONFIG_PATH, "utf8")); }
catch (e) { die(2, `Cannot read/parse config: ${CONFIG_PATH}\n${e.message}`); }

// --- resolve event type -------------------------------------------------
const validTypes = config.eventTypes || Object.keys(config.memoTypeLabels || {});
if (!validTypes.includes(eventType)) {
  die(1, `Unknown event type: "${eventType}". Valid event types: ${validTypes.join(", ")}`);
}
const includes = (block) => Array.isArray(block?.include) && block.include.includes(eventType);

// --- build the ordered list of kept sections ----------------------------
const kept = Object.entries(config.sections || {})
  .filter(([, s]) => includes(s))
  .sort((a, b) => (a[1].order ?? 0) - (b[1].order ?? 0));

// --- extract + process each kept section block --------------------------
const pieces = [];
for (const [id, section] of kept) {
  const m = template.match(beginEnd(id));
  if (!m) { warn(`section "${id}" is in config but has no <!-- BEGIN ${id} --> marker in template`); continue; }
  let block = m[0];

  // Drop subsections this event type excludes. A subsection with no config
  // entry, or one whose include lists the event type, stays.
  for (const [subId, sub] of Object.entries(section.subsections || {})) {
    if (includes(sub)) continue;
    const re = new RegExp(
      `[ \\t]*<!--\\s*BEGIN\\s+${esc(subId)}\\s*-->[\\s\\S]*?<!--\\s*END\\s+${esc(subId)}\\s*-->[ \\t]*\\r?\\n?`,
      "g"
    );
    block = block.replace(re, "");
  }
  pieces.push(block);
}

// --- reassemble: original <head>/<body> shell, config-ordered sections ---
const headEnd = template.indexOf("\n", template.indexOf("<body>")) + 1;
const tailStart = template.lastIndexOf("</body>");
const head = template.slice(0, headEnd);
const tail = template.slice(tailStart);
let html = head + "\n" + pieces.join("\n\n\n") + "\n\n" + tail;

// --- renumber section / exhibit eyebrows so they stay contiguous --------
// "Section N" / "Exhibit X" are literal text, not slots; after dropping or
// reordering sections the labels must be re-sequenced in emitted order.
let secN = 0;
html = html.replace(/(<div class="section-eyebrow">)Section \d+(<\/div>)/g, (_, a, b) => `${a}Section ${++secN}${b}`);
let exN = 0;
html = html.replace(/(<div class="section-eyebrow">)Exhibit [A-E](<\/div>)/g, (_, a, b) => `${a}Exhibit ${String.fromCharCode(65 + exN++)}${b}`);

// --- strip remaining marker comment lines + inject memo-type label ------
html = html.replace(/^[ \t]*<!--\s*(?:BEGIN|END)\s+[a-z-]+\s*-->[ \t]*\r?\n/gm, "");
const label = config.memoTypeLabels?.[eventType];
if (label) html = html.replaceAll("{{MEMO_TYPE}}", label);

// --- emit ---------------------------------------------------------------
if (outPath) {
  const abs = resolve(process.cwd(), outPath);
  mkdirSync(dirname(abs), { recursive: true });
  writeFileSync(abs, html, "utf8");
  process.stderr.write(`Wrote ${abs} (${eventType})\n`);
} else {
  process.stdout.write(html);
}
