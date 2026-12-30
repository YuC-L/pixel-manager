Pixel Manager 8.4.0　｜　Windows x64 完整安裝版
Codex  ·  Claude Code  ·  獨立桌面雙欄

8.4.0　｜　GitHub 自動更新（免 Token）
• 第一次安裝或從先前同為 8.4.0 的版本升級，請關閉所有經理，將完整 ZIP 解壓至新資料夾，執行 .\Install.ps1。沿用平台與專案上層，清理選單按 Enter 保留備份。
• 重開 PowerShell 後執行 cx -CheckUpdate 或 ccx -CheckUpdate。Codex 與 Claude 共用免 Token 更新，右側按 Tab → 9 檢查、暫停或恢復。CLI 登入仍由各自平台管理。
• 啟動時每 24 小時最多自動查詢一次。只會提示較新的公開正式版。可選稍後提醒、結束後更新或立即更新，請先保存工作並關閉其他經理。
• 獨立指令 -Update、-Rollback 會先顯示目標版號。輸入 Y 才執行。自動備份與手動安裝備份分開管理。
• 更新器不讀取舊授權。選用的 -ForgetUpdateAccess 僅移除舊版的本機更新授權檔。
• 詳見隨附的 Manual.zh-TW.md、離線圖文指南與 PixelManager-8.4.0-Release-Checklist.html。

圖形介面
• 左欄模型旁會顯示經理回報的推理強度，縮窄視窗時會自動換行。將滑鼠停在標籤上，可查看數值來源。
• 左欄常駐捲軸可拖曳，點滑軌能翻頁。上翻閱讀後拖到底部，可跟隨最新輸出。
• 右欄按 Tab → 7 選開啟方式。1 手動、2 逐張驗收後、3 整批完成後（預設）。
• 只想討論時可直接說「只問經理，不派工、不轉交，請用現有回報解釋 T02」。
• 右欄按 Tab → K 選卡。H 切換歷史及目前工單。O 開啟原對話。X 顯示末六碼，確認後處理對話與卡片，保留工單文件。
• 「刪對話、卡與文件」另會刪除清單內的 request.md 和逐輪回報。保留匯出檔、專案和其他票。待答票需要確認取消。Windows Terminal 看板可按 Tab → 8。
• Codex 刪除無法復原，先關閉原工作對話。Claude 僅將本機紀錄移至回收區。請先讀操作指南的「清理工單」。
• 另附 Clear-PixelTickets834.ps1，供經理關閉後一次處理三張 Codex 票。預設只預覽，加入 -Clean 並手動確認才刪除。安裝程式不會呼叫它。

同版備份管理
• 已有 8.3.4 也能更新。先等工單結束，以 /exit 離開經理。把完整 ZIP 解壓縮到新資料夾，執行 .\Install.ps1，標題應包含「GitHub 自動更新」。沿用原平台及專案上層，清理選單按 Enter 即可保留舊備份。
• 無工單也會巡掃，換畫風可接著走。若系統偏好減少動態效果，請按辦公室右上角的 ▶ 播放一次。允許本機儲存時會記住同一來源的選擇，再按暫停可取消。
• 3D 辦公室重新鋪設拼花木地板，配上桌底陰影、牆紙、暖光層架和羅盤地毯。
• 3D、Q 版和像素版預設為正面全景。迪西、丁丁、小波、拉拉各有自己的辦公桌。努努會從桌前繞到椅背後方，偶爾拜訪不同同事。
• 背景依本機時間變化。05:00 起為清晨，08:00 起為白天，16:30 起為黃昏，19:30 起為夜晚。離線預覽可手動試看四種時段。
• 點藍色吸塵器可跟拍，按「回到正面全景」返回。若曾啟用智慧鏡頭，按 Tab 再按 1 可關閉自動跟隨工作狀態。
• 用瀏覽器開啟 PixelManager-8.4.0-Portraits.html，可查看和儲存四人共 24 張正面及側面特寫。
• 選 4 保留最新一組同版備份，選 5 包含最新一組在內全部清除。刪除前須再次確認。舊版移除和同版備份清理工具都已內附。
• 只想看畫面，請先開啟 PixelManager-8.4.0-Office.html，不需安裝或登入。

