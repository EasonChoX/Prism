import Foundation
import Darwin

enum EnvironmentCheck {
    static func appleSilicon()->Bool {
        #if arch(arm64)
        return true
        #else
        var value:Int32=0;var size=MemoryLayout<Int32>.size
        return sysctlbyname("hw.optional.arm64",&value,&size,nil,0)==0 && value==1
        #endif
    }
    static func compatible(_ version:OperatingSystemVersion)->Bool {version.majorVersion>=14}
    static func platform() throws {
        guard appleSilicon() else {throw SetupProblem("Prism 目前只支援 Apple Silicon Mac。")}
        guard compatible(ProcessInfo.processInfo.operatingSystemVersion) else {throw SetupProblem("Prism 需要 macOS 14 或更新版本；個別遊戲可能有額外需求。")}
    }
    // Check the actual executable without modifying an existing prefix.
    static func probe(_ wine:String) async throws {
        try platform()
        guard FileManager.default.isExecutableFile(atPath:wine) else{throw SetupProblem("找不到可執行的 Wine。")}
        let p=Process();p.executableURL=URL(fileURLWithPath:wine);p.arguments=["--version"]
        var env=ProcessInfo.processInfo.environment
        for key in ["WINEPREFIX","WINELOADER","WINESERVER","WINEDLLPATH","WINEPATH","DYLD_LIBRARY_PATH","DYLD_INSERT_LIBRARIES","CX_APPLEGPTK_LIBD3DSHARED_PATH"] {env.removeValue(forKey:key)}
        p.environment=env;p.standardOutput=FileHandle.nullDevice;p.standardError=FileHandle.nullDevice
        do {try p.run()} catch {throw SetupProblem("Wine 無法執行，請確認 Rosetta 2 已由 macOS 安裝。")}
        do {
            for _ in 0..<40 {
                if !p.isRunning {break}
                try await Task.sleep(nanoseconds:250_000_000)
            }
        } catch {if p.isRunning {p.terminate()};throw error}
        if p.isRunning {p.terminate();throw SetupProblem("Wine 版本檢查逾時；未更動現有遊戲環境。")}
        guard p.terminationStatus==0 else{throw SetupProblem("Wine 版本檢查失敗（代碼 \(p.terminationStatus)）。請確認 Rosetta 2 與執行環境。")}
    }
    static func summary(runtime:URL,prefix:URL,wine:String,legacy:Bool)->String {
        let f=FileManager.default
        let steam=prefix.appendingPathComponent("drive_c/Program Files (x86)/Steam/steam.exe")
        let roots=legacy ? [] : ["wine/bin/wineserver","wine/lib/wine/x86_64-unix/winemetal.so","wine/lib/wine/x86_64-windows/winemetal.dll","wine/lib/wine/x86_64-windows/d3d11.dll","wine/lib/wine/x86_64-windows/dxgi.dll"]
        let missing=roots.filter{!f.isReadableFile(atPath:runtime.appendingPathComponent($0).path)}
        let version=ProcessInfo.processInfo.operatingSystemVersion
        let free=(try? runtime.deletingLastPathComponent().resourceValues(forKeys:[.volumeAvailableCapacityKey]).volumeAvailableCapacity).map{String(format:"%.1f GB",Double($0)/1e9)} ?? "未知"
        let hardware:String=appleSilicon() ? "Apple Silicon":"非 Apple Silicon／未知"
        let component:String=legacy ? "既有環境" : (missing.isEmpty ? "必要檔案存在":missing.joined(separator:", "))
        let rows:[String] = [
            "硬體 · "+hardware,
            "macOS 基準 · "+(compatible(version) ? "符合最低版本（實機相容性待驗證）":"不符合"),
            "Wine 路徑 · "+(f.isExecutableFile(atPath:wine) ? "可執行檔存在":"不存在或無權限"),
            "相容元件 · "+component,
            "Steam 路徑 · "+(f.isReadableFile(atPath:steam.path) ? "已安裝":"未安裝"),
            "Wine prefix · "+(f.isReadableFile(atPath:prefix.appendingPathComponent("system.reg").path) ? "已初始化":"尚未初始化"),
            "可用空間 · "+free
        ]
        return rows.joined(separator:"\n")
    }
}

