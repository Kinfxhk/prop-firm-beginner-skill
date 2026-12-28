# Contributing

- Clean-room: do not scrape closed comparison apps or copy proprietary rule tables into this tree.
- `firms/*.yaml` may only hold URLs, product-line labels, and verification metadata — **no locked fee / DD / profit-target numbers**.
- Every Rule Card cell must be filled at runtime with `url` + `opened_at` (`Asia/Hong_Kong` `+08:00`) + `saw`, or attach the canonical failure/uncertainty template in [`references/output-schemas.md`](./references/output-schemas.md) distinguishing `blocked`, `pending`, and `not_published` (never bare `未能核實`).
- Affiliate: never commit real tracking codes; update [`affiliates.example.yaml`](./affiliates.example.yaml) structure only and keep `link`/`code` empty.
- FAQ answers stay short; deep Chinese explainers belong on [Propfirms Drama](https://propfirmsdrama.com/) via [`resources/pfd-map.yaml`](./resources/pfd-map.yaml) URL slots (omit the「詳見」hyperlink in user output when a slot is `null`).
- Run offline validation before opening a PR: `ruby scripts/validate.rb && ruby scripts/validate.rb --self-test` (Ruby stdlib only, zero network calls).
- AI-assisted patches OK if a human reviews: no secrets, no firm logos as branding, no geo/KYC bypass guidance.
