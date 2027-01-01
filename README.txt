Pixel Manager 8.4.7　｜　Windows x64 完整安裝版
Codex  ·  Claude Code  ·  Google Antigravity CLI

圖形看板
• 在右欄按 H 切換歷史，用 ↑ ↓ 選取。按右鍵、點卡片的「•••」或按 Shift+F10，核對票號與標題。按 Esc 取消。直接點卡片開啟完整詳情。卡片有更新時請重新選取。
• 先後選取兩張不同專案的工單，分別按 D，核對專案與範圍。也可在 Tab 選單點「工單路徑」。Tab → F 顯示工作區的位置，Tab → D 查看專案記憶。卡片可直接查看原對話開啟結果。
• 焦點在右欄清單時，O 開啟原對話，A 封存或還原，R 回覆，N 預覽新一輪。Del 只移卡，X 刪除對話與卡片。清理必須確認，測試時請按取消。審查中的工單暫停封存與移卡。
• 按 Tab 查看「經理與交接」「工單與專案」「辦公室與檢視」「設定與更新」。Tab → C 可交叉驗收，Tab → N 可開始新一輪。Antigravity 以終端續談，支援只移卡，不提供原對話刪除、批次清理或自動開啟。
• V 循環切換可用風格與收合，復古畫格沿用終端素材。Z 切換自動與 HD 畫質。在復古畫格按 Z 會回到上一個一般風格。沒有 WebGL 2 時可使用像素及復古畫格。拖曳分隔線調整圖形看板。Tab → W 設定下次終端雙欄寬度。
• 圖形選單已移除舊看板入口。若要使用 Windows Terminal 雙欄，請先結束本次經理，再在 PowerShell 執行 cx -Manager -Classic、ccx -Manager -Classic 或 agx -Manager -Classic。雙欄的按鍵與圖形版不同。

Codex 與 Claude Code
• 在右欄按 Tab → 7，展開「經理對話」。新啟動的空白經理不列入清單，退出也不會為空白紀錄開啟桌面版。清理空白紀錄或單筆移出會保留原對話。若另選刪除，Codex 永久刪除，Claude 移到本機回收區。
• 查看經理狀態、摺疊工具輸出、圖形看板操作與模型設定，請看圖文手冊「8.4.7 使用與驗收」。
• 右側按 Tab，直接選用已整合的看板工具。點工單詳情可核對原對話、匯出與進入清理選項。
• Codex 新看板預設在 /exit 後只結束經理。Claude 新看板預設會要求桌面版開啟經理對話。升級保留既有設定。若希望退出時不開啟經理對話，請在右側按 Tab → 7，取消勾選「經理正常結束後，在桌面版開啟原對話」，再按「儲存方式」。正常退出後請查看啟動用 PowerShell 的結果。
• 兩平台的原工單預設逐張驗收後開啟。圖形版切換到「手動開啟」會一併取消勾選經理與審查。若只想自動開啟經理，可重新勾選經理再儲存。若要勾選審查，請先選逐張或整批。
• Codex 獨立視窗的左欄未反白時，右鍵優先嘗試 WebView2 原生貼上。原生貼上不可用時會改用剪貼簿介面，權限不足時依提示手動貼上。以 Backspace 清空草稿後，等終端重繪，再按 Tab → J 核對未送出輸入。仍有文字、回合或權限提示時請勿交接。
• 圖形版按 Tab，點「交叉驗收」。勾選同一專案和範圍下 2 至 8 張待驗收或已完成原工單，選擇或填寫重點後送交拉拉唯讀審查。新開審查對話會使用額度。
• 圖形版清理工單需勾選同意，再按確認。批次最多 20 張，逐張核對預覽，另行勾選取消待答或只清理本機。Windows Terminal 雙欄和獨立清理工具仍須輸入確認文字。
• 目前、歷史、封存與 QA 卡全部移除後，在右側選單確認「新一輪」，下一張自動編號的原工單才會從 TASK-001 開始。只移卡、封存或重開程式都不會重編。審查票獨立編號，同時回到 QA-001。內部 T 編號保留。
• 快捷鍵不變。Tab → U 查看用量和選用節省額度。Claude 圖形終端預設行內捲動。待確認問題可展開，報告支援格式化與原文。

沿用 8.4.2 的 Antigravity 修改工單
• 預設唯讀。明確要求修改本機程式後，經理會提出方案。點右側「選單 → 派工預覽」或按 Tab、P，核對專案、工作內容及 1 至 32 個檔案的相對路徑，再按「核准並交給經理」。不符合需求就按「取消方案」。
• 執行者先登記檔案，有衝突請經理協調。僅能用 Pixel Manager 的工具在核准範圍內精確替換文字，或在已存在的目錄新增 UTF-8 檔。無須授予 CLI 直接寫檔、執行命令或操作 Git 的權限。
• 驗收核對工具紀錄與檔案雜湊。經理依風險決定是否交由拉拉獨立唯讀審查。請看 Manual.zh-TW.md 的「Antigravity 修改工單」，先在新的測試資料夾練習取消及核准。

