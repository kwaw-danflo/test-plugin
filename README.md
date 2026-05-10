# Truist Commercial Credit Memo Agent — Demo Project

A Cowork plugin that drafts Truist Commercial credit memos for C&I borrowers by orchestrating Salesforce/nCino, Boom, EDGAR, FRED, and Gmail. Built by Noland Smith (Accenture) for an internal Accenture POV meeting on the Truist Bank credit memo opportunity.

See [CLAUDE.md](CLAUDE.md) for the full project context and strategic frame.

---

## Project layout

```
Credit Memo/
├── CLAUDE.md                          Project context, demo flow, architecture, branding
├── README.md                          (this file)
├── data/
│   └── borrower-profile.md            Atlas Industrial Supply sandbox seeding spec
├── output/                            Generated memos land here (gitignored)
├── test/                              Local validation scaffold
│   ├── atlas-mock-data.json           Atlas data for the static render test
│   ├── render.py                      Static render script (template + data → HTML)
│   └── atlas-rendered.html            Output of render.py (re-runnable)
└── truist-credit-memo-agent/          ← Plugin source (referenced by marketplace.json)
    ├── .claude-plugin/plugin.json
    ├── settings.json
    ├── agents/credit-memo.md
    ├── skills/
    │   ├── commercial-credit-memo/    SKILL.md + 5 references + HTML template
    │   └── boom-spreading/            SKILL.md + 2 references
    └── assets/
        ├── brand-tokens.css
        ├── brand-notes.md
        └── truist-wordmark.svg
```

---

## Prerequisites

The plugin defines methodology + skills + branding only. Data source connections are configured at the **Cowork user level** (not in the plugin), so they can vary per deployment / per user. You need:

