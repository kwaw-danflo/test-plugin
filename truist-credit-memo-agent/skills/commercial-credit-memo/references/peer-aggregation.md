# Peer Aggregation Methodology

How to build a 5-7 public peer comp set, fetch financials from EDGAR, compute medians. The peer set positions the borrower within its industry — it's not an aspirational "best-in-class" set.

---

## Step 1 — Identify the borrower's NAICS

From `Account.NAICS_Code__c` (verify field name in sandbox). If primary + secondary listed, use primary unless segment mix says otherwise.

Start at the **6-digit NAICS** (most specific). If fewer than 5 clean public peers exist, broaden to 4-digit. If still insufficient, use 3-digit and flag the loose match.

---

## Step 2 — Use the pre-curated peer roster (do NOT web-search)

Each demo borrower has a **pre-curated peer roster with CIKs** at the bottom of this file (see "Demo peer rosters"). For demo runs, the agent reads the roster, takes the CIKs, and goes directly to Step 3. **Do NOT run web searches to "discover" peers** — each unstructured web search returns 10 results, each result triggers a page read, and a 5-peer set blows up to 50+ fetches. The roster is the source.

For non-demo borrowers (real bank usage): build the candidate list ONCE using EDGAR's full-text search by NAICS (`https://efts.sec.gov/LATEST/search-index?q=&forms=10-K&naics=<NAICS>`), select 5-7 peers matching the criteria below, then proceed to Step 3 the same way.

Criteria for inclusion:
1. Files with SEC (10-K and 10-Q)
2. Has the borrower's NAICS as primary business
3. Revenue within roughly **½× to 3× the borrower** (relax to ¼× to 5× if scarce)
4. Not in distress (no bankruptcy, no going-concern qualified opinion, trading active)

---

## Step 3 — Fetch peer financials from SEC XBRL companyfacts API (one fetch per peer)

**Do not scrape 10-K filings. Do not use web search.** SEC publishes every public company's full reported financials as structured XBRL JSON at one endpoint:

```
https://data.sec.gov/api/xbrl/companyfacts/CIK{10-digit-zero-padded-cik}.json
```

Required header: `User-Agent: <some identifier> <contact email>` — SEC blocks unidentified requests.

Example curl (verified working):

```bash
curl -s -H "User-Agent: Accenture Truist Demo nolandsmith1@gmail.com" \
  "https://data.sec.gov/api/xbrl/companyfacts/CIK0000093676.json"
```

The response contains `facts.us-gaap.<TagName>.units.USD[]` — an array of every reported value for that tag with `end` (period end date), `fy` (fiscal year), `fp` (FY for annual / Q1-Q3 for quarterly), `form` (10-K / 10-Q / etc.), and `val` (the dollar amount).

**Tags to pull for the standard ratio set:**

| Metric | Primary XBRL tag | Fallback tags |
|---|---|---|
| Revenue | `RevenueFromContractWithCustomerExcludingAssessedTax` | `Revenues`, `SalesRevenueNet`, `SalesRevenueGoodsNet` |
| COGS | `CostOfGoodsAndServicesSold` | `CostOfRevenue`, `CostOfGoodsSold` |
| Operating Income | `OperatingIncomeLoss` | — |
| Interest Expense | `InterestExpense` | `InterestExpenseDebt` |
| Depreciation & Amortization | `DepreciationDepletionAndAmortization` | `Depreciation`, `DepreciationAndAmortization` |
| Total Debt | `LongTermDebt` + `LongTermDebtCurrent` | `DebtLongtermAndShorttermCombinedAmount` |
| Cash | `CashAndCashEquivalentsAtCarryingValue` | `Cash` |
| Stockholders' Equity | `StockholdersEquity` | `StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest` |
| Net Income | `NetIncomeLoss` | — |
| Total Assets | `Assets` | — |
| Current Assets | `AssetsCurrent` | — |
| Current Liabilities | `LiabilitiesCurrent` | — |