安裝 Google Antigravity CLI
• 自動更新保留原平台。新增 agx 要用 8.4.7 完整安裝包。請先等工單和交接完成，退出所有經理，沿用專案上層並選擇全部要保留的平台。
• 安裝平台選單　1 Codex、2 Claude、3 Codex 與 Claude、4 Antigravity、5 Codex 與 Antigravity、6 Claude 與 Antigravity、7 全部。
• 啟動 agx -Manager 後可在左欄使用 /resume 挑選目前工作目錄的對話。直接執行 agx -Manager -Resume 則會續接最近一筆。-FullScreen 和 -Scrollback 僅適用於 Claude。
• 輸入 /mcp 確認本機派工服務名稱是 pixel 加 12 碼識別字。核准後若經理已閒置，請在左欄說「讀取看板」。結案後按 O 另開終端續談，無法自動開啟或刪除原對話。
• 經理目錄仍是 manager，Antigravity 的工單另放在 manager-task\Antigravity。既有平台的帳戶、工單和對話不會合併。

從 8.4.0、8.4.0 Fix 1、8.4.1、8.4.2、8.4.3、8.4.4、8.4.5 或 8.4.6 升級
• 等工單與交接完成，保存輸入並退出其他經理。在右欄按 Tab → 9，選「檢查更新」。核對 8.4.7 後選「立即更新」。保留啟動用的 PowerShell 到安裝完成。
• 使用指令列時，以 /exit 關閉全部經理，再依平台執行 cx -Update、ccx -Update 或 agx -Update，確認版號後輸入 Y。-CheckUpdate 只查詢，-Rollback 可回復上一份自動備份。
• 沒有免 Token 更新中心或仍要求 GitHub 憑證時，下載 PixelManager-8.4.7-Full.zip，完整解壓至空白資料夾，依下方步驟安裝。沿用原平台及專案上層，清理選單按 Enter 保留備份。不必先移除舊版。
• 重開同一版 PowerShell，輸入 Get-Module PixelManager81 -ListAvailable 核對 8.4.7。執行下方的 -Paths 及 -Check，再開啟經理。
• 各平台共用更新設定，啟動時每 24 小時最多背景查詢一次，可在更新中心暫停。更新器不使用舊憑證。-ForgetUpdateAccess 只移除本機舊版更新授權檔。

左側終端（獨立桌面與 -WebTerminal）
• 先在空白輸入列試貼「測試 123」。右鍵貼上純文字，反白後按右鍵複製並清除反白。若 CLI 正接收滑鼠事件，按住 Shift 拖曳選字或用 Shift+右鍵。可改用標題列「複製」「貼上」。
• Ctrl+C 有選字時複製，沒有選字時保留中斷功能。Ctrl+V 貼上，也支援 Ctrl+Shift+C 和 Ctrl+Shift+V。另可用 Ctrl+Insert 複製、Shift+Insert 貼上。若權限受限，依提示在文字框手動操作。貼上不會自動按 Enter，請核對後再送出。
• 內嵌終端和 Windows Terminal 的權限及快捷鍵可能不同。-Classic 和 -Tab 由 Windows Terminal 管理剪貼簿。-Web 是一般網頁輸入框。
• Claude 可用 ccx -Manager -Resume 找回本機經理對話。找不到時先核對 ccx -Manager -Paths 的 Manager 欄，若原目錄仍在，可用 ccx -Manager -Root (Read-Host '請輸入專案上層完整路徑') -Resume 暫時指定專案上層。續談不會合併看板或匯入桌面 App 專屬的紀錄。
• 若 Claude 標頭重複，先結束再試 ccx -Manager -FullScreen，可加 -Resume。滑軌暫停時請用 Page Up、Page Down。偏好行內捲動可改用 ccx -Manager -Scrollback。兩種顯示選項互斥，只適用於 Claude 圖形終端。

