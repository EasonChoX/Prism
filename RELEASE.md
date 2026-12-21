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

# Prism 1.5.3 — Build 53 私人測試版

使用 Build 52 原始碼。保留 Steam-140、識別碼、舊偏好與專用遊戲路線。舊版說明只供歷史對照。
本版自動模式保留已確認選擇，無明確依據時交給 Steam。多 EXE 遊戲限制直接啟動。新加入工作階段、錯誤指紋、顯示問題回報及 Wine 核心雜湊檢查。僅相符的 x64 圖形初始化失敗可安排一次替代測試。實際遊戲相容性仍未通過驗收。
進階相容性測試使用全新暫存 prefix。primary 為主引擎，default 與 gl 為替代環境。每組執行 cpu、9、11。若要重建探測器，指定 llvm-mingw 20260908 UCRT 的 MINGW_BIN 後執行 bash DiagnosticsLab/build-probes.sh，再核對 Environment.swift 雜湊。PRISM_LOCAL_AUDIT=1 bash test.sh 可唯讀檢查現有引擎與遊戲。不要上傳原始診斷檔。

# Prism 1.5.2 — Build 52

- 視窗取得焦點時自動限制滑鼠，不依賴 Wine 游標可見狀態；F8/Esc 暫停或恢復，失焦/離場解除。需實機驗證。
- 後室連線觀測只統計本次 Steam connection manager 中斷與登入事件，不能推定遊戲延遲、封包遺失或 FPS。
- 32/64 位元獨立 D3D11 探測器整合至遊戲進階設定，使用現有原版 WineD3D、全新臨時 prefix；不寫入原有 Wine/Steam 環境。
- 檢查 wow64cpu.dll 主、替代 runtime 與 prefix 的架構和內容一致性。WineHQ 60034 修補檔尚無法取得驗證，沒有聲稱 DYO/Island Saver 已修復。
- 1.5.1 白畫面診斷保留。仍為私人測試版，不符合公開發行門檻。

# Prism 1.5.1 — Build 51

後室觀戰白畫面：加入選用的獨立本機診斷，記錄 Wine 圖形、音效、媒體警告及例外；摘要只顯示固定分類計數。保留 1.5.0 的遊戲及圖形設定。不宣稱已修復白畫面，仍需實機重現與驗證。

# Prism 1.5.0 — Build 50

新增 Steam 安裝狀態位元旗標解析及全程遊戲庫同步、多個 PID 追蹤、已知錯誤指紋辨識、獨立 D3D11 32/64 位元測試程式。保留既有 Steam-140 環境、遊戲庫、已驗證設定與相容性功能。測試控制移入進階設定。發布門檻見 RELEASE-GATE-1.5.0.md。

## 先前版本紀錄
# Prism 1.4.5 — 私人測試版（Build 44）
- 升級保留 Steam-140、原本的 Wine 11.18 + DXMT 0.81 以及遊戲庫偏好設定，不需要重新下載已驗證的環境。
- 從 Steam ACF 安裝資訊更新既存的遊戲名稱；已知 App ID 有正確名稱備援，手動加入未知 ID 時可查詢 Steam 商店基本資料。
- 讀取 PE header 辨識 x86、x64、ARM64；以安裝資料特徵辨識 Unity、Unreal、GameMaker。無法辨識的標示未知，不臆測。
- 自動模式優先保留已確認可遊玩的設定；DXMT 為一般預設，GameMaker x86 / DYO 可嘗試 WineD3D。WineD3D 實驗使用獨立拷貝的同版本 Wine runtime 及驗證過的原版 D3D10/11/DXGI DLL，Steam 保持原有 runtime；共享同一 prefix，不保證 Steam 重新啟動的子程序一定使用替代 runtime。
- 一般 Steam 遊戲監測 Steam 程序事件、macOS 程序及視窗資訊；無視窗超時只警告，不強制結束；確認早期異常結束、未有已驗證設定且指定自動模式時，可切換後端重試一次。未知或不明確狀態不假定崩潰。
- 遊戲頁的測試結果可確認正常遊玩或失敗，記錄個別設定。摘要只存 App ID、引擎、架構、後端、狀態與時間，不含登入資料。舊版已知 Backrooms/Gravitas 特殊設定保持不變。
- 仍待真實遊戲與 M1 回歸驗證；WineD3D 可能占用額外磁碟。未整合 DXVK 或 D3DMetal 自動切換，未修正所有滑鼠、白屏及多人回溯問題。未公證，未公開發布。

## Build 42
- 新增 Apple Silicon / macOS 基準檢查、執行路徑及必要元件摘要、實際 Wine 版本程序檢查（有逾時）。
- 新增 PE 匯入表的圖形 API 線索、舊式 API 自動配對、Unreal Shipping 執行檔線索；動態載入和多執行檔仍可能未知。
- 診斷摘要包含選定遊戲的最近本機相容性事件，辨識部分 Wine 異常；不包含原始 Steam 登入紀錄。
- 更新驗收文件；遊戲與跨 Mac 實機驗證尚待完成。

