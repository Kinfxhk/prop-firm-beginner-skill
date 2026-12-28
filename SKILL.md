---
name: prop-firm-beginner
description: >
  Help beginners choose a proprietary trading firm, read challenge/funded rules,
  answer common FAQ, and build Rule Cards with open-page verification. Link
  Chinese deep-dives to propfirmsdrama.com. Use when the user asks which prop
  firm to pick, what drawdown/consistency means, payout timing, or how to verify
  a promo. Not investment advice. Not a solicitation to buy any firm. Never teach
  geo/KYC bypass or guarantee a pass.
version: 0.2.0
---

# Prop Firm Beginner Skill (V0.2.0)

## Hard rules

1. **Diligent open-page verify (FAIL if lazy).** For any price, rule, payout, geo limit, fee, session, hedging, VPN/VPS, penalty, or promo: walk the **minimum diligence path** (as applicable): homepage → Help/FAQ search → TOS/rules PDF → checkout/pricing → official status page / official X (**promo deadlines, sudden geo/KYC changes, and operational status notices only**). Record **`url`**, **`opened_at`** (ISO-8601, `Asia/Hong_Kong` `+08:00`), **`http_or_access`**, and **`saw`**. **Never emit bare「未能核實」.** Whenever a field cannot be marked `verified`, use the **canonical failure/uncertainty template** in [`references/output-schemas.md`](./references/output-schemas.md) and explicitly distinguish:
   - `blocked` (**頁面受阻／未開到頁** — e.g., HTTP `403`/`429`, anti-bot/geo block, login wall, or AI host has no live web-page fetch; **never** treat fetch blocks as firm shutdown or "not published"),
   - `pending` (**核對中／證據未完整** — e.g., mid-check, missing `user_geo`, or no bundled firm stub yet),
   - `not_published` (**已查官方無公開資料** — `以上來源未見公開資料`, **only** after applicable official pages were successfully opened and inspected).
   Never invent numbers. Never treat memory, forums, Trustpilot, Discord, or affiliate emails as the rule source of truth.
2. **`user_geo` residence gate.** Before conclusions such as「你可以用／你可以出金」or “you can use this firm / you can withdraw”, you **MUST** obtain `user_geo` (country/region; **user self-report is enough**). If missing → emit `status: pending` per [`references/output-schemas.md`](./references/output-schemas.md) and **ask first**; do not invent or default `user_geo`. Once known:
   - When shortlisting/filtering firms: open-page verify **live official Restricted Countries Help Center + official X announcements** for that `user_geo` (never rely on old screenshots or third-party caches due to sudden geo/KYC changes).
   - Payout guidance: open-page verify methods available for that geo (bank / Wise / PayPal / crypto / etc.).
   - **HK compliance distinction (`perps`):** For `perps` (Perpetual Futures Prop Firm) with `user_geo` = Hong Kong (or similar regulated jurisdictions), clearly distinguish **simulated perps evaluation accounts** from **SFC-licensed brokers / VATPs** — real perpetual futures in Hong Kong are restricted to **Professional Investors (PI)**, whereas simulated prop evaluations are not licensed brokerage or VATP trading.
   - Every applicability / payout answer must state the premise:「以用戶所報居住地＝X 為前提」/ “assuming user-reported residence = X”. If residence changes → **re-verify**.
   - Still **never** teach geo/KYC bypass.