// Explicit lab, never switch or overwrite the production Wine or Steam prefix.
enum ArchitectureProbe {
    static func audit(primary:URL,alternative:URL,prefix:URL)->String {
        let relative="wine/lib/wine/x86_64-windows/wow64cpu.dll"
        let base=primary.appendingPathComponent(relative)
        let other=alternative.appendingPathComponent(relative)
        let installed=prefix.appendingPathComponent("drive_c/windows/system32/wow64cpu.dll")
        let f=FileManager.default
        guard GameMetadata.architecture(base).hasPrefix("x64") else{return "主 runtime 元件缺少或架構錯誤"}
        func compare(_ file:URL)->String {
            guard f.isReadableFile(atPath:file.path) else{return "未安裝"}
            guard GameMetadata.architecture(file).hasPrefix("x64") else{return "架構錯誤"}
            return f.contentsEqual(atPath:base.path,andPath:file.path) ? "與主 runtime 相同":"與主 runtime 不同"
        }
        return "替代 runtime · "+compare(other)+"；System32 · "+compare(installed)+"；尚未驗證 Rosetta 修補"
    }
    static func summarize(_ text:String)->String {
        var rows=[String](),arch=""
        let pattern="^D3D11CreateDevice HRESULT=0x[0-9a-fA-F]{8} feature=0x[0-9a-fA-F]+ device=[01] context=[01]$"
        for line in text.split(whereSeparator:{$0.isNewline}).map(String.init) {
            if line.range(of:"^=== (primary|default|gl|gl32|vk32) (i686|x86_64) (cpu|9|11) ===$",options:.regularExpression) != nil {arch=line;rows.append(line)}
            else if !arch.isEmpty && line.range(of:"^(pixel=[0-9a-f]{6,8} frame=[012]|stage=[a-z0-9]+ HRESULT=0x[0-9a-fA-F]{8}|feature=0x[0-9a-f]+|arch=(32|64)|timeout)$",options:.regularExpression) != nil {rows.append(line)}
            else if line=="=== gl i686 ===" {arch="32 位元";rows.append(arch)}
            else if line=="=== gl x86_64 ===" {arch="64 位元";rows.append(arch)}
            else if !arch.isEmpty && line.range(of:pattern,options:.regularExpression) != nil {rows.append(line)}
            else if !arch.isEmpty && line.range(of:"^exit=[0-9]{1,3}$",options:.regularExpression) != nil {rows.append(line)}
            else if !arch.isEmpty && line.contains("wineserver: bind: Operation not permitted") {rows.append("未測 · Wine 服務權限受限")}
            else if !arch.isEmpty && line=="timeout" {rows.append("timeout")}
            else if !arch.isEmpty && line.contains("Unhandled page fault") {if rows.last != "Wine 未處理例外"{rows.append("Wine 未處理例外")}}
        }
        return (rows.isEmpty ? "未取得探測結果":rows.joined(separator:"\n"))+"\n圖形測試包含像素讀回與尺寸變更，exit=5 代表色值不符，不代表遊戲可正常遊玩。"
    }
    static func run(target:String?=nil,retry64:Bool=false) throws -> String {
        guard !Profile.legacy else{throw SetupProblem("請使用新版 Wine 環境執行此測試")}
        guard let resource=Bundle.main.resourceURL?.appendingPathComponent("DiagnosticsLab") else{throw SetupProblem("找不到測試元件")}
        let available=target==nil && AlternativeRuntime.ready()
        if retry64 && !available {throw SetupProblem("備用環境尚未就緒")}
        let hashes=[
            "run-probes.sh":"598f35d47e8d31979cc4be84fd03945db63eec1838ccf6219457817e54ddf3a4",
            "cpu-i686.exe":"2b50f0ca73f934ecf1d8affcd4815814b3441fcedef27529dd515719f24e03e7",
            "cpu-x86_64.exe":"55b5befdc390ac09496a0cf3c7944ab66d74ef2e44bb6a61f617b3f529ce6fa7",
            "d3d11-i686.exe":"a9ebbe800bd2acccc8c4a87252515ee59a302445e22c7a12f79dd92a67eece9e",
            "d3d11-x86_64.exe":"a9575e74cd978bf733cde9fbad0799fa34219e985a70ae175629595342a651fc",
        ]
        for (name,hash) in hashes {try Bootstrap.verify(resource.appendingPathComponent(name),hash)}
        let log=FileManager.default.temporaryDirectory.appendingPathComponent("prism-architecture-"+UUID().uuidString+".log")
        guard FileManager.default.createFile(atPath:log.path,contents:nil,attributes:[.posixPermissions:0o600]) else {throw SetupProblem("無法建立獨立測試紀錄")}
        defer{try? FileManager.default.removeItem(at:log)}
        let handle=try FileHandle(forWritingTo:log);defer{try? handle.close()}
        try Bootstrap.checkCore(Bootstrap.runtime)
        var results=[String]()
        let modes=retry64 ? ["default"]:(target==nil ? ["primary","default","gl"]:["vk32","gl32"])
        for mode in modes {
        if target==nil && mode != "primary" && !available {results.append(mode+" 未測 · 替代環境未安裝");continue}
        let p=Process();p.executableURL=URL(fileURLWithPath:"/bin/bash")
        p.arguments=[resource.appendingPathComponent("run-probes.sh").path,(target != nil || mode=="primary") ? MetalRuntime.wine : AlternativeRuntime.wine,mode,retry64 ? "retry64":(target ?? "")]
        p.standardOutput=handle;p.standardError=handle
        try Task.checkCancellation()
        try p.run()
        while p.isRunning {
            if Task.isCancelled {p.terminate();p.waitUntilExit();throw CancellationError()}
            Thread.sleep(forTimeInterval:0.2)
        }
        p.waitUntilExit()
        guard p.terminationStatus==0 else {throw SetupProblem("Probe "+mode+" exit "+String(p.terminationStatus))}
        // Subprocess results come from the probe transcript. The shell can succeed after a failed probe.
        }
        let output=String(decoding:try Data(contentsOf:log),as:UTF8.self)
        if target != nil {return output}
        if output.contains("wineserver: bind: Operation not permitted") {
            results.insert("部分測試受系統權限限制，無法確認圖形支援。",at:0)
        }
        return (results+[summarize(output)]).joined(separator:"\n")
    }
}
