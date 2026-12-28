# 如何分辨高風險／疑似停運

可觀察的公開官方信號包括：官網是否仍正常開放購買與說明、官方狀態頁與官方 X（`official_x`，僅用於**優惠時限、突發地區／KYC 變動及營運狀態公告**）是否有公告，以及 `resources/pfd-map.yaml` 中的 `firm_status` 公開狀態頁——所有紀錄均須附 `url`、`opened_at`（`Asia/Hong_Kong` `+08:00`）、`http_or_access` 與 `saw`。

**單次抓取遇到 HTTP `403`（例如防爬蟲驗證）、`429`（頻率限制）或地區封鎖，只代表當次「頁面受阻／未開到頁（`blocked`）」，不得據此判定連結失效或公司停運。**

Trustpilot／Discord＝對照，不是判決；切勿散播未經證實的指控。

如未能核實，**不得**空口寫「未能核實」；須依 [`references/output-schemas.md`](../references/output-schemas.md) 與 [`SKILL.md`](../SKILL.md) 的統一失敗／不確定模板，明確標註 `blocked`（頁面受阻／未開到頁）、`pending`（核對中／證據未完整）或 `not_published`（已成功開頁仍未見公開資料 → `以上來源未見公開資料`）。

詳見 PFD: `risk_shutdown_signals`（見 `resources/pfd-map.yaml`）
