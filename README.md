# prop-firm-beginner-skill


**[☕ Buy Me a Coffee](https://buymeacoffee.com/kinfxhk)** · [GitHub Sponsors](https://github.com/sponsors/Kinfxhk)

**本說明以繁體中文為準。** English follows below.

**狀態：V0 腳手架（0.2.0）** — 開源 Agent Skill，供**具備即時開啟官方網頁能力的 AI 助手**使用，協助新手**比較 prop firm**（支援 `futures` / `CFD` / `forex` / `perps` 流程）、以**即時開頁核實**查閱規則並記錄來源與時間、回答 23 題 FAQ，並可選擇連至 [Propfirms Drama](https://propfirmsdrama.com/) 閱讀繁中長文及使用開源配套工具。**非投資建議。** 與任何 proprietary trading firm 無隸屬關係。

> 如果你的 AI 根本無法解答正確的 Prop firm 資訊，這個可能幫到你。

[English](#english)

## 這是什麼

供可開頁 AI 助手載入的 [`SKILL.md`](./SKILL.md)（Claude Code／Cursor／Hermes 等僅為常見宿主配置示例），另附：

- 10 個活躍公司 **URL stub**（`firms/`，不含 `_template.yaml`）— 目前涵蓋 `futures`（5）及 `cfd`／`forex`（5），`perps` 暫為 0 個預設 stub；**不鎖定**挑戰費、回撤等數字
- 23 題 FAQ 短答（`faq/`）— 只教如何查；答案仍須 runtime 開頁
- 統一輸出格式與失敗／不確定模板（[`references/output-schemas.md`](./references/output-schemas.md)）— 區分 `blocked`（未開到頁／頁面受阻）、`pending`（核對中）與 `not_published`（已查官方無公開資料）
- PFD 主題與開源配套 → URL 對照（[`resources/pfd-map.yaml`](./resources/pfd-map.yaml)；已設定 7 個公開連結，其餘 23 個 FAQ 主題維持刻意 `null`）
- 聯盟連結 **範例**模板（[`affiliates.example.yaml`](./affiliates.example.yaml)）— 強制披露句式，空 `link`／`code`
- 離線結構檢查腳本（[`scripts/validate.rb`](./scripts/validate.rb)）— 僅用 Ruby 標準庫檢查本地倉庫結構，不連網、不抓取公司條款

## 硬規則（Agent 必須遵守）

| 規則 | 說明 |
|------|------|
| 開頁核實＋統一失敗模板 | 價格／規則／出金／地區／優惠 → 必須有 `url`＋`opened_at`（`Asia/Hong_Kong`）＋`http_or_access`＋`saw`；無法標為 `verified` 時須使用 [`references/output-schemas.md`](./references/output-schemas.md) 的統一模板，區分 `blocked`（頁面受阻／未開到頁，如 HTTP 403/429 或宿主無開頁能力）、`pending`（核對中／缺 `user_geo` 或 stub）與 `not_published`（已開頁仍無條文 →「以上來源未見公開資料」）；禁止空口「未能核實」或發明數字 |
| 官方 X 查核邊界 | `official_x` 僅用於**優惠時限、突發地區／KYC 變動及營運狀態公告**；一般規則與費用仍以官方 Help／TOS／定價頁為準，且 403／429 受阻不得判為公司停運 |
| 先釐清居住地 | 未取得 `user_geo`（國家／地區，用戶自報即可）前，不給「可用／可出金」結論（先標 `pending` 並詢問）；出金與適用性須按該地官方頁核實，並標明「以用戶所報居住地＝X 為前提」 |
| PFD `null` 槽位處理 | [`resources/pfd-map.yaml`](./resources/pfd-map.yaml) 中 `url: null` 的主題在回答用戶時應**省略「詳見 PFD」超連結**，禁止編造網址或貼上文章全文 |
| AS IS／非投資建議 | 模擬資金＋挑戰費風險；不出交易訊號；不保證通過挑戰 |
| 不冒充 | 不以 firm logo 作為品牌；不扮演官方客服 |
| 不教導規避地區限制／KYC | 僅連至官方地區限制說明 |
| 聯盟披露 | 每次追蹤 CTA 均須披露；不提交未公開追蹤碼 |
| 不硬推公司 | 只輸出短名單＋條件對照＋開頁核實卡；禁用「一定要買／唯一推薦／保證通過」；用「可能適合／需自行核實」；本 Skill 非任何 firm 的產品推銷 |

## 安裝與宿主需求

**前置需求：** 即時規則核實需要你的 AI 宿主具備**讀取公開網頁（web fetch／瀏覽器開頁）**能力。若宿主無法聯網開頁，本 Skill 僅可作靜態 FAQ 與查核清單使用，所有即時條款欄位必須按 [`references/output-schemas.md`](./references/output-schemas.md) 標示為 `blocked`（頁面受阻／未開到頁），不得憑記憶作答。

本倉庫**不附帶一鍵自動安裝器**，亦未對特定宿主版本作自動相容保證；請手動 clone 或複製檔案：

1. Clone 或複製本 repo 至你的 agent skills 目錄（或直接把 [`SKILL.md`](./SKILL.md) 納入宿主指令）。
2. （可選）複製 [`affiliates.example.yaml`](./affiliates.example.yaml) → 本地 `affiliates.yaml`，填入**你自己的**連結／碼（已 gitignore，請勿 commit）。
3. （可選，離線自我檢查）執行 `ruby scripts/validate.rb && ruby scripts/validate.rb --self-test` 驗證倉庫結構完整。
4. 例如詢問：「我想在香港做期貨 prop，預算有限，請協助短名單並核實規則。」

常見宿主配置**示例**（實際路徑視宿主版本與設定而定）：

- **Claude Code**：`~/.claude/skills/`（或 `~/.agents/skills/`）
- **Cursor**：專案 `.cursor/skills/`、全域 `~/.cursor/skills/` 或 `~/.agents/skills/`
- **Hermes**：`~/.hermes/profiles/<profile>/skills/`
- **共享 skills 慣例目錄**（如 AGY / T3 Code / Codex / OpenCode）：`~/.agents/skills/`

## V0 限制

- **10 個活躍公司 URL stub**（不含 `firms/_template.yaml`）：目前實際 `product_lines` 為 `futures`（5）及 `cfd`／`forex`（5），**`perps` 暫有 0 個預設 stub**；用戶查詢 `perps` 時會維持 `pending` 並要求提供擬核實的官方網址，絕不混表或由記憶補造名單（詳見 [`references/coverage-matrix.md`](./references/coverage-matrix.md)）。
- **23 題 FAQ**：只教查法；Live／成本 FAQ（22／23）不鎖定出金次數門檻，不教爆倉流。
- **無自動抓取條款腳本**：[`scripts/validate.rb`](./scripts/validate.rb) 僅作**離線倉庫結構檢查**（不連網、不讀個人設定）；即時規則核實 `verify` 仍是 agent 的手動開頁程序。
- [`resources/pfd-map.yaml`](./resources/pfd-map.yaml) 現含 **7 個已核實公開連結**（`home`、`calculators`、`journal`、`payout_tracker`、`firm_status`、`rule_changes`、`promos_api`）與 **23 個刻意留空 `null` 的 FAQ 主題槽位**；遇 `null` 時省略「詳見」超連結，不要發明 PFD URL。
- `firms/*.yaml` 只存 URL 與 `product_lines`，不存費用、回撤、利潤目標或出金日數。
- FAQ 以繁體書面語書寫；`SKILL.md` 為英文。若你要對外發佈，請自行調整語氣及披露。

## 聯盟／優惠總入口（Linktree）

維護者聯盟／優惠總入口：https://linktr.ee/kinfx

GitHub Sponsors／FUNDING：見 [.github/FUNDING.yml](./.github/FUNDING.yml)。

- 個別 firm 追蹤碼仍用本地 `affiliates.yaml`（由 [`affiliates.example.yaml`](./affiliates.example.yaml) 複製；**gitignored**），**勿 commit 真碼**。
- 【聯盟披露】該頁部分連結可能為聯盟／推薦連結；經此註冊或付費，維護者可能獲得佣金。使用連結或贊助**不等於**對任何 proprietary trading firm 的推介或背書。規則、價錢、出金以該公司官網為準。**非投資建議。**
- 本 Skill 仍遵守「不硬推公司」硬規則：只輸出短名單＋條件對照＋開頁核實卡。

## 免責

僅供教學／規劃輔助。Prop firm 產品涉及費用及虧損風險。規則經常變更；請以官網即時核實為準。稅務／KYC 說明不構成專業意見。

本 Skill 是**資訊／規劃輔助**，不構成對任何 proprietary trading firm 的推介或背書；運營者若使用 affiliate，自負合規與披露。

## 授權

MIT — 見 [LICENSE](./LICENSE) 及 [NOTICE](./NOTICE)。

---

## English

**The Traditional Chinese section above is authoritative.** English is a parallel summary.

**Status: V0 scaffold (0.2.0)** — Open-source Agent Skill for **AI assistants capable of opening live official web pages**, helping beginners **compare prop firms** (`futures` / `CFD` / `forex` / `perps` workflows), verify rules with source URL + timestamp evidence, answer 23 FAQ topics, and optionally bridge to [Propfirms Drama](https://propfirmsdrama.com/) and open-source companion tools. **Not investment advice.** Not affiliated with any proprietary trading firm.

> If your AI can't get prop-firm facts right, this may help.

### What this is

A portable [`SKILL.md`](./SKILL.md) (with Claude Code, Cursor, and Hermes shown as example host setups) plus:

- **10 active firm URL stubs** (`firms/`, excluding `_template.yaml`) — currently covering `futures` (5) and `cfd` / `forex` (5), with 0 bundled `perps` stubs; no locked fees or drawdown numbers
- **23-topic FAQ short answers** (`faq/`) — Traditional Chinese **書面語** (written style); HOW to verify; numbers only at runtime. `SKILL.md` remains English.
- **Canonical output schemas & failure/uncertainty template** ([`references/output-schemas.md`](./references/output-schemas.md)) — explicitly separating `blocked` (page inaccessible), `pending` (incomplete check), and `not_published` (`以上來源未見公開資料`)
- **PFD topic & open-source tools map** ([`resources/pfd-map.yaml`](./resources/pfd-map.yaml); 7 configured public URLs + 23 intentional `null` FAQ topic slots)
- **Affiliate example template** ([`affiliates.example.yaml`](./affiliates.example.yaml)) with mandatory disclosure pattern and empty `link` / `code`
- **Offline structure validator** ([`scripts/validate.rb`](./scripts/validate.rb)) — Ruby standard library only, zero network calls, zero live scraping

### Hard guarantees (agent must follow)

| Rule | Meaning |
|------|---------|
| Open-page verify + canonical failure template | Price/rules/payout/geo/promo → require `url` + `opened_at` (`Asia/Hong_Kong`) + `http_or_access` + `saw`. When not `verified`, attach the canonical template in [`references/output-schemas.md`](./references/output-schemas.md) distinguishing `blocked` (HTTP 403/429, geo-block, host lacks web fetch), `pending` (mid-check / missing `user_geo` or stub), and `not_published` (`以上來源未見公開資料` after successfully reading official pages). Never bare-label「未能核實」or invent numbers |
| Unified `official_x` scope | Official X accounts are checked **only** for promo deadlines, sudden geo/KYC changes, and operational status notices — never as a substitute for Help/TOS/pricing for general rules. Never treat HTTP 403/429 fetch blocks as firm shutdown |
| Clarify residence first | Without `user_geo` (country/region; user self-report OK), emit `status: pending` and ask before concluding “usable / can withdraw”; verify geo eligibility and payout methods for that place; state “assuming user-reported residence = X” |
| PFD `null` topic slots | When a topic has `url: null` in [`resources/pfd-map.yaml`](./resources/pfd-map.yaml), **omit the「詳見」hyperlink** in user output rather than fabricating a URL |
| AS IS / not advice | Simulated capital + challenge-fee risk; no signals; no guaranteed pass |
| No impersonation | No firm logos as branding; do not act as firm support |
| No geo/KYC bypass | Link official restrictions only |
| Affiliate disclosure | Every tracking CTA; never commit secret codes |
| No hard-sell | Output only shortlist + condition comparison + open-page Rule Cards; forbid “must buy / only recommended / guaranteed pass”; use “may fit / verify yourself”; this Skill is not a product pitch for any firm |

### Install & host requirements

**Prerequisite:** Real-time rule verification requires an **AI host with live web-page fetching / browsing**. On hosts without web access, only the static FAQ and workflows apply, and live rule cells must be reported as `blocked` per [`references/output-schemas.md`](./references/output-schemas.md) rather than answered from memory.

This repository ships **no auto-installer** and makes no certified per-host installer guarantees; install manually by cloning or copying files:

1. Clone or copy this repo into your agent skills folder (or point the agent at [`SKILL.md`](./SKILL.md)).
2. Optionally copy [`affiliates.example.yaml`](./affiliates.example.yaml) → local `affiliates.yaml` and fill **your** links/codes (gitignored; do not commit).
3. Optionally run offline structural validation: `ruby scripts/validate.rb && ruby scripts/validate.rb --self-test`.
4. Ask e.g. “我想在香港做期貨 prop，預算有限，請協助短名單並核實規則。”

**Example** host setups (exact paths depend on host version and configuration):

- **Claude Code**: `~/.claude/skills/` (or `~/.agents/skills/`)
- **Cursor**: project `.cursor/skills/`, global `~/.cursor/skills/`, or `~/.agents/skills/`
- **Hermes**: `~/.hermes/profiles/<profile>/skills/`
- **Shared skills convention** (e.g., AGY / T3 Code / Codex / OpenCode): `~/.agents/skills/`

### V0 limitations

- **10 active firm stubs** (excluding `firms/_template.yaml`): actual `product_lines` cover `futures` (5) and `cfd` / `forex` (5), with **0 bundled `perps` stubs** (`perps` queries emit `status: pending` and verify user-supplied official URLs at runtime; never mix tables or fabricate stubs — see [`references/coverage-matrix.md`](./references/coverage-matrix.md)).
- **23 FAQ topics** (HOW-TO-VERIFY only; Live/cost FAQ 22–23 lock no payout thresholds and forbid blowup farming).
- **No automated live-rule scraper**: [`scripts/validate.rb`](./scripts/validate.rb) validates local tracked repository structure offline only; live `verify` remains the agent's manual open-page procedure.
- [`resources/pfd-map.yaml`](./resources/pfd-map.yaml) holds **7 configured public URLs** and **23 intentionally `null` FAQ topic slots** (omit「詳見」links when `null`).

### Affiliate / promo hub (Linktree)

Maintainer affiliate / promo hub: https://linktr.ee/kinfx

GitHub Sponsors / FUNDING: see [.github/FUNDING.yml](./.github/FUNDING.yml).

- Per-firm tracking codes still live in local `affiliates.yaml` (copied from [`affiliates.example.yaml`](./affiliates.example.yaml); **gitignored**) — **do not commit real codes**.
- **Affiliate disclosure:** some links on that page may be affiliate / referral links; the maintainer may earn a commission if you register or pay through them. Using a link or funding **does not** recommend or endorse any proprietary trading firm. Rules and prices are always those on the firm’s official site. **Not investment advice.**
- Hard-sell bans in this Skill still apply: shortlist + condition comparison + open-page Rule Cards only.

### Disclaimer

Educational planning aid only. Prop firm products involve fees and risk of loss. Rules change; always re-verify on the firm’s official site. Tax/KYC notes are not professional advice.

This Skill is an **informational / planning aid** only; it does **not** constitute a recommendation or endorsement of any proprietary trading firm. Operators who use affiliates are solely responsible for disclosure and advertising compliance.

### License

MIT — see [LICENSE](./LICENSE) and [NOTICE](./NOTICE).