**Compute Adj. EBITDA** as: Operating Income + D&A. (XBRL doesn't tag EBITDA directly; companies disclose it in MD&A only.)

**Filter rules per metric:**
- Annual (FY): `form == "10-K"` AND `fp == "FY"` — take the most recent by `end` date
- LTM: sum the 4 most recent quarters (3× 10-Q + 1× 10-K trailing) OR most recent FY if quarterlies are stale
- Always record the **filing accession number** from `accn` field for Exhibit D (Source Inventory)

**Latency budget**: 5 peers × 1 fetch each = ~3-5 seconds total. If you find yourself making more than one HTTP call per peer, stop and re-read this section.

If SEC returns 403/429: add a 1-second sleep between requests, verify the User-Agent header is set. Never fall back to web search — escalate to the user instead.

---

## Step 4 — Compute peer ratios

Per peer, compute the same ratio set defined in `ratio-definitions.md` from the most recent 10-Q (LTM) or 10-K (FY). Capture at minimum: Revenue (LTM), Adj. EBITDA (LTM), EBITDA Margin, Total Funded Debt, Net Debt, Total Leverage, Net Leverage, FCCR (or Interest Coverage if FCCR not reported), Current Ratio, Gross Margin, Operating Margin, Revenue YoY.

Skip peers that lack data for a metric — don't include partial peers in that metric's median. Document the skip in Exhibit B.

---

## Step 5 — Compute medians

Per metric, across all peers with valid data: report min, 25th, median, 75th, max. Use **median** (not mean) — credit analysis cares about "typical," and means are skewed by outliers (an $8B peer distorts the mean for a $400M comp).

---

## Step 6 — Compare borrower to peer median

Peer Comparison table format:

| Metric | Min | Q1 | Median | Q3 | Max | **Borrower** | Variance | Flag |

Variance = (Borrower − Median) / Median, as %. Flag green / red / neutral per the convention in `ratio-definitions.md`.

---

## Step 7 — Write the narrative

After the table, 2-3 paragraphs interpreting:
- Where is the borrower above peer median? Why?
- Where below? Why?
- Are differences explained by scale, business model, capital structure, or sector concentration?
- Call out any peer with loose NAICS match or missing data

Explain *why* — not just that the borrower differs from median.

---

## Demo peer rosters

Use these rosters directly for the named demo borrowers. **Do not web-search for peers — the agent reads the roster, takes the CIK, fetches the SEC XBRL JSON, and proceeds.** Each row is one HTTP fetch.

### Piedmont Precision Components, Inc. — NAICS 332710 (Machine Shops)

Borrower scale: $44.9M FY2024 revenue. Most NAICS-332710 public peers are 4-10× larger — there are no clean revenue-band matches in the public market at this scale (typical for precision machining; most direct competitors are private). The roster below leans on **operational comparability** (precision components, metalworking, similar end-market exposure) rather than strict scale. Document the scale dispersion in the narrative.

| Ticker | Name | CIK (zero-padded) | Approx Revenue | Notes |
|---|---|---|---|---|
| SCX | The L.S. Starrett Co. | `0000093676` | ~$250M | Precision measurement tools; closest scale among NAICS-aligned public peers |
| NNBR | NN Inc. | `0000918541` | ~$450M | Precision metal components for auto/industrial; segment-heavy reporting |
| PKE | Park Aerospace Corp. | `0000076267` | ~$60M | Aerospace composites/precision parts; closest revenue-band match (~$60M) |
| MLI | Mueller Industries | `0000876437` | ~$3.6B | Copper/brass precision components; scale outlier — useful for ratio benchmarks only |
| TWIN | Twin Disc, Inc. | `0000100378` | ~$300M | Marine/industrial power transmission; precision machining content |
| CIR | CIRCOR International | `0001091883` | ~$800M | Flow control / precision-machined valves; multi-segment |

Direct XBRL URLs:
- SCX: `https://data.sec.gov/api/xbrl/companyfacts/CIK0000093676.json`
- NNBR: `https://data.sec.gov/api/xbrl/companyfacts/CIK0000918541.json`
- PKE: `https://data.sec.gov/api/xbrl/companyfacts/CIK0000076267.json`
- MLI: `https://data.sec.gov/api/xbrl/companyfacts/CIK0000876437.json`
- TWIN: `https://data.sec.gov/api/xbrl/companyfacts/CIK0000100378.json`
- CIR: `https://data.sec.gov/api/xbrl/companyfacts/CIK0001091883.json`

### Atlas Industrial Supply — NAICS 423830 (Industrial Machinery & Equipment Merchant Wholesalers)

Borrower scale: $420M LTM. Strong public peer set exists in this NAICS at comparable scale.

| Ticker | Name | CIK (zero-padded) | Revenue (LTM) | Notes |
|---|---|---|---|---|
| FAST | Fastenal Company | `0000815556` | ~$8.0B | Largest, scale benchmark |
| MSM | MSC Industrial Direct | `0001003078` | ~$3.8B | Closest pure-play |
| AIT | Applied Industrial Technologies | `0000109563` | ~$4.5B | Bearings/power transmission |
| DXPE | DXP Enterprises | `0001020710` | ~$2.0B | Closest scale match |
| DSGR | Distribution Solutions Group | `0000703604` | ~$1.7B | Roll-up vehicle |
| TRNS | Transcat | `0000006207` | ~$280M | Smaller, niche calibration |

Atlas ($420M) sits in the lower third. Note relative size positioning in narrative.

---

## Failure modes

- **Selection bias.** Don't pick peers to make the borrower look favorable. Stay strict on NAICS. If the strict set is unfavorable, that's the narrative.
- **Mixing public with private peers in the median.** Public-only for the published comp set.
- **Outdated peer data.** 10-K from 18+ months ago is not LTM. If most recent 10-Q is 6+ months old, flag staleness.
- **Mean instead of median.** Outliers skew means.
- **Different fiscal year ends.** Note any mismatch — comparing borrower's Q1 calendar to a peer's Q3 fiscal isn't apples-to-apples.
- **Segment-reporting peers treated as pure plays.** If the relevant segment is only 40% of a peer's revenue, the consolidated ratios aren't a clean comp — use segment data if disclosed, otherwise flag the dilution.
