import Foundation
import CoreGraphics
import Darwin

// Independent of the selected row. Never use a different game's process as a fallback.
enum Action71:Equatable {
    case play, install, downloads, cancel, stopping, stop, waiting
    static func resolve(_ key:String,preparing:String?,launching:String?,running:Set<String>,stopping:String?,ready:Bool,downloading:Bool)->Self {
        if key==stopping{return .stopping}
        if running.contains(key){return .stop}
        if key==preparing{return .cancel}
        if key==launching{return .waiting}
        return ready ? .play:downloading ? .downloads:.install
    }
    var icon:String {
        switch self {case .play:return "play.fill";case .stop:return "stop.fill";case .cancel:return "xmark";case .install:return "arrow.down.circle.fill";case .downloads:return "arrow.down.to.line";default:return "clock"}
    }
    func label(_ en:Bool)->String {
        switch self {
        case .play:return en ? "Play":"開始遊戲"
        case .install:return en ? "Install":"安裝遊戲"
        case .downloads:return en ? "View Downloads":"查看下載"
        case .cancel:return en ? "Cancel Launch":"取消啟動"
        case .stop:return en ? "Stop Game":"結束遊戲"
        case .waiting:return en ? "Checking Launch…":"確認啟動中…"
        case .stopping:return en ? "Stopping…":"正在結束…"
        }
    }
}

struct Processes71 {
    var paths=Set<String>()
    init(_ lines:String,uid:UInt32) {
        for line in lines.split(whereSeparator:{$0.isNewline}) {
            let fields=line.split(maxSplits:3,whereSeparator:{$0.isWhitespace})
            guard fields.count==4,UInt32(fields[2])==uid,let pid=Int32(fields[0]),pid>1 else{continue}
            let path=fields[3].lowercased().replacingOccurrences(of:"\\",with:"/").trimmingCharacters(in:.whitespaces)
            if path.hasSuffix(".exe") && !path.contains("/../"){paths.insert(path)}
        }
    }
    var steam:Bool {paths.contains(where:{$0.hasSuffix("/steam/steam.exe") || $0=="steam.exe"})}
    func matches(_ dir:String)->Bool {
        let prefix="/steamapps/common/"+dir.lowercased()+"/"
        guard !dir.isEmpty, !dir.contains("/"), !dir.contains("\\") else{return false}
        return paths.contains{p in
            guard p.contains(prefix), let last=p.split(separator:"/").last else{return false}
            return Control71.allowed(String(last))
        }
    }
    static func stale(seen:Bool,missing:Int,readable:Bool,folderLive:Bool,duration:Double)->Bool {
        seen && readable && missing>=5 && duration>10 && !folderLive
    }
    static func read()->Processes71? {
        guard let text=GameMonitor.processList71() else{return nil}
        return Processes71(text,uid:getuid())
    }
}

