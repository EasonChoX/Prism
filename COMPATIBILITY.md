# Prism 2.0 · Build 58 | Private release candidate

## 2.0 開源準備

純原始碼可編譯啟動器並執行測試。完整可玩 App 仍需要實測包中的資源。請在乾淨目錄執行 `bash build-local.sh "/完整路徑/Prism 1.6.1.app"`，亦支援 2.0。此工具只讀取雜湊符合的資源。勿上傳私人測試包。新版變更請見 CHANGELOG.md。遊戲驗收採用 matrix58.csv，先前結果不代表本版通過。


Wine 11.18 and DXMT 0.81 retained. One-button setup requests Rosetta through macOS when needed. Test first-use approval, denial, interrupted downloads, corrupted caches, existing installs and save exports on M1, M2 and M4. Test both languages. Keep backups private.

DYO, TrackMania Nations Forever, Island Saver and Backrooms spectator white screens remain open. Use matrix58.csv for new evidence. Require three cold launches, controls, audio, video, save/load and normal exit. A graphics probe alone never certifies gameplay. Ad hoc signing only. Public distribution is pending licensing, device tests and notarization.

## History

# Prism 1.5.5 · Build 55 | Private candidate

新增雙語介面與 32 位元專用探測。Wine 11.18、DXMT 0.81、Steam-140 保留。此版未更換 WoW64 核心。原三款仍待複測。MindLoop 於 1.5.4 回報可玩。matrix55.csv 保留歷史，不計為本版成績。每款三次冷啟動、15 分鐘實玩、畫面、輸入、音效、存檔和退出均需驗證。Backrooms 另測死亡、觀戰、重生及多人。
No gameplay certification. No notarization. Keep local logs private. The full test kit includes third-party runtime files and is not cleared for redistribution.

## Historical notes

# Prism 1.5.4 · Build 54 私人測試

基於 1.5.3 Build 53，延用 Wine 11.18 和 DXMT 0.81。既有可玩回報僅作回歸基準，Build 54 尚未實機驗收。請參閱 matrix54.csv。執行 bash package.sh 建置，核對 COMPONENTS.sha256 與 THIRD_PARTY.md。尚未完成公證與完整授權審查。

後室預設全螢幕。進階選單可選一次性曝光測試，可能被遊戲忽略。同一場景先記錄原設定，再比較曝光測試的死亡、觀戰及復活。不要在自動儲存期間強制結束。
相容性資料保留原始偏好備份 compatibilityBackup54。環境變更時，歷史成功標記待複驗。自動候選須本次 App 工作階段的替代 x64 CPU 與 D3D11 測試成功，有明確早期失敗且無視窗才可重試一次。畫素取樣僅檢查緩衝區。
本機日誌可能含個人資訊，請勿公開。無自動上傳。從 1.5.3 回退請保留原有遊戲庫，關閉 Steam 後使用先前 App。

## 歷史紀錄

# Compatibility
User-reported on the original Apple Silicon Mac, including a fresh macOS user running Prism 1.4.0; exact hardware/OS per individual game not independently verified:
| Game | Result | Notes |
|---|---|---|
| Escape the Backrooms | Playable | Prior tests; respawn white screen and multiplayer rollback unresolved |
| Gravitas | Playable | Prior tests, preserved launch profile |
| POOLS (demo or full version not confirmed) | Playable | User reported 1.4.0 |
| The Looker | Playable | User reported 1.4.0; placeholder title fixed in 1.4.1 |
| Island Saver | Crash | moneybox.exe Wine debugger; exact cause not verified |
| DYO | No window | Running process, high CPU; cause unverified |

1.4.1 has an experimental WineD3D alternate runtime and automatic selection/retry logic, not a proven fix for any failed title. DXVK and D3DMetal automatic switching are not implemented. M1 and macOS version coverage need independent verification. Rosetta 2 required. Compilation target is macOS 14+; actual runtime requirements may be stricter.

## Build 57

Play no longer creates temporary graphics test environments. In Game Settings run the x86 test for DYO or TrackMania (D3D9) or Island Saver (D3D11). Each renderer uses one temporary prefix. Cancel stops remaining checks. Only matching validated results are used during this Prism session. Island Saver may try Unity OpenGL on the next launch after a recorded default D3D11 creation failure with 0x80004005. No gameplay fixes certified.

一般啟動不再建立圖形測試環境。若遊戲未能開啟，請至遊戲設定選擇 x86 測試。手動測試仍可能顯示 Wine 視窗。這次只保留同一工作階段、相符遊戲環境的通過結果。Island Saver 的 OpenGL 候選仍待實玩驗證。後室死亡白屏仍待重現。請勿公開原始紀錄或帳號資料。
