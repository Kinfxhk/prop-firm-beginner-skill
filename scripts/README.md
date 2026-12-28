# Scripts

V0 ships **no** automation that places orders, bypasses geo/KYC, or scrapes live firm rules/prices. Live firm verification (`verify firm ...`) remains the agent's manual open-page procedure defined in [`SKILL.md`](../SKILL.md) and [`references/output-schemas.md`](../references/output-schemas.md).

## Offline repository validator (`scripts/validate.rb`)

[`scripts/validate.rb`](./validate.rb) checks repository structural integrity **completely offline** using only the Ruby standard library (zero external gems, zero network calls). It reads **only tracked repository files** (never user home directories or personal gitignored files such as `affiliates.yaml` or `.env`).

```bash
ruby scripts/validate.rb
ruby scripts/validate.rb --self-test
```

What it validates:
- Safe YAML parsing and Psych AST duplicate-key detection across all tracked `**/*.yaml` / `**/*.yml` files and [`SKILL.md`](../SKILL.md) frontmatter (`name`, `description`, `version`)
- [`faq/index.yaml`](../faq/index.yaml): sequential `01`..`23` entries, unique IDs/slugs/`pfd_key`s, existing tracked files, and each `faq/*.md` routing/frontmatter matching index metadata
- [`resources/pfd-map.yaml`](../resources/pfd-map.yaml): valid structure, `https://` syntax on configured URLs, intentional `null` FAQ topic slots permitted, and exact key alignment with core resources + FAQ `pfd_key`s
- `firms/*.yaml`: strict stub schema (rejecting unknown/locked rule keys), unique firm IDs, valid `product_lines` enum (`futures` / `cfd` / `forex` / `perps`), `firms/_template.yaml` explicitly excluded from active firm count, and [`affiliates.example.yaml`](../affiliates.example.yaml) keeping `link`/`code` empty
- Local relative Markdown links across tracked `**/*.md` files resolving to tracked files
- `--self-test`: in-memory fixture suite proving negative cases (missing FAQ number, duplicate YAML key, duplicate firm/FAQ ID, broken relative link, unknown key/invalid schema, etc.) are rejected

## Manual open-page verify checklist

Follow the unified diligence path in [`SKILL.md`](../SKILL.md) and [`references/output-schemas.md`](../references/output-schemas.md):

1. Open firm `urls.homepage` → Help/FAQ search → TOS/rules PDF → pricing/checkout → official status page (as applicable).
2. Record `url`, `opened_at` (ISO-8601 `Asia/Hong_Kong` `+08:00`), `http_or_access`, and `saw` for each Rule Card cell.
3. Optional: check official X (`official_x`) **only** for **promo deadlines, sudden geo/KYC changes, and operational status notices** — never as a substitute for Help/TOS/pricing for general rule numbers or fees.
4. If a cell cannot be marked `verified`, **never** emit bare `未能核實`. Attach the **canonical failure/uncertainty template** from [`references/output-schemas.md`](../references/output-schemas.md) and distinguish:
   - `blocked` — **頁面受阻／未開到頁** (HTTP `403`/`429`, anti-bot/geo block, timeout, login wall, or AI host has no live web fetch)
   - `pending` — **核對中／證據未完整** (incomplete path, missing `user_geo`, or no bundled firm stub yet)
   - `not_published` — **已查官方無公開資料** (`以上來源未見公開資料`, only after applicable official pages were successfully opened and read)

## Manual `curl` homepage health check (optional, outside CI)

```bash
curl -sS -o /dev/null -w "%{http_code} %{url_effective}\n" -L --max-time 12 \
  "https://example.com/"
```

- External HTTP checks are manual spot-checks only and **must not** run in offline CI.
- An HTTP `403` (e.g., anti-bot challenge on Apex) or `429` (e.g., rate limit on FundingPips) means that fetch was **blocked** (`status: blocked`) — it does **not** prove a broken URL, missing rule disclosure, or firm shutdown.
- Do not scrape closed comparison products. Do not store challenge fees, drawdown numbers, or payout days from HTML into `firms/*.yaml`.
