# Pixel Manager

Windows x64 雙欄工作台。左側是 Codex、Claude Code 或 Google Antigravity CLI，右側可追蹤工單、回覆待確認事項、查看歷史與交接進度。

## Pixel Manager 8.4.1

新增 **Google Antigravity CLI**。已有 8.4.0 或 Fix 1 的使用者可直接更新原平台。若要新增 `agx`，請執行 [8.4.1 完整安裝包](https://github.com/YuC-L/pixel-manager/releases/tag/v8.4.1) 並選擇所有要保留的平台。

在獨立視窗或 `-WebTerminal` 的左側終端，**反白後按右鍵複製並清除反白，沒有反白時按右鍵貼上純文字**。支援標題列按鈕、`Ctrl+C`、`Ctrl+V`、`Ctrl+Shift+C`、`Ctrl+Shift+V`、`Ctrl+Insert` 及 `Shift+Insert`。未選字的 `Ctrl+C` 保留中斷功能。若 CLI 正在接收滑鼠事件，按住 `Shift` 拖曳選字或用 `Shift+右鍵`。貼上不會自動按 Enter。內嵌終端的權限與快捷鍵可能和 Windows Terminal 不同。

| 需要做的事 | 操作 |
| --- | --- |
| 逐行查看實際目錄 | `cx -Manager -Paths`、`ccx -Manager -Paths` 或 `agx -Manager -Paths` |
| 續接 Antigravity 最近一筆經理對話 | `agx -Manager -Resume`。要自行選擇，請在左欄輸入 `/resume` |
| 找回本機 Claude 經理對話 | 核對 Manager 目錄後執行 `ccx -Manager -Resume` |
| Claude 反覆顯示標頭 | 結束後試用 `ccx -Manager -FullScreen`，可加 `-Resume` |
| 切回行內捲動 | `ccx -Manager -Scrollback` |

Claude 顯示模式只作用於這次的圖形終端。原生續談清單取決於本機 CLI 能讀取的對話。詳見[剪貼簿與續談說明](Manual.zh-TW.md#左欄複製貼上路徑與-claude-續談)。

## 從 8.4.0 或 8.4.0 Fix 1 升級

1. 等待工單及交接完成，保存輸入並關閉其他經理。若沿用原有平台且已有免 Token 更新中心，右側按 **Tab → 9 → 檢查更新**，核對目標版號並選「立即更新」。等啟動用的 PowerShell 顯示完成再關閉。
2. 若使用指令列，先以 `/exit` 關閉全部經理，執行 `cx -Update` 或 `ccx -Update`，核對版本後輸入 Y。`-CheckUpdate` 只查詢。若舊版缺少更新中心或仍要求 GitHub 憑證，請依下方安裝步驟覆蓋，沿用原平台及專案上層，不需先移除。
3. 重開同一版 PowerShell，確認 `Get-Module PixelManager81 -ListAvailable` 顯示 8.4.1，核對 `-Paths` 和 `-Check` 後再啟動。

各平台共用更新設定，預設啟動時每 24 小時最多自動檢查一次，可暫停、延後或離線回復上一份自動備份。更新器不要求 GitHub Token。若要移除舊版的本機更新授權，可單獨執行 `cx -ForgetUpdateAccess` 或 `ccx -ForgetUpdateAccess`。

- [使用手冊與更新流程](Manual.zh-TW.md#github-自動更新) · [發行及功能測試表](PixelManager-8.4.1-Release-Checklist.html)
- [模擬升級與回復](tests/Test-Updates.ps1) · [匿名 HTTP 測試](tests/Test-PublicHttp.ps1) · [儀表板測試](tests/Test-Effort.ps1) · [Antigravity 唯讀派工測試](tests/Test-Antigravity.ps1)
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
2. 從 [v8.4.1 的 Assets](https://github.com/YuC-L/pixel-manager/releases/tag/v8.4.1) 下載 `PixelManager-8.4.1-Full.zip`，完整解壓到新資料夾。升級前等工單及交接結束並以 `/exit` 關閉經理。
3. 在包含 `Install.ps1` 的根目錄執行 `.\Install.ps1`。選擇要啟用的單一平台或組合，再指定專案的共同上層目錄。例如經理位於 `D:\Projects\manager`，就填 `D:\Projects`。清理選單直接按 Enter 可保留備份。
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

Antigravity 支援獨立唯讀工單、雙階段交接及模型設定。請先在左欄用 `/mcp` 核對名稱以 `pixel` 開頭、後接 12 碼識別字的本機工具。工作票不接受修改。已完成的工單可按 `O` 另開終端續談。未提供桌面自動開啟或刪除 Google 原對話。

參考 [Google 的續談說明](https://antigravity.google/docs/cli/conversations/) 和 [Pixel Manager 操作手冊](Manual.zh-TW.md#google-antigravity-cli)。

## 文件與維護

- [操作手冊](Manual.zh-TW.md) 和 [安裝說明](README.txt) 包含其他啟動方式及舊版管理。下載後可在本機開啟 [圖文指南](PixelManager-8.4.1-Guide.html)。
- [推理強度測試](tests/Test-Effort.ps1) 可在根目錄執行 `.\tests\Test-Effort.ps1`。測試使用暫存資料，不呼叫模型。
- 安裝程式逐檔驗證內容。請保留 `.gitattributes` 和原始換行。部署檔案異動時，需同步更新 `files.json`、同版備份辨識清單、安裝器內的校驗值及兩份 `SHA256SUMS.txt`。
- 請將實際專案、對話、工單、登入資料和備份保留在儲存庫之外。第三方元件說明見 [NOTICE.txt](NOTICE.txt) 和 [WebView2 授權](engine/webview/WebView2-LICENSE.txt)。
