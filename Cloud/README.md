# Prism Cloud · Build 74

## 開發者設定

一般使用 Prism 不需要部署伺服器。隨包的 Info.plist 沿用舊測試站。帳號視窗會先查詢 /auth/status。服務沒準備好時，遊戲庫仍可用。這份原始碼不會自動變更線上服務、寄信或開放新帳號。

1. 以獨立測試 Worker 和 D1 資料庫驗收。將 Cloud/wrangler.74.example.jsonc 複製為同目錄的 wrangler.74.jsonc，填入自己的 D1 ID、名稱與已開通的寄件地址。若採用控制台上傳，MacBuild 的 Cloud-Setup/Prism-Worker.mjs 已合併程式碼。使用 Wrangler 時直接採用範本的 worker.mjs。
2. 在目標 D1 執行 schema.sql，再綁定為 DB。設定 LIMIT、LOGIN_LIMIT 兩個速率限制和範本內的變數。PILOT_D1=1 的小型測試環境使用 D1 存放 JPEG，達到 128 筆回報或 32 張圖後相應的新增操作會受限。要擴大服務，請先安排容量及刪除政策。可選用獨立的私有 FILES 儲存空間。
3. 使用 Worker 的秘密管理功能分別建立獨立的 ADMIN_TOKEN 和 LOGIN_SECRET。每個值至少 32 個字元，使用各自隨機產生的秘密。請勿放進 App、版本庫或截圖。LOGIN_SECRET 用於帳號識別，變更前請規劃資料遷移。
4. 設定 LOGIN_MAIL 寄信綁定和 LOGIN_FROM。先用 LOGIN_MODE=invite，將受邀測試信箱以逗號分隔寫入秘密 LOGIN_ALLOWED。驗證寄信服務允許所需收件範圍並完成實際收信測試後，才改為 LOGIN_MODE=public。公開模式預設每日寄送上限為 100，可由 LOGIN_DAILY_LIMIT 調整。線上服務勿設定 LOCAL_ONLY。報告專用服務可省略 LOGIN_MODE。
5. 如要通知開發者，加入 REPORT_MAIL 寄信綁定、REPORT_FROM 和秘密 REPORT_TO。每小時最多嘗試 12 封。通知只有回報編號，實際內容和圖片需登入 /console 查看。通知失敗不會刪除已儲存的回報。
6. 檢查 HTTPS 網站的 /health 是否回傳 Build 74，/auth/status 是否回傳預期模式，接著以測試信箱驗證首次註冊、登出與再次登入。管理頁使用獨立的管理權杖。請先對測試資料確認權限、容量、保留期限和移除流程。
7. 要讓 Mac 版使用完成驗收的服務，可在解壓後的 MacBuild 根目錄執行下方指令。請換成自己的 HTTPS 根網址。網址會在本機簽署前寫入 App，原始檔維持不變。

    PRISM_SERVICE_URL=https://your-service.example.invalid bash Build-Prism.command

## 登入、回報與相容性建議

- 使用者輸入信箱並驗證 8 位數驗證碼，通過後首次建立帳號，再次驗證會登入原帳號。驗證碼 10 分鐘有效，最多嘗試 5 次，重寄需等 60 秒。登入效期 30 天，可選擇以鑰匙圈記住。刪除帳號需於重新登入後 10 分鐘內進行。遊戲庫、存檔和分開送出的回報不會一併刪除。
- 請先檢查預覽，避免附上私人對話、密碼、驗證碼、完整日誌和帳號資訊。回報附圖需要另行勾選同意。匿名事件統計預設關閉。
- 雲端設定檔必須符合 App ID、Prism Build 與有效日期。prefer-vk32 和 prefer-gl32 僅適用於標記可玩的新版紀錄，經使用者套用後只影響通過本機檢查的候選順序。無遠端命令列、DLL 或路徑欄位。

## 本機驗收

在 Source 根目錄執行 node Cloud/test.mjs，使用支援 node:sqlite 的 Node 版本。測試使用記憶體資料庫及模擬寄信，故意模擬通知失敗時會輸出一次警告。以 python3 Cloud/bundle74.py 可重新產生單檔 Worker。在裝有 Wrangler 4 的 Mac 可另跑 python3 Cloud/local-test.py。舊版 bundle72.py 只供無登入的試用站回歸測試。
