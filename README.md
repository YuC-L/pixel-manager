# Pixel Manager

Windows x64 雙欄工作台。左側是 Codex、Claude Code 或 Google Antigravity CLI，右側可追蹤工單、回覆待確認事項、查看歷史與交接進度。

## Pixel Manager 8.4.7

三個平台共用圖形看板。對工單按右鍵、點「•••」或按 **Shift+F10**，即可查看這張卡片可用的操作。按 **Tab** 選擇經理與交接、工單與專案、辦公室與檢視、設定與更新。

| 在右欄清單按鍵 | 操作 |
| --- | --- |
| ↑ ↓、Enter、H、R | 選擇、查看、切換歷史、回覆 |
| O、A、D | 開啟原對話、封存或還原、核對選取工單的路徑 |
| N、Del、X | 新一輪、只移卡、刪對話與卡。都會先要求確認 |
| V、Z | 切換可用風格與收合、切換 HD 畫質 |
| Tab → C、Tab → W | 交叉驗收、下次啟動終端雙欄的寬度 |

Antigravity 的 O 會在終端續談。保留只移卡，不支援刪除對話或批次清理。Codex 與 Claude 原有的摺疊指令、模型選擇和交接狀態核對繼續適用。

圖形選單已移除舊看板入口。可用 `cx -Manager -Classic`、`ccx -Manager -Classic` 或 `agx -Manager -Classic` 啟動獨立終端雙欄。

