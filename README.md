# Pixel Manager

Windows x64 雙欄工作台。左側是 Codex 或 Claude Code，右側可追蹤工單、回覆待確認事項、查看歷史與交接進度。

## 8.4.0 公開更新中心

在右側按 **Tab → 9** 或執行 `cx -CheckUpdate`、`ccx -CheckUpdate`。兩個平台共用更新設定，不需要 GitHub 登入或 Token。預設啟動時每 24 小時最多背景檢查一次，手動查詢不受此間隔限制。更新須自行確認，可延後至正常結束時套用，支援本機備份與離線回復。

**先前已安裝 8.4.0 的使用者**，請用免 Token 完整包手動覆蓋一次。舊版不會提示相同版號。保留既有平台、專案上層及備份，重開 PowerShell 後再檢查。舊版憑證檔不會被更新器讀取。若要移除本機舊授權，可單獨用 `cx -ForgetUpdateAccess` 或 `ccx -ForgetUpdateAccess`。

- [使用手冊與更新流程](Manual.zh-TW.md#github-自動更新) · [發行及功能測試表](PixelManager-8.4.0-Release-Checklist.html)
- [模擬升級與回復](tests/Test-Updates.ps1) · [匿名 HTTP 測試](tests/Test-PublicHttp.ps1) · [儀表板測試](tests/Test-Effort.ps1)
- 公開正式版可直接下載。私人倉庫、離線或 GitHub 限制匿名請求時會提示無法查詢，仍可使用已安裝版本。CLI 仍需各自的帳號。
- 發版時在已核對的提交執行 `.\tools\Build-Release.ps1`，將完整 ZIP 上傳至 [GitHub Releases](https://github.com/YuC-L/pixel-manager/releases)。合併 PR 不會自動發版。

## 經理推理強度

左下角模型旁的標籤顯示**經理**目前回報的強度，例如「推理 High」。滑鼠停在上面可查看來源。

| 顯示 | 讀法 |
| --- | --- |
| 推理 High | 目前的 CLI 回報 High |
| 推理 Medium · 上輪 | 同一段對話最近一次記錄的強度，等待目前值 |
| 推理 High · 啟動值 | 本次啟動經理時指定的設定，等待目前值 |
| 推理 未回報 | 暫無可核對的強度 |

在右欄依序按 **Tab → M** 可以查看角色設定。經理的新設定在下次啟動時生效。

## 安裝與啟動

1. 準備 Windows PowerShell 5.1 x64、WebView2 Runtime 和已登入的 Codex 或 Claude Code。使用公司電腦請先確認程式及指令碼符合公司規定。
2. 將本儲存庫的完整內容放在獨立資料夾。升級前等工單結束並以 `/exit` 關閉經理。
3. 在包含 `Install.ps1` 的根目錄執行 `.\Install.ps1`。選擇 Codex、Claude 或兩者，再指定專案的共同上層目錄。清理選單直接按 Enter 可保留備份。
4. 重新開啟 PowerShell，依平台檢查後啟動。

| 平台 | 檢查 | 開啟圖形視窗 |
| --- | --- | --- |
| Codex | `cx -Manager -Check` | `cx -Manager` |
| Claude Code | `ccx -Manager -Check` | `ccx -Manager` |

## 文件與維護

- [操作手冊](Manual.zh-TW.md) 和 [安裝說明](README.txt) 包含其他啟動方式及舊版管理。下載後可在本機開啟 [圖文指南](PixelManager-8.4.0-Guide.html)。
- [推理強度測試](tests/Test-Effort.ps1) 可在根目錄執行 `.\tests\Test-Effort.ps1`。測試使用暫存資料，不呼叫模型。
- 安裝程式逐檔驗證內容。請保留 `.gitattributes` 和原始換行。部署檔案異動時，需同步更新 `files.json`、同版備份辨識清單、安裝器內的校驗值及兩份 `SHA256SUMS.txt`。
- 請將實際專案、對話、工單、登入資料和備份保留在儲存庫之外。第三方元件說明見 [NOTICE.txt](NOTICE.txt) 和 [WebView2 授權](engine/webview/WebView2-LICENSE.txt)。