在左下角查看經理模型和推理強度。標籤的「上輪」或「啟動值」表示尚待即時回報。「未回報」表示無法確認強度。按右欄 Tab → M 查看下次啟動設定。上下文、5 小時、7 天用量和系統 RAM 缺值時顯示「—」。
右側任務區有焦點時，按 Tab，再按 J 交接、S 只存摘要、H 看交接紀錄。也可用方向鍵和 Enter。
開場四張獨立桌並排。選角後可以從中央地毯四周的辦公桌觀看同事。北側迪西、西側丁丁、南側小波、東側拉拉。
點人名看單人半身特寫。3D 和 Q 版的五官貼合臉部，調整了手握道具和走路時的落腳位置。左右拖曳逐漸拉開鏡頭，轉回正面或點「特寫」回到單人。用「入座」看桌面，或按「全室俯瞰」看四張桌子的相對位置。
派工、送審或交接時，正面鏡頭維持原位。若努努擋路，牠會先讓開。送件人起身繞過桌角，在對方桌旁交付文件，再回到原座位。接著努努恢復巡掃。
圖形版第一層沒有新增快捷鍵。角色動作僅作提示，接手結果請看交接訊息。
在圖形視窗或網頁終端點交接，核對內容、確認原經理閒置，按「開始雙階段交接」。接著按「帶入原經理指示」，核對左欄文字後按 Enter。請自行處理 CLI 的授權提示。
新經理先複述，舊經理核對或補充。雙方確認並驗證新終端後才結束原終端。交接會使用模型額度。若取消、工單變更、接手端失敗或逾時，保留原經理。
一般網頁對話 -Web 需先有一輪對話，核對會在背景進行。傳統終端雙欄不含圖形交接功能。請勿用 /exit 代替取消。
想先試用鏡頭，直接用瀏覽器開啟 PixelManager-8.4.0-Office.html。點「派工」或「雙階段交接」就能試播。預覽不會連線或派工。
離線圖文指南請開 PixelManager-8.4.0-Guide.html。三種畫風的派工、交接和日夜變化請播放 PixelManager-8.4.0-Motion.mp4。
第一次安裝請看下方步驟。從 8.1、8.2、8.3.0、8.3.1、8.3.2 或 8.3.3 升級時先正常結束所有舊視窗，再用原專案上層重新安裝。
模組名沿用 PixelManager81，版本為 8.4.0。詳見 Manual.zh-TW.md。

第一次使用

本包可直接安裝，不必先安裝舊版或另套更新包。沒有帳號、金鑰、舊工單、對話或專案檔。安裝時不會連回舊電腦。安裝檔的資料夾和專案上層可以分開放。

一、先準備原生 CLI

建議 Windows 11 x64、64 位元 Windows PowerShell 5.1、.NET Framework 4.8 及 Microsoft Edge WebView2 Runtime。圖形版隨附 Microsoft WebView2 的三個 SDK 元件與授權，Runtime 需在本機。Pixel Manager 不需要 Node.js、Python、自製 EXE 或自製 DLL。請使用自己的 Windows 使用者帳戶，且選擇可寫入的本機資料夾。

只安裝需要的平台。若使用 Codex，在 PowerShell 輸入 codex.exe --version。能看到版本後，執行 codex.exe，依畫面完成登入，再用 /exit 離開。要使用 Claude，將指令換成 claude.exe。只有桌面 App 時，請先確認能找到對應的原生 CLI。本安裝包不代裝 CLI 或代登入。
Codex CLI 的 Windows 安裝說明　https://developers.openai.com/codex/cli/
Claude Code 安裝說明　https://code.claude.com/docs/en/setup
WebView2 Runtime　https://developer.microsoft.com/en-us/microsoft-edge/webview2/

二、安裝

將 ZIP 完整解壓縮到新資料夾。在看得到 Install.ps1 和 files.json 的目錄開啟 Windows PowerShell，選下面一種方式執行即可。

選單安裝
    .\Install.ps1

選好平台與專案上層後，安裝器會詢問「安裝後要怎麼處理舊版和備份？」

    1 或 Enter  保留舊版及所有備份。升級同一位置時會先備份原模組。
    2           移除選取的其他舊版，保留備份。
    3           移除選取的其他舊版，再逐組清理舊版備份。
    4           只保留最新一組通過核對的 8.4.0 備份。
    5           清除全部通過核對的 8.4.0 備份，包含最新一組。
    Q           取消整次安裝，尚未寫入安裝內容。

同版備份（4、5）
    只處理本次安裝的模組位置。每組包含一份 8.4.0 模組備份和同批設定備份。
    若本次安裝產生 8.4.0 備份，也會納入。安裝內容及設定相同時，不會重複建立備份。
    安裝通過校驗後，請核對列出的路徑、組數及容量。依畫面輸入大寫 DELETE、空格和組數即可。
    例如有三組符合條件，選 4 時輸入 DELETE 2 就會留下最新一組，選 5 時輸入 DELETE 3 才會清掉三組。
    按 Enter 或確認文字不符，會取消清理並保留已完成的安裝。無符合條件的組別就不會詢問。
    也可指定 -Cleanup KeepLatest84 或 -Cleanup ClearAll84。兩者仍須確認才能刪除。