[圖形看板測試](tests/Test-Board847.ps1) · [查看 8.4.7 操作與驗收步驟](Manual.zh-TW.md#847-使用與驗收)

### 沿用的對話管理功能

在右欄按 Tab → 7，展開「經理對話」。新啟動的空白經理不列入清單，退出也不會為空白紀錄開啟桌面版。清理空白紀錄或單筆移出會保留原對話。若另選刪除，Codex 永久刪除，Claude 移到本機回收區。

確認與輸入表單整合到圖形看板。**[12 項改善與驗收流程](Manual.zh-TW.md#845-使用與驗收)** · [經理紀錄測試](tests/Test-History845.ps1)

**Codex 新看板預設在 `/exit` 後只結束經理。** 若升級後仍會開啟桌面版，請在右欄按 **Tab → 7**，取消勾選「經理正常結束後，在桌面版開啟原對話」並儲存。既有看板保留原設定。Codex 和 Claude Code 的新看板都預設逐張驗收後開啟原工單。正常退出後可在啟動用 PowerShell 查看有沒有送出經理對話的開啟要求。

| 想做的事 | 操作 |
| --- | --- |
| 在 Codex 左欄貼上文字 | 獨立視窗沒有反白時，右鍵會先嘗試 WebView2 原生貼上。若原生貼上不可用，則改用剪貼簿介面。權限受限時依提示手動貼上。按 Backspace 清空後，等輸入列重繪，再從 **Tab → J** 核對草稿狀態。 |
| 關閉所有自動開啟 | Codex 與 Claude Code 圖形版在 **Tab → 7** 切換到「手動開啟」，確認經理與審查都未勾選，再按「儲存方式」。若只想在退出時開啟經理，可單獨勾回經理選項。 |
| 交叉驗收 | **Tab → 交叉驗收**，選同專案、同範圍的 2 至 8 張原工單和審查重點，再送交拉拉唯讀審查。 |
| 清理工單 | **Tab → 批次清理** 核對範圍，勾選同意後再確認。批次最多 20 張，待答與僅清理本機須另勾選。終端雙欄仍需輸入確認文字。Codex 原對話刪除後無法復原。 |
| 讓顯示票號從 `TASK-001` 開始 | Codex 或 Claude 看板完全空白後，從右側選單確認「新一輪」。歷史、封存及 QA 卡都算在內。只移卡或封存不會重編。審查票獨立編號，同時回到 QA-001。內部 T 編號保留。 |

以上看板調整適用於 Codex 與 Claude Code，沿用常用快捷鍵。**Tab → U** 可查看用量及設定節省額度。

[下載 8.4.7 完整安裝包](https://github.com/YuC-L/pixel-manager/releases/download/v8.4.7/PixelManager-8.4.7-Full.zip) · [查看 8.4.7 操作與驗收步驟](Manual.zh-TW.md#847-使用與驗收)

**Antigravity 沿用 8.4.2 的修改工單流程。** 預設唯讀。你明確要求修改後，經理會提出方案。點右側 **選單 → 派工預覽** 或按 **Tab → P**，核對專案、需求及允許修改的檔案，再按「核准並交給經理」。常用快捷鍵保留。

執行者會先登記檔案，遇到衝突就交回經理協調。核准的範圍內可精確替換 UTF-8 文字，或在現有目錄新增文字檔。驗收會核對實際寫入紀錄與檔案雜湊，經理依風險決定是否另派唯讀審查。詳見[六項修改控管與實測步驟](Manual.zh-TW.md#antigravity-修改工單)。

已安裝 `agx` 可用 `agx -Update` 升級。若要新增 `agx`，請使用 [8.4.7 完整安裝包](https://github.com/YuC-L/pixel-manager/releases/tag/v8.4.7)，選擇所有要保留的平台。

在獨立視窗或 `-WebTerminal` 的左側終端，**反白後按右鍵複製並清除反白，沒有反白時按右鍵貼上純文字**。支援標題列按鈕、`Ctrl+C`、`Ctrl+V`、`Ctrl+Shift+C`、`Ctrl+Shift+V`、`Ctrl+Insert` 及 `Shift+Insert`。未選字的 `Ctrl+C` 保留中斷功能。若 CLI 正在接收滑鼠事件，按住 `Shift` 拖曳選字或用 `Shift+右鍵`。貼上不會自動按 Enter。內嵌終端的權限與快捷鍵可能和 Windows Terminal 不同。

| 需要做的事 | 操作 |
| --- | --- |
| 逐行查看實際目錄 | `cx -Manager -Paths`、`ccx -Manager -Paths` 或 `agx -Manager -Paths` |
| 續接 Antigravity 最近一筆經理對話 | `agx -Manager -Resume`。要自行選擇，請在左欄輸入 `/resume` |
| 找回本機 Claude 經理對話 | 核對 Manager 目錄後執行 `ccx -Manager -Resume` |
| Claude 反覆顯示標頭 | 結束後試用 `ccx -Manager -FullScreen`，可加 `-Resume` |
| 切回行內捲動 | `ccx -Manager -Scrollback` |

Claude 顯示模式只作用於這次的圖形終端。原生續談清單取決於本機 CLI 能讀取的對話。詳見[剪貼簿與續談說明](Manual.zh-TW.md#左欄複製貼上路徑與-claude-續談)。

## 從 8.4.0、8.4.0 Fix 1、8.4.1、8.4.2、8.4.3、8.4.4、8.4.5 或 8.4.6 升級

1. 等待工單及交接完成，保存輸入並關閉其他經理。若沿用原有平台且已有免 Token 更新中心，右側按 **Tab → 9 → 檢查更新**，核對目標版號並選「立即更新」。等啟動用的 PowerShell 顯示完成再關閉。
2. 若使用指令列，先以 `/exit` 關閉全部經理，依平台執行 `cx -Update`、`ccx -Update` 或 `agx -Update`，核對版本後輸入 Y。`-CheckUpdate` 只查詢。若舊版缺少更新中心或仍要求 GitHub 憑證，請依下方安裝步驟覆蓋，沿用原平台及專案上層，不需先移除。
3. 重開同一版 PowerShell，確認 `Get-Module PixelManager81 -ListAvailable` 顯示 8.4.7，核對 `-Paths` 和 `-Check` 後再啟動。

各平台共用更新設定，預設啟動時每 24 小時最多自動檢查一次，可暫停、延後或離線回復上一份自動備份。更新器不要求 GitHub Token。若要移除舊版的本機更新授權，可單獨執行 `cx -ForgetUpdateAccess` 或 `ccx -ForgetUpdateAccess`。

- [使用手冊與更新流程](Manual.zh-TW.md#github-自動更新) · [發行及功能測試表](PixelManager-8.4.7-Release-Checklist.html)
- [模擬升級與回復](tests/Test-Updates.ps1) · [匿名 HTTP 測試](tests/Test-PublicHttp.ps1) · [儀表板測試](tests/Test-Effort.ps1) · [Antigravity 派工測試](tests/Test-Antigravity.ps1) · [新一輪票號測試](tests/Test-Round844.ps1) · [原生貼上測試](tests/Test-Paste844.ps1)
- 公開正式版可直接下載。私人倉庫、離線或 GitHub 限制匿名請求時會提示無法查詢，仍可使用已安裝版本。CLI 仍需各自的帳號。
- 發版時在已核對的提交執行 `.\tools\Build-Release.ps1`，將完整 ZIP 上傳至 [GitHub Releases](https://github.com/YuC-L/pixel-manager/releases)。只有版號更高的公開正式版才會提供更新。

## 經理推理強度

左下角模型旁的標籤顯示**經理**目前回報的強度，例如「推理 High」。滑鼠停在上面可查看來源。

| 顯示 | 讀法 |
| --- | --- |
| 推理 High | 目前的 CLI 回報 High |
| 推理 Medium · 上輪 | 同一段對話最近一次記錄的強度，等待目前值 |
| 推理 High · 啟動值 | 本次啟動經理時指定的設定，等待目前值 |
| 推理 未回報 | 暫無可核對的強度 |

在右欄依序按 **Tab → M** 可以查看角色設定。Antigravity 可用 `agy models` 核對模型。若儀表板未收到用量，可在左欄輸入 `/usage` 查看。經理的新設定在下次啟動時生效。

## 安裝與啟動

1. 準備 Windows PowerShell 5.1 x64、WebView2 Runtime 及所選平台的原生 CLI，先依各平台說明完成登入。使用公司電腦請先確認程式及指令碼符合公司規定。
2. 從 [v8.4.7 的 Assets](https://github.com/YuC-L/pixel-manager/releases/tag/v8.4.7) 下載 `PixelManager-8.4.7-Full.zip`，完整解壓到新資料夾。升級前等工單及交接結束並以 `/exit` 關閉經理。
3. 在包含 `Install.ps1` 的根目錄執行 `.\Install.ps1`。選擇要啟用的單一平台或組合，再指定專案的共同上層目錄。請填寫 `manager` 所在的上層資料夾完整路徑。全新安裝時預設使用家目錄下的 `Projects`，升級時優先沿用原設定。清理選單直接按 Enter 可保留備份。
4. 重新開啟 PowerShell，依平台檢查後啟動。

| 平台 | 檢查 | 開啟圖形視窗 |
| --- | --- | --- |
| Codex | `cx -Manager -Check` | `cx -Manager` |
| Claude Code | `ccx -Manager -Check` | `ccx -Manager` |
| Google Antigravity CLI | `agx -Manager -Check` | `agx -Manager` |

### 新增 Google Antigravity CLI

1. 依 [Google 安裝說明](https://antigravity.google/docs/getting-started/?tab=cli) 安裝核准的 `agy.exe`。在 PowerShell 執行 `agy.exe --version`，再執行 `agy.exe` 完成登入，以 `/exit` 退出。
2. 執行 `.\Install.ps1 -Cleanup Keep`。選 4 只安裝 Antigravity、5 加 Codex、6 加 Claude、7 安裝全部。若找不到執行檔，可加 `-AntigravityPath` 並指定實際的 `agy.exe` 完整路徑。
3. 重開 PowerShell。用 `agx -Manager -Paths` 核對經理目錄 `manager` 和獨立工單目錄 `manager-task\Antigravity`。再執行上表的檢查與啟動指令。

Antigravity 支援獨立唯讀工單、核准後的修改工單、雙階段交接及模型設定。請先在左欄用 `/mcp` 核對名稱以 `pixel` 開頭、後接 12 碼識別字的本機工具。修改工單只可透過 Pixel Manager 工具寫入核准的檔案。請勿授予額外的寫檔或命令權限。已完成的工單可按 `O` 另開終端續談。未提供桌面自動開啟或刪除 Google 原對話。

參考 [Google 的續談說明](https://antigravity.google/docs/cli/conversations/) 和 [Pixel Manager 操作手冊](Manual.zh-TW.md#google-antigravity-cli)。

## 文件與維護

- [操作手冊](Manual.zh-TW.md) 和 [安裝說明](README.txt) 包含其他啟動方式及舊版管理。下載後可在本機開啟 [圖文指南](PixelManager-8.4.7-Guide.html)。
- [推理強度測試](tests/Test-Effort.ps1) 可在根目錄執行 `.\tests\Test-Effort.ps1`。測試使用暫存資料，不呼叫模型。
- 安裝程式逐檔驗證內容。請保留 `.gitattributes` 和原始換行。部署檔案異動時，需同步更新 `files.json`、同版備份辨識清單、安裝器內的校驗值及兩份 `SHA256SUMS.txt`。
- 請將實際專案、對話、工單、登入資料和備份保留在儲存庫之外。第三方元件說明見 [NOTICE.txt](NOTICE.txt) 和 [WebView2 授權](engine/webview/WebView2-LICENSE.txt)。
