# Changelog

## 0.2.0 — Perps product line, live PFD/open-source map, geo/risk gate, multi-agent install docs

- `SKILL.md`: bump version → **0.2.0**; add `perps` (Perpetual Futures Prop Firm) alongside `futures / CFD / forex` (never mix tables)
- `SKILL.md`: add HK compliance distinction for `perps` (simulated perps evaluation accounts vs SFC-licensed brokers/VATPs where real perpetuals in HK are restricted to Professional Investors / PI)
- `SKILL.md`: strengthen `commissions_spreads_fees` to require round-trip trading fee check against small-account drawdown limits
- `SKILL.md`: strengthen `geo_eligibility` & Active Status / Risk Gate (require live official Restricted Countries Help Center + official X announcements; never rely on old screenshots; neutral factual exclusion/status-check reminder for `Goat Funded`, `Blue Guardian`, `UProfit`, `TopOne`, `Funded Futures Family`, `Alpha`, `Elite Trader Funding`, `TickTick`, `CK Prop/Capital`, `Leeloo`, `PropShopTrader`, `FXIFY`, `HolaPrime`, `OneUp`)
- `resources/pfd-map.yaml`: populate verified live URLs (`calculators`, `journal`, `payout_tracker`, `firm_status`, `rule_changes`, `promos_api` noting `/wp-json/propfirms/v1/offers` is retired); keep unverified keys `null`
- `README.md`: bump version → **0.2.0**; update install paths for **AGY (Antigravity), T3 Code, Hermes, Claude Code, Codex, OpenCode, Cursor** (`~/.agents/skills/`, `~/.hermes/profiles/<profile>/skills/`)
- `references/output-schemas.md`, `references/coverage-matrix.md`, `firms/_template.yaml`: align `perps`, round-trip fee check, live geo/X diligence, and version **0.2.0**

## 0.1.8 — Language policy: SKILL=EN; FAQ/README ZH=書面語

- FAQ（`faq/*.md`）：粵語口語改香港繁體**書面語**；意思不變；仍只教查法、不鎖定數字
- README：語言政策改「FAQ 以繁體書面語書寫；SKILL.md 為英文」；EN 段同步；狀態 **0.1.8**
- SKILL.md：保持英文硬規則；frontmatter／標題版本 → **0.1.8**（中文 failure 模板句可留）

## 0.1.7 — README 開首口號（繁中＋英文）

- README：狀態行附近加口號（唔硬推單一 firm、唔改免責）
  - 繁中：「如果你的 AI 根本無法解答正確的 Prop firm 資訊，這個可能幫到你。」
  - EN: "If your AI can't get prop-firm facts right, this may help."

## 0.1.6 — README：Linktree 與 FUNDING 拆兩行（避免 GitHub 渲染黏連）

- README（繁中＋英文）：第一行只寫 Linktree；第二行另起 GitHub Sponsors／FUNDING 連結（唔用 `_…_` 包住）
- 修復「聯盟／優惠總入口」一行內 linktr.ee 與 `.github/FUNDING.yml` 渲染像連埋

## 0.1.5 — FUNDING/README → linktr.ee/kinfx (drop BMC placeholder)

- `.github/FUNDING.yml`: `custom: ["https://linktr.ee/kinfx"]`；移除 `buy_me_a_coffee` 佔位
- README（繁中＋英文）：贊助段改聯盟／優惠總入口；個別 firm 追蹤碼仍用本地 `affiliates.yaml`（gitignored）
- `affiliates.example.yaml`: 註解說明 linktr 為公開總入口；空 link／code 不變
- 披露：頁上部分連結可能為聯盟連結；≠ firm 推介／背書；非投資建議

## 0.1.4 — Legal tone gate (no hard-sell; info/planning aid; FAQ18 risk-first; NOTICE/README; tier ≠ buy advice)

- SKILL.md: hard rule 12 no hard-sell / no sole recommendation; description「not a solicitation」; workflow shortlist+Rule Cards only; out-of-scope hard-sell
- FAQ 18: risk disclosure first; 非投資／非金融建議; agent forbid「應該買 X」; index title 風險優先
- README／NOTICE: info/planning aid; no endorsement; operator affiliate compliance; hard-rules「唔硬推公司」
- `references/methodology-tier.md`: 非官方評級；≠ buy recommendation；V0 no scored rankings


## 0.1.3 — Live Funded FAQ + multi-account cost/EV HOW-TO; payout Live-trigger sentence; required field live_funded_transition

- SKILL.md: required-attempt `live_funded_transition`; out-of-scope strategy/ICT/backtest + blowup farming; FAQ routing notes 22/23
- FAQ 22 Live Funded／真倉過渡；FAQ 23 多帳戶成本／EV 查法（無鎖定數字、拒爆倉流）
- FAQ 08：出金次數／Live 觸發須跟官方；FAQ 07 交叉連結
- `references/output-schemas.md` + coverage matrix → 0.1.3；`pfd-map` keys；README FAQ 23

## 0.1.2 — user_geo residence gate

- SKILL.md: hard rule `user_geo` gate before usability / payout conclusions; questionnaire requires residence first; Rule Card fields `geo_eligibility` + `payout_methods_for_geo`
- `references/output-schemas.md` + coverage matrix aligned
- FAQ 08／09: user_geo-first flow; HK as example only
- README: hard-rules row「先釐清居住地」(EN parallel)

## 0.1.1 — Diligence verify + required fields

- SKILL.md: diligence verify path, failure output template (no bare「未能核實」), required-attempt Rule Card fields (VPN/VPS, hedging, penalties, sessions, commissions/spreads/fees)
- `references/output-schemas.md` + coverage matrix aligned
- FAQ: strengthen 10/11/12/15 HOW-TO routes; add 19 VPN/VPS、20 hedging、21 commissions/spreads (21 topics); index + pfd-map keys
- README: hard-rules row「盡力查＋列方法」(EN parallel)

## 0.1.0 — V0 scaffold

- Initial Agent Skill: SKILL.md (open-page verify, Rule Card schema, hard rules)
- 10 firm URL stubs + `_template.yaml`
- FAQ 18-topic short answers + `resources/pfd-map.yaml`
- MIT + NOTICE + FUNDING.yml placeholder + `affiliates.example.yaml`
