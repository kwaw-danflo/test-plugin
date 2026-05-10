# Truist Branding — Sources, Decisions, and Caveats

This document records what's officially Truist vs. what's derived for the demo. The agent and any future reviewer should know which tokens are defensible against Truist's actual brand guide and which are working approximations.

## Sources consulted

| Source | Confirms |
|---|---|
| [PR Newswire — Make Way for Truist Purple (Jan 13, 2020)](https://www.prnewswire.com/news-releases/make-way-for-truist-purple-300985392.html) | Primary purple is the merger of BB&T burgundy + SunTrust blue; "Touch + Technology" monogram concept |
| [BrandColorCode.com — Truist Financial](https://www.brandcolorcode.com/truist-financial) | Primary purple hex `#2D1A47`, RGB 45/26/71, PMS 2695 C |
| [Truist IR — Make Way for Truist Purple](https://ir.truist.com/2020-01-13-Make-Way-for-Truist-Purple) | Confirms brand strategy and primary color |
| [Red Dot Design Award — Truist Trio](https://www.red-dot.org/project/truist-trio-55091) | Truist Trio is a *proprietary* variable typeface; not publicly licensable |
| [Truist.com homepage](https://www.truist.com) | Tagline "Leaders in banking. Unwavering in care."; logo is wordmark + monogram lockup |

**What was NOT found:** Truist does not publish a public brand guide. There is no public secondary palette, no public typography fallback list, no public design system. The Truist media center (`media.truist.com`) does not include a downloadable brand kit.

## Official tokens (use as-is)

| Token | Value | Source |
|---|---|---|
| Primary purple | `#2D1A47` (PMS 2695 C, RGB 45/26/71) | BrandColorCode + PR Newswire |
| Tagline | "Leaders in banking. Unwavering in care." | Truist.com |
| Logo construction | Two-T monogram ("Touch + Technology") + "Truist" wordmark in proprietary typeface | Truist Trio Red Dot award + PR materials |

## Derived tokens (for this demo only — not official Truist)

These are *not* in Truist's brand guide and should be replaced if the official guide becomes available:

| Token | Value | Reasoning |
|---|---|---|
| Secondary navy | `#1B2D5B` | Complementary to primary purple; standard banking-document second color |
| Tint (callouts) | `#EFE9F4` | 10% tint of primary purple |
| Tint strong (dividers) | `#D4C7E3` | 30% tint of primary purple |
| Pass green | `#1F7A3A` | Standard credit-document green for compliance flags |
| Watch amber | `#B45309` | Standard credit-document amber |
| Breach red | `#A8211B` | Standard credit-document red |
| Body color | `#1A1A1A` | Near-black, standard for financial documents |
| Slate (rules) | `#D6D3D1` | Standard light slate for table separators |
| Off-paper (stripes) | `#FAF8FB` | Subtle purple-tinted off-white for alternating rows |

## Typography decisions

**Official:** Truist Trio — proprietary variable typeface, designed by Interbrand for Truist. Letterforms combine rounded and square angles with squarish numerals. Won Red Dot Award. *Not publicly licensable.*

**Fallback used in demo:** DM Sans (Colophon Foundry, available via Google Fonts under the Open Font License). DM Sans is a geometric-humanist sans-serif with rounded apertures and squarish numerals — the closest open-source match to Trio's character. Backed by Inter and system sans-serif stack.

CSS font stack used in `brand-tokens.css`:
```css
--font-body: "DM Sans", "Inter", "SF Pro Text", "Segoe UI", system-ui, -apple-system, sans-serif;
```

**Caveat:** Trio's exact letterforms cannot be reproduced. The demo will visually resemble Truist materials but a Truist brand reviewer would identify the typography substitution immediately. For a partner-internal demo this is fine; for a Truist-facing artifact it is not.

## Logo decisions

**Current state:** `truist-wordmark.svg` in this directory is a hand-coded SVG approximation in primary purple. Geometric sans-serif "Truist" wordmark with a stylized two-T monogram. Not the official Truist logo, but visually consistent with Truist's brand language for demo purposes.

**For production use:** Obtain the official Truist logo files (SVG and PNG, light and dark variants) from Accenture's Truist engagement channels or via official Truist brand portal access. Drop into this directory as:
- `truist-logo.svg` — primary logo (wordmark + monogram lockup)
- `truist-logo.png` — raster fallback at 300 DPI
- `truist-monogram.svg` — monogram-only mark (favicon, secondary placements)
- `truist-wordmark-reverse.svg` — white version for dark backgrounds (if needed)

## Style guidelines for the credit memo

These are inferred from Truist's actual marketing materials and standard banking-document conventions:

- **Generous whitespace.** Truist's brand emphasizes "warm and inviting" — avoid dense visual treatments.
- **Primary purple usage:** section headers, key totals, recommendation block, classification banner. Not used for body text.
- **No gradient on the primary.** Truist Purple is presented as a flat color in all official materials.
- **Sentence case for headings.** Not all-caps except in the small classification banner.
- **Numerals: tabular figures** for financial tables (font-variant-numeric: tabular-nums in CSS).
- **Logo placement:** top-left of cover and section headers, never centered, never angled.

## When to revisit

Replace the derived tokens and refresh this file when:
1. Accenture obtains Truist's official brand guide
2. The user provides Truist-issued logo files
3. The demo evolves into a Truist-facing prototype (vs. an internal Accenture POV demo)
