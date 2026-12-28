import Foundation

enum CompatibilityLab {
    static let graphicsDLLs=["d3d9.dll","d3d11.dll","dxgi.dll","wined3d.dll","vulkan-1.dll"]
    static func audit(runtime:URL,prefix:URL,game:GameInspection)->[String] {
        var problems=[String]()
        let f=FileManager.default
        func check(_ root:URL,_ names:[String],_ architecture:String,_ label:String) {
            for name in names {
                let url=root.appendingPathComponent(name)
                if !f.fileExists(atPath:url.path) {problems.append(label+" "+name+" 缺少")}
                else if !GameMetadata.architecture(url).hasPrefix(architecture) {problems.append(label+" "+name+" 架構不符")}
            }
        }
        let lib=runtime.appendingPathComponent("wine/lib/wine")
        check(lib.appendingPathComponent("i386-windows"),graphicsDLLs,"x86","Wine x86")
        check(lib.appendingPathComponent("x86_64-windows"),graphicsDLLs+["wow64.dll","wow64win.dll","wow64cpu.dll"],"x64","Wine x64")
        let windows=prefix.appendingPathComponent("drive_c/windows")
        if f.fileExists(atPath:windows.path) {
            check(windows.appendingPathComponent("system32"),graphicsDLLs,"x64","System32")
            check(windows.appendingPathComponent("syswow64"),graphicsDLLs,"x86","SysWOW64")
            for (arch,system) in [("i386-windows","syswow64"),("x86_64-windows","system32")] {
                for name in ["d3d9.dll","d3d11.dll","dxgi.dll","wined3d.dll"] {
                    let a=lib.appendingPathComponent(arch+"/"+name)
                    let b=windows.appendingPathComponent(system+"/"+name)
                    if f.isReadableFile(atPath:a.path),f.isReadableFile(atPath:b.path),!f.contentsEqual(atPath:a.path,andPath:b.path) {
                        problems.append(system+" "+name+" 與要求的 runtime 內容不同（可能影響載入；未修改）")
                    }
                }
            }
        }
        if let exe=game.exe,game.engine=="Unity" {
            let parent=exe.deletingLastPathComponent()
            if let dll=(try? f.contentsOfDirectory(at:parent,includingPropertiesForKeys:nil))?.first(where:{$0.lastPathComponent.lowercased()=="unityplayer.dll"}),GameMetadata.architecture(dll) != game.arch {problems.append("UnityPlayer.dll 與遊戲 EXE 架構不符")}
        }
        if game.apis.contains("Direct3D 9"),let exe=game.exe,PEGraphics.imports(exe).contains("d3dx9_30.dll") {
            let local=exe.deletingLastPathComponent().appendingPathComponent("d3dx9_30.dll")
            let shared=windows.appendingPathComponent(game.arch.hasPrefix("x86") ? "syswow64/d3dx9_30.dll":"system32/d3dx9_30.dll")
            if ![local,shared].contains(where:{GameMetadata.architecture($0)==game.arch}) {problems.append("缺少同架構 d3dx9_30.dll，請透過 Steam 檢查官方前置元件")}
        }
        if let exe=game.exe {
            for name in graphicsDLLs {
                let dll=exe.deletingLastPathComponent().appendingPathComponent(name)
                if f.fileExists(atPath:dll.path) {
                    let arch=GameMetadata.architecture(dll)
                    problems.append("遊戲本機 DLL "+name+" · "+arch+(arch==game.arch ? " · 可能影響覆寫":" · 與 EXE 不符"))
                }
            }
        }
        return problems.isEmpty ? ["必要 DLL 架構檢查通過；未證明 WoW64 實際運行成功"] : problems
    }
    static func args(_ mode:GraphicsBackend,engine:String)->[String] {
        guard engine=="Unity" else{return []}
        if mode == .unityGL {return ["-force-glcore","-screen-fullscreen","0"]}
        return []
    }
    static func overrides(_ mode:GraphicsBackend)->String {
        if mode == .dxmtDirect {return "d3d11,dxgi,d3d10core,winemetal=b;mscoree,mshtml,gameoverlayrenderer64,gameoverlayrenderer=d"}
        let base="d3d8,d3d9,d3d10core,d3d11,dxgi,wined3d=b;winemetal,mscoree,mshtml,gameoverlayrenderer64,gameoverlayrenderer=d"
        return mode == .noVulkan || mode == .unityGL ? base+";vulkan-1,winevulkan=d":base
    }

