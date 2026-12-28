# Coverage matrix (V0.2.0)

| Area | V0.2.0 | Notes |
|------|--------|-------|
| Active firm stubs (`firms/*.yaml`) | 10 | Excludes [`firms/_template.yaml`](../firms/_template.yaml). Actual `product_lines`: **`futures` (5)** (`apex`, `bulenox`, `myfundedfutures`, `topstep`, `tradeify`), **`cfd` + `forex` (5)** (`ftmo`, `fundednext`, `fundingpips`, `luxtradingfirm`, `the5ers`), **`perps` (0)** |
| `perps` product line | workflow only (0 stubs) | Workflow, HK compliance distinction, and round-trip fee check supported; no `perps` firm stubs bundled yet. Emit `status: pending` and verify user-supplied official URLs at runtime; never mix tables or invent stubs |
| FAQ topics | 23 | Sequential `01`–`23` in [`faq/index.yaml`](../faq/index.yaml); short HOW-TO-VERIFY answers in Traditional Chinese 書面語 |
| PFD & open-source map | 7 live URLs + 23 intentional `null` | [`resources/pfd-map.yaml`](../resources/pfd-map.yaml): 7 configured URLs (`home`, `calculators`, `journal`, `payout_tracker`, `firm_status`, `rule_changes`, `promos_api`); 23 FAQ topic slots intentionally `null` — omit「詳見」link when `null` |
| Open-page Rule Card | yes | Runtime only; requires an AI host with live web-page fetching (otherwise emit `status: blocked`). Canonical failure/uncertainty template (`blocked` / `pending` / `not_published`) in [`references/output-schemas.md`](./output-schemas.md) |
| Required-attempt fields | yes | `live_funded_transition`, `geo_eligibility`, `payout_methods_for_geo`, `vpn_vps_multi_location_login`, `hedging`, `penalties`, `trading_sessions`, `commissions_spreads_fees` (+ drawdown, daily loss, consistency, payout) |
| `user_geo` residence gate | yes | Required before usability / payout conclusions; unknown `user_geo` → `status: pending` and ask first |
| Offline structure validator & CI | yes | [`scripts/validate.rb`](../scripts/validate.rb) (`--self-test`) + read-only [`.github/workflows/validate.yml`](../.github/workflows/validate.yml) — Ruby stdlib only, zero network calls, no live term scraping |
| Affiliate template | example only | [`affiliates.example.yaml`](../affiliates.example.yaml) — empty `link`/`code`, mandatory disclosure |
| Tier / scoring methodology | stub | V0.1 in [`references/methodology-tier.md`](./methodology-tier.md) |
| Compare table generator | deferred | V0.1 |
| WordPress / site ops | **never** | Out of scope |
| Signals / guaranteed pass | **never** | Out of scope |
| Strategy / ICT / backtest | **never** | Out of scope |
| Blowup farming / pass farming | **never** | Out of scope |
| Geo / KYC bypass | **never** | Out of scope |
| Locked fee/DD numbers in YAML | **never** | Would go stale (enforced by [`scripts/validate.rb`](../scripts/validate.rb)) |
