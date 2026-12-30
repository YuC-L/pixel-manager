Pixel Manager 8.4.0  /  同版備份管理與舊版清理

完整安裝時，到上一層執行 .\Install.ps1。選 4 保留最新一組 8.4.0 備份，選 5 清除所有可核對的同版備份。
若只需要清理，可以直接使用此資料夾內的工具。等工單完成，輸入 /exit 關閉經理，在此資料夾開啟 PowerShell。
以下操作不會移除目前的 8.4.0 模組、現用設定、工單、對話或專案。永久刪除不經資源回收筒。

8.4.0 同版備份　｜　Review-PixelBackups834.ps1 -Version84
省略 -Version84 僅處理 8.3.4 手動備份。此工具不清除 PM84-previous 自動回復點。

先預覽。以下兩行分別對應選 4 和選 5，均不會刪除檔案。

    .\Review-PixelBackups834.ps1 -Version84 -Retention KeepLatest
    .\Review-PixelBackups834.ps1 -Version84 -Retention ClearAll

確認範圍後，在所選指令後加 -Purge。核對清單後，依畫面輸入 DELETE、空格和實際組數，或按 Enter 取消。
例如預覽顯示有 2 組要刪除，須輸入 DELETE 2。確認後若發生檔案占用等錯誤，可能只移除了部分檔案，請重新預覽。
想逐組選編號，可執行 .\Review-PixelBackups834.ps1 -Version84 -Purge。要連最新一組也列入候選，另加 -IncludeLatest。
未指定 -ModuleRoot 時會檢查目前使用者的標準模組位置，KeepLatest 在每個位置各保留最新一組。
只想清理單一位置或使用自訂位置時，請加 -ModuleRoot 和安裝時使用的 Modules 完整路徑。
工具依備份名稱的時間代碼排序，需同時有原版模組和對應的 config.json.*.bak，會略過缺件、異動、連結或配對不明的項目。
清理時若遇到「保護版本 8.4.0」，請確認使用的是上述同版工具。下方的舊版工具會保留同版備份。

較舊版本　｜　Remove-Older.ps1 與 Clear-PixelBackups.ps1
以下步驟及範圍僅適用於舊版工具。

一、怎麼用

請先確認新版本可正常啟動，等工單結束，以 /exit 關閉舊視窗。把壓縮檔完整解壓縮到新資料夾，
請勿混用其他版本的移除工具。使用原本安裝時的 Windows 帳戶，在含有 Clear-PixelBackups.ps1 的 Remove-Older 資料夾開啟 PowerShell。
不需要 Node.js 或自製 EXE、DLL，不要求提升權限。不調整執行原則。指令碼未簽章，受管電腦請先取得核准。

1. 還有舊版本在用嗎？先執行下列指令核對。已有可用的 8.4.0，只剩舊備份時，直接做第 2 步。

    .\Remove-Older.ps1 -Remove

   列出可移除的舊版後，輸入編號或 ALL，再輸入 REMOVE。若沒有可移除項目就不會詢問。
   3.1～6 採共用元件，只移除可辨識的舊啟動區塊。
   第 7 版若列出程式目錄與設定檔區塊，請一併選取對應項目。清單列舉的是整個舊區塊群組。
   這一步會把舊程式移入 PM-retired 備份，仍可還原，不會釋放這些檔案的空間。
   若有移除舊指令，請關閉並重新開啟 PowerShell，再回到工具資料夾。
   原工具的 -IncludeBackups 會搬動舊備份，不必使用。請勿用 Install.ps1 -Remove 代替，否則會停用目前的版本。

2. 檢查將永久清理的備份。這行不寫檔、不刪檔。

    .\Clear-PixelBackups.ps1

   注意每組編號下方列出的完整路徑。容量為檔案大小的合計，實際釋放的空間依磁碟而異。
   一組可能含兩個路徑，例如 8.3.3 模組與同批產生的設定檔備份。
   舊 PowerShell 設定檔備份是當時整份檔案，可能包含自己的其他函式。若想保留就不要選該組。
   若想改為還原，請在永久清理前用 .\Remove-Older.ps1 -Restore，只能還原 PM-retired 的可用備份。