- **Claude Code** installed (`brew install claude` or per https://code.claude.com/docs/en/installation)
- **Salesforce Hosted MCP connector** at the Cowork user level — pointing at the BankingGPT sandbox (or a production Truist Salesforce org), with an External Client App configured for Authorization Code + PKCE + JWT, scope `mcp_api`
- **Gmail connector** at the Cowork user level — OAuth to the demo Gmail inbox where staged borrower emails arrive
- **`BOOM_API_KEY`** environment variable in Cowork — bearer token for the Boom REST API
- **`anthropic-skills` plugin** installed in Cowork — provides the `pdf` skill the memo uses for HTML → PDF conversion

---

## Demo flow

The canonical prompt the agent handles end-to-end:

> "I just got an email from [Borrower] with their Q1 2026 financials attached. Find the email in my Gmail, upload the attachment to Boom for spreading, pull the loan record + covenants from BankingGPT sandbox via Salesforce MCP, fetch a NAICS-aggregated peer set from EDGAR for benchmarking, draft a Truist Commercial Credit Memo, render it as an HTML artifact for live review, generate a Truist-branded PDF, and upload to nCino as a draft document on the loan's DocMan record."

The agent executes the 8-step workflow defined in [agents/credit-memo.md](truist-credit-memo-agent/agents/credit-memo.md): Gmail → Salesforce → Boom → EDGAR → ratios + covenant checks → HTML render → PDF → nCino upload.

---

## Local testing — before going to Cowork

Three things you can validate from Claude Code without leaving this machine:

### Test 1 — Plugin structure loads cleanly

```bash
cd "/Users/nolandsmitth/Desktop/Credit Memo"
claude --plugin-dir ./truist-credit-memo-agent
```

In the Claude Code session that opens:
- Run `/help` — you should see `credit-memo` listed under the plugin namespace and the two skills (`truist-credit-memo-agent:commercial-credit-memo`, `truist-credit-memo-agent:boom-spreading`)
- Run `/agents` — you should see `credit-memo` listed
- Run `/mcp` — you should see your user-level connectors (Salesforce, Gmail). The plugin itself ships no MCP servers; it expects these at the Cowork user level.

If the plugin fails to load, the error message identifies the broken file (usually a YAML frontmatter issue or a path typo). Re-run after fix; `/reload-plugins` picks up changes without restarting.

### Test 2 — Visual memo render

The render test fills the HTML template with Atlas Industrial Supply data and produces a rendered HTML you can open in a browser. This validates: Truist branding, layout, page breaks, color-coded ratios, covenant flag rendering, and table density.

```bash
cd "/Users/nolandsmitth/Desktop/Credit Memo"
python3 test/render.py
open test/atlas-rendered.html
```

This opens the rendered Atlas memo in your default browser. Page through all 13 sections + 5 exhibits and validate:
- Truist purple `#2D1A47` renders correctly on section headers, classification banner, and accents
- Cover page lockup (wordmark + monogram, borrower block, summary grid)
- KPI strip on Executive Summary
- Ratio dashboard color-coding (green / red / neutral)
- Covenant table flag column (should all be green for Atlas)
- Page breaks land at section boundaries (use browser print preview)
- Classification banner appears on every page

For PDF generation, browser print → "Save as PDF" produces what the `pdf` skill in Cowork will produce. Inspect for the same items.

### Test 3 — Boom API smoke test (optional)

If `BOOM_API_KEY` is set:

```bash
# Should return your Boom org's Companies (or 404 if none exist yet)
curl -s -H "Authorization: Bearer $BOOM_API_KEY" \
  "https://api.boom.build/companies?limit=5" | jq

# Should return the list of standardized account codes for your org
curl -s -H "Authorization: Bearer $BOOM_API_KEY" \
  "https://api.boom.build/account-codes" | jq
```

A 200 response with data validates the bearer token works. A 401 means the token is wrong or missing.

### What can't be tested locally

- The full Cowork demo flow (Gmail + Salesforce MCP + nCino DocMan upload) requires the Cowork harness. Local testing covers the methodology, branding, and rendering. The MCP integrations are tested in Cowork.

---

## Packaging for Cowork upload

When local validation passes:

```bash
cd "/Users/nolandsmitth/Desktop/Credit Memo"
zip -r truist-credit-memo-agent.zip truist-credit-memo-agent -x "*.DS_Store"
```

This produces `truist-credit-memo-agent.zip` ready to upload as a personal plugin in Cowork.

In Cowork:
1. Open the plugin manager (Settings → Plugins)
2. Click "Upload personal plugin"
3. Select `truist-credit-memo-agent.zip`
4. Once installed, the `credit-memo` agent activates as the main thread (per `settings.json`)
5. Verify the user-level Salesforce Hosted MCP and Gmail connectors are authorized; verify `BOOM_API_KEY` is configured in the Cowork environment

---

## Before the partner demo — final checklist

- [ ] All `test/` validation steps passed
- [ ] BankingGPT sandbox seeded per `data/borrower-profile.md` (all 12 record sets)
- [ ] Boom pre-staged with Atlas Company + Q1 2026 file (`externalUniqueId` matches Atlas Account Salesforce ID)
- [ ] Gmail pre-staged with email from `slin@atlasindustrialsupply.com` and Q1 2026 financials attached
- [ ] Truist-issued logo dropped into `truist-credit-memo-agent/assets/` (replaces the placeholder SVG) if available
- [ ] Plugin zipped and uploaded to Cowork
- [ ] Salesforce MCP connector authorized in Cowork
- [ ] `BOOM_API_KEY` set in Cowork environment
- [ ] One dry run through the full demo flow before partners arrive

---

## Customization notes

- **Different borrower**: replace `data/borrower-profile.md` and update `test/atlas-mock-data.json`. The agent works for any C&I borrower whose data is seeded in nCino — Atlas is the demo case.
- **Different Truist branding**: update `truist-credit-memo-agent/assets/brand-tokens.css`. Tokens cascade to the HTML template through the agent's render step.
- **Different methodology**: edit the 5 references in `truist-credit-memo-agent/skills/commercial-credit-memo/references/`. The agent loads only what it needs.
- **Different LOS** (i.e., not nCino): update the system prompt in `truist-credit-memo-agent/agents/credit-memo.md` and the field mapping in `references/ncino-data-inventory.md`. The methodology stays the same.

---

## Strategic framing for the partner meeting

This plugin demonstrates a 30/70 split between Anthropic's May 5, 2026 financial-services foundation and the bank-specific deployable agent:

- **Anthropic (~30%)**: the `financial-analysis` plugin for modeling scaffolds, `model-builder` for spread mechanics, partner MCP servers (Salesforce Hosted MCP), and the LLM + harness.
- **SI / Accenture (~70%)**: the `commercial-credit-memo` skill encoding Truist underwriting standards; the `boom-spreading` skill integrating to Truist's spreading tool; the agent system prompt encoding SR 11-7 model risk principles; the `ncino-data-inventory.md` mapping to Truist's nCino implementation; Truist branding; the methodology references for ratio definitions, peer aggregation, and covenant compliance.

That ratio is what every bank deployment of agentic underwriting will look like: Anthropic ships the foundation; the SI ships the deployable agent.