struct WindowAudit71 {
    struct Group:Hashable {let owner:String;let pid:Int32;let width:Int;let height:Int}
    static func groups(_ windows:[[String:Any]])->[Group:Int] {
        var result=[Group:Int]()
        for w in windows {
            guard let pid=w[kCGWindowOwnerPID as String] as? Int32,pid>0,
                  let bounds=w[kCGWindowBounds as String] as? [String:Any],
                  let width=bounds["Width"] as? Double,let height=bounds["Height"] as? Double,
                  (64...32768).contains(width),(24...32768).contains(height),
                  let layer=w[kCGWindowLayer as String] as? Int,layer==0 || pid==getpid() else{continue}
            let owner=String((w[kCGWindowOwnerName as String] as? String ?? "—").prefix(70))
            result[Group(owner:owner,pid:pid,width:Int(width),height:Int(height)),default:0]+=1
        }
        return result
    }
    static func summary(_ en:Bool)->String {
        guard let rows=CGWindowListCopyWindowInfo([.optionAll,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] else{
            return en ? "Window information unavailable. No processes changed.":"系統未提供視窗資訊。未變更任何程序。"
        }
        let list=groups(rows).filter{$0.value>1 || $0.key.pid==getpid()}.sorted{$0.value>$1.value}
        if list.isEmpty{return en ? "No repeated windows detected.":"目前沒有偵測到重複視窗。"}
        return list.prefix(30).map{g,count in
            "\(g.owner)   ·   PID \(g.pid)   ·   \(g.width) × \(g.height)   ·   × \(count)"
        }.joined(separator:"\n")
    }
}

enum Control71 {
    static func allowed(_ name:String)->Bool {
        let n=name.lowercased()
        guard n.hasSuffix(".exe"),n.count>4,!n.contains("/"),!n.contains("\\"),!n.contains(":") else{return false}
        return !["steam.exe","steamservice.exe","steamwebhelper.exe","steamerrorreporter.exe","steamerrorreporter64.exe","gameoverlayui.exe","taskkill.exe","services.exe","winedevice.exe","wineboot.exe","explorer.exe","rundll32.exe","conhost.exe","cmd.exe","start.exe","tasklist.exe","control71.exe","pointer.exe","csrss.exe","svchost.exe","winemenubuilder.exe","rpcss.exe","plugplay.exe","unitycrashhandler64.exe","unitycrashhandler32.exe","crashreportclient.exe","createdump.exe","winedbg.exe"].contains(n)
    }
    static func targets(_ game:Game,host:Game)->[URL] {
        if let path=game.path {
            let url=URL(fileURLWithPath:path).resolvingSymlinksInPath()
            guard allowed(url.lastPathComponent),fm.isReadableFile(atPath:url.path) else{return []}
            return [url]
        }
        let key=game.key69
        guard let root=GameMetadata.install(host.client,key) else{return []}
        var urls=[URL]()
        if key=="1943950" {
            for dir in ["EscapeTheBackrooms","Backrooms"] {
                urls.append(root.appendingPathComponent(dir+"/Binaries/Win64/Backrooms-Win64-Shipping.exe"))
            }
        }
        if key=="1067310" {urls.append(root.appendingPathComponent("SkyArk/Binaries/Win64/Drop-Win64-Shipping.exe"))}
        if let url=GameMetadata.inspect(host.client,key).exe {urls.append(url)}
        var seen=Set<String>()
        return urls.map{$0.resolvingSymlinksInPath()}.filter{url in
            allowed(url.lastPathComponent) && url.path.hasPrefix(root.path+"/") &&
            fm.isReadableFile(atPath:url.path) && seen.insert(url.path).inserted
        }
    }
    struct Confirm:Identifiable {
        let id=UUID()
        let game:Game
        let path:URL
        let token:String
        let deadline:Double
        let noWindow:Bool
    }
    enum Result {case exited,missing,needsConfirmation(Confirm)}
    static func run(_ game:Game,host:Game,wine:String,force:Confirm?=nil) async throws ->Result {
        let folder=game.path==nil ? host.metalPrefix:game.prefix
        guard let tool=Bundle.main.url(forResource:"Control71",withExtension:"exe"),
              fm.fileExists(atPath:folder.appendingPathComponent("system.reg").path)
        else{throw SetupProblem("Missing game environment / 無法讀取遊戲環境")}
        let urls=targets(game,host:host)
        if let force {
            guard force.game.id==game.id,urls.contains(force.path),force.deadline>ProcessInfo.processInfo.systemUptime else{throw SetupProblem("Request expired / 結束要求已逾期")}
        }
        for url in force.map({[$0.path]}) ?? urls {
            try Task.checkCancellation()
            let p=Process(),pipe=Pipe()
            p.executableURL=URL(fileURLWithPath:wine)
            p.arguments=[tool.path]
            p.standardOutput=pipe;p.standardError=FileHandle.nullDevice
            var env=ProcessInfo.processInfo.environment
            env["WINEPREFIX"]=folder.path
            env["WINEDEBUG"]="-all"
            env["WINE_SIMULATE_WRITECOPY"]="1"
            if Profile.legacy {env["CX_APPLEGPTK_LIBD3DSHARED_PATH"]=MetalRuntime.shared}
            else{PatchedRuntime.configure(&env,wine:wine)}
            env["PRISM_GAME71"]="Z:"+url.path.replacingOccurrences(of:"/",with:"\\")
            env["PRISM_STOP71"]=force?.token
            p.environment=env
            try p.run()
            defer{if p.isRunning{p.terminate()};try? pipe.fileHandleForReading.close()}
            for _ in 0..<80 {
                if !p.isRunning{break}
                try await Task.sleep(nanoseconds:200_000_000)
            }
            guard !p.isRunning,p.terminationReason == .exit else{throw SetupProblem("Game control timed out / 結束要求逾時")}
            switch p.terminationStatus {
            case 0:return .exited
            case 14:continue
            case 20,21:
                let fd=pipe.fileHandleForReading.fileDescriptor
                let flags=fcntl(fd,F_GETFL)
                guard force==nil,flags>=0,fcntl(fd,F_SETFL,flags|O_NONBLOCK)==0, let data=try pipe.fileHandleForReading.read(upToCount:24),data.count==24,
                    let token=String(data:data,encoding:.ascii),token.allSatisfy({$0.isHexDigit}) else{throw SetupProblem("Cannot verify session / 無法核對遊戲程序")}
                return .needsConfirmation(Confirm(game:game,path:url,token:token,deadline:ProcessInfo.processInfo.systemUptime+90,noWindow:p.terminationStatus==21))
            case 13:throw SetupProblem("Multiple matching processes. Exit in game. / 偵測到多個同一遊戲程序，請從遊戲內退出。")
            case 16:throw SetupProblem("Process changed. No action taken. / 程序已更換，已取消操作。")
            default:throw SetupProblem("Game control failed / 無法確認遊戲程序 · \(p.terminationStatus)")
            }
        }
        return .missing
    }
}

// Retained in memory only. Drop missing counters instead of treating them as zero.
struct History71 {
    struct Point {let seconds:Double;let cpu:Int?;let gpu:Int?}
    private(set) var points=[Point]()
    mutating func add(_ time:Double,cpu:Int?,gpu:Int?) {
        guard time.isFinite else{return}
        if let last=points.last, time<=last.seconds {points.removeAll()}
        points.removeAll{time-$0.seconds>60}
        func checked(_ n:Int?)->Int? {n.flatMap{(0...100).contains($0) ? $0:nil}}
        points.append(Point(seconds:time,cpu:checked(cpu),gpu:checked(gpu)))
        if points.count>61 {points.removeFirst(points.count-61)}
    }
    func range(_ channel:KeyPath<Point,Int?>)->(mean:Int,peak:Int)? {
        let values=points.compactMap{$0[keyPath:channel]}
        guard let peak=values.max() else{return nil}
        return (Int((Double(values.reduce(0,+))/Double(values.count)).rounded()),peak)
    }
}
