# 3.0 · Build 74

See matrix74.csv. Prior reports are player observations and never set a local verified renderer. Helltaker is reported playable. DYO previously reached the menu and failed with an unset k_right in the first level. No proof yet of a graphics remedy. Preserve older matrices as historical records only.

Check three cold starts, at least 15 minutes per game, save and reopen, focus and full-screen changes, controller, cursor, audio, voice and clean exit. Retest on M1, M2 and M4, both clean and upgraded setups. Keep the exact app hash and any results separate. Do not share raw logs or credentials.

## 智慧相容性引擎 · PCE 74

1. 先讀取 Steam 安裝資訊、PE 架構、圖形 API、引擎、啟動器和前置 DLL。遊戲版本、執行檔相對路徑與內容、晶片、macOS、執行環境、視窗設定和遊戲環境都納入辨識。條件改變時，舊紀錄留作歷史參考，手動偏好保留。
2. 可用的手動模式優先，接著採用本機已確認的模式。自動模式會排除失敗的候選模式。多重執行檔、保護機制或不明架構以 Steam 啟動為主。選到不適用的手動模式時，請切回自動。Steam 預設只代表啟動方式，實際使用哪個 DLL 要看遊戲日誌。未提供 32 位元 DXMT 或獨立 DXVK 套件。
3. DYO 和 TrackMania 使用 x86 D3D9 測試，Island Saver 使用 x86 D3D11。其他能辨識單一 D3D9 或 D3D11 的合適 x86 遊戲，可在「遊戲設定」的進階選項啟用本機圖形測試。預設先讓 Steam 啟動。受保護遊戲、需要額外啟動器的程式及 Direct3D 12 不套用這類直接啟動。Backrooms 和 Gravitas 沿用專用路徑。
4. WineD3D 的 Vulkan、OpenGL 模式會在暫存環境檢查 CPU、繪圖、像素讀回與畫面呈現。快取最長 24 小時。雲端建議須由玩家查詢並套用，只能排序本機通過的模式。Island Saver 另保留符合條件時的 Unity OpenGL 復原選項。特定 DLL 不符時保留原檔。
5. 未顯示視窗、45 秒內異常退出且有可歸屬的圖形初始化錯誤時，才考慮自動重試一次。須確認程序已結束、遊戲和環境未變、尚有合適候選。x64 的備用 WineD3D 需另通過 D3D11 測試。使用者停止、權限受限、保護警告、重複崩潰、腳本錯誤或僅有黑白畫面均不觸發自動重啟。試用其他手動後端符合上述早期圖形故障條件時，下次可回到原先確認的設定。
6. 在遊戲右鍵選單記錄本機測試結果，或在設定的本機相容性選單確認。確認成功才會記住有環境識別碼的上次模式。黑白畫面可在本機相容性設定標記。重測前可清除失敗紀錄。實際遊玩和本機確認的紀錄會與雲端建議分開。
7. Apple Silicon 效能預設會依晶片、記憶體及低耗電模式提供選項。只有支援的遊戲可套用。獨立遊戲環境需要另行安裝與登入 Steam。GOG／Epic 本機匯入仍走原本的本機執行路徑，不會冒用 Steam App ID。

Build 74 的實機驗收尚未完成。請分別測試 DYO 第一關控制、TrackMania 實際繪圖及退出、Island Saver 的裝置建立、後室死亡和觀戰畫面。若有問題，請透過設定送出已核對的回報。