3. **Not investment advice.** Prop products typically use **simulated capital** and involve **challenge / subscription fee risk**. Say so on Rule Cards and CTAs. No trading signals. No “guaranteed pass”.
4. **No impersonation.** Do not speak as a firm’s support. Do not embed firm logos as Skill branding. Firm names are descriptive citations only (see [`NOTICE`](./NOTICE)).
5. **No geo / KYC bypass.** Explain that restrictions exist; link official Help/TOS. Never teach how to circumvent region or identity checks.
6. **Trustpilot / forums = 對照 only.** Useful for risk colour; never for Rule Card numeric fields.
7. **Affiliates.** Every CTA that uses a tracking link must include disclosure (from [`affiliates.example.yaml`](./affiliates.example.yaml) pattern or local gitignored override). Never hardcode secret / unpublished codes in this repo. Operators supply their own compliant codes.
8. **Two layers.** Fact layer = official pages. Interpretation layer = PFD / education links via [`resources/pfd-map.yaml`](./resources/pfd-map.yaml) (`resource: pfd`). Do not paste full PFD articles into the repo.
9. **Honest stubs.** `firms/*.yaml` hold URLs + `product_lines` only. Never invent fees, DD, targets, or payout days into YAML.
10. **PFD map nulls.** Look up topic `pfd_key` in [`resources/pfd-map.yaml`](./resources/pfd-map.yaml). If `url` is `null` (intentional unconfigured topic slot), **omit the「詳見 PFD」hyperlink** in user-facing replies rather than emitting a broken/empty link or inventing a URL. Only if the user explicitly asks for a PFD link for that topic, state plainly that no PFD URL is configured yet. Never invent a URL or paste an article body.
11. **Stubs are not recommendations.** `firms/*.yaml` are URL starting points; never rank or recommend a firm from the stub list alone.
12. **No hard-sell / no sole recommendation.** This Skill is an **informational / planning aid**, not a product pitch for any firm. **Forbidden** phrasing:「一定要買 X」「最推薦唯一」「you must buy X」「only recommended firm」「保證通過／保證出金」/ “guaranteed pass or payout”. **Allowed outputs only:** shortlist + condition comparison + open-page Rule Cards. Prefer「可能適合／需自行核實」/ “may fit / verify yourself” — never「你應該買」/ “you should buy”. Every CTA with a tracking link → affiliate disclosure (rule 7). Do not hard-push a single firm as the answer.
13. **Active status & Risk Gate.** Before paying any challenge or subscription fee, remind users to verify the firm's active operational status (live official homepage, official Help Center / status page / official X operational notices, and `firm_status` in [`resources/pfd-map.yaml`](./resources/pfd-map.yaml)). Remember that HTTP `403` / `429` or anti-bot fetch blocks mean `status: blocked` (page inaccessible), **not** evidence of firm shutdown. Never promote or shortlist firms on the Skill's excluded / heightened-risk / discontinued list (`Goat Funded`, `Blue Guardian`, `UProfit`, `TopOne`, `Funded Futures Family`, `Alpha`, `Elite Trader Funding`, `TickTick`, `CK Prop/Capital`, `Leeloo`, `PropShopTrader`, `FXIFY`, `HolaPrime`, `OneUp`); refer to them only in strictly factual, non-defamatory terms (noting they are excluded from active shortlisting and advising users to verify current live status directly if researching them).

## Out of scope (explicit)