    // The bootstrap patches x64 only. Keep x86 on the primary runtime, which
    // retains the original i386 Wine DLLs, and do not mix two Wine loaders.
    static func usesPrimary(_ mode:GraphicsBackend,arch:String)->Bool {
        mode == .dxmtDirect || arch.hasPrefix("x86")
    }
    static func configure(_ env:inout [String:String],wine:String,id:String,mode:GraphicsBackend) {
        PatchedRuntime.configure(&env,wine:wine)
        let root=URL(fileURLWithPath:wine).deletingLastPathComponent().deletingLastPathComponent()
        // Both runtime variants have the same wineserver build. Keep the shared
        // Steam server, but make the selected Wine module search root explicit.
        env["WINESERVER"]=Bootstrap.runtime.appendingPathComponent("wine/bin/wineserver").path
        env["WINEDLLPATH"]=root.appendingPathComponent("lib/wine").path
        env["SteamAppId"]=id;env["SteamGameId"]=id;env["SteamNoOverlayUI"]="1"
        env["WINEDLLOVERRIDES"]=overrides(mode)
        env["WINEDEBUG"]="-all,err+all,warn+d3d11,warn+dxgi,warn+wined3d,+loaddll"
        env.removeValue(forKey:"WINE_D3D_CONFIG")
        if mode == .vk32 {env["WINE_D3D_CONFIG"]="renderer=vulkan"}
        if mode == .noVulkan || mode == .unityGL {
            // Explicit per-program override; never mutate shared Steam registry.
            env["WINE_D3D_CONFIG"]="renderer=gl"
        }
        for key in ["DXVK_CONFIG_FILE","DXVK_CONFIG","DXVK_HUD","DXVK_LOG_PATH","VK_ICD_FILENAMES","VK_DRIVER_FILES","VK_LAYER_PATH","VK_INSTANCE_LAYERS","WINEARCH"] {env.removeValue(forKey:key)}
    }
    static func preflight(runtime:URL,prefix:URL,game:GameInspection,mode:GraphicsBackend) throws {
        guard game.arch.hasPrefix("x86") || game.arch.hasPrefix("x64") else {throw SetupProblem("無法驗證遊戲 EXE 架構；請使用 Steam 預設啟動。")}
        let x86=game.arch.hasPrefix("x86")
        guard !x86 || mode != .dxmtDirect else {throw SetupProblem("Prism 未提供 32 位元 DXMT，請使用 WineD3D。")}
        let arch=x86 ? "x86":"x64"
        let lib=runtime.appendingPathComponent("wine/lib/wine/"+(x86 ? "i386-windows":"x86_64-windows"))
        let system=prefix.appendingPathComponent("drive_c/windows/"+(x86 ? "syswow64":"system32"))
        var names=mode == .unityGL ? ["opengl32.dll"] : mode == .dxmtDirect ? ["d3d11.dll","dxgi.dll","winemetal.dll"] : ["d3d11.dll","dxgi.dll","wined3d.dll"]
        if mode == .vk32 && !x86 {throw SetupProblem("Vulkan x86 only")}
        if game.apis.contains("Direct3D 9") || game.exe?.lastPathComponent.lowercased()=="dyo.exe" {names.append("d3d9.dll")}
        if mode == .vk32 {names+=["winevulkan.dll","vulkan-1.dll"]}
        for name in names {
            guard GameMetadata.architecture(lib.appendingPathComponent(name)).hasPrefix(arch) else {throw SetupProblem("Wine 圖形 DLL 缺少或架構錯誤 · "+arch+" · "+name)}
            let target=system.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath:target.path),!FileManager.default.contentsEqual(atPath:target.path,andPath:lib.appendingPathComponent(name).path) {
                let primary=Bootstrap.runtime.appendingPathComponent("wine/lib/wine/x86_64-windows/"+name)
                guard !x86,runtime==AlternativeRuntime.root,AlternativeRuntime.hashes[name] != nil,FileManager.default.contentsEqual(atPath:target.path,andPath:primary.path) else{throw SetupProblem("Prefix DLL 內容不同，已保留原檔 · "+name)}
            }
            if FileManager.default.fileExists(atPath:target.path),!GameMetadata.architecture(target).hasPrefix(arch) {throw SetupProblem("Prefix 圖形 DLL 架構錯誤 · "+name+"；未覆寫任何檔案")}
        }
        if x86 {
            let native=runtime.appendingPathComponent("wine/lib/wine/x86_64-windows")
            for name in ["wow64.dll","wow64win.dll","wow64cpu.dll"] where !GameMetadata.architecture(native.appendingPathComponent(name)).hasPrefix("x64") {throw SetupProblem("WoW64 元件缺少或架構錯誤 · "+name)}
        }
    }
    static func latestLog(id:String,root:URL=Space70.dataRoot)->URL? {
        guard UInt32(id) != nil else{return nil}
        let dir=root.appendingPathComponent("PrivateGameLogs/"+id)
        return ((try? FileManager.default.contentsOfDirectory(at:dir,includingPropertiesForKeys:[.creationDateKey],options:[.skipsHiddenFiles])) ?? [])
            .filter{$0.pathExtension=="log"}
            .max{a,b in
                let dateA=(try? a.resourceValues(forKeys:[.creationDateKey]).creationDate) ?? .distantPast
                let dateB=(try? b.resourceValues(forKeys:[.creationDateKey]).creationDate) ?? .distantPast
                return dateA<dateB
            }
    }
    // Never export arbitrary raw log messages: extract fixed labels and numeric fault addresses.
    static func signatures(_ text:String)->[String] {
        let re=try! NSRegularExpression(pattern:"(?i)unhandled (?:exception: )?page fault on (read|write|execute) access to (?:0x)?([0-9a-f]{1,16})(?: at address | in wow64 32-bit code [(])(?:0x)?([0-9a-f]{1,16})")
        return re.matches(in:text,range:NSRange(text.startIndex...,in:text)).compactMap{m in
            guard let a=Range(m.range(at:1),in:text),let b=Range(m.range(at:2),in:text),let c=Range(m.range(at:3),in:text) else{return nil}
            return "\(text[a].lowercased()) \(text[b].uppercased()) @ \(text[c].uppercased())"
        }
    }
    static func knownFailure(_ text:String)->String? {
        let l=text.lowercased().replacingOccurrences(of:"unhandled exception: page fault",with:"unhandled page fault")
        if l.contains("unhandled page fault on read access to 00002dc1") || l.contains("unhandled page fault on read access to 0x00002dc1") {
            return "WoW64 · 0x2DC1 · 存取錯誤，根因待確認"
        }
        if l.contains("d3d9") && (l.contains("failed to create device") || l.contains("createdevice failed") || l.contains("d3derr_notavailable")) {return "D3D9 裝置初始化失敗"}
        if l.contains("d3d11") && l.contains("80004005") && (l.contains("failed to create") || l.contains("failed to initialize device")) {return "D3D11 · 0x80004005 · 裝置初始化失敗"}
        if l.contains("failed to create a device") || l.contains("failed to initialize device") || l.contains("d3d11: failed to create device and context") || l.contains("initializeenginegraphics failed") || l.contains("failed to initialize graphics") {
            return l.contains("d3d11") ? "D3D11 裝置初始化失敗":"圖形裝置初始化失敗，API 未確認"
        }
        return nil
    }
    static func evidence(_ text:String)->[String] {
        let l=text.lowercased()
        var result=[String]()
        for line in l.split(whereSeparator:{$0.isNewline}) where line.contains("failed") || line.contains("hresult") {
            if let r=line.range(of:#"(?<![a-f0-9])(?:0x)?[89a-f][0-9a-f]{7}\b"#,options:.regularExpression) {
                let item="HRESULT 線索 · 0x"+line[r].suffix(8).uppercased()
                if !result.contains(item){result.append(item)}
            }
        }
        if l.contains("in unityplayer"),l.contains("page fault on read access to 0x00000000") {result.append("UnityPlayer · null read")}
        if l.contains("in wined3d"),l.contains("in d3d9"),l.contains("page fault") {result.append("D3D9 · WineD3D · page fault")}
        if l.contains("dxvk: v") || l.contains("dxvk version") {result.append("DXVK 版本訊號")}
        if l.contains("using the opengl renderer") {result.append("WineD3D OpenGL renderer confirmed")}
        if l.contains("using the vulkan renderer") {result.append("WineD3D Vulkan renderer confirmed")}
        if l.contains("dxmt:") || l.contains("dxmt version") {result.append("DXMT 訊號")}
        for line in l.split(whereSeparator:{$0.isNewline}) where line.contains("loaddll") && line.contains("loaded") {
            let architecture = line.contains("syswow64") ? "x86" : line.contains("system32") ? "System32" : "其他路徑"
            for dll in graphicsDLLs+["winemetal.dll","gameoverlayrenderer.dll","gameoverlayrenderer64.dll"] where line.contains(dll) {
                let kind=line.contains("builtin") ? "builtin" : line.contains("native") ? "native" : "未知"
                let signal="DLL 載入 · "+architecture+" · "+dll+" · "+kind
                if !result.contains(signal) {result.append(signal)}
            }
        }
        if l.contains("created vkinstance") {result.append("Vulkan Instance 已建立（非渲染成功證明）")}
        if l.contains("moltenvk version") {result.append("MoltenVK 初始化訊號")}
        if l.contains("loadsteamlib and _steaminit both ok") || (l.contains("steam_api") && l.contains("success")) {result.append("Steam API 成功線索")}
        if let crash=GameMonitor.crashEvidence(text) {result.append(crash)}
        if let known=knownFailure(text) {result.append(known)}
        return result
    }
    static func privateLog(id:String,root:URL=Space70.dataRoot)->URL? {
        guard UInt32(id) != nil else{return nil}
        let f=FileManager.default
        let dir=root.appendingPathComponent("PrivateGameLogs/"+id,isDirectory:true)
        do {
            try f.createDirectory(at:dir,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
            let url=dir.appendingPathComponent(UUID().uuidString+".log")
            guard f.createFile(atPath:url.path,contents:nil,attributes:[.posixPermissions:0o600]) else{return nil}
            return url
        } catch{return nil}
    }
    // A conservative export helper for reports that already contain formatted fields.
    // Raw logs are never appended to the exported summary.
    static func redact(_ text:String)->String {
        let patterns=[#"(?i)\b(?:authorization|cookie|set-cookie|password|passcode|access_token|refresh_token|auth_token|sessionid|steamloginsecure|apikey|api_key)\s*["']?\s*[:=][^\r\n]*"#,#"(?i)\bBearer\s+\S+"#,#"(?i)[a-z]:[\\/]users[\\/][^\\/\r\n]+"#,#"(?i)/users/[^/\r\n]+"#,#"(?<![\d.])(?:\d{1,3}\.){3}\d{1,3}(?![\d.])"#,"(?i)\\bSTEAM_[0-5]:[01]:[0-9]+\\b","(?i)\\[U:1:[0-9]+\\]","\\b7656119[0-9]{10}\\b","(?i)/Users/[^/\\s]+","(?i)[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}","(?i)\\b(?:access_token|refresh_token|password|auth_token)\\s*[:=]\\s*[^\\s,;]+"]
        return patterns.reduce(text){s,p in s.replacingOccurrences(of:p,with:"[已遮蔽]",options:.regularExpression)}
    }
}

// Opt-in, per-launch diagnostics only; no graphics/audio overrides are changed.
// Never export raw logs or infer that warnings alone identify a root cause.
enum BackroomsSpectatorDiagnostics {
    static let channels="-all,err+all,warn+xaudio2,warn+dsound,warn+mfplat,warn+mf,warn+quartz,warn+winegstreamer,warn+dxgi,warn+d3d11,warn+wined3d,+timestamp,+pid,+tid"
    static func summary(_ text:String)->String {
        let lines=text.lowercased().split(whereSeparator:{$0.isNewline})
        let groups:[(String,[String])]=[
            ("圖形", [":dxgi:",":d3d11:",":wined3d:","device removed","device hung"]),
            ("音效", [":xaudio2:",":dsound:"]),
            ("媒體", [":mfplat:",":mf:",":quartz:",":winegstreamer:"]),
            ("例外", ["unhandled exception","unhandled page fault","lowlevelfatalerror"])
        ]
        var result=groups.map { label,patterns in
            let matches=lines.filter { line in
                patterns.contains { line.contains($0) } && (line.contains("warn:") || line.contains("err:") || label=="例外" || line.contains("device removed") || line.contains("device hung"))
            }
            return label+" · "+String(matches.count)+" 筆訊號"
        }
        let demux=lines.filter{$0.contains(":mfplat:") && $0.contains("unsupported demuxer") && $0.contains("0xc000007a")}.count
        let source=lines.filter{$0.contains(":mfplat:") && $0.contains("0x8007000e") && ($0.contains("media source") || $0.contains("mfmediasource"))}.count
        if demux+source>0 {result.append("MF · demux 0xC000007A × "+String(demux)+" · source 0x8007000E × "+String(source))}
        result.append("僅統計最近日誌尾端；無訊號不代表沒有錯誤，警告也不等於白畫面原因。")
        return result.joined(separator:"\n")
    }
}

// Connection-manager events are not game-server latency or packet-loss data.
// Never include raw Steam log lines, addresses, account IDs or credentials.
enum SteamConnectionEvidence {
    static func summary(_ input:String)->String {
        let lines=input.split(whereSeparator:{$0.isNewline})
        let disconnected=lines.filter{$0.contains("ConnectionDisconnected(") && !$0.contains("ConnectionDisconnected()")}.count
        let logons=lines.filter{$0.contains("RecvMsgClientLogOnResponse() : processing complete")}.count
        return "Steam 連線中斷訊號 \(disconnected) 次，登入完成 \(logons) 次（僅本次日誌最近區段；不是遊戲 Ping 或封包遺失率）"
    }
}