3. 確認要清掉的項目後執行。

    .\Clear-PixelBackups.ps1 -Purge

   以當次重新掃描顯示的編號為準。可輸入 1,3 等指定項目，或 ALL 選取全部可清理項目。
   重新核對選出的路徑與容量。假設共選了 3 組，最後就輸入 DELETE 3，數字依畫面為準。
   空白或其他輸入取消。這一步不建立新備份。執行中請勿開啟舊版或移動備份。
   若想事先用原參數模擬，也可以執行 .\Clear-PixelBackups.ps1 -Purge -WhatIf。

4. 再執行一次第 2 步。看到「可選 0 組」表示可識別的備份已處理，並不代表所有使用者資料都消失。
   請留意上方「保留」訊息。若有鎖定或權限不足，可能僅完成部分項目，請先檢查所列路徑。
   最後可用下列指令查看仍保留的模組，並視所安裝的平台執行 cx -Manager -Check 或 ccx -Manager -Check。

    Get-Module -Name PixelManager81 -ListAvailable

二、額外選項

如果也想清理下載到 D:\Projects\Tools 的舊版 ZIP、CJS，可將以下兩行分開使用。資料夾請按實際位置調整。

    .\Clear-PixelBackups.ps1 -InstallerFolder 'D:\Projects\Tools'
    .\Clear-PixelBackups.ps1 -InstallerFolder 'D:\Projects\Tools' -Purge

只檢查指定資料夾第一層，檔名與 SHA-256 均需符合本工具的舊版發行清單。請只選想刪的項目。
這個選項也會列出其他符合的備份。已改名、內容改過、未收錄的檔案和已解壓縮的資料夾都不會自動移除。
若曾使用 -ModuleRoot 自訂安裝，兩個腳本都可加上同樣的 -ModuleRoot 'D:\Tools\Modules'。
請指定個人的模組上層，不要指定共用模組、PixelManager81 本身或專案路徑。

三、永久清理會處理的範圍

• 個人 WindowsPowerShell、PowerShell 模組路徑內，符合發行內容的 PM81-backup-日期-時間-序號、
  PM-retired-…-PixelManager81 及 PM-retired-…-PM81-backup-…。
  支援的模組發行紀錄為 8.1.0、8.1.8、8.2.0、8.3.0、8.3.1、8.3.2、8.3.3。
  工具會驗證模組 GUID、版本和程式檔，平台單裝及純終端的子集也可辨識。
  未收錄的過渡版如 8.1.1～8.1.7 可能可以用第一步停用。因缺少完整校驗表，第二步會保留其檔案。
• %LOCALAPPDATA%\PixelManager81 內，僅限能與同一時間建立的舊模組備份配對且內容格式正確的 config.json.*.bak。
  版本欄位 8.1 是共用設定格式，不代表該檔案就是舊版，所以不會單憑檔名或格式版本清理。
• 舊移除工具所建立且能核對的 PM-retired 設定檔備份、8.0 程式備份、已收錄的 Codex / Claude 7.x 程式備份。
  7.1 的本機編譯程式按固定位置、檔頭和同版原始碼辨識。工具不會執行其中的程式。
• PixelManager8 下符合 8.0 舊安裝器規格的 backup-… 目錄。
• 第 7 版個人 profile、組合包的 profile 或 MCP 備份，需符合路徑和檔名中的校驗碼。
  第 3～6 版的部分備份依 restore.json 產品紀錄及檔案校驗值辨認。

四、保留的範圍

• 8.3.4 與更新版本、它們的模組備份、現用 config.json 和無法配對的設定備份。
• 目前的專案、manager、manager-task、工單、對話、登入、官方 CLI、執行政策及現有的 PowerShell 設定檔。
  第一步僅在有選取、可辨識的舊啟動區塊時編輯現用 PowerShell 設定檔。8.0 舊啟動器可同步移除原有的個人 PATH 項目。
• 舊版共用的 runtime、Node.js、Hook、外掛、主題、跨版本共用設定、其他帳戶或安裝目錄和自訂捷徑。
• 連結、檔案內容異常、含有額外檔案或校驗不足的備份。請勿直接整個刪除 .codex、.claude、PixelManager81 或個人文件目錄。

本包已用隔離的 PowerShell 7 測試目錄檢查預覽、取消、指定組別、全部清理與新版保護。
尚未在實體 Windows PowerShell 5.1 或 Windows 登錄檔環境實測。遇到政策、權限或辨識問題時請保留該項。