較舊的版本（2、3）
    若還有其他舊版，核對路徑，輸入編號或 ALL，再輸入 REMOVE。
    選 3 時另列可清理的舊版備份。輸入編號或 ALL，核對路徑及容量，再依畫面輸入 DELETE 加組數。
    選 2、3 都會保留 8.3.4 與更新版本的模組及其備份。

清理會保留現用模組、現用設定、專案、工單、對話、登入及無法核對的備份。安裝時不掃描下載資料夾。
永久刪除不經資源回收筒。想先確認新版能啟動，可按 Enter 保留，日後閱讀 Remove-Older\README.txt 單獨清理。
請勿用 Install.ps1 -Remove 清舊版，該指令會停用目前模組。

直接指定平台與專案上層時，預設保留舊版及備份。如要顯示同一個清理選單，可加 -Cleanup Ask。
    .\Install.ps1 -Edition Both -Root 'D:\Projects' -Cleanup Ask

只裝 Codex，專案上層為 D:\Projects
    .\Install.ps1 -Edition Codex -Root 'D:\Projects'

只裝 Claude
    .\Install.ps1 -Edition Claude -Root 'D:\Projects'

兩者都裝
    .\Install.ps1 -Edition Both -Root 'D:\Projects'

新電腦若沒有 D 槽，可把 -Root 的值換為 "$HOME\Projects"。請選所有專案共同的上層，例如 D:\Projects，再把實際專案放在 D:\Projects\DemoShop。安裝器會建立 manager 和 manager-task，不會從舊電腦取得專案或其 AGENTS.md。若找不到原生 CLI，可在提示時提供已核准的 codex.exe 或 claude.exe 完整路徑。

三、重開相同版本的 PowerShell，先檢查再啟動

Codex
    cx -Manager -Paths
    cx -Manager -Check
    cx -Manager

Claude
    ccx -Manager -Paths
    ccx -Manager -Check
    ccx -Manager

-Paths 會顯示設定、經理與任務路徑。-Check 檢查本機 CLI、ConPTY 及桌面連續收發，沒有派工，也不驗證帳戶。看到「桌面連續收發 4/4 通過」及「模組與 CLI 基本檢查通過」後再啟動。請保留原 PowerShell 視窗。首次啟動等 30 秒，點左欄輸入半形 /，按 Esc 收起選單。輸入 /exit 會關閉兩側。

選擇開啟方式

以下使用 Codex。Claude 將 cx 換成 ccx。只在目前資料夾工作可以省略 -Manager。
    cx -Manager                 獨立圖形視窗，左欄為原生 CLI
    cx -Manager -WebTerminal    瀏覽器內原生 CLI 和圖形看板
    cx -Manager -Web            瀏覽器內一般對話和圖形看板
    cx -Manager -Tab            在最近使用的 Windows Terminal 增加雙欄分頁
    cx -Manager -Classic        另開最大化 Windows Terminal 雙欄視窗

圖形版前三種方式可以看到努努在整間辦公室巡掃。純終端安裝預設開經典雙欄。
-Tab 和 -Classic 都是終端看板，需要可用的 Windows Terminal 與 wt.exe 執行別名。
-Tab 可從一般 PowerShell 發出。沒有現有 Windows Terminal 視窗時會新開一個。
-Classic 下的 Claude 預設是文字對話框，可使用 ccx -Manager -Classic -Native 開啟原生 CLI。
看板回覆檔 .result 若短暫被占用，會重讀同一份回覆。若持續占用，請先核對工單再決定下一步，勿自行刪除工作階段檔案。
請保留發出指令的 PowerShell。執行 cx -Manager -Tab -Check 可先檢查而不開分頁。

四、對話與資料

全新安裝的看板會從空白開始。先前的本機資料留在原電腦。新派工的進度請看右欄。日後若要從 Codex 桌面 App 看新工單，需另安裝支援 codex:// 連結的 App。若需手動開啟，等工單完成後進入「選單 → 經典看板 → H 查看歷史」，選取工單後按 O 或使用「桌面開啟」。若對話 ID 或路徑無法核對，可先在看板看工作紀錄。請勿為了查看舊結果重複派工。

疑難排解

• 若 cx 未出現，確認與安裝時使用相同版本的 PowerShell，執行 Get-Module PixelManager81 -ListAvailable。遇到同名指令可用 PixelManager81\cx -Manager。
• 若收到指令碼停用、未簽章或系統原則限制，請先確認環境允許。腳本未簽章，安裝器不變更執行原則。受管理電腦請由 IT 審核。
• 桌面檢查不通過時，請保留代碼並遮住個資。也可在 PowerShell 中使用 cx -Manager -Tab，或用 cx -Manager -Web 開啟一般網頁對話。
• 僅需終端機時可於安裝指令加上 -TerminalOnly。設定與移除詳見 Manual.zh-TW.md。