右側看板與離線預覽
• 右欄常用快捷鍵保留。依序按 Tab、J 交接，Tab、S 只存摘要，Tab、H 看交接紀錄。按 Tab、M 查看下次啟動設定。左下角可查看目前經理模型和推理強度。
• Codex 與 Claude 可在 Tab → 7 選擇原對話開啟方式。1 手動、2 逐張驗收後（新看板預設）、3 整批完成後。只想討論可說「只問經理，不派工、不轉交，請用現有回報解釋 T02」。
• 在工單上按右鍵，H 切換歷史，O 開啟原對話。僅 Codex 與 Claude 可按 X 刪對話及卡片。「刪對話、卡與文件」還會刪指定工單的派工文件與逐輪回報。Codex 刪除無法復原，請先閱讀手冊的「清理工單」。
• 在瀏覽器開啟 PixelManager-8.4.7-Office.html，可離線試看三種畫風、四個時段、派工與交接。點人名切換桌位，點努努跟拍。PixelManager-8.4.7-Portraits.html 提供 24 張正面與側面特寫。
• 另見 Manual.zh-TW.md、PixelManager-8.4.7-Guide.html、PixelManager-8.4.3-Motion.mp4、PixelManager-8.4.7-Release-Checklist.html。

第一次使用

本包可直接安裝，不必先安裝舊版或另套更新包。沒有帳號、金鑰、舊工單、對話或專案檔。安裝時不會連回舊電腦。安裝檔的資料夾和專案上層可以分開放。

一、先準備原生 CLI

建議 Windows 11 x64、64 位元 Windows PowerShell 5.1、.NET Framework 4.8 及 Microsoft Edge WebView2 Runtime。圖形版隨附 Microsoft WebView2 的三個 SDK 元件與授權，Runtime 需在本機。Pixel Manager 不需要 Node.js、Python、自製 EXE 或自製 DLL。請使用自己的 Windows 使用者帳戶，且選擇可寫入的本機資料夾。

只安裝需要的平台。若使用 Codex，在 PowerShell 輸入 codex.exe --version。能看到版本後，執行 codex.exe，依畫面完成登入，再用 /exit 離開。Claude 請換成 claude.exe，Google Antigravity CLI 請換成 agy.exe。只有桌面 App 時，請先確認能找到對應的原生 CLI。本安裝包不代裝 CLI 或代登入。
Codex CLI 的 Windows 安裝說明　https://developers.openai.com/codex/cli/
Claude Code 安裝說明　https://code.claude.com/docs/en/setup
Google Antigravity CLI 安裝說明　https://antigravity.google/docs/getting-started/?tab=cli
Google Antigravity CLI 續談　https://antigravity.google/docs/cli/conversations/
WebView2 Runtime　https://developer.microsoft.com/en-us/microsoft-edge/webview2/

二、安裝

將 ZIP 完整解壓縮到新資料夾。在看得到 Install.ps1 和 files.json 的目錄開啟 Windows PowerShell，選下面一種方式執行即可。

選單安裝
    .\Install.ps1

專案上層與解壓位置無關，按 Enter 優先沿用之前的設定。請輸入經理資料夾的上層完整路徑。不要附加 manager，互動提示不會展開 $HOME。

選好平台與專案上層後，安裝器會詢問「安裝後要怎麼處理舊版和備份？」

    1 或 Enter  保留舊版及所有備份。升級同一位置時會先備份原模組。
    2           移除選取的其他舊版，保留備份。
    3           移除選取的其他舊版，再逐組清理舊版備份。
    4           只保留最新一組通過核對的 8.4.7 備份。
    5           清除全部通過核對的 8.4.7 備份，包含最新一組。
    Q           取消整次安裝，尚未寫入安裝內容。

同版備份（4、5）
    只處理本次安裝的模組位置。每組包含一份 8.4.7 模組備份和同批設定備份。
    若本次安裝產生 8.4.7 備份，也會納入。安裝內容及設定相同時，不會重複建立備份。
    安裝通過校驗後，請核對列出的路徑、組數及容量。依畫面輸入大寫 DELETE、空格和組數即可。
    例如有三組符合條件，選 4 時輸入 DELETE 2 就會留下最新一組，選 5 時輸入 DELETE 3 才會清掉三組。
    按 Enter 或確認文字不符，會取消清理並保留已完成的安裝。無符合條件的組別就不會詢問。
    也可指定 -Cleanup KeepLatest847 或 -Cleanup ClearAll847。兩者仍須確認才能刪除。

較舊的版本（2、3）
    若還有其他舊版，核對路徑，輸入編號或 ALL，再輸入 REMOVE。
    選 3 時另列可清理的舊版備份。輸入編號或 ALL，核對路徑及容量，再依畫面輸入 DELETE 加組數。
    選 2、3 都會保留 8.3.4 與更新版本的模組及其備份。

清理會保留現用模組、現用設定、專案、工單、對話、登入及無法核對的備份。安裝時不掃描下載資料夾。
永久刪除不經資源回收筒。想先確認新版能啟動，可按 Enter 保留，日後閱讀 Remove-Older\README.txt 單獨清理。
請勿用 Install.ps1 -Remove 清舊版，該指令會停用目前模組。

