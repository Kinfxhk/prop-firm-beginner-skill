# Output schemas (V0.2.0)

This document is the **canonical schema and failure/uncertainty reference** for [`SKILL.md`](../SKILL.md), [`scripts/README.md`](../scripts/README.md), [`README.md`](../README.md), and [`faq/index.yaml`](../faq/index.yaml).

## Rule Card row

| field | value | url | opened_at | saw | status |
|-------|-------|-----|-----------|-----|--------|

- `opened_at`: ISO-8601 with `Asia/Hong_Kong` offset (`+08:00`, e.g., `2026-12-28T10:30:00+08:00`)
- `status`: one of **four explicit states**:
  - `verified` — applicable official page(s) opened and `saw` directly supports `value`
  - `blocked` — **頁面受阻／未開到頁** (page inaccessible: HTTP `403`/`429`, anti-bot/Cloudflare challenge, geo-block, timeout, login wall, or AI host has no live web-page fetching)
  - `pending` — **核對中／證據未完整** (diligence path not yet completed, waiting on `user_geo` self-report before geo/payout checks, or waiting on user-provided official URL such as a `perps` firm with no bundled stub)
  - `not_published` — **已查官方無公開資料** (applicable official pages were successfully opened and inspected, yet the firm does not publicly disclose the fact → `conclusion: 以上來源未見公開資料`)
- Empty `value` is allowed **only** when `status` is `blocked`, `pending`, or `not_published` **and** the canonical failure/uncertainty template below is attached.
- **Never** emit bare「未能核實」without `status`, `methods_tried`, `urls_opened` (including `opened_at` and `http_or_access`), and the matching canonical conclusion.
- **Never** conflate `blocked` (inaccessible page) or `pending` (incomplete check) with `not_published` (`以上來源未見公開資料`) or with firm shutdown.

## Required-attempt fields (every firm × product-line)

Attempt every field below (`verified`, or canonical template with `blocked` / `pending` / `not_published`):

| key | what to look for on official pages |
|-----|-------------------------------------|
| `drawdown` / max DD / trailing | max drawdown type (static / EOD / intraday trailing), reset/lock rule |
| `daily_loss` | daily loss limit definition (realized vs equity, auto-liquidation, reset time) |
| `consistency` / min trading days | consistency cap wording, denominator, minimum trading days |
| `payout` / profit split | profit split, first payout waiting rule, payout cap / cadence |
| `geo_eligibility` | live official Restricted Countries Help Center + official X announcements **vs known `user_geo`** (never rely on old screenshots due to sudden geo/KYC changes). **Requires `user_geo`**; without it → emit `status: pending` and ask first |
| `payout_methods_for_geo` | payout methods for that `user_geo` (bank / Wise / PayPal / crypto / …). **Requires `user_geo`**; without it → emit `status: pending` and ask first |
| `vpn_vps_multi_location_login` | VPN / VPS / multi-location or multi-device login limits |
| `hedging` | hedging, opposite positions, multi-account hedge |
| `penalties` | official consequences only (account disable, profit confiscation, void account, etc.) |
| `trading_sessions` | session hours, overnight, weekend, news trading windows |
| `commissions_spreads_fees` | commission, spread, platform / data fees + round-trip trading fee check against small-account drawdown limits |
| `live_funded_transition` | Live Funded / sim-to-live transition policy (payout thresholds, Live eligibility — official wording only; never lock numbers) |

## Canonical failure / uncertainty template (replaces bare「未能核實」)

Use this **single canonical template** whenever a field or question cannot be marked `verified`:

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

### Unified `official_x` (X.com) & evidence rules

- **`official_x` checking scope (unified across the entire Skill):** official X accounts may be checked **only** for:
  1. **Promo deadlines / official promo wording**
  2. **Sudden geo / KYC eligibility changes**
  3. **Operational status notices** (maintenance, payout pauses, shutdown announcements)
- `official_x` does **not** replace official Help Center / TOS / pricing / checkout pages for standard fees, drawdown, consistency, or contract rules.
- Every opened source (official web page, status page, or official X post) must record `url`, `opened_at` (ISO-8601 `Asia/Hong_Kong` `+08:00`), `http_or_access`, and `saw`.
- Never invent fees, drawdown limits, payout days, or pass guarantees.

## Concrete handling examples

### Example 1 — Unknown residence / jurisdiction (`user_geo` missing) → `status: pending`

Never guess `user_geo` (do not default to Hong Kong). Stop before giving usability (`geo_ok`) or payout conclusions, and ask the user for their self-reported country/region first:

```text
- topic: geo_eligibility / payout_methods_for_geo
- status: pending
- methods_tried: []
- urls_opened:
  - url: none (awaiting user_geo self-report before geo/payout check)
    opened_at: 2026-12-28T10:30:00+08:00
    http_or_access: not_attempted
    saw: user_geo 未提供；未開始核實地區資格與出金渠道
- conclusion: 核對中／證據未完整（尚未取得 user_geo；請先自報居住國家／地區，核實後答案將標明「以用戶所報居住地＝X 為前提」）
```

### Example 2 — HTTP `403` / `429` fetch blocks (or host without web fetch) → `status: blocked`

HTTP `403` (e.g., anti-bot / Cloudflare challenge observed on `https://apextraderfunding.com/`) or HTTP `429` (e.g., rate limit observed on `https://fundingpips.com/`) means **access was restricted on that fetch**. **Never** report a 403/429 block as a dead link, firm shutdown, or `not_published`:

```text
- topic: drawdown / pricing (Apex Trader Funding — HTTP 403 example)
- status: blocked
- methods_tried: [homepage]
- urls_opened:
  - url: https://apextraderfunding.com/
    opened_at: 2026-12-28T10:32:00+08:00
    http_or_access: 403
    saw: HTTP 403 anti-bot challenge; page body unreadable
- conclusion: 頁面受阻／未開到頁（非公司停運或規則不存在；請由用戶自行開啟官網核實或稍後重試）
```

```text
- topic: geo_eligibility (FundingPips — HTTP 429 example)
- status: blocked
- methods_tried: [homepage]
- urls_opened:
  - url: https://fundingpips.com/
    opened_at: 2026-12-28T10:33:00+08:00
    http_or_access: 429
    saw: HTTP 429 Too Many Requests; rate-limited on this fetch
- conclusion: 頁面受阻／未開到頁（非公司停運或規則不存在；請由用戶自行開啟官網核實或稍後重試）
```

If the AI host has **no live web-page fetching tool**, record `url: none (AI host lacks live web-page fetch)`, `http_or_access: host_no_fetch`, and `status: blocked` — do **not** answer live prices or rules from memory.

### Example 3 — Empty `perps` firm stubs (actual `firms/` coverage) → `status: pending`

Across the **10 active non-template stubs** in `firms/` (`firms/_template.yaml` excluded), current `product_lines` cover **`futures` (5 firms)** and **`cfd` / `forex` (5 firms)** only — **`perps` currently has 0 bundled firm stubs**.

When a user asks for a `perps` shortlist:
- Explicitly disclose that `firms/` currently ships **0 `perps` firm stubs** (do **not** invent stubs from memory, and do **not** mix `futures`/`cfd` firms into a `perps` table).
- Ask the user which official `perps` firm URL(s) they want open-page verified at runtime.
- Still apply the **HK compliance distinction** (for `user_geo` = Hong Kong or similar regulated jurisdictions, simulated perps evaluation accounts are **not** SFC-licensed brokers or VATPs; real perpetual futures in Hong Kong are restricted to Professional Investors / PI) and the **round-trip trading fee vs small-account drawdown** check once a URL is supplied.

```text
- topic: perps shortlist (user_geo = Hong Kong)
- status: pending
- methods_tried: []
- urls_opened:
  - url: none (firms/*.yaml currently has 0 bundled perps stubs; 10 active stubs cover futures [5] and cfd/forex [5])
    opened_at: 2026-12-28T10:35:00+08:00
    http_or_access: not_attempted
    saw: 倉庫現有 10 個公司入口均為 futures（5）或 cfd／forex（5），暫無 perps 預設入口；不從記憶補造名單
- conclusion: 核對中／證據未完整（請提供擬核實的 perps 公司官網連結，取得後再進行即時開頁核實；以用戶所報居住地＝香港為前提，並區分模擬評估帳戶與證監會持牌券商／VATP）
```

### Example 4 — Intentional `null` URLs in `resources/pfd-map.yaml`

[`resources/pfd-map.yaml`](../resources/pfd-map.yaml) currently defines **7 live configured URLs** (`home`, `calculators`, `journal`, `payout_tracker`, `firm_status`, `rule_changes`, `promos_api`) and **23 intentionally `null` FAQ topic slots** (`what_is_prop_firm` through `multi_account_cost_ev`).

- When rendering an FAQ answer whose `pfd_key` has `url: null`: **omit the「詳見 PFD」hyperlink completely** from user-facing output. Never print a broken/empty「詳見」link and never guess or fabricate a `propfirmsdrama.com/...` slug.
- If the user explicitly asks for a PFD deep-dive link for that topic, state plainly:「`resources/pfd-map.yaml` 尚未設定此主題的 PFD 專文連結（`url: null`），如需瀏覽公開總覽可前往主頁 `https://propfirmsdrama.com/`。」

### Example 5 — Verified on official page as undisclosed → `status: not_published`

Use `not_published` **only** when applicable official pages actually loaded (e.g., HTTP `200`) and were inspected without finding the requested figure or policy:

```text
- topic: commissions_spreads_fees (typical futures spread table)
- status: not_published
- methods_tried: [homepage, help_search, tos_pdf, checkout]
- urls_opened:
  - url: https://example-firm.com/help/fees
    opened_at: 2026-12-28T10:36:00+08:00
    http_or_access: 200
    saw: Lists challenge fee and activation fee; states spreads depend on live market feed with no fixed spread table published.
  - url: https://example-firm.com/terms
    opened_at: 2026-12-28T10:37:00+08:00
    http_or_access: 200
    saw: No numeric spread schedule in Terms of Service.
- conclusion: 以上來源未見公開資料（已成功開啟適用官方頁，仍未見公開條文）
```

## Shortlist firm line

`id` · `display_name` · `product_line` · **`user_geo` premise** · flags (`geo_ok` / `platform_ok` / `payout_method_ok` / `active_pending` / `blocked`) · `verify_note`

Do not mark `geo_ok` or payout conclusions without known `user_geo` + open-page checks. State「以用戶所報居住地＝X 為前提」. Keep wording neutral（「可能適合／需自行核實」— never「一定要買／最推薦唯一／保證通過」）.

## CTA block

1. Disclosure (from [`affiliates.example.yaml`](../affiliates.example.yaml) pattern or local gitignored `affiliates.yaml`)
2. Link (if any)
3. Reminder: rules = official site only; simulated capital + challenge fee risk; not investment advice