## Build 43 — focused compatibility diagnostics
- Keep Wine 11.18, DXMT 0.81 and the existing Steam prefix; no global DLL replacement, no new DXVK install.
- Audit both PE architectures and WoW64 support files, and adjacent game/Unity DLLs. Static verification is not a functional WoW64 test.
- DYO first tries DXMT (unless previously confirmed settings take priority); then an experimental WineD3D no-Vulkan trial; then normal WineD3D. Island Saver (if detected as Unity) first tries Unity OpenGL, then WineD3D and DXMT. Unity OpenGL requires the game to include this renderer and may fail. Direct launch still requires logged-in Steam and can be redirected by Steam; no license bypass.
- New per-attempt private output files under PrivateGameLogs/<App ID>. Shared Steam child output may not reach these files. Report contains allowlisted evidence and repeated numeric crash signatures, not raw logs. Redacts common IDs, account paths, emails and token fields in copied reports; raw local logs may remain sensitive.
- A visible window does not establish working rendering; after 45 seconds prompt for explicit result. Mark failure, stop the game, and launch again to try next setting. Automatic retry still only runs once after eligible early exit; no auto termination for white screens. Verified profiles take precedence.
- Actual DYO and Island Saver fixes and alternate backend operation require gameplay testing. No new third-party backend redistribution.

## Build 44 — 2026-12-18 — 網路與實機驗證前的原始碼修正

證據：
- Build 43 Finder 與 source 壓縮包的 RuntimePatch 檔案逐一比對一致。六個 D3D10/11/DXGI DLL 都是 PE32+ x64；Bootstrap 只修補 x64。沒有自帶的 x86 DXVK，也沒有 DXVK 安裝或自動切換流程。
- wine(3).log 與 wine(4).log 的 SHA-256 完全相同；不可當作兩次新實驗。DYO Steam 初始化成功、MoltenVK 建立 Instance，不能證明 DYO 已渲染，也不能證明使用 DXVK。Island Saver 截圖確認 InitializeEngineGraphics failed；先前 WoW64 崩潰不等於已定位是哪個 DLL 故障。
- Build 43 的替代 Wine 複製與修補僅針對 x64，仍共用 Steam prefix/copy；實驗模式又漏掉 Steam Overlay 的 DLL 覆寫。Unity GL 是自動優先、DYO 自動停用 Vulkan，可能選擇遊戲不具備或需要的 API。

變更：
- 已知 x86 的 DYO / Island Saver 自動先走 WineD3D，使用主 runtime 原本 i386-windows DLL，而非複製 x64 修補元件的替代 runtime。x64 DYO 優先可測試直接 DXMT，再 WineD3D/Steam 預設。Unity OpenGL 及停用 Vulkan 只保留手動試驗。保留舊版已確認及手動指定的設定；僅重置兩款遊戲的未驗證舊自動失敗紀錄一次。
- 直接啟動前檢查 EXE 對應 Wine DLL 架構與 WoW64 元件，若不符提示，絕不覆寫 prefix。診斷新增 runtime 與 prefix DLL 內容差異線索。
- 明確配置 Wine loader、共用 wineserver、DLL 路徑、builtin 覆寫及 Overlay 停用，清除繼承的 DXVK/Vulkan 路徑設定。仍可能被 Steam 轉交其他程序，因此要求值不等於實際載入。
- 獨立日誌起始標記、預備失敗原因、增量監測、DLL 載入線索與 Unity 初始化錯誤；Steam 共用輸出不當成遊戲專屬證據。設定頁新增「最新遊戲紀錄」與「Steam 紀錄」。
- 不更動 Wine/DXMT binaries、Steam prefix、遊戲資料與已知遊戲特殊設定；不包含 DXVK 新元件，不承諾原始 Wine x86 本身可正常渲染。

驗證狀態：
- Linux GCC PointerTest 通過；Shell 語法、ZIP CRC、PE DLL 架構、原始碼/Build43 既有 runtime SHA-256 一致、Info.plist 版本與 bundle ID 檢查通過。
- 本次執行環境沒有 macOS SDK、Swift、Clang，不能編譯 Swift、建立 Pointer.exe 或簽署新版 App。新增 Swift 測試尚待在 Mac 執行，不是實測通過。兩款遊戲及其他遊戲回歸仍待實機驗收。

Mac 私人建置：解壓縮 Build 44 source ZIP，終端機切到該目錄，執行 `PRISM_PACKAGE_SUFFIX=-build44 bash package.sh`。需要 Xcode/命令列開發工具（swiftc、clang、xcrun、macOS SDK）及原有建置依賴。流程先跑兩組測試再建立並驗證 Finder ZIP；若任何一步失敗，停止，不使用 Build 43 當成新版。完成後先退出舊 Prism/Steam，再開啟新版 App，確認 CFBundleVersion 44。保留舊 App 與 Steam 環境。

## 1.4.5 Mac 打包
使用原始 Build 44 程式碼；保留 CFBundleVersion 44、路由版本與既有資料位置。僅調整版本顯示，以及測試中 macOS /var 與 /private/var 的同一檔案路徑比對。

## Build 45：32 位元圖形實驗
僅對 DYO 和 Island Saver 的未驗證自動設定改為優先嘗試 WineD3D OpenGL。透過遊戲程序環境指定 renderer=gl、停用 Vulkan DLL，另記錄 WineD3D 渲染器訊號。Island Saver 可嘗試 Unity OpenGL。保留手動與已驗證設定。實際遊玩未驗證。

## Build 57

Play no longer creates temporary graphics test environments. In Game Settings run the x86 test for DYO or TrackMania (D3D9) or Island Saver (D3D11). Each renderer uses one temporary prefix. Cancel stops remaining checks. Only matching validated results are used during this Prism session. Island Saver may try Unity OpenGL on the next launch after a recorded default D3D11 creation failure with 0x80004005. No gameplay fixes certified.

一般啟動不再建立圖形測試環境。若遊戲未能開啟，請至遊戲設定選擇 x86 測試。手動測試仍可能顯示 Wine 視窗。這次只保留同一工作階段、相符遊戲環境的通過結果。Island Saver 的 OpenGL 候選仍待實玩驗證。後室死亡白屏仍待重現。請勿公開原始紀錄或帳號資料。