直接指定平台與專案上層時，預設保留舊版及備份。如要顯示同一個清理選單，可加 -Cleanup Ask。
    .\Install.ps1 -Edition Both -Root (Read-Host '請輸入專案上層完整路徑') -Cleanup Ask

只裝 Codex
    .\Install.ps1 -Edition Codex -Root (Read-Host '請輸入專案上層完整路徑')

只裝 Claude
    .\Install.ps1 -Edition Claude -Root (Read-Host '請輸入專案上層完整路徑')

Codex 與 Claude 一起裝
    .\Install.ps1 -Edition Both -Root (Read-Host '請輸入專案上層完整路徑')

安裝 Google Antigravity CLI 對應的模組。若找不到 agy.exe，請依實際位置指定完整路徑。
    .\Install.ps1 -Edition Antigravity -Root (Read-Host '請輸入專案上層完整路徑') -AntigravityPath "$env:LOCALAPPDATA\agy\bin\agy.exe"

安裝全部平台，也可把 All 換成 CodexAntigravity 或 ClaudeAntigravity。
    .\Install.ps1 -Edition All -Root (Read-Host '請輸入專案上層完整路徑')

請將專案放在指定的共同上層資料夾內，每個專案使用獨立的子資料夾。安裝器會建立 manager 和 manager-task，不會從舊電腦取得專案或其 AGENTS.md。若找不到原生 CLI，可在提示時提供已核准的 codex.exe、claude.exe 或 agy.exe 完整路徑。

三、重開相同版本的 PowerShell，先檢查再啟動

Codex
    cx -Manager -Paths
    cx -Manager -Check
    cx -Manager

Claude
    ccx -Manager -Paths
    ccx -Manager -Check
    ccx -Manager

Google Antigravity CLI
    agx -Manager -Paths
    agx -Manager -Check
    agx -Manager

-Paths 逐行顯示 Platform、Config、Root、Manager、Tasks。-Check 檢查本機 CLI、ConPTY 及桌面連續收發，沒有派工，也不驗證帳戶。看到「桌面連續收發 4/4 通過」及「模組與 CLI 基本檢查通過」後再啟動。請保留原 PowerShell 視窗。首次啟動等 30 秒，點左欄輸入半形 /，按 Esc 收起選單。輸入 /exit 會關閉兩側。

選擇開啟方式

以下使用 Codex。Claude 將 cx 換成 ccx，Antigravity 則換成 agx。只在目前資料夾工作可以省略 -Manager。
    cx -Manager                 獨立圖形視窗，左欄為原生 CLI
    cx -Manager -WebTerminal    瀏覽器內原生 CLI 和圖形看板
    cx -Manager -Web            瀏覽器內一般對話和圖形看板
    cx -Manager -Tab            在最近使用的 Windows Terminal 增加雙欄分頁
    cx -Manager -Classic        另開最大化 Windows Terminal 雙欄視窗

圖形版前三種方式可以看到努努在整間辦公室巡掃。純終端安裝預設開經典雙欄。
-Tab 和 -Classic 都是終端看板，需要可用的 Windows Terminal 與 wt.exe 執行別名。
-Tab 可從一般 PowerShell 發出。沒有現有 Windows Terminal 視窗時會新開一個。
-Classic 下的 Antigravity 啟動原生 CLI。Claude 預設是文字對話框，可使用 ccx -Manager -Classic -Native 開啟原生 CLI。
看板回覆檔 .result 若短暫被占用，會重讀同一份回覆。若持續占用，請先核對工單再決定下一步，勿自行刪除工作階段檔案。
請保留發出指令的 PowerShell。執行 cx -Manager -Tab -Check 可先檢查而不開分頁。

四、對話與資料

全新安裝的看板會從空白開始。先前的本機資料留在原電腦。新派工的進度請看右欄。日後若要從 Codex 桌面 App 看新工單，需另安裝支援 codex:// 連結的 App。若需手動開啟，等工單完成後進入右欄的「歷史」或按 H，選取工單後按 O 或使用「桌面開啟」。若對話 ID 或路徑無法核對，可先在看板看工作紀錄。請勿為了查看舊結果重複派工。

疑難排解

• 若 cx 未出現，確認與安裝時使用相同版本的 PowerShell，執行 Get-Module PixelManager81 -ListAvailable。遇到同名指令可用 PixelManager81\cx -Manager。
• 若收到指令碼停用、未簽章或系統原則限制，請先確認環境允許。腳本未簽章，安裝器不變更執行原則。受管理電腦請由 IT 審核。
• 桌面檢查不通過時，請保留代碼並遮住個資。也可在 PowerShell 中使用 cx -Manager -Tab，或用 cx -Manager -Web 開啟一般網頁對話。
• 僅需終端機時可於安裝指令加上 -TerminalOnly。設定與移除詳見 Manual.zh-TW.md。