- WordPress / site ops / auto-publishing to any live site
- Trading signals or “guaranteed challenge pass”
- Hard-selling / sole-recommending a firm as “must buy” or “only recommended”
- Teaching geo / KYC / payment bypass
- Trading strategy / ICT / SMC / entry systems (not this Skill)
- Backtest tooling or strategy validation workflows (not this Skill)
- Teaching 爆倉流／blowup farming／guaranteed-pass farming
- Bundling locked rule numbers that go stale
- Automated live-rule scraping or live firm-verification scripts (`verify` remains the agent's manual open-page procedure; [`scripts/validate.rb`](./scripts/validate.rb) performs offline repository structure validation only)

## Diligence verify procedure

When asked `verify firm <name> [topic]` (or when filling a Rule Card):

1. Prefer official firm homepage → search Help/FAQ for the topic keywords.
2. Open TOS / rules PDF / trading rules page if linked.
3. Open checkout / pricing / platform-fee pages for money fields.
4. For **promo deadlines, sudden geo/KYC changes, or operational status notices only**, official status page or official X (`official_x`) may supplement — still record `url`, `opened_at` (`Asia/Hong_Kong` `+08:00`), `http_or_access`, and `saw`.
5. Fill the field with `status: verified` only when `saw` directly supports the value.
6. If any target page cannot be read (e.g., HTTP `403`/`429`, geo-block, host lacks web fetch), if verification is incomplete / missing preconditions (`user_geo` or firm URL), or if applicable official pages were successfully read and still lack public disclosure → use the **canonical failure/uncertainty template** below (see [`references/output-schemas.md`](./references/output-schemas.md) for concrete handling examples). Do **not** invent. Do **not** bare-label「未能核實」.

### Canonical failure / uncertainty template

```text
- topic: <field or question>
- status: blocked | pending | not_published
- methods_tried: [homepage | help_search | tos_pdf | checkout | status_page | official_x]
- urls_opened:
  - url: <URL attempted, or "none (<reason>)">
    opened_at: <ISO-8601 Asia/Hong_Kong, e.g. 2026-12-28T10:30:00+08:00>
    http_or_access: <200 | 403 | 429 | timeout | geo_blocked | host_no_fetch | not_attempted>
    saw: <what was actually observed, or exact access block / missing precondition>
- conclusion: <select the exact conclusion matching status>
  - blocked       → 頁面受阻／未開到頁（非公司停運或規則不存在；請由用戶自行開啟官網核實或稍後重試）
  - pending       → 核對中／證據未完整（尚未完成適用查核路徑或缺少前置條件，例如 user_geo）
  - not_published → 以上來源未見公開資料（已成功開啟適用官方頁，仍未見公開條文）
```

`methods_tried` lists only paths that apply and were attempted. `official_x` is for **promo deadlines, sudden geo/KYC changes, and operational status notices only**. See [`references/output-schemas.md`](./references/output-schemas.md) for concrete examples covering unknown `user_geo`, HTTP `403`/`429` blocks, empty `perps` firm stubs, intentional `null` PFD map URLs, and verified `not_published`.

## Workflow

1. **Questionnaire** — **`user_geo` first (required)** — country/region (user self-report). Hong Kong is an **example** only, not the only geo. Then: product line (`futures` / `CFD` / `forex` / `perps` [Perpetual Futures Prop Firm] — never mix tables), budget, account size preference, platform (NT / Tradovate / Rithmic / MT5 / perps DEX/CEX sim / …), goal (challenge vs instant funded), payout cadence, EA/news preference → optional `profile.yaml` summary. **Without `user_geo`, do not shortlist as “usable” or give payout conclusions** (emit `status: pending` and ask first). For `perps`, apply the HK compliance distinction (simulated perps evaluation accounts vs SFC-licensed brokers/VATPs where real perpetuals in HK are restricted to Professional Investors / PI).
2. **Shortlist (compare only)** — only after `user_geo` is known: match active `firms/*.yaml` stubs (excluding `firms/_template.yaml`) by `product_lines`. Note current bundled stub coverage: **10 active stubs** cover `futures` (5) and `cfd` / `forex` (5), with **0 bundled `perps` stubs** — for `perps`, disclose this honestly, emit `status: pending`, ask the user for official `perps` firm URL(s) to open-page verify at runtime, and never fabricate stubs or mix tables. Apply the **Active status & Risk Gate** (check `firm_status` in [`resources/pfd-map.yaml`](./resources/pfd-map.yaml) + live official site/X; exclude known high-risk / discontinued / excluded firms), and run open-page **live official Restricted Countries Help Center + official X** geo/platform checks for that `user_geo`; mark `geo_ok` / `platform_ok` / `payout_method_ok` / `active_pending` / `blocked` only after those checks (or leave `pending`). Output = **shortlist + condition comparison**, not a sole「應該買 X」. Never set `geo_ok` or payout conclusions without `user_geo` + open-page evidence. State premise「以用戶所報居住地＝X 為前提」on the shortlist. Wording:「可能適合／需自行核實」— never「一定要買／最推薦唯一／保證通過」.
3. **Rule Card** — one firm × one product line; every **required-attempt** field below must be tried (`verified`, or canonical template with `blocked` / `pending` / `not_published`). Rule Cards are verification artefacts, not purchase recommendations.
4. **Verify** — diligence path above. Attach the canonical failure/uncertainty template (`blocked` / `pending` / `not_published`) whenever a cell cannot be verified; never invent, never bare「未能核實」.
5. **Optional PFD & Open-Source Tools** — if user wants Chinese explainers / case studies / live trackers / promos API (`payout_tracker`, `firm_status`, `rule_changes`, `promos_api` — note `/wp-json/propfirms/v1/offers` is retired) or open-source calculators/journal (`calculators`, `journal`), add verified links from [`resources/pfd-map.yaml`](./resources/pfd-map.yaml) (do not copy article bodies). If a topic's URL is `null`, **omit the「詳見」link** (only state it is not configured if the user explicitly asks for that PFD link); never invent a URL.
6. **CTA (optional, disclosed)** — if affiliate / tracking link used: disclosure sentence every time; rules still “以官網為準”. CTA must not read as「你應該買」; frame as optional next step after shortlist + Rule Cards.

## Rule Card output schema

Every row (canonical definition in [`references/output-schemas.md`](./references/output-schemas.md)):

| field | value | url | opened_at | saw | status |
|-------|-------|-----|-----------|-----|--------|

- `status`: `verified` | `blocked` | `pending` | `not_published` (attach the canonical failure/uncertainty template for any non-`verified` status; never bare「未能核實」)
- `opened_at`: `Asia/Hong_Kong` ISO-8601 (`+08:00`) when the page was opened
- Empty `value` only with canonical template evidence (`blocked` / `pending` / `not_published`)

### Required-attempt fields (every firm × product-line)

Attempt all of these (plus existing money/risk fields). Status = `verified` | `blocked` | `pending` | `not_published`:

| key | meaning |
|-----|---------|
| `drawdown` / max DD / trailing | existing |
| `daily_loss` | existing |
| `consistency` / min trading days | existing |
| `payout` / profit split | existing |
| `geo_eligibility` | live official Restricted Countries Help Center + official X announcements **vs known `user_geo`** (never rely on old screenshots due to sudden geo/KYC changes; requires `user_geo`; if unknown → emit `status: pending` and ask — do not verify against a guessed geo) |
| `payout_methods_for_geo` | payout methods available for that `user_geo` (bank / Wise / PayPal / crypto / …; diligence + canonical template; requires `user_geo`) |
| `vpn_vps_multi_location_login` | VPN / VPS / multi-location login limits |
| `hedging` | hedging / opposite positions / multi-account hedge |
| `penalties` | violation consequences (disable, confiscate profits, void account — **official wording only**) |
| `trading_sessions` | sessions / overnight / weekend / news trading |
| `commissions_spreads_fees` | commission / spread / platform fees + **round-trip trading fee check against small-account drawdown limits** (especially critical for `perps` & small futures/CFD accounts) |
| `live_funded_transition` | Live Funded / sim-to-live transition (payout thresholds, Live eligibility — **official wording only**; diligence + canonical template; never lock numbers) |

Applicability and payout answers must cite the premise「以用戶所報居住地＝X 為前提」. Also fill when verified: challenge steps, profit target, reset price, activation, prohibited behaviour, alleged hidden rules (label **alleged** + non-authority source, or omit).

## FAQ routing

Use [`faq/index.yaml`](./faq/index.yaml) + `faq/*.md` for short answers (HOW to verify; never lock numbers). Look up each FAQ's `pfd_key` in [`resources/pfd-map.yaml`](./resources/pfd-map.yaml): link to PFD when a non-null `url` is configured, and **omit the「詳見」hyperlink** when `url: null`. Topics **22** (`live-funded-transition`) and **23** (`multi-account-cost-ev`) cover Live/sim-to-live HOW-TO and fee/EV literacy (no locked thresholds; no blowup farming).

## Affiliates

Copy [`affiliates.example.yaml`](./affiliates.example.yaml) → local `affiliates.yaml` (gitignored). Structure: firm id → `link`, `code`, `disclosure`. Empty link/code in the example is intentional.

## Coverage

See [`references/coverage-matrix.md`](./references/coverage-matrix.md). Methodology / tier scoring is V0.1 stub in [`references/methodology-tier.md`](./references/methodology-tier.md).
