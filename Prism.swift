import SwiftUI
import UniformTypeIdentifiers

let fm = FileManager.default
let base = Profile.legacy ? fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Lumen") : Bootstrap.home.appendingPathComponent("Bottles")
struct Game: Codable, Identifiable {
    var id = UUID()
    var name: String
    var path: String?
    var steamID:String?
    var prefix: URL { base.appendingPathComponent(id.uuidString) }
    var steam: String { prefix.appendingPathComponent("drive_c/Program Files (x86)/Steam/steam.exe").path }
    var installed: Bool { fm.fileExists(atPath: steam) }
    var trial:String? = nil
    var metalPrefix: URL { if let trial {return Bootstrap.home.appendingPathComponent("SteamTests/"+trial)};return base.appendingPathComponent(Profile.legacy ? "Prism-D3DMetal-"+id.uuidString+"/prefix" : "Steam-140") }
    var activeFolder: URL { path == nil && installed ? metalPrefix : prefix }
    var client: URL { metalPrefix.appendingPathComponent("drive_c/Program Files (x86)/Steam") }
    var playable: Bool {
        return StoreLink.ready(self,"1943950") && fm.fileExists(atPath:client.appendingPathComponent("steamapps/common/EscapeTheBackrooms/Backrooms.exe").path)
    }
    var args: [String] {
        if let path { return [path] }
        if fm.fileExists(atPath: URL(fileURLWithPath: steam).deletingLastPathComponent().appendingPathComponent("steamapps/appmanifest_1943950.acf").path) {
            return [steam,"-applaunch","1943950"]
        }
        return [steam,"steam://nav/games/details/1943950"]
    }
}
struct BackroomsRuntime {
    static let root = Profile.runtime()
    static let wine = Profile.legacy ? root.appendingPathComponent("engine/bin/wine").path : Bootstrap.runtime.appendingPathComponent("wine/bin/wine").path
    static func launchEngine(microphone:Bool = true)->String {microphone ? voiceWine : wine}
    static let voiceWine = Profile.legacy ? root.appendingPathComponent("voice/bin/wine").path : Bootstrap.runtime.appendingPathComponent("wine/bin/wine").path
    static var voiceReady:Bool { Profile.legacy ? fm.isExecutableFile(atPath:voiceWine) && fm.isReadableFile(atPath:root.appendingPathComponent("voice/lib/wine/x86_64-windows/dsound.dll").path) : ready }
    static var ready:Bool {
        if !Profile.legacy {return Bootstrap.valid(root)}
        return fm.isExecutableFile(atPath:wine) && ["metal/winemetal.dll","metal/SDL3.dll","engine/lib/wine/x86_64-windows/dsound.dll","engine/lib/wine/x86_64-unix/winemetal.so"].allSatisfy { fm.isReadableFile(atPath:root.appendingPathComponent($0).path) }
    }
    static func command(_ game:Game, windowed:Bool = false)->[String] {
        [game.client.appendingPathComponent("steamapps/common/EscapeTheBackrooms/Backrooms.exe").path,"-nohmd","-dx11","-UserDir=C:/PrismClean"] + (windowed ? ["-windowed","-ResX=1280","-ResY=720","-WinX=80","-WinY=80"] : ["-fullscreen"])
    }
    static func display(_ g:Game, windowed:Bool) throws {
        let file=g.metalPrefix.appendingPathComponent("drive_c/PrismClean/Saved/Config/WindowsNoEditor/GameUserSettings.ini")
        guard fm.fileExists(atPath:file.path) else {return}
        let backup=file.appendingPathExtension("prism-original")
        let original=try Data(contentsOf:file)
        if windowed && !fm.fileExists(atPath:backup.path) {try original.write(to:backup,options:.withoutOverwriting)}
        guard fm.fileExists(atPath:backup.path) else {return}
        let saved=try String(contentsOf:backup,encoding:.utf8)
        var text=try String(contentsOf:file,encoding:.utf8)
        let values=["ResolutionSizeX":1280,"ResolutionSizeY":720,"LastUserConfirmedResolutionSizeX":1280,"LastUserConfirmedResolutionSizeY":720,"WindowPosX":80,"WindowPosY":80,"FullscreenMode":2,"LastConfirmedFullscreenMode":2]
        for (key,value) in values {
            let pattern="(?m)^"+key+"=-?[0-9]+"
            guard let range=saved.range(of:pattern,options:.regularExpression) else {continue}
            text=text.replacingOccurrences(of:pattern,with:windowed ? key+"="+String(value) : String(saved[range]),options:.regularExpression)
        }
        if Data(text.utf8) != original {try text.write(to:file,atomically:true,encoding:.utf8)}
        if !windowed {try fm.removeItem(at:backup)}
    }
    static func configure(_ env:inout [String:String], voice:Bool = false,appID:String = "1943950") {
        env.removeValue(forKey:"CX_APPLEGPTK_LIBD3DSHARED_PATH")
        env["SteamAppId"]=appID
        env["SteamGameId"]=appID
        env["SteamNoOverlayUI"]="1"
        env["WINEDLLOVERRIDES"]="mscoree,mshtml,gameoverlayrenderer64,gameoverlayrenderer=d;dxgi,d3d11=b;winemetal=n,b"
        if !Profile.legacy {PatchedRuntime.configure(&env,wine:wine);env["WINEDLLOVERRIDES"]="d3d11,dxgi,d3d10core,winemetal=b;mscoree,mshtml,gameoverlayrenderer64,gameoverlayrenderer=d";return}
        env["WINEDLLPATH"]=root.appendingPathComponent(voice ? "voice/lib/wine" : "engine/lib/wine").path
        env["WINEPATH"]="Z:"+root.appendingPathComponent("metal").path
    }
}
struct MetalRuntime {
    static let root = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Sake/engine")
    static var sakeReady:Bool {
        ["bin/wine","bin/wineserver"].allSatisfy{fm.isExecutableFile(atPath:root.appendingPathComponent($0).path)} &&
        ["lib/external/libd3dshared.dylib","lib/external/D3DMetal.framework/D3DMetal"].allSatisfy{fm.isReadableFile(atPath:root.appendingPathComponent($0).path)}
    }
    static var wine:String {
        if Profile.legacy {return root.appendingPathComponent("bin/wine").path}
        return BackroomsRuntime.wine
    }
    static let shared = root.appendingPathComponent("lib/external/libd3dshared.dylib").path
    static var ready:Bool { Profile.legacy ? fm.isExecutableFile(atPath:wine) && fm.isReadableFile(atPath:shared) : BackroomsRuntime.ready }
    static func command(steam:String, stop:Bool, play:Bool)->[String] {
        if stop { return [steam,"-shutdown"] }
        return play ? [steam,"-applaunch","1943950"] : [steam]
    }
}
struct Session {
    let steam,game,web:Bool
    init(_ text:String) {
        let names = text.lowercased().split(whereSeparator:{$0.isNewline}).compactMap{$0.split(whereSeparator:{$0.isWhitespace}).first}
        web = names.contains("steamwebhelper.exe")
        steam = names.contains("steam.exe")
        game = names.contains(where:{$0.hasPrefix("drop-win64")}) || names.contains("backrooms.exe") || names.contains(where:{$0.hasPrefix("backrooms-win64")})
    }
    static func connected(_ text:String)->Bool {
        for line in text.split(separator:"\n").reversed() {
            if line.contains("[Logged On,") {return true}
            if line.contains("[Disconnected,") || line.contains("[Logging On,") || line.contains("[Logged Off,") {return false}
        }
        return false
    }
    static func log(_ g:Game)->String {
        guard let h = try? FileHandle(forReadingFrom:g.client.appendingPathComponent("logs/connection_log.txt")) else {return ""}
        defer {try? h.close()}
        let size = (try? h.seekToEnd()) ?? 0
        try? h.seek(toOffset:size > 65536 ? size - 65536 : 0)
        return String(decoding:h.readDataToEndOfFile(),as:UTF8.self)
    }
    static func probe(_ g:Game) async throws -> Session {
        try await Task.detached {
            let task = Process()
            // Wine children can inherit stdout and keep a pipe open after tasklist exits.
            let output = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            guard fm.createFile(atPath:output.path,contents:nil,attributes:[.posixPermissions:0o600]) else {throw CocoaError(.fileWriteUnknown)}
            defer {try? fm.removeItem(at:output)}
            let handle = try FileHandle(forWritingTo:output)
            defer {try? handle.close()}
            task.executableURL = URL(fileURLWithPath:MetalRuntime.wine)
            task.arguments = ["tasklist.exe"]
            var env = ProcessInfo.processInfo.environment
            env["WINEPREFIX"] = g.metalPrefix.path
            env["WINEDEBUG"] = "-all"
            env["WINE_SIMULATE_WRITECOPY"] = "1"
            if Profile.legacy {env["CX_APPLEGPTK_LIBD3DSHARED_PATH"] = MetalRuntime.shared}
            if !Profile.legacy {PatchedRuntime.configure(&env,wine:MetalRuntime.wine)}
            task.environment = env
            task.standardOutput = handle
            task.standardError = FileHandle.nullDevice
            try task.run()
            DispatchQueue.global().asyncAfter(deadline:.now()+15) { if task.isRunning {task.terminate()} }
            task.waitUntilExit()
            let data = try Data(contentsOf:output)
            guard task.terminationStatus == 0, !data.isEmpty else {
                throw CocoaError(.fileReadUnknown)
            }
            return Session(String(decoding:data,as:UTF8.self).replacingOccurrences(of:"\0",with:""))
        }.value
    }
}
enum StoreLink {
    static func parse(_ value:String)->(String,String)? {
        let input=value.trimmingCharacters(in:.whitespacesAndNewlines)
        if input.lowercased()=="gravitas" {return ("1067310","Gravitas")}
        var id=input, title=""
        if let u=URL(string:input),u.scheme=="https",u.host=="store.steampowered.com",u.pathComponents.count>=3,u.pathComponents[1]=="app" {
            id=u.pathComponents[2]
            if u.pathComponents.count>3 && u.pathComponents[3] != "/" {title=u.pathComponents[3].replacingOccurrences(of:"_",with:" ")}
        }
        guard let n=UInt32(id),n>0,String(n)==id else {return nil}
        return (id,GameMetadata.titles[id] ?? (title.isEmpty ? "Steam "+id : title))
    }
    static func snapshot(_ host:Game,_ id:String)->SteamInstallState {
        SteamInstallState(manifest:GameMetadata.manifest(host.client,id))
    }
    static func progress(_ host:Game,_ id:String)->Double? {snapshot(host,id).progress}
    static func ready(_ host:Game,_ id:String)->Bool {snapshot(host,id).ready}
    static func args(_ id:String,_ ready:Bool)->[String] {
        ready ? ["-applaunch",id] + (id=="1067310" ? ["-windowed","-ResX=1280","-ResY=720"] : []) : ["steam://install/"+id]
    }
}
// Steam StateFlags is a bit mask, not an enum. Byte totals can persist
// after installation, so they must never be used alone to infer activity.
struct SteamInstallState: Equatable {
    enum Phase: String {case unknown, notInstalled, installed, queued, downloading, staging, verifying, paused, updating, uninstalling}
    let phase:Phase
    let progress:Double?
    let running:Bool
    var ready:Bool {phase == .installed}
    var active:Bool {![.installed,.notInstalled,.unknown].contains(phase)}
    var label:String {
        switch phase {
        case .unknown:return "等待 Steam 資料"
        case .notInstalled:return "尚未安裝"
        case .installed:return "已安裝"
        case .queued:return "等待下載或更新"
        case .downloading:return "正在下載"
        case .staging:return "正在安裝檔案"
        case .verifying:return "正在驗證檔案"
        case .paused:return "下載已暫停"
        case .updating:return "正在更新"
        case .uninstalling:return "正在解除安裝"
        }
    }
    init(manifest:String?) {
        guard let manifest,let raw=GameMetadata.field(manifest,"StateFlags"),let flags=UInt64(raw) else {
            phase = manifest == nil ? .notInstalled:.unknown; progress=nil;running=false;return
        }
        running=flags & 64 != 0
        func has(_ bits:UInt64)->Bool {flags & bits != 0}
        func ratio(_ done:String,_ total:String)->Double? {
            guard let t=GameMetadata.field(manifest,total).flatMap(UInt64.init),t>0,
                  let d=GameMetadata.field(manifest,done).flatMap(UInt64.init) else{return nil}
            return min(1,Double(d)/Double(t))
        }
        if has(2048) {phase = .uninstalling;progress=nil}
        else if has(512) {phase = .paused;progress=ratio("BytesDownloaded","BytesToDownload")}
        else if has(131072) {phase = .verifying;progress=nil}
        else if has(2097152|4194304|262144) {phase = .staging;progress=ratio("BytesStaged","BytesToStage")}
        else if has(1048576) {phase = .downloading;progress=ratio("BytesDownloaded","BytesToDownload")}
        else if has(256|1024|65536|524288) {phase = .updating;progress=nil}
        else if has(2|32|128) {phase = .queued;progress=nil}
        else if has(4) && !has(1|8|16) {phase = .installed;progress=nil}
        else {phase = .notInstalled;progress=nil}
    }
}

enum SteamReport {
    static func describe(_ text:String, _ rules:[(String,String)])->String {
        for line in text.split(whereSeparator:{$0.isNewline}).reversed() {
            let value=line.lowercased()
            if let match=rules.first(where:{value.contains($0.0)}) {return match.1}
        }
        return "無可辨識事件"
    }
    static func read(_ g:Game)->String {
        let dir=g.client.appendingPathComponent("logs")
        var rows=[Bundle.main.object(forInfoDictionaryKey:"CFBundleDisplayName") as? String ?? "Prism",Profile.legacy ? "既有環境 · Sake":"Wine 11.18 + DXMT 0.81 · 跨程序修正",ProcessInfo.processInfo.operatingSystemVersionString]
        if let trial=g.trial {rows[1]="獨立測試 · "+trial}
        if !Profile.legacy || g.trial != nil {
            let url=g.metalPrefix.appendingPathComponent("steam-prism.log")
            if let h=try? FileHandle(forReadingFrom:url) {
                defer{try? h.close()}
                let size=(try? h.seekToEnd()) ?? 0
                try? h.seek(toOffset:size>4194304 ? size-4194304:0)
                let log=String(decoding:(try? h.readToEnd()) ?? Data(),as:UTF8.self)
                rows.append("啟動要求 · "+SteamIsolation.report(log))
            } else {rows.append("本版尚未啟動 Steam")}
            let dll="dxgi.dll"
            let prefix=g.metalPrefix.appendingPathComponent("drive_c/windows/system32/"+dll).path
            let dx=Bootstrap.runtime.appendingPathComponent("wine/lib/wine/x86_64-windows/"+dll).path
            rows.append("System32 檔案比對 · "+(fm.contentsEqual(atPath:prefix,andPath:dx) ? "Prism DXMT" : "其他／尚未初始化"))
        }
        func inspect(_ file:String,_ label:String,_ rules:[(String,String)]) {
            let url=dir.appendingPathComponent(file+".txt")
            guard let h=try? FileHandle(forReadingFrom:url) else {rows.append(label+" · 無紀錄");return}
            defer{try? h.close()}
            let n=(try? h.seekToEnd()) ?? 0
            try? h.seek(toOffset:n>262144 ? n-262144:0)
            let data=(try? h.readToEnd()) ?? Data()
            let text=String(decoding:data,as:UTF8.self)
            let date=try? url.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate
            let age=date.map{String(max(0,Int(-$0.timeIntervalSinceNow/60)))+" 分鐘前"} ?? ""
            rows.append(label+" · "+describe(text,rules)+"  "+age)
        }
        inspect("bootstrap_log","更新",[("shutdown","已結束"),("verification complete","驗證完成"),("failed","失敗"),("downloading","下載中"),("verifying","驗證中"),("installing","安裝中")])
        inspect("connection_log","連線",[("[logged on,","已登入"),("[disconnected,","已斷線"),("[logging on,","登入中"),("[logged off,","已登出"),("failed","連線失敗"),("connecting","連線中")])
        inspect("webhelper","介面",[("firstpaint","已繪製首幀"),("browsercreated","已建立瀏覽器"),("crashed","程序崩潰"),("client version","啟動中")])
        inspect("webhelper_gpu","圖形",[("disabling gpu acceleration","加速停用"),("gpu process crashed","程序崩潰"),("client version","已初始化紀錄")])
        inspect("cef_log","網頁元件",[("err_name_not_resolved","DNS 解析失敗"),("err_cert","憑證錯誤"),("gpu process exited","GPU 程序退出"),("err_connection","網路連線錯誤"),("fatal:","嚴重錯誤")])
        inspect("steamui_html","主介面",[("fatal error","嚴重錯誤"),("login","登入頁相關事件"),("library","遊戲庫相關事件")])
        return rows.joined(separator:"\n")
    }
}
let prismTitle = Bundle.main.object(forInfoDictionaryKey:"CFBundleDisplayName") as? String ?? "Prism"
enum LibrarySearch {
    static func key(_ value:String)->String {
        value.folding(options:[.caseInsensitive,.diacriticInsensitive,.widthInsensitive],locale:Locale(identifier:"en_US_POSIX"))
            .split(whereSeparator:{$0.isWhitespace}).joined(separator:" ")
    }
    static func results(_ games:[Game],_ query:String)->[Game] {
        let q=key(query)
        guard !q.isEmpty else{return games}
        let words=q.split(separator:" ").map(String.init)
        return games.filter { game in
            let extra=game.path.map{URL(fileURLWithPath:$0).lastPathComponent} ?? game.steamID ?? "1943950"
            let text=key(game.name+" "+extra)
            return words.allSatisfy{text.contains($0)}
        }
    }
    static func store(_ query:String)->URL? {
        var url=URLComponents(string:"https://store.steampowered.com/search/")
        url?.queryItems=[URLQueryItem(name:"term",value:query.trimmingCharacters(in:.whitespacesAndNewlines))]
        return url?.url
    }
}
@main struct Prism: App {
    var body: some Scene {
        Window(prismTitle,id:"main") { Library().frame(minWidth:780,minHeight:510) }
        .defaultSize(width:890,height:570)
    }
}
struct Library: View {
    @AppStorage("prismLanguage") var language=Locale.preferredLanguages.first?.hasPrefix("zh")==true ? "zh-Hant":"en"
    func ui(_ value:String)->String {Language55.render(value,language)}
    var languagePicker:some View {
        Picker("Language / 語言",selection:$language){
            Text(verbatim:"繁體中文").tag("zh-Hant")
            Text(verbatim:"English").tag("en")
        }
    }
    @AppStorage("library") var data = Data()
    @AppStorage("hiddenSteamIDs") var hiddenIDs = ""
    @State var games = [Game]()
    @State private var steamHost = Game(name:"Steam")
    @State var selection: UUID?
    @State var query = ""
    @State var status = ""
    @AppStorage("backroomsMicrophone") var microphone = true
    @AppStorage("backroomsCaptureFix") var captureFix = true
    @AppStorage("backroomsSpectatorDiagnostics") var spectatorDiagnostics = false
    @State private var showFeedback60=false
    @State var columns:NavigationSplitViewVisibility = .all
    @State var advanced = false
    @State var silent = false
    @AppStorage("confinePointer") var confinePointer=true
    @AppStorage("unityLog54") var unityTrace=false
    @AppStorage("backroomsWindow54") var backroomsWindow = false
    @State var exposureTrial = false
    @AppStorage("compatibilityBackup54") var backup54=Data()
    @State var recordsWritable=true
    @AppStorage("windowedGame") var windowed = true
    @State var didCheckLaunch = false
    @State var pending = false
    @State var playing = false
    @State var report=""
    @AppStorage("compatibility141") var earlierData55=Data()
    @AppStorage("compatibility155") var compatibilityData=Data()
    @State var records:[String:CompatibilityRecord]=[:]
    @State var monitor:Task<Void,Never>?
    @State var monitorToken=UUID()
    @State var genericExe:String?=nil
    @State var genericExit:Int32?=nil
    func record(_ id:String)->CompatibilityRecord {records[id] ?? CompatibilityRecord()}
    func updateRecord(_ id:String,_ edit:(inout CompatibilityRecord)->Void) {
        var r=record(id);edit(&r);records[id]=r
        if recordsWritable {compatibilityData=(try? JSONEncoder().encode(records)) ?? compatibilityData}
    }
    func backend(_ id:String,_ host:Game)->GraphicsBackend {
        if Profile.known(id) || Profile.legacy {return .dxmt}
        let info=GameMetadata.inspect(host.client,id)
        return record(id).selected(id:id,available:info.exe != nil && !info.steamOnly && !info.apis.contains("Direct3D 12"),preferPlain:info.preferPlain,unity:info.engine=="Unity",arch:info.arch)
    }
    func cancelMonitor() {monitor?.cancel();monitor=nil;monitorToken=UUID()}
    func observe(_ host:Game,_ id:String,_ info:GameInspection,_ choice:GraphicsBackend,_ offset:UInt64,_ launchLog:URL,_ retried:Bool,_ baseline:Set<Int32>,_ unityLog:URL?) {
        cancelMonitor();let token=monitorToken
        monitor=Task { @MainActor in
            let begin=Date();var seen=false;var window=false;var warned=false;var missing=0;var nonZero:Int?=nil
            let log=GameMonitor.logURL(host.client)
            var crashLogged=false
            var recordedSignals=Set<String>()
            var signatureLogged=false
            var deterministicFault=false
            var visibleAt:Date?=nil
            var visibleWarning=false
            var outputCursor:UInt64=0
            var logCarry="",tracked=Set<Int>(),macPids=Set<Int32>()
            var unityCursor:UInt64=0
            var endedPolls=0
            let shared=host.metalPrefix.appendingPathComponent("steam-prism.log")
            var outcome=SteamEvents54(offset:offset)
            var timedOut=false
            var sharedCursor=GameMonitor.cursor(shared)
            while !Task.isCancelled && monitorToken==token {
                outcome.poll(log,id:id)
                let ids=info.exe.flatMap{GameMonitor.processIDs($0.lastPathComponent)}?.filter{!baseline.contains($0)}
                if !outcome.tracked.isSubset(of:tracked) || !(Set(ids ?? []).isSubset(of:macPids)) {
                    tracked.formUnion(outcome.tracked);macPids.formUnion(ids ?? [])
                    let detail="Steam PID "+String(describing:tracked.sorted())+" · Mac PID "+String(describing:macPids.sorted())
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:detail)
                }
                if let ids,!ids.isEmpty {seen=true;missing=0
                    if !window,GameMonitor.hasWindow(ids)==true {
                        window=true;visibleAt=Date();status="已偵測遊戲視窗 · "+choice.title
                        updateRecord(id){$0.result="偵測到視窗（待確認遊玩）"}
                        GameMonitor.write(id:id,inspection:info,backend:choice,result:"偵測到視窗")
                    }
                } else if ids != nil && seen {missing+=1}
                if outcome.started {nonZero=outcome.exit.flatMap{$0==0 ? nil:$0}}
                if !outcome.started,let code=genericExit,code != 0 {nonZero=Int(code)}
                let duration=Date().timeIntervalSince(begin)
                let newOutput=GameMonitor.delta(launchLog,cursor:&outputCursor)
                let gameOutput=unityLog.map{GameMonitor.delta($0,cursor:&unityCursor)} ?? ""
                let attributable=choice.direct || !gameOutput.isEmpty
                let combined=logCarry+(choice.direct ? newOutput:"")+gameOutput
                let output=combined
                if attributable,let reason=CompatibilityLab.knownFailure(output),!deterministicFault {
                    deterministicFault=reason.contains("WoW64")
                    if record(id).knownFault != reason && (deterministicFault || record(id).knownFault?.contains("0x80004005") != true) {updateRecord(id){$0.knownFault=reason}}
                }
                logCarry=String(combined.suffix(512))
                if !choice.direct {
                    let sharedOutput=GameMonitor.delta(shared,cursor:&sharedCursor)
                    for signal in CompatibilityLab.evidence(sharedOutput) where recordedSignals.insert("shared "+signal).inserted {
                        GameMonitor.write(id:id,inspection:info,backend:choice,result:"Steam 共用輸出（未確認遊戲來源） · "+signal)
                    }
                }
                for signal in CompatibilityLab.evidence(output) where recordedSignals.insert(signal).inserted {
                    if signal.contains("renderer confirmed") || signal=="DXMT 訊號" || signal=="DXVK 版本訊號" {
                        let hint=signal.replacingOccurrences(of:"renderer confirmed",with:"訊號")
                        updateRecord(id){r in r.observed=(r.observed == nil || r.observed==hint) ? hint:"多種訊號 · 未確認"}
                    }
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:"遊戲輸出 · "+signal)
                }
                if attributable && !signatureLogged,let signature=CompatibilityLab.signatures(output).first {
                    signatureLogged=true
                    updateRecord(id){$0.noteCrash(signature)}
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:"崩潰指紋 · "+signature+" · 重複 \(record(id).crashCount ?? 1) 次")
                }
                if attributable && !crashLogged,let evidence=GameMonitor.crashEvidence(output) {
                    crashLogged=true
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:evidence)
                    status=evidence+" · 等待程序結束"
                }
                let ended=outcome.exit != nil || (!outcome.started && choice.direct && genericExit != nil) || (!outcome.started && seen && missing>=3)
                endedPolls=ended && (ids?.isEmpty ?? true) ? endedPolls+1:0
                if endedPolls>=2 {
                    let failed=((nonZero != nil || crashLogged || deterministicFault || record(id).knownFault != nil) && !stopRequested)
                    let message=failed ? "異常結束（代碼 \(nonZero.map(String.init) ?? "未知")）" : stopRequested ? "已要求結束" : "程序已結束（未確認遊玩結果）"
                    let next=record(id).fallback(arch:info.arch,apis:info.apis,early:duration<45,retried:retried)
                    updateRecord(id){r in r.result=message;if failed && r.verified==nil {r.reject56(choice)}}
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:message)
                    status=deterministicFault ? "已辨識底層相容性錯誤；停止無效重試，請查看診斷。" : message;playing=false;activeID="";genericExe=nil;monitor=nil
                    if failed && Session54.canRetry(generalProbe55,id:id) && info.apis.contains("Direct3D 11") && !timedOut && !window && !stopRequested && record(id).context?.count==64 && baseline.isEmpty && !deterministicFault && recover && next != nil && !info.steamOnly && ids?.isEmpty==true && !Profile.legacy && info.exe != nil {
                        status="啟動異常，正在自動切換後端…"
                        launchGeneric(host,id,retried:true)
                    }
                    return
                }
                if !stopRequested,let visibleAt,Date().timeIntervalSince(visibleAt)>10,let ids,!ids.isEmpty,GameMonitor.hasWindow(ids)==false,!visibleWarning {
                    visibleWarning=true
                    status="遊戲視窗目前不可見，可能已最小化或切換桌面。"
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:status)
                }
                if !visibleWarning,let visibleAt,Date().timeIntervalSince(visibleAt)>45,record(id).verified==nil {
                    visibleWarning=true
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:"已出現視窗，渲染是否正常仍待使用者確認")
                    status="遊戲視窗已建立。若有畫面異常，可在進階診斷回報。"
                }
                if !warned && !window && duration>45 {
                    warned=true
                    let message=(seen || outcome.started) ? "尚未偵測到視窗，可能仍在載入或卡住" : "尚未確認遊戲程序，請檢查 Steam"
                    status=message;updateRecord(id){$0.result=message}
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:message)
                }
                if !timedOut && GameMonitor.expired(seconds:duration,seen:seen || outcome.started,window:window,cancelled:Task.isCancelled) {
                    status="啟動監控逾時，未強制結束遊戲。請從 Steam 確認狀態。"
                    updateRecord(id){$0.result=status}
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:status)
                    if ids?.isEmpty==false {
                        timedOut=true
                        if id=="791470" && !window {
                            status=language=="en" ? "DYO process is running without a detected window. Stop it before testing x86 Direct3D 9.":"DYO 程序仍在執行，未偵測到視窗。請先結束遊戲，再測試 x86 Direct3D 9。"
                            GameMonitor.write(id:id,inspection:info,backend:choice,result:status)
                        }
                    }
                    else {playing=false;activeID="";genericExe=nil;monitor=nil;return}
                }
                do {try await Task.sleep(nanoseconds:3_000_000_000)} catch{return}
            }
        }
    }
    func launchGeneric(_ host:Game,_ id:String,retried:Bool=false) {
        guard !probeRunning && !pending && !playing && !repairing && externalRunning.isEmpty else{return}
        guard StoreLink.ready(host,id) else {status="Steam 尚未完成安裝或更新。";scan(host);return}
        if Profile.legacy {sendSteam(host,StoreLink.args(id,true));return}
        genericExit=nil
        pending=true;status="正在確認遊戲版本…"
        let option=record(id).choice.rawValue+String(windowed)+(Route55.api[id] == nil ? "":"/55")
        launchTask=Task<Void,Never> { @MainActor in
            await prepareLaunch59(host,id,option,retried)
        }
    }
    @MainActor private func prepareLaunch59(_ host:Game,_ id:String,_ option:String,_ retried:Bool) async {
        defer{pending=false}
        let inspected:(GameInspection,String?,[String])=await Task.detached {
            let item=GameMetadata.inspect(host.client,id)
            return (item,Session54.key(host.client,id,item,option),Prerequisites56.missing(item,prefix:host.metalPrefix))
        }.value
        guard !Task.isCancelled else{return}
        let info=inspected.0
        let key=inspected.1 ?? UUID().uuidString
        updateRecord(id){$0.migrateRouting(id:id,key:key)}
        if retried && (info.steamOnly || record(id).choice != .auto || record(id).verified != nil || !info.arch.hasPrefix("x64") || record(id).failed != .dxmt) {status="環境已變更，已取消重試";return}
        var choice:GraphicsBackend=retried ? .wined3d:backend(id,host)
        if !inspected.2.isEmpty && record(id).choice == .auto && record(id).verified==nil {
            GameMonitor.write(id:id,inspection:info,backend:.dxmt,result:"Steam prerequisite check · "+inspected.2.joined(separator:", "))
            if retried {status=ui("請透過 Steam 完成遊戲前置安裝。");return}
            choice = .dxmt
        } else if !retried,Route55.eligible(id,info,record(id)),let api=Route55.api[id],key.count==64 {
            let raw=tests55[id+"-"+key] ?? ""
            let prior=record(id)
            guard StoreLink.ready(host,id),!playing,externalRunning.isEmpty,record(id).choice == .auto else{return}
            let current:String?=await Task.detached {
                let item=GameMetadata.inspect(host.client,id)
                return Session54.key(host.client,id,item,option)
            }.value
            guard current==key,!Task.isCancelled else{return}
            if Route55.unityFallback57(id,info,prior),
               (try? CompatibilityLab.preflight(runtime:Bootstrap.runtime,prefix:host.metalPrefix,game:info,mode:.unityGL)) != nil {
                choice = .unityGL
            } else if let selected=Route55.select(raw,api:api,failed:record(id).failed,excluding:record(id).rejected56 ?? []),
               (try? CompatibilityLab.preflight(runtime:Bootstrap.runtime,prefix:host.metalPrefix,game:info,mode:selected)) != nil {
                choice=selected
            } else if record(id).failed == .dxmt || record(id).rejected56?.contains(.dxmt)==true {
                status=ui("沒有其他通過檢查的圖形模式，請在遊戲設定中重新測試。")
                return
            }
        }
        guard !Task.isCancelled, !playing, externalRunning.isEmpty, StoreLink.ready(host,id) else{return}
        await dispatchLaunch59(host,id,info,choice,retried)
    }
    @MainActor private func dispatchLaunch59(_ host:Game,_ id:String,_ inspected:GameInspection,_ choice:GraphicsBackend,_ retried:Bool) async {
        var info=inspected
        let baseline:Set<Int32>=Set(info.exe.flatMap{GameMonitor.processIDs($0.lastPathComponent)} ?? [])
        guard baseline.isEmpty else{status="已偵測到相同遊戲程序，取消重複啟動";return}
        let offset=GameMonitor.cursor(GameMonitor.logURL(host.client))
        guard let launchLog=CompatibilityLab.privateLog(id:id) else{error="無法建立獨立診斷紀錄";return}
        info.session=launchLog.deletingPathExtension().lastPathComponent
        let unityLog:URL?=info.engine=="Unity" && (unityTrace || (["1289310","1210250"].contains(id) && record(id).verified==nil)) ? launchLog.deletingPathExtension().appendingPathExtension("unity"):nil
        let traceArgs:[String]=unityLog.map{["-logFile","Z:"+$0.path.replacingOccurrences(of:"/",with:"\\")]} ?? []
        do {
            let handle=try FileHandle(forWritingTo:launchLog);defer{try? handle.close()}
            let header=["PRISM-25-64","AppID "+id,choice.rawValue,info.arch,Date().description].joined(separator:" · ")+"\n"
            try handle.write(contentsOf:Data(header.utf8))
        } catch {self.error="無法寫入獨立診斷紀錄";return}
        pending=true;status="正在準備 · "+choice.title
        do {
                try await Task.detached{try Bootstrap.checkCore(Bootstrap.runtime)}.value
                try Task.checkCancellation()
                if choice.direct {
                    guard let exe=info.exe else{throw SetupProblem("無法辨識遊戲執行檔；請選自動或 DXMT。")}
                    let current=try await Session.probe(host)
                    guard current.steam && Session.connected(Session.log(host)) else{sendSteam(host,[]);status="請先登入 Steam，再按開始遊戲。";return}
                    let primary=CompatibilityLab.usesPrimary(choice,arch:info.arch)
                    let runtime=primary ? Bootstrap.runtime : AlternativeRuntime.root
                    let wine=primary ? MetalRuntime.wine : AlternativeRuntime.wine
                    if !primary {try await Task.detached{try AlternativeRuntime.prepare()}.value}
                    try CompatibilityLab.preflight(runtime:runtime,prefix:host.metalPrefix,game:info,mode:choice)
                    try Task.checkCancellation()
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:primary ? "要求主 Wine runtime · 依 EXE 架構載入":"要求替代 Wine runtime · 未改動共享 prefix")
                    let arguments:[String]=[exe.path]+CompatibilityLab.args(choice,engine:info.engine)+traceArgs
                    run(host,arguments,alternate:wine,folder:host.metalPrefix,compatID:id,compatMode:choice,launchLog:launchLog)
                } else {
                    let exe=host.client.appendingPathComponent("steam.exe").path
                    guard fm.isReadableFile(atPath:exe) else{throw SetupProblem("找不到 Windows 版 Steam")}
                    // Keep the previously working Steam launch path. Only Unreal-style titles get Unreal window flags.
                    let flags=windowed && info.engine=="Unreal Engine" ? Profile.window(false):[]
                    run(host,[exe,"-applaunch",id]+flags+traceArgs,alternate:MetalRuntime.wine,folder:host.metalPrefix,launchLog:launchLog)
                }
                guard error.isEmpty else{return}
                stopRequested=false;playing=true;activeID=id;genericExe=info.exe?.lastPathComponent
                updateRecord(id){$0.session=info.session;$0.issue=nil;$0.observed=nil;$0.knownFault=nil;$0.last=choice;$0.result="已送出啟動要求"}
                GameMonitor.write(id:id,inspection:info,backend:choice,result:"已送出啟動要求 · offset "+String(offset))
                status="正在啟動 · "+choice.title
                observe(host,id,info,choice,offset,launchLog,retried,baseline,unityLog)
            } catch is CancellationError {status="已取消"}
            catch {
                status=error.localizedDescription
                if let handle=try? FileHandle(forWritingTo:launchLog) {
                    defer{try? handle.close()}
                    _ = try? handle.seekToEnd()
                    try? handle.write(contentsOf:Data(("Preparation failed: "+status+"\n").utf8))
                }
                GameMonitor.write(id:id,inspection:info,backend:choice,result:"啟動準備失敗")
                self.error=status
            }
    }
    @State var showReport=false
    @State var probeRunning=false
    @State var tests55=[String:String]()
    @State var generalProbe55=""
    @State var probeResult=""
    @State var incident56=""
    @State var samples58:[(Date,UInt64)]=[]
    @State var watch58:Task<Void,Never>?
    func beginIncidentWatch(_ url:URL?) {
        watch58?.cancel()
        samples58=[]
        guard let url else{return}
        watch58=Task { @MainActor in
            while !Task.isCancelled {
                let now=Date()
                samples58.removeAll{now.timeIntervalSince($0.0)>15}
                samples58.append((now,GameMonitor.cursor(url)))
                do {try await Task.sleep(nanoseconds:1_000_000_000)} catch{return}
            }
        }
    }
    func markWhite56() {
        guard activeID=="1943950",!backroomsSession.isEmpty,
              let url=CompatibilityLab.latestLog(id:"1943950"),
              url.deletingPathExtension().lastPathComponent==backroomsSession else{return}
        let end=GameMonitor.cursor(url)
        let now=Date()
        guard let sample=samples58.first(where:{now.timeIntervalSince($0.0)<=15 && $0.1<=end}) else{return}
        let tail=GameMonitor.recent(url,max(sample.1,end>65536 ? end-65536:0))
        incident56=ISO8601DateFormatter().string(from:Date())+" · "+String(Int(now.timeIntervalSince(sample.0)))+" s · "+String(end)+" B\n"+BackroomsSpectatorDiagnostics.summary(tail)
        diagnose()
    }
    @State var backroomsSession=""
    @State var backroomsConnectionStart:UInt64?=nil
    @State var backroomsConnectionReport=""
    @State var worker57:Task<String,Error>?
    func runArchitectureProbe(_ host:Game,_ id:String,target:String?=nil){
        guard setupTask==nil && !probeRunning && !playing && !pending && !repairing && externalRunning.isEmpty else{return}
        probeRunning=true
        let option=record(id).choice.rawValue+String(windowed)+"/55"
        let client=host.client
        if target != nil {tests55=tests55.filter{!$0.key.hasPrefix(id+"-")}}
        probeResult=language=="en" ? "Testing in temporary Wine environments…":"正在使用暫存 Wine 環境測試…"
        let job=Task.detached(priority:.utility){try ArchitectureProbe.run(target:target)}
        worker57=job
        Task { @MainActor in
            defer{probeRunning=false;worker57=nil}
            do {
                if target==nil {generalProbe55=""}
                let raw=try await job.value
                guard !job.isCancelled else {throw CancellationError()}
                if let api=target {
                    probeResult=ArchitectureProbe.summarize(raw)
                    let key=await Task.detached {Session54.key(client,id,GameMetadata.inspect(client,id),option)}.value
                    if !job.isCancelled,let key,key.count==64,Route55.select(raw,api:api,failed:nil) != nil {
                        tests55[id+"-"+key]=raw
                    }
                } else {generalProbe55=raw;probeResult=raw}
            } catch {probeResult=job.isCancelled ? (language=="en" ? "Cancelled":"已取消") : error.localizedDescription}
            if showReport {diagnose()}
        }
    }
    func connectionEvidence(_ g:Game)->String {
        guard let offset=backroomsConnectionStart else{return "尚無本次遊戲連線觀測"}
        let url=g.client.appendingPathComponent("logs/connection_log.txt")
        guard fm.isReadableFile(atPath:url.path) else{return "Steam 連線紀錄不可讀"}
        return SteamConnectionEvidence.summary(GameMonitor.recent(url,offset))
    }
    func diagnose(){
        guard let host=hostGame else{return}
        report=SteamReport.read(host)+"\n"+EnvironmentCheck.summary(runtime:Bootstrap.runtime,prefix:host.metalPrefix,wine:MetalRuntime.wine,legacy:Profile.legacy)
        if let selected=games.first(where:{$0.id==selection}),selected.path==nil {
            let id=selected.steamID ?? "1943950"
            let info=GameMetadata.inspect(host.client,id);let r=record(id)
            report += "\n遊戲 · \(selected.name)\n引擎 · \(info.engine) · \(info.arch)\n圖形 API · \(info.apiDescription)\n需求 · \(info.requirement)\n圖形 · \(r.last?.title ?? backend(id,host).title)\n狀態 · \(r.result)"
            report += "\nSession · "+(r.session ?? "未知")+"\n觀測後端 · "+(r.observed ?? "未知")
            report += "\n監控目標 · "+(info.exe?.lastPathComponent ?? "未知")+" · 啟動器 · "+(info.launcher?.lastPathComponent ?? "由 Steam 管理")
            let unresolved=Prerequisites56.missing(info,prefix:host.metalPrefix)
            if !unresolved.isEmpty {report += "\nUnresolved imports · "+unresolved.joined(separator:", ")}
            if let blocked=r.rejected56,!blocked.isEmpty {report += "\nRejected · "+blocked.map{$0.rawValue}.joined(separator:", ")}
            let requested=r.last ?? backend(id,host)
            let selectedRuntime=requested.direct && !CompatibilityLab.usesPrimary(requested,arch:info.arch) ? AlternativeRuntime.root : Bootstrap.runtime
            report += "\nDLL / WoW64 檔案檢查（要求的 runtime）\n"+CompatibilityLab.audit(runtime:selectedRuntime,prefix:host.metalPrefix,game:info).joined(separator:"\n")
            report += "\nDXVK · 本版未安裝或驗證 DXVK；Vulkan/MoltenVK 訊號不代表 DXVK。"
            if info.arch.hasPrefix("x86") {
                report += "\nWoW64 元件 · "+ArchitectureProbe.audit(primary:Bootstrap.runtime,alternative:AlternativeRuntime.root,prefix:host.metalPrefix)
            }
            if !probeResult.isEmpty {report += "\n獨立架構檢查\n"+probeResult}
            if info.arch.hasPrefix("x86") {report += "\n32 位元 · 原始 i386 Wine 元件；本版 DXMT 修補僅 x64。"}
            if id=="1943950" {
                if !incident56.isEmpty {report += "\n"+ui("白畫面回報時的日誌摘要")+"\n"+incident56}
                report += "\n回溯診斷 · "+(activeID=="1943950" ? connectionEvidence(host) : backroomsConnectionReport.isEmpty ? "尚未記錄本次遊玩" : backroomsConnectionReport)
                if let log=CompatibilityLab.latestLog(id:id),activeID != id || log.deletingPathExtension().lastPathComponent==backroomsSession {
                    report += "\n觀戰白畫面診斷（最近一次獨立日誌尾端）\n"+BackroomsSpectatorDiagnostics.summary(GameMonitor.recent(log,0))
                } else {report += "\n觀戰白畫面診斷 · 尚無獨立日誌"}
            }
            report += "\n設定識別 · "+(r.context.map{String($0.prefix(12))} ?? "未取得")
            if let old=r.previousVerified {report += "\n歷史確認（待複驗） · "+old.title}
            if id=="1536610" {report += "\nSteam 下載紀錄 · "+Session54.download(GameMonitor.recent(host.client.appendingPathComponent("logs/content_log.txt"),0),id:id)}
            if let issue=r.issue {report += "\n畫面回報 · "+issue}
            if let reason=r.knownFault {report += "\n已辨識錯誤 · "+reason}
            if let signature=r.crashSignature {report += "\n崩潰指紋 · "+signature+" · "+String(r.crashCount ?? 1)+" 次"}
            if let mode=r.last,mode.direct {report += "\n要求的 DLL 覆寫 · "+CompatibilityLab.overrides(mode)}
            report += "\n實際後端須以載入訊號確認；Steam 重新啟動子程序時可能不沿用直接啟動設定。獨立原始日誌只保存在本機，不包含在這份摘要。"
            let history=GameMonitor.history(id);if !history.isEmpty {report += "\n最近相容性紀錄\n"+history}
        }
        report=CompatibilityLab.redact("Prism 2.5 (64) · "+ISO8601DateFormatter().string(from:Date())+"\n"+report)
        showReport=true
    }
    @State var settings = false
    @State var launchTask:Task<Void,Never>?
    @AppStorage("metalHUD") var hud=false
    @AppStorage("recoverOnce") var recover=true
    @AppStorage("fetchArtwork") var fetch=false
    @State var activeID=""
    @State var revision=0
    @State var installStates:[String:SteamInstallState]=[:]
    @State var externalRunning=Set<String>()
    func installState(_ host:Game,_ id:String)->SteamInstallState {installStates[id] ?? StoreLink.snapshot(host,id)}
    @State var cover:NSImage?
    func artwork(_ id:String)->URL {
        fm.urls(for:.cachesDirectory,in:.userDomainMask)[0].appendingPathComponent((Bundle.main.bundleIdentifier ?? "space.thecgilab.Prism12")+"/Art/"+id+".jpg")
    }
    func fetchArt(_ host:Game,_ id:String) async {
        guard fetch,UInt32(id) != nil,hero(host,id)==nil else {return}
        let target=artwork(id)
        for file in ["library_hero.jpg","header.jpg"] {
            guard let url=URL(string:"https://shared.fastly.steamstatic.com/store_item_assets/steam/apps/"+id+"/"+file) else {continue}
            do {
                let (bytes,response)=try await URLSession.shared.data(from:url)
                try Task.checkCancellation()
                guard (response as? HTTPURLResponse)?.statusCode==200,bytes.count<12000000,NSImage(data:bytes) != nil else {continue}
                try fm.createDirectory(at:target.deletingLastPathComponent(),withIntermediateDirectories:true)
                try bytes.write(to:target,options:.atomic)
                revision+=1
                if id=="1943950" {cover=NSImage(data:bytes)}
                return
            } catch {if Task.isCancelled{return}}
        }
    }
    func saves(_ g:Game)->URL { g.metalPrefix.appendingPathComponent("drive_c/PrismClean/Saved/SaveGames") }
    func start(_ g:Game, gravitas:Bool = false) {
        guard !pending && !playing && !repairing else {return}
        guard gravitas || (g.playable && captureFix) else {metal(g,play:true);return}
        guard BackroomsRuntime.ready && MetalRuntime.ready else {error="找不到相容元件，請完成環境設定。";return}
        pending=true
        status="正在檢查 Steam…"
        launchTask=Task { @MainActor in
            defer {pending=false}
            do {
                let current=try await Session.probe(g)
                try Task.checkCancellation()
                if current.game {status="遊戲已經開啟，請切換到遊戲視窗。";return}
                let previous=Session.log(g)
                if !current.steam {
                    guard fm.isReadableFile(atPath:g.client.appendingPathComponent("steam.exe").path) else {error="找不到 Windows 版 Steam";return}
                    run(g,[g.client.appendingPathComponent("steam.exe").path]+(Session.connected(previous) ? ["-silent"]:[]),alternate:MetalRuntime.wine,folder:g.metalPrefix)
                    if !error.isEmpty {return}
                }
                if !current.steam || !Session.connected(previous) {
                    status="正在等候 Steam 登入…"
                    var online=false
                    for _ in 0..<90 {
                        try await Task.sleep(nanoseconds:2_000_000_000)
                        let now=Session.log(g)
                        if now != previous && Session.connected(now) {online=true;break}
                    }
                    guard online else {status="請確認 Windows 版 Steam 已登入，再按開始遊戲。";return}
                    status="Steam 已登入，正在準備遊戲…"
                    try await Task.sleep(nanoseconds:4_000_000_000)
                    let check=try await Session.probe(g)
                    guard check.steam && !check.game else {status=check.game ? "遊戲已開啟" : "Steam 已結束，請重新開啟。";return}
                }
                try Task.checkCancellation()
                if gravitas {
                    let exe=g.client.appendingPathComponent("steamapps/common/Gravitas/SkyArk/Binaries/Win64/Drop-Win64-Shipping.exe").path
                    guard fm.isReadableFile(atPath:exe) else {error="請在 Steam 驗證 Gravitas 遊戲檔案。";return}
                    run(g,[exe,"-d3d11"] + (windowed ? Profile.window(false) : []),alternate:BackroomsRuntime.wine,folder:g.metalPrefix,gravitas:true)
                } else {metal(g,play:true)}
            } catch is CancellationError {status="已取消啟動"}
            catch {status="無法檢查 Steam，請先開啟 Steam 再試一次。"}
        }
    }
    @State var adding=false
    @State var entry=""
    @AppStorage("lastSteamSelection") var lastSteamSelection=""

    var hostGame: Game? {games.first{$0.path == nil && $0.steamID == nil} ?? steamHost}
    func include(_ info:(String,String)){
        hiddenIDs=hiddenIDs.split(separator:",").filter{$0 != info.0}.joined(separator:",")
        let title=hostGame.flatMap{GameMetadata.title($0.client,info.0)} ?? info.1
        let g=games.first{$0.steamID == info.0 || (info.0=="1943950" && $0.path==nil && $0.steamID==nil)} ?? (info.0=="1943950" ? Game(name:"Escape the Backrooms") : Game(name:title,steamID:info.0))
        if !games.contains(where:{$0.id==g.id}) {games.append(g);save()}
        query=""
        selection=g.id
        columns = .all
        adding=false
        entry=""
        if let host=hostGame {scan(host)}
        if g.name.hasPrefix("Steam ") {
            Task { @MainActor in
                guard let url=URL(string:"https://store.steampowered.com/api/appdetails?appids="+info.0+"&filters=basic"),let (bytes,response)=try? await URLSession.shared.data(from:url),(response as? HTTPURLResponse)?.statusCode==200,bytes.count<1_000_000,let object=try? JSONSerialization.jsonObject(with:bytes) as? [String:Any],let item=object[info.0] as? [String:Any],item["success"] as? Bool==true,let payload=item["data"] as? [String:Any],let name=payload["name"] as? String,!name.isEmpty,name.count<300,let i=games.firstIndex(where:{$0.steamID==info.0 && $0.name.hasPrefix("Steam ")}) else{return}
                games[i].name=name;save()
            }
        }
    }
    var plusPanel:some View {
        VStack(alignment:.leading,spacing:18){
            HStack{Text(ui("加入遊戲")).font(.title.bold());Spacer();Button(ui("取消")){adding=false}.keyboardShortcut(.cancelAction)}
            TextField(ui("貼上 Steam 商店連結或輸入 App ID"),text:$entry).textFieldStyle(.roundedBorder).controlSize(.large)
            if let info=StoreLink.parse(entry) {
                HStack {
                    Image(systemName:"gamecontroller.fill").font(.title).foregroundStyle(.indigo)
                    VStack(alignment:.leading){Text(info.1).bold();Text(ui(info.0=="1067310" ? "免費 · 第一人稱解謎 · 8 GB":"Steam · "+info.0)).foregroundStyle(.secondary)}
                    Spacer()
                    Button(ui(games.contains{$0.steamID==info.0 || (info.0=="1943950" && $0.path==nil && $0.steamID==nil)} ? "查看遊戲":"加入遊戲")){include(info)}.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                }.padding().background(.quaternary,in:RoundedRectangle(cornerRadius:14))
            } else {Text(ui("請貼上 store.steampowered.com/app/ 開頭的完整商店網址。")).foregroundStyle(.secondary)}
            Divider()
            Button {adding=false;DispatchQueue.main.async{add()}} label:{Label(ui("選取本機 Windows 程式（.exe）"),systemImage:"folder")}
        }.padding(26).frame(width:480)
    }
    func steamPage(_ g:Game,_ host:Game,_ id:String)->some View {
        TimelineView(.periodic(from:.now,by:3)){_ in
            let install=installState(host,id)
            let installed=install.ready
            let progress=install.progress
            let running=(playing && activeID==id) || externalRunning.contains(id)
            VStack(alignment:.leading,spacing:20){
                ZStack(alignment:.bottomLeading){
                    LinearGradient(colors:[Color(red:0.06,green:0.09,blue:0.20),.indigo,.cyan],startPoint:.bottomLeading,endPoint:.topTrailing)
                    Image(systemName:"gyroscope").font(.system(size:200,weight:.thin)).foregroundStyle(.white.opacity(0.24)).frame(maxWidth:.infinity,alignment:.trailing).padding(30)
                    if let art=hero(host,id) {GeometryReader{geo in Image(nsImage:art).resizable().scaledToFill().frame(width:geo.size.width,height:geo.size.height).clipped()}}
                    LinearGradient(colors:[.clear,.black.opacity(0.65)],startPoint:.top,endPoint:.bottom)
                    VStack(alignment:.leading,spacing:14){
                        Text(ui("STEAM   /   WINDOWS")).font(.caption.bold()).tracking(2)
                        Text(g.name).font(.system(size:38,weight:.bold)).lineLimit(2)
                        Button {
                            if installed && id != "1067310" {launchGeneric(host,id)} else {sendSteam(host,install.active ? ["steam://open/downloads"] : StoreLink.args(id,installed))}
                        } label:{Label(ui(running ? "遊戲執行中" : installed ? "開始遊戲":install.active ? "查看下載":"安裝遊戲"),systemImage:installed ? "play.fill":"arrow.down.circle.fill").bold().padding(.horizontal,10)}
                        .buttonStyle(.borderedProminent).controlSize(.large).buttonBorderShape(.capsule).tint(.white).foregroundStyle(.black).disabled(pending || playing || running || !externalRunning.isEmpty || stopping || repairing)
                    }.foregroundStyle(.white).padding(28)
                }.clipShape(RoundedRectangle(cornerRadius:22))
                if let progress {
                    ProgressView(value:progress){Text(ui(install.label+" · "+String(Int(progress*100))+"%"))}
                }
                HStack {
                    Label(ui(install.label),systemImage:installed ? "checkmark.circle.fill":"arrow.down.circle")
                    Spacer()
                    if pending {Button(ui("取消")){launchTask?.cancel()}}
                    Button(ui("Steam 商店")){sendSteam(host,["steam://store/"+id])}
                }
                Text(ui(installed ? (id=="1067310" ? (status.isEmpty ? (windowed ? "1280 × 720 視窗模式":"依遊戲設定") : status) : (status.isEmpty ? "已準備好，按開始遊戲即可啟動。" : status)) : install.active ? "依 Steam 最新寫入的資料更新；驗證階段可能沒有百分比。" : "若未出現安裝視窗，請打開 Steam 商店頁面，選擇「開始遊戲」或 Play Game。")).foregroundStyle(.secondary)
            }.padding(22)
        }.task(id:id+String(fetch)){await fetchArt(host,id)}
    }
    func sendSteam(_ host:Game,_ args:[String]){
        if args.starts(with:["-applaunch","1067310"]) {start(host,gravitas:true);return}
        let exe=host.client.appendingPathComponent("steam.exe").path
        guard MetalRuntime.ready && fm.isReadableFile(atPath:exe) else {error="找不到 Windows 版 Steam";return}
        let full=args.prefix(2).elementsEqual(["-applaunch","1943950"]) && !backroomsWindow
        run(host,[exe]+args+(full ? ["-fullscreen"] : args.first=="-applaunch" && (args.dropFirst().first=="1943950" ? backroomsWindow : windowed) && !args.contains("-windowed") ? ["-windowed","-ResX=1280","-ResY=720"] : []),alternate:MetalRuntime.wine,folder:host.metalPrefix)
    }
    func home(_ g:Game)->some View {
        let install=installState(g,"1943950")
        let running=(playing && activeID=="1943950") || externalRunning.contains("1943950")
        return VStack(spacing:18) {
            ZStack(alignment:.bottomLeading){
                LinearGradient(colors:[.indigo,.black],startPoint:.topLeading,endPoint:.bottomTrailing)
                if cover == nil {
                    Image(systemName:"gamecontroller.fill").font(.system(size:120)).foregroundStyle(.white.opacity(0.14))
                        .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topTrailing).padding(32)
                }
                if let art=cover {
                    GeometryReader { geo in
                        Image(nsImage:art).resizable().scaledToFill().frame(width:geo.size.width,height:geo.size.height).clipped()
                    }
                }
                LinearGradient(colors:[.black.opacity(0.04),.black.opacity(0.17),.black.opacity(0.86)],startPoint:.top,endPoint:.bottom)
                VStack(alignment:.leading,spacing:12){
                    Text(ui("STEAM  /  WINDOWS")).font(.caption.bold()).tracking(2).opacity(0.85)
                    Text(g.name).font(.system(size:36,weight:.bold)).lineLimit(1).minimumScaleFactor(0.6)
                    Button {if install.active {sendSteam(g,["steam://open/downloads"])} else {start(g)}} label:{
                        HStack(spacing:8){
                            if pending {ProgressView().controlSize(.small)}
                            else {Image(systemName:g.playable ? "play.fill":"arrow.down")}
                            Text(ui(running ? "遊戲執行中" : pending ? "正在準備" : install.ready ? "開始遊戲":install.active ? "查看下載":"安裝遊戲")).bold()
                        }.padding(.horizontal,12).padding(.vertical,4)
                    }.buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.large).tint(.white).foregroundStyle(.black).disabled(pending || playing || running || !externalRunning.isEmpty || stopping || repairing)
                }.foregroundStyle(.white).padding(30)
            }.frame(minHeight:275,maxHeight:.infinity).clipShape(RoundedRectangle(cornerRadius:22,style:.continuous))
            HStack(spacing:12){
                Image(systemName:"internaldrive.fill").foregroundStyle(.secondary).font(.title2)
                VStack(alignment:.leading,spacing:4){
                    Text(ui(install.label)).font(.headline)
                    if let progress=install.progress {ProgressView(value:progress){Text(String(Int(progress*100))+"%")}}
                    Text(ui(status.isEmpty ? "開始遊戲時會自動檢查 Steam。" : status)).font(.callout).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer()
                if pending { Button(ui("取消")){launchTask?.cancel()} }
                else { Button(ui("開啟 Steam")){metal(g)}.disabled(!MetalRuntime.ready || playing) }
            }.padding(.horizontal,6)
        }.padding(22).onAppear {cover=hero(g)}.task(id:fetch){await fetchArt(g,"1943950")}
    }
    @State var exporting56=false
    @State var exportMessage56=""
    @State var updateURL56:URL?
    @AppStorage("checkUpdates56") var checkUpdates56=true
    @State var tag59=""
    @State var checking59=false
    @State var updateState59=""
    @State var checkID59=UUID()
    @State var dismissed59=false
    @MainActor func checkRelease59() async {
        let request=UUID()
        checkID59=request
        checking59=true
        updateState59=""
        defer {if request==checkID59 {checking59=false}}
        do {
            let tag=try await Updates56.check()
            guard request==checkID59,!Task.isCancelled,let repo=Updates56.repo else{return}
            tag59=tag ?? ""
            updateURL56=tag.flatMap{URL(string:"https://github.com/"+repo+"/releases/tag/"+$0)}
            dismissed59=false
            if tag==nil {updateState59=language=="en" ? "Up to date":"已是最新版本"}
        } catch {
            guard request==checkID59,!Task.isCancelled else{return}
            updateState59=language=="en" ? "Could not read a public release. Try again later.":"無法取得公開發行版本，請稍後重試。"
        }
    }
    @ViewBuilder var updateBanner59:some View {
        if let url=updateURL56,!dismissed59,!playing {
            HStack {
                Image(systemName:"arrow.down.circle.fill").foregroundStyle(Color.accentColor)
                Text((language=="en" ? "New Prism release available · ":"Prism 有新版本 · ")+tag59).bold()
                Spacer()
                Button(language=="en" ? "Remind next launch":"下次啟動提醒"){dismissed59=true}
                Link(ui("查看新版"),destination:url)
            }.padding(12).background(.regularMaterial)
        }
    }
    func recovery56(_ host:Game)->some View {
        Section(ui("本機備份")) {
            Button(ui("匯出已知存檔")) {
                exporting56=true
                exportMessage56=""
                let prefix=host.metalPrefix
                Task { @MainActor in
                    defer {exporting56=false}
                    do {
                        let url=try await Task.detached(priority:.utility) {
                            try Setup56.idle()
                            return try Setup56.snapshot(prefix,Bootstrap.home.appendingPathComponent("SaveExports"))
                        }.value
                        NSWorkspace.shared.activateFileViewerSelecting([url])
                        exportMessage56="已在 Finder 顯示備份。"
                    } catch {exportMessage56=error.localizedDescription}
                }
            }.disabled(exporting56 || playing || pending || !externalRunning.isEmpty || setupTask != nil)
            Text(ui("僅匯出 Steam remote 和 PrismClean 的 SaveGames，請先結束 Steam 和遊戲。")).font(.caption)
            if exporting56 {ProgressView()}
            if !exportMessage56.isEmpty {Text(ui(exportMessage56)).textSelection(.enabled)}
            if Updates56.repo != nil {
                Toggle(ui("啟動時向 GitHub 檢查更新"),isOn:$checkUpdates56)
                HStack {
                    Button(language=="en" ? "Check now":"立即檢查更新"){Task {await checkRelease59()}}.disabled(checking59)
                    if checking59 {ProgressView().controlSize(.small)}
                    if let url=updateURL56 {Link(ui("查看新版")+" "+tag59,destination:url)}
                }
                if !updateState59.isEmpty {Text(updateState59).font(.caption)}
            }
        }
    }
    @ViewBuilder func feedback56(_ g:Game,_ id:String)->some View {
                    if !Profile.known(id) && !Profile.legacy && record(id).last != nil {Menu(ui("回報遊戲相容性")){
                        Button(ui("清除失敗紀錄供下次重測")) {
                            tests55.removeAll()
                            updateRecord(id){$0.failed=nil;$0.rejected56=nil;$0.knownFault=nil;$0.issue=nil}
                        }.disabled(playing || pending)
                        Button(ui("可以正常遊玩")) {if let last=record(id).last {updateRecord(id){$0.verified=last;$0.rejected56=nil;$0.failed=nil;$0.knownFault=nil;$0.result="使用者確認可遊玩"};GameMonitor.write(id:id,inspection:GameMetadata.inspect(g.client,id),backend:last,result:"使用者確認可遊玩")}}
                        ForEach(["白畫面","黑畫面","無視窗"],id:\.self){issue in
                            Button(ui(issue)){
                                guard let last=record(id).last else{return}
                                var current=GameMetadata.inspect(g.client,id)
                                current.session=record(id).session ?? ""
                                updateRecord(id){$0.issue=issue;$0.result="使用者回報 · "+issue;$0.reject56(last)}
                                GameMonitor.write(id:id,inspection:current,backend:last,result:"使用者回報 · "+issue)
                                status="已記錄 · "+issue
                            }
                        }
                        Button(ui("無法正常遊玩")) {if let last=record(id).last {updateRecord(id){$0.reject56(last);$0.result="使用者確認失敗"};GameMonitor.write(id:id,inspection:GameMetadata.inspect(g.client,id),backend:last,result:"使用者回報失敗（含白畫面）");status=record(id).choice == .auto ? "已記錄；若為已知底層錯誤，不會自動重試；可查看診斷。" : "已記錄；手動模式請在遊戲設定選擇其他後端。"}}
                    }}

    }
    func options(_ g:Game,_ id:String)->some View {
        Group {
            VStack(alignment:.leading,spacing:16){
                HStack {Text(ui("遊戲設定")).font(.title2.bold());Spacer();Button(ui("完成")){settings=false}.keyboardShortcut(.defaultAction)}
                Form {
                    languagePicker
                    Section("Prism") {
                        LabeledContent(language=="en" ? "Version":"版本",value:Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "—")
                        Button(language=="en" ? "First launch & security…" : "首次開啟與安全性說明…"){_ = setupGuide62(start:false)}
                        Button {showFeedback60=true} label:{Label(language=="en" ? "Write feedback…":"撰寫回饋…",systemImage:"bubble.left")}
                    }
                    recovery56(g)
                    Section(ui("遊戲")){
                        Toggle(ui("視窗模式"),isOn:id=="1943950" ? $backroomsWindow : $windowed)
                        if Profile.known(id) {
                            Toggle(ui("自動鎖定滑鼠"),isOn:$confinePointer).disabled(!(id=="1943950" ? backroomsWindow : windowed))
                            if (id=="1943950" ? backroomsWindow : windowed) && confinePointer {Text(ui("遊戲視窗取得焦點後自動限制；F8 或 Esc 暫停／恢復，切換 App 自動解除。")).font(.caption).foregroundStyle(.secondary)}
                            Toggle(ui("顯示效能資訊"),isOn:$hud)
                        }
                        if Profile.legacy && id=="1943950" && captureFix {
                            Toggle(ui("使用麥克風"),isOn:$microphone).disabled(pending || playing)
                        }
                    }
                    Section(ui("遊戲庫")){
                        Toggle(ui("自動下載遊戲封面"),isOn:$fetch)
                        if id=="1943950" && fm.fileExists(atPath:saves(g).path) {
                            Button(ui("顯示遊戲存檔")){NSWorkspace.shared.open(saves(g))}
                        }
                    }
                    DisclosureGroup(ui("進階與疑難排解")){
                        if !Profile.known(id) && !Profile.legacy {
                            let inspection=GameMetadata.inspect(g.client,id)
                            Picker(ui("圖形後端"),selection:Binding(get:{let chosen=record(id).choice;return GraphicsBackend.options(id:id,unity:inspection.engine=="Unity",arch:inspection.arch).contains(chosen) ? chosen:.auto},set:{v in updateRecord(id){$0.choice=v}})){
                                ForEach(GraphicsBackend.options(id:id,unity:inspection.engine=="Unity",arch:inspection.arch),id:\.self){Text(ui($0.title)).tag($0)}
                            }.disabled(playing || pending || inspection.exe==nil || inspection.steamOnly)
                            LabeledContent(ui("要求的後端"),value:ui(backend(id,g).title))
                            if inspection.engine=="Unity" {Toggle(ui("本機 Unity 診斷紀錄"),isOn:$unityTrace)}
                            LabeledContent(ui("觀測後端"),value:ui(record(id).observed ?? "未知"))
                            LabeledContent(ui("遊戲引擎"),value:ui(inspection.engine))
                            LabeledContent(ui("執行檔"),value:ui(inspection.arch))
                            LabeledContent(ui("圖形 API"),value:ui(inspection.apiDescription))
                            if !Profile.legacy && Bundle.main.url(forResource:"cpu-i686",withExtension:"exe",subdirectory:"DiagnosticsLab") != nil {
                                Button(ui(probeRunning ? "正在檢查架構…" : "檢查 32 / 64 位元相容性")){runArchitectureProbe(g,id)}.disabled(probeRunning || playing || pending || repairing)
                                if probeRunning {
                                    Button(language=="en" ? "Cancel test":"取消測試"){worker57?.cancel()}
                                } else if let api=Route55.api[id] {
                                    Button("x86 · Direct3D "+api+(language=="en" ? " · Test for this session":" · 本次工作階段測試")){runArchitectureProbe(g,id,target:api)}
                                        .disabled(playing || pending || repairing || !externalRunning.isEmpty)
                                    Text(language=="en" ? "Manual tests may show Wine setup windows. Results apply until you quit Prism.":"手動測試可能顯示 Wine 設定視窗，測試結果沿用至退出 Prism。").font(.caption)
                                }
                                if !probeResult.isEmpty {Text(ui(probeResult)).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)}
                                Text(ui("使用獨立測試環境，不修改 Steam、存檔或正在使用的 Wine 元件。")).font(.caption).foregroundStyle(.secondary)
                            }
                            if activeID==id && monitor != nil {
                                Button(ui("停止監控，保留遊戲")){
                                    cancelMonitor()
                                    playing=false;activeID="";genericExe=nil
                                    status="已取消監控，遊戲未被關閉。"
                                    updateRecord(id){$0.result=status}
                                }
                            }
                            if record(id).routeRevision==54,let verified=record(id).verified {LabeledContent(ui("已確認可遊玩"),value:ui(verified.title))}
                            Text(ui("預設自動選擇，優先使用已確認的設定。不會強制關閉仍在載入的遊戲。")) .font(.caption).foregroundStyle(.secondary)
                        }
                    feedback56(g,id)
                        Toggle(ui("啟動失敗時重試一次"),isOn:$recover)
                        if id=="1943950" {
                            Toggle(ui("使用後室相容設定"),isOn:$captureFix).disabled(pending || playing)
                            if activeID=="1943950" {
                                Menu(ui("記錄本次遊玩問題")){
                                    ForEach(["死亡白畫面","觀戰白畫面","多人回溯","滑鼠離開視窗","語音異常"],id:\.self){issue in
                                        Button(ui(issue)){
                                            var info=GameMetadata.inspect(g.client,id)
                                            info.session=backroomsSession
                                            GameMonitor.write(id:id,inspection:info,backend:.dxmt,result:"使用者回報 · "+issue+" · "+connectionEvidence(g))
                                            status="已記錄 · "+issue
                                        }
                                    }
                                }
                            }
                            Toggle(ui("觀戰曝光測試（僅本次啟動）"),isOn:$exposureTrial).disabled(pending || playing || !captureFix)
                            if exposureTrial {Text(ui("嘗試停用自動曝光與泛光。遊戲可能忽略此參數，尚未驗證白屏改善。")).font(.caption)}
                            Toggle(ui("觀戰白畫面診斷"),isOn:$spectatorDiagnostics).disabled(pending || playing || !captureFix)
                            if spectatorDiagnostics {Text(ui("下次直接啟動後室時記錄圖形、音效及媒體警告，不改動相容性設定。白畫面出現時，請返回 Prism 查看診斷。")).font(.caption).foregroundStyle(.secondary)}
                            Text(ui("切換後會使用不同的存檔資料夾。")).font(.caption)
                        }
                    Section(ui("Steam 疑難排解")){
                        if !Profile.legacy {
                            Button(ui("檢查並修復執行環境")){settings=false;prepare(g)}
                                .disabled(pending || playing || repairing || probeRunning || exporting56 || !externalRunning.isEmpty)
                        }
                        Button(ui("重新開啟 Steam")){restartClient(g)}
                            .disabled(repairing || playing || pending || !fm.fileExists(atPath:g.client.appendingPathComponent("steam.exe").path))
                        Text(ui(status)).foregroundStyle(.secondary)
                    }
                    if Profile.legacyRoot != nil {
                        Section(ui("相容性環境")){
                            Text(ui(Profile.legacy ? "目前保留原本已驗證的遊戲環境。新版引擎使用獨立遊戲庫，不會刪除舊存檔。" : "目前使用新版引擎，舊遊戲環境仍保留。"))
                            Button(ui(Profile.legacy ? "切換到 Prism 1.4 引擎（重開 App）" : "切回舊版環境（重開 App）")){
                                UserDefaults.standard.set(Profile.legacy,forKey:"preferPrism140")
                                status="請先退出 Steam 和遊戲，再重新開啟 Prism。"
                                settings=false
                            }.disabled(pending || playing || repairing || setupTask != nil)
                        }
                    }
                    Section(ui("執行環境")){
                        LabeledContent(ui("遊戲引擎環境"),value:ui(BackroomsRuntime.ready ? "DXMT · 已就緒":"找不到相容元件"))
                        LabeledContent(ui("Steam"),value:ui(MetalRuntime.ready ? (Profile.legacy ? "D3DMetal · 已就緒":"Wine + DXMT · 已就緒"):"找不到執行環境"))
                        HStack{
                            Button(ui("環境資料夾")){NSWorkspace.shared.open(g.metalPrefix)}
                            Button(ui("舊共用紀錄")){NSWorkspace.shared.activateFileViewerSelecting([g.metalPrefix.appendingPathComponent("wine.log")])}
                            Button(ui("最新遊戲紀錄")){if let url=CompatibilityLab.latestLog(id:id) {NSWorkspace.shared.activateFileViewerSelecting([url])} else {status="尚未建立此遊戲的獨立紀錄。"}}.disabled(CompatibilityLab.latestLog(id:id)==nil)
                            Button(ui("Steam 紀錄")){NSWorkspace.shared.activateFileViewerSelecting([g.metalPrefix.appendingPathComponent("steam-prism.log")])}
                            Button(ui("遊戲診斷")){NSWorkspace.shared.open(Bootstrap.home.appendingPathComponent("Diagnostics"))}
                        }
                    }
                    }
                }.formStyle(.grouped)
            }.padding(20).frame(width:510,height:580)
            .sheet(isPresented:$showFeedback60){Feedback60(english:language=="en")}
        }
    }
    func hero(_ g:Game,_ id:String="1943950") -> NSImage? {
        let cache = g.client.appendingPathComponent("appcache/librarycache/"+id)
        let _ = revision
        let entries=[cache]+((try? fm.contentsOfDirectory(at:cache,includingPropertiesForKeys:nil)) ?? [])
        for sub in entries {
            if let art = NSImage(contentsOf:sub.appendingPathComponent("library_hero.jpg")) {return art}
        }
        if let img=NSImage(contentsOf:artwork(id)){return img}
        for sub in entries {
            if let img=NSImage(contentsOf:sub.appendingPathComponent("header.jpg")){return img}
        }
        return nil
    }
    @State var busy = Set<UUID>()

    @State var error = ""
    @Environment(\.openURL) var browse
    @State var libraryLocked56=false
    func save(){ guard !libraryLocked56 else{return};data = (try? JSONEncoder().encode(games)) ?? data }
    func choose(_ executable: Bool = true) -> URL? {
        let panel = NSOpenPanel()
        if executable { panel.allowedContentTypes = [UTType(filenameExtension:"exe")!] }
        panel.prompt = executable ? "選取 Windows 程式" : "選取 Wine"
        return panel.runModal() == .OK ? panel.url : nil
    }
    func add(){
        guard let url = choose() else { return }
        importGame(url)
    }
    func importGame(_ url:URL){
        if let existing=games.first(where:{$0.path==url.path}){query="";selection=existing.id;return}
        let game = Game(name:url.deletingPathExtension().lastPathComponent,path:url.path)
        games.append(game); save(); query = ""; selection = game.id
    }
    func metal(_ game:Game, stop:Bool = false,play:Bool = false) {
        guard MetalRuntime.ready else {error = "請先完成遊戲環境設定。"; return}
        if play && game.playable && game.path == nil && captureFix && BackroomsRuntime.ready {
            guard !microphone || BackroomsRuntime.voiceReady else {error="找不到語音元件。請確認 voice 引擎已安裝，或在設定中暫時關閉麥克風。";return}
            let command = BackroomsRuntime.command(game,windowed:backroomsWindow) + (exposureTrial ? ["-ExecCmds=r.EyeAdaptationQuality 0,r.BloomQuality 0"] : [])
            guard fm.isReadableFile(atPath:command[0]) else {error="請先在 Steam 確認遊戲安裝位置。";return}
            do {try BackroomsRuntime.display(game,windowed:backroomsWindow)}
            catch {self.error="無法更新遊戲視窗設定。"+error.localizedDescription;return}
            exposureTrial=false
            run(game,command,alternate:BackroomsRuntime.launchEngine(microphone:microphone),folder:game.metalPrefix)
            return
        }
        sendSteam(game,stop ? ["-shutdown"] : play ? StoreLink.args("1943950",game.playable) : [])
    }
    func run(_ game:Game,_ args:[String],alternate:String? = nil,folder:URL? = nil,gravitas:Bool = false,attempt:Int = 0,compatID:String? = nil,compatMode:GraphicsBackend = .wined3d,launchLog:URL? = nil){
        guard let engine = alternate else { return }
        do {
            try fm.createDirectory(at:folder ?? game.prefix,withIntermediateDirectories:true)
            let client = (game.trial != nil || (!Profile.legacy && args[0].lowercased().hasSuffix("/steam.exe"))) && !args.contains("-shutdown")
            let isBackrooms = !gravitas && args[0].lowercased().hasSuffix("/backrooms.exe")
            let collectSpectator = isBackrooms && spectatorDiagnostics
            var diagnosticLog:URL?
            if collectSpectator {
                guard let url=CompatibilityLab.privateLog(id:"1943950") else {throw SetupProblem("無法建立後室觀戰診斷日誌；可關閉診斷後重新啟動。")}
                diagnosticLog=url
            }
            let log = diagnosticLog ?? launchLog ?? (folder ?? game.prefix).appendingPathComponent(client ? "steam-prism.log":"wine.log")
            if !fm.fileExists(atPath:log.path){ fm.createFile(atPath:log.path,contents:nil) }
            let handle = try FileHandle(forWritingTo:log)
            try handle.seekToEnd()
            let task = Process()
            task.executableURL = URL(fileURLWithPath:engine)
            task.arguments = args
            task.currentDirectoryURL = URL(fileURLWithPath:args[0]).deletingLastPathComponent()
            var env = ProcessInfo.processInfo.environment
            if alternate != nil {
                if Profile.legacy {env["CX_APPLEGPTK_LIBD3DSHARED_PATH"] = MetalRuntime.shared}
                env["WINE_SIMULATE_WRITECOPY"] = "1"
                env["WINEDEBUG"] = "-all"
                env["WINEDLLOVERRIDES"] = "mscoree,mshtml=d"
            }
            if !Profile.legacy {PatchedRuntime.configure(&env,wine:engine)}
            if let compatID {
                CompatibilityLab.configure(&env,wine:engine,id:compatID,mode:compatMode)
            }
            if let compatID {
                let marker="PRISM-25-64 · AppID "+compatID+" · "+compatMode.rawValue+" · "+Date().description+"\n"
                try handle.write(contentsOf:Data(marker.utf8))
            }
            if client {
                let marker="\nPRISM-140 Steam "+SteamIsolation.mode61+" "+Date().description+"\n"
                try handle.write(contentsOf:Data(marker.utf8))
            }
            let isGame = gravitas || (alternate != nil && args[0].hasSuffix("/Backrooms.exe"))
            let voiceLaunch = isGame && !gravitas && alternate == BackroomsRuntime.voiceWine
            if isGame {BackroomsRuntime.configure(&env,voice:voiceLaunch,appID:gravitas ? "1067310":"1943950")}
            if collectSpectator {
                env["WINEDEBUG"]=BackroomsSpectatorDiagnostics.channels
                let header="PRISM-25-64 SPECTATOR_DIAGNOSTICS · "+ISO8601DateFormatter().string(from:Date())+" · requested DX11 · "+(Profile.legacy ? "legacy runtime":SteamIsolation.mode61)+"\n"
                try handle.write(contentsOf:Data(header.utf8))
            }
            env["WINEPREFIX"] = (folder ?? game.prefix).path
            env["PATH"] = URL(fileURLWithPath:engine).deletingLastPathComponent().path + ":" + (env["PATH"] ?? "/usr/bin:/bin")
            let currentID=gravitas ? "1067310":"1943950"
            if isGame {env["MTL_HUD_ENABLED"] = hud && attempt==0 ? "1":"0"}
            let launched=Date()
            if isBackrooms {
                incident56=""
                backroomsSession=diagnosticLog?.deletingPathExtension().lastPathComponent ?? UUID().uuidString
                backroomsConnectionStart=GameMonitor.cursor(game.client.appendingPathComponent("logs/connection_log.txt"))
                backroomsConnectionReport=""
            }
            task.environment = env
            task.standardOutput = handle; task.standardError = handle
            task.terminationHandler = { p in
                DispatchQueue.main.async {
                    busy.remove(game.id)
                    if isGame {
                        if isBackrooms {watch58?.cancel();backroomsConnectionReport=connectionEvidence(game)}
                        playing=false
                        activeID=""
                        status="遊戲已結束"
                        if !args.contains("-fullscreen") && !stopRequested && !stopping && p.terminationReason == .exit && Profile.retry(enabled:recover,attempt:attempt,code:p.terminationStatus,seconds:Date().timeIntervalSince(launched)) {
                            let next=args.filter{arg in !["-windowed","-ResX=","-ResY=","-WinX=","-WinY="].contains(where:{arg.hasPrefix($0)})} + Profile.window(true)
                            pending=true
                            status="啟動失敗，3 秒後以 960 × 540 視窗重試一次…"
                            launchTask=Task { @MainActor in
                                do {
                                    try await Task.sleep(nanoseconds:3_000_000_000)
                                    let session=try await Session.probe(game)
                                    try Task.checkCancellation()
                                    pending=false
                                    guard session.steam && !session.game else {status="已略過重試，請檢查 Steam 與遊戲狀態。";return}
                                    run(game,next,alternate:engine,folder:folder,gravitas:gravitas,attempt:1)
                                } catch {pending=false;status="已停止重試"}
                            }
                            return
                        }
                    }
                    if let compatID,activeID==compatID,record(compatID).session==launchLog?.deletingPathExtension().lastPathComponent {genericExit=p.terminationStatus}
                    if compatID == nil && p.terminationStatus != 0 && !(isGame && stopRequested) { error = (gravitas ? "Gravitas":game.name) + " 程序結束，回傳代碼 " + String(p.terminationStatus) + "。請查看環境中的 " + log.lastPathComponent + "。" }
                }
            }
            try task.run(); if isBackrooms {beginIncidentWatch(collectSpectator ? diagnosticLog:nil)}; busy.insert(game.id); status = args.contains("-nosound") ? "已送出無音效測試要求" : args.contains("steam://install/1943950") ? "請在 Steam 確認安裝" : args.contains("-shutdown") ? "已要求 Steam 結束" : "已送出啟動要求 · " + (args.count == 1 && game.path==nil ? "Steam" : game.name)
            if isGame {stopRequested=false;playing=true;activeID=currentID; status=attempt==1 ? "已重試 · 960 × 540 · 效能顯示已關閉" : voiceLaunch ? "遊戲已啟動，已允許使用麥克風。" : "遊戲已啟動，請稍候。"}
            else if pending {status="正在等候 Steam 登入…"}
            if isGame && confinePointer && args.contains("-windowed"),
               let tool=Bundle.main.url(forResource:"Pointer",withExtension:"exe") {
                let pointer=Process()
                pointer.executableURL=task.executableURL
                pointer.arguments=[tool.path]
                var pointerEnv=env
                if collectSpectator {pointerEnv["WINEDEBUG"]="-all"}
                pointer.environment=pointerEnv
                pointer.currentDirectoryURL=folder
                pointer.standardOutput=handle
                pointer.standardError=handle
                pointer.terminationHandler={ proc in
                    if proc.terminationStatus != 0 {
                        DispatchQueue.main.async {if playing {status="滑鼠限制未啟動，遊戲仍可繼續。"}}
                    }
                }
                do {try pointer.run()} catch {status="無法啟動滑鼠限制，遊戲仍可繼續。"}
            }
        } catch { self.error = error.localizedDescription }
    }
    @State var needsSetup56=false
    @State var setupID56=UUID()
    @State var setupTask:Task<Void,Never>?


    @State var repairing=false
    @State var stopping=false
    @State var stopRequested=false
    @State var confirmStopGame=false
    @State var confirmStopSteam=false
    @State var confirmForce=false
    
    func targetForStop(_ host:Game)->Game {
        return host
    }
    func stopEngine(_ t:Game)->String {
        return t.path != nil ? BackroomsRuntime.launchEngine(microphone:microphone) : MetalRuntime.wine
    }
    func stopFolder(_ t:Game)->URL {t.path != nil ? t.prefix : t.metalPrefix}
    func stopSteam(_ host:Game,force:Bool=false){
        guard !stopping && !repairing && setupTask==nil else{return}
        stopping=true;stopRequested=true
        launchTask?.cancel()
        let t=targetForStop(host)
        Task { @MainActor in
            defer{stopping=false;revision+=1}
            do {
                let exe=t.client.appendingPathComponent("steam.exe")
                if force {
                    cancelMonitor();genericExe=nil
                    try await scopedCommand(t,["-k"],server:true)
                    playing=false;activeID=""
                    status="已送出結束此 Steam 環境的要求。"
                } else {
                    guard !playing && externalRunning.isEmpty else{status="請先結束遊戲。";return}
                    try await scopedCommand(t,[exe.path,"-shutdown"])
                    status="已送出 Steam 結束要求。如果仍卡住，使用強制結束環境。"
                }
            } catch {status="未能結束 Steam · "+error.localizedDescription;self.error=status}
        }
    }
    func stopGame(_ host:Game){
        guard !stopping && !repairing && setupTask==nil else{return}
        launchTask?.cancel()
        let selected=games.first{$0.id==selection}
        let local = activeID.isEmpty && selected?.path != nil
        let t=local ? selected! : host
        let externalID=selected?.steamID.flatMap{externalRunning.contains($0) ? $0:nil} ?? (externalRunning.count==1 ? externalRunning.first:nil)
        let externalExe=externalID.flatMap{GameMetadata.inspect(host.client,$0).exe?.lastPathComponent}
        let names=(genericExe ?? externalExe).map{StopTargets.images(activeID:"",selectedID:nil,localPath:$0)} ?? StopTargets.images(activeID:activeID,selectedID:selected?.steamID,localPath:local ? selected?.path:nil)
        guard !names.isEmpty else{status="請先在 Steam 遊戲頁面使用停止。此遊戲尚無專用結束設定。";return}
        stopping=true;stopRequested=true
        Task { @MainActor in
            defer{stopping=false;revision+=1}
            var success=false
            for name in names {
                do {try await scopedCommand(t,["taskkill.exe","/IM",name,"/T","/F"]);success=true} catch {}
            }
            if success {cancelMonitor();genericExe=nil;playing=false;activeID="";status="已送出結束遊戲要求。Steam 保持開啟。"}
            else {status="未找到對應遊戲程序，或遊戲已退出。"}
        }
    }
    func scopedCommand(_ target:Game,_ args:[String],server:Bool=false) async throws {
        let wine=stopEngine(target)
        let folder=stopFolder(target)
        guard fm.fileExists(atPath:folder.appendingPathComponent("system.reg").path) else{throw SetupProblem("找不到現有執行環境")}
        let p=Process()
        p.executableURL=URL(fileURLWithPath:server ? URL(fileURLWithPath:wine).deletingLastPathComponent().appendingPathComponent("wineserver").path:wine)
        p.arguments=args
        var env=ProcessInfo.processInfo.environment
        env["WINEPREFIX"]=folder.path
        env["WINEDEBUG"]="-all"
        env["WINE_SIMULATE_WRITECOPY"]="1"
        if target.trial=="Sake" || Profile.legacy {env["CX_APPLEGPTK_LIBD3DSHARED_PATH"]=MetalRuntime.shared}
        if !Profile.legacy {PatchedRuntime.configure(&env,wine:wine)}
        p.environment=env
        p.standardOutput=FileHandle.nullDevice;p.standardError=FileHandle.nullDevice
        try p.run()
        for _ in 0..<40 {
            if !p.isRunning {break}
            try await Task.sleep(nanoseconds:250_000_000)
        }
        if p.isRunning {p.terminate();throw SetupProblem("結束要求逾時")}
        guard p.terminationStatus==0 else{throw SetupProblem("回傳代碼 "+String(p.terminationStatus))}
    }
    func restartClient(_ host:Game){
        guard !pending && !playing && !repairing else{return}
        repairing=true
        status="正在檢查 Steam…"
        Task { @MainActor in
            defer{repairing=false}
            do{
                let before=try await Session.probe(host)
                guard !before.game else {status="請先退出遊戲。";return}
                if before.steam || before.web {
                    status="正在等候 Steam 正常退出…"
                    sendSteam(host,["-shutdown"])
                    var stopped=false
                    for _ in 0..<12 {
                        try await Task.sleep(nanoseconds:2_000_000_000)
                        let now=try await Session.probe(host)
                        if !now.steam && !now.web && !now.game {stopped=true;break}
                    }
                    guard stopped else {status="Steam 尚未退出。請從 Steam 選單退出後再按一次。";return}
                }
                try await Task.sleep(nanoseconds:1_000_000_000)
                sendSteam(host,[])
                if error.isEmpty {status="已要求重新開啟 Steam。"}
            } catch {status="Steam 修復未完成 · "+error.localizedDescription;self.error=status}
        }
    }
    @State var installingSteam=false
    @State var fallback=false
    @AppStorage("prismOpenedSetupGuide62") private var sawGuide62=false
    private func setupGuide62(start:Bool)->Bool {
        let en=language=="en"
        let alert=NSAlert()
        alert.messageText=en ? "Opening Prism and Wine for the first time" : "首次開啟 Prism 和 Wine"
        alert.informativeText=en ? "For a verified official download blocked as an unidentified developer, go to System Settings → Privacy & Security → Open Anyway." : "若官方下載的檔案因無法驗證開發者而被阻擋，請到「系統設定」→「隱私權與安全性」→「強制開啟」。"
        alert.addButton(withTitle:start ? (en ? "Continue Setup":"繼續設定") : (en ? "Done":"完成"))
        if start {alert.addButton(withTitle:en ? "Cancel":"取消").keyEquivalent="\u{1b}"}
        return alert.runModal() == .alertFirstButtonReturn
    }
    func prepare(_ host:Game,_ folder:URL?=nil,manual:URL?=nil) {
        guard setupTask==nil,!probeRunning,!exporting56,!playing,!pending,!repairing,!stopping,externalRunning.isEmpty else{return}
        if !sawGuide62 {
            guard setupGuide62(start:true) else{return}
            sawGuide62=true
        }
        let token=UUID()
        setupID56=token
        error=""
        tests55.removeAll();generalProbe55=""
        status="正在檢查環境…"
        setupTask=Task { @MainActor in
            defer{setupID56=UUID();setupTask=nil;installingSteam=false;revision+=1}
            do {
                try EnvironmentCheck.platform()
                try await Setup56.rosetta {status=$0}
                try Task.checkCancellation()
                let steamFile=host.client.appendingPathComponent("steam.exe")
                let exists56=fm.fileExists(atPath:steamFile.path)
                let newClient = !exists56 || (try? Setup56.validatePE(steamFile)) == nil
                if exists56 && newClient {
                    try Setup56.idle()
                    let attrs=try fm.attributesOfItem(atPath:steamFile.path)
                    guard (attrs[.type] as? FileAttributeType) == .typeRegular else {throw SetupProblem("Unexpected Steam path")}
                    try fm.copyItem(at:steamFile,to:steamFile.appendingPathExtension("backup-"+UUID().uuidString))
                }
                if !Profile.legacy {
                    try await Bootstrap.install(from:folder){message in
                        DispatchQueue.main.async {if setupID56==token && !installingSteam {status="1 / 3　"+ui(message)}}
                    }

                }
                try Task.checkCancellation()
                setupID56=UUID()
                status="正在檢查 Wine…"
                try await EnvironmentCheck.probe(MetalRuntime.wine)
                if newClient {
                    let downloadID=UUID()
                    setupID56=downloadID
                    status="2 / 3　正在下載 Steam…"
                    let file:URL
                    if let manual {file=manual}
                    else {file=try await Bootstrap.steamInstaller {message in
                        DispatchQueue.main.async {if setupID56==downloadID && !installingSteam {status="2 / 3　"+ui(message)}}
                    }}
                    try Task.checkCancellation()
                    installingSteam=true
                    status="3 / 3　正在安裝 Steam…"
                    try await Bootstrap.setupSteam(file,wine:MetalRuntime.wine,prefix:host.metalPrefix,shared:Profile.legacy ? MetalRuntime.shared:nil)
                }
                try Task.checkCancellation()
                try Setup56.validatePE(steamFile)
                needsSetup56=false
                scan(host)
                sendSteam(host,[])
                if error.isEmpty {status="請在 Steam 登入，安裝完成的遊戲會自動加入。"}
            } catch is CancellationError {status="已取消"}
            catch {needsSetup56=true;status=error.localizedDescription;fallback = !status.contains("Rosetta")}
        }
    }
    func welcome(_ host:Game)->some View {
        VStack(spacing:18){
            Image(nsImage:NSApplication.shared.applicationIconImage).resizable().frame(width:88,height:88)
            Text(ui("歡迎使用 Prism")).font(.largeTitle.bold())
            Text(ui("自動準備遊戲環境並安裝 Windows 版 Steam。\n登入後，就能從 Steam 安裝你的遊戲。")).multilineTextAlignment(.center).foregroundStyle(.secondary)
            if setupTask != nil {
                ProgressView()
                if !installingSteam {Button(ui("取消")){setupTask?.cancel()}}
            } else {
                Button(needsSetup56 ? (language=="en" ? "Retry Setup":"重試設定") : ui("設定並開啟 Steam")){prepare(host)}.controlSize(.large).buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                Button(language=="en" ? "Help opening Prism or Wine" : "Prism 或 Wine 無法開啟？"){_ = setupGuide62(start:false)}.buttonStyle(.link)
                DisclosureGroup(ui("其他安裝方式"),isExpanded:$fallback){
                    HStack {
                        if !Profile.legacy && !Bootstrap.valid(Bootstrap.runtime) {
                            Button(ui("匯入元件資料夾…")){
                                let p=NSOpenPanel();p.canChooseFiles=false;p.canChooseDirectories=true
                                if p.runModal() == .OK,let u=p.url {prepare(host,u)}
                            }
                            ForEach(Bootstrap.packages.map{$0.0},id: \.self){link in Link(link.contains("dxmt") ? "DXMT":"Wine",destination:URL(string:link)!)}
                        } else {
                            Link(ui("下載 Steam"),destination:Bootstrap.steamURL)
                            Button(ui("選擇 SteamSetup.exe…")){
                                guard let file=choose(),file.lastPathComponent.lowercased()=="steamsetup.exe" else{return}
                                prepare(host,manual:file)
                            }
                        }
                    }.padding(.top,8)
                }.frame(maxWidth:355)
            }
            Text(ui(status)).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
        }.padding(26)
    }
    func scan(_ host:Game){
        var changed=false
        let dir=host.client.appendingPathComponent("steamapps")
        for f in ((try? fm.contentsOfDirectory(atPath:dir.path)) ?? []).sorted() where f.hasPrefix("appmanifest_") && f.hasSuffix(".acf") {
            let id=String(f.dropFirst(12).dropLast(4))
            guard !hiddenIDs.split(separator:",").contains(Substring(id)),StoreLink.parse(id)?.0==id,id != "228980",let title=GameMetadata.title(host.client,id) else{continue}
            if id=="1943950" {
                if !games.contains(where:{$0.path==nil && ($0.steamID==nil || $0.steamID==id)}) {
                    games.append(Game(name:title));changed=true
                }
                continue
            }
            if let i=games.firstIndex(where:{$0.steamID==id}) {
                if games[i].name != title {games[i].name=title;changed=true}
            } else {games.append(Game(name:title,steamID:id));changed=true}
        }
        for i in games.indices {if let id=games[i].steamID,let title=GameMetadata.title(host.client,id),games[i].name != title {games[i].name=title;changed=true}}
        if changed {save()}
        let ids=Set(games.compactMap{$0.steamID}).union(["1943950"])
        let next=Dictionary(uniqueKeysWithValues:ids.map{($0,StoreLink.snapshot(host,$0))})
        if selection==nil && !games.isEmpty {selection=games.first?.id}
        if next != installStates {installStates=next;revision+=1}
        else if changed {revision+=1}
    }
    @ViewBuilder func detail(_ g:Game,_ host:Game)->some View {
        let _=revision
        if Profile.legacy && !MetalRuntime.ready && g.path==nil {Text(ui("找不到舊版 Steam 引擎。請保留原本的 Sake 執行環境。"))} else if needsSetup56 || setupTask != nil || (!Profile.legacy && !Bootstrap.valid(Bootstrap.runtime)) || (g.path==nil && !fm.fileExists(atPath:host.client.appendingPathComponent("steam.exe").path)) {
            welcome(host)
        } else if let path=g.path {
            VStack(spacing:18){
                Image(systemName:"gamecontroller.fill").font(.largeTitle)
                Text(g.name).font(.title.bold())
                Text(path).textSelection(.enabled)
                Text(ui("只執行可信任的程式。Wine 無法隔離惡意程式。"))
                Button(ui("啟動")){run(g,[path],alternate:Profile.legacy ? BackroomsRuntime.voiceWine : BackroomsRuntime.wine)}.buttonStyle(.borderedProminent).disabled(busy.contains(g.id))
                Text(ui(status))
            }.padding()
        } else if let id=g.steamID {steamPage(g,host,id)}
        else {home(g)}
    }
    private func removeFromList59(_ game:Game) {
        if let id=game.steamID {hiddenIDs+=","+id}
        games.removeAll{$0.id==game.id}
        if selection==game.id {selection=games.first?.id}
        save()
    }
    private var searching:Bool {!LibrarySearch.key(query).isEmpty}
    private func chooseResult(_ game:Game) {
        selection=game.id
        query=""
    }
    private var searchPane:some View {
        let hits=LibrarySearch.results(games,query)
        return VStack(alignment:.leading,spacing:16) {
            HStack {
                Text(ui("搜尋結果")+" (\(hits.count))").font(.title2.bold())
                Spacer()
                Button(ui("清除搜尋")){query=""}
            }
            if hits.isEmpty {
                Spacer()
                Label(ui("遊戲庫中找不到符合的遊戲"),systemImage:"magnifyingglass")
                    .frame(maxWidth:.infinity).foregroundStyle(.secondary)
                Spacer()
            } else {
                List(hits){ game in
                    Button {chooseResult(game)} label:{
                        HStack {
                            Label(game.name,systemImage:"gamecontroller")
                            Spacer()
                            Text(game.path.map{URL(fileURLWithPath:$0).lastPathComponent} ?? "Steam · "+(game.steamID ?? "1943950")).foregroundStyle(.secondary)
                            Image(systemName:"chevron.right")
                        }.padding(.vertical,6).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
            if let url=LibrarySearch.store(query) {Link(ui("前往 Steam 商店搜尋"),destination:url)}
        }.padding(24)
    }
    private var sidebar59:some View {
            List(selection:Binding<UUID?>(get:{searching ? nil : selection},set:{id in
                if let id,let game=games.first(where:{$0.id==id}) {chooseResult(game)}
            })){
                Section(ui("遊戲庫")){
                    ForEach(LibrarySearch.results(games,query)) { g in
                        HStack {
                            Label(g.name,systemImage:"gamecontroller")
                            Spacer()
                            if let id=g.path==nil ? (g.steamID ?? "1943950"):nil {
                                if (playing && activeID==id) || externalRunning.contains(id) {Image(systemName:"play.circle.fill").foregroundStyle(.green).help(ui("遊戲執行中"))}
                                else if let install=installStates[id],install.active {
                                    if let progress=install.progress {ProgressView(value:progress).frame(width:34).help(ui(install.label))}
                                    else {Image(systemName:"arrow.down.circle").foregroundStyle(.secondary).help(ui(install.label))}
                                }
                            }
                        }.tag(g.id)
                            .contextMenu {
                                if g.path != nil || g.steamID != nil { Button(ui("從列表移除")){removeFromList59(g)} }
                            }
                    }
                }
            }.navigationSplitViewColumnWidth(min:185,ideal:225)
            .safeAreaInset(edge:.bottom){Button{entry="";adding=true}label:{Label(ui("加入遊戲"),systemImage:"plus.circle")}.buttonStyle(.plain).padding()}
    }
    var body: some View {
        NavigationSplitView(columnVisibility:$columns) {
            sidebar59
        } detail: {
            Group {
                if searching {searchPane} else if let game = games.first(where:{$0.id == selection}) {
                    if let host=hostGame {detail(game,host)}
                } else if let host=hostGame, games.isEmpty {
                    if needsSetup56 || setupTask != nil || !MetalRuntime.ready || !fm.fileExists(atPath:host.client.appendingPathComponent("steam.exe").path) {
                        welcome(host)
                    } else {
                        VStack(spacing:16) {
                            Image(systemName:"gamecontroller").font(.largeTitle)
                            Text(language=="en" ? "No games yet":"尚未加入遊戲").font(.title.bold())
                            Button {entry="";adding=true} label:{Label(ui("加入遊戲"),systemImage:"plus")}.buttonStyle(.borderedProminent)
                            Button(language=="en" ? "Open Steam":"開啟 Steam"){sendSteam(host,[])}.disabled(pending || playing || repairing)
                            Text(ui(status)).foregroundStyle(.secondary)
                        }
                    }
                } else {Text(ui("請在側邊欄選擇遊戲"))}
            }.navigationTitle(prismTitle)
            .toolbar{
                if let host=hostGame,MetalRuntime.ready {
                    Button{confirmStopGame=true}label:{Label(ui("結束遊戲"),systemImage:"stop.circle")}.disabled(stopping || repairing || setupTask != nil)
                    Button{confirmStopSteam=true}label:{Label(ui("結束 Steam"),systemImage:"power")}.disabled(stopping || repairing || setupTask != nil)
                    Menu {
                        if !Profile.legacy {
                            Button(ui("檢查並修復執行環境")){prepare(host)}
                                .disabled(pending || playing || repairing || probeRunning || exporting56 || !externalRunning.isEmpty)
                        }
                        Button(ui("重新開啟 Steam")){restartClient(host)}.disabled(pending || playing || repairing)
                        Button(ui("強制結束 Steam 環境…"),role:.destructive){confirmForce=true}
                    } label:{Label(ui("Steam 疑難排解"),systemImage:"ellipsis.circle")}.disabled(stopping || repairing || setupTask != nil)
                }
                Button{diagnose()}label:{Label(ui("Steam 診斷"),systemImage:"stethoscope")}.keyboardShortcut("d",modifiers:[.command,.shift]).help(ui("Steam 診斷"))
                Button{if let host=hostGame{scan(host)}}label:{Image(systemName:"arrow.clockwise")}.help(ui("掃描已安裝的 Steam 遊戲"))
                Button{entry="";adding=true}label:{Image(systemName:"plus")}.keyboardShortcut("o").help(ui("加入遊戲"))
                if !searching && games.contains(where:{$0.id == selection && $0.path == nil}) {
                    Button{settings=true}label:{Image(systemName:"gearshape")}.keyboardShortcut(",").help(ui("遊戲設定"))
                }
            }
        }.searchable(text:$query,placement:.toolbar,prompt:ui("搜尋遊戲庫或 App ID"))
        .onSubmit(of:.search){
            let hits=LibrarySearch.results(games,query)
            if searching,hits.count==1,let game=hits.first {chooseResult(game)}
        }.dropDestination(for:URL.self){ urls,_ in
            let files=urls.filter{$0.isFileURL && $0.pathExtension.lowercased()=="exe"}
            for url in files {importGame(url)}
            return !files.isEmpty
        }.sheet(isPresented:$showReport){
            VStack(alignment:.leading,spacing:16){
                Text(ui("Steam 診斷")).font(.title.bold())
                Text(ui("各檔案最近可辨識的事件，時間為檔案最後更新時間。可能包含上一次啟動。")).foregroundStyle(.secondary)
                if activeID=="1943950",spectatorDiagnostics,!backroomsSession.isEmpty,
                   CompatibilityLab.latestLog(id:"1943950")?.deletingPathExtension().lastPathComponent==backroomsSession {
                    Button(ui("標記目前白畫面")){markWhite56()}
                }
                ScrollView{Text(ui(report)).textSelection(.enabled).lineSpacing(6).monospacedDigit().frame(maxWidth:.infinity,alignment:.leading)}.frame(maxHeight:400)
                HStack{
                    Button(ui("重新讀取")){diagnose()}
                    Button(ui("檢查 Wine")){
                        Task { @MainActor in
                            do {try await EnvironmentCheck.probe(MetalRuntime.wine);report += "\nWine 實際版本程序 · 正常結束"}
                            catch {report += "\nWine 實際版本程序 · 檢查失敗"}
                        }
                    }
                    Button(ui("複製摘要")){NSPasteboard.general.clearContents();NSPasteboard.general.setString(CompatibilityLab.redact(ui(report)),forType:.string)}
                    Spacer()
                    Button(ui("完成")){showReport=false}.keyboardShortcut(.defaultAction)
                }
            }.padding(24).frame(width:490)
        }.confirmationDialog(ui("結束遊戲？"),isPresented:$confirmStopGame,titleVisibility:.visible){
            Button(ui("結束遊戲"),role:.destructive){if let host=hostGame{stopGame(host)}}
        } message:{Text(ui("請先儲存遊戲進度。卡住時可強制結束已支援的遊戲。"))}
        .confirmationDialog(ui("結束 Steam？"),isPresented:$confirmStopSteam,titleVisibility:.visible){
            Button(ui("結束 Steam")){if let host=hostGame{stopSteam(host)}}
        } message:{Text(ui("請先儲存並退出任何遊戲。"))}
        .confirmationDialog(ui("強制結束此 Steam 環境？"),isPresented:$confirmForce,titleVisibility:.visible){
            Button(ui("強制結束"),role:.destructive){if let host=hostGame{stopSteam(host,force:true)}}
        } message:{Text(ui("只結束 Prism 中這個 Steam 環境的所有 Windows 程序。未儲存的進度可能遺失。"))}
        .safeAreaInset(edge:.top,spacing:0){updateBanner59}
        .task(id:checkUpdates56) {
            checkID59=UUID()
            checking59=false
            updateState59=""
            updateURL56=nil
            if checkUpdates56 {await checkRelease59()}
        }
        .sheet(isPresented:$settings){
            if let host=hostGame {options(host,games.first{$0.id==selection}?.steamID ?? "1943950")}
        }.sheet(isPresented:$adding){plusPanel}
        .onChange(of:selection){_,id in lastSteamSelection=games.first{$0.id==id}?.steamID ?? "";if !pending && !playing && setupTask==nil {status=""}}
        .onAppear{
            if compatibilityData.isEmpty && !earlierData55.isEmpty {compatibilityData=earlierData55}
            if !compatibilityData.isEmpty {
                if backup54.isEmpty {backup54=compatibilityData}
                if let old=try? JSONDecoder().decode([String:CompatibilityRecord].self,from:compatibilityData) {records=old}
                else {recordsWritable=false;error="相容性資料無法讀取，已保留原檔並暫停寫入。"}
            }
            if let saved = try? JSONDecoder().decode([Game].self,from:data), !saved.isEmpty {games = saved}
            else if !data.isEmpty && (try? JSONDecoder().decode([Game].self,from:data)) == nil {
                error="遊戲庫無法讀取，已保留原始資料。"
                libraryLocked56=true
                return
            }
            else if Profile.legacy, let old=UserDefaults.standard.persistentDomain(forName:"space.thecgilab.Prism11")?["library"] as? Data, let saved=try? JSONDecoder().decode([Game].self,from:old), !saved.isEmpty {games=saved}
            else if Profile.legacy, let old=UserDefaults.standard.persistentDomain(forName:"space.thecgilab.Lumen")?["library"] as? Data, let saved=try? JSONDecoder().decode([Game].self,from:old), !saved.isEmpty {games=saved}
            if let i=games.firstIndex(where:{$0.path==nil && $0.steamID==nil}), !games[i].playable {
                let matches=((try? fm.contentsOfDirectory(atPath:base.path)) ?? []).filter{$0.hasPrefix("Prism-D3DMetal-")}.compactMap{UUID(uuidString:String($0.dropFirst("Prism-D3DMetal-".count)))}.filter{Game(id:$0,name:"Escape the Backrooms").playable}
                if matches.count==1 {games[i].id=matches[0]}
            }
            save(); if let host=hostGame {scan(host)}
            if !didCheckLaunch {
                didCheckLaunch=true
                columns = .all
                selection=games.first(where:{$0.steamID==lastSteamSelection})?.id ?? games.first?.id
            }
        }.task {
            if !Profile.legacy && Bootstrap.valid(Bootstrap.runtime) && setupTask==nil {
                let healthy=await Task.detached(priority:.utility) {
                    do {try Bootstrap.checkCore(Bootstrap.runtime);return true}
                    catch {return false}
                }.value
                if !healthy && !Task.isCancelled && setupTask==nil && !playing && !pending {
                    needsSetup56=true
                    status="需要修復執行環境。"
                }
            }
            while !Task.isCancelled {
                do {try await Task.sleep(nanoseconds:2_000_000_000)} catch {return}
                if let host=hostGame,setupTask==nil {
                    scan(host)
                    let snapshots=installStates
                    // Confirm external running flags with the actual executable, not stale manifest bits.
                    let candidates=snapshots.filter{$0.value.running}.map(\.key)
                    let running=await Task.detached(priority:.utility) {
                        Set(candidates.filter{id in
                            guard let exe=GameMetadata.inspect(host.client,id).exe else{return false}
                            return !(GameMonitor.processIDs(exe.lastPathComponent) ?? []).isEmpty
                        })
                    }.value
                    if !Task.isCancelled {externalRunning=running}
                }
            }
        }.environment(\.locale,Locale(identifier:language)).alert(prismTitle,isPresented:Binding(get:{!error.isEmpty},set:{if !$0 {error = ""}})){Button(ui("好")){error = ""}} message:{Text(ui(error))}
    }
}

private struct Feedback60: View {
    let english:Bool
    @Environment(\.dismiss) private var dismiss
    @State private var bodyText=""
    @State private var email=""
    @State private var note=""
    private var message:String { bodyText.trimmingCharacters(in:.whitespacesAndNewlines) }
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            HStack {
                Text(english ? "Feedback":"意見回饋").font(.title2.bold())
                Spacer()
                Button(english ? "Done":"完成"){dismiss()}.keyboardShortcut(.cancelAction)
            }
            Text(english ? "What happened? Include the game name and steps. Leave out passwords and account details.":"請描述遊戲名稱、操作步驟和遇到的問題。請勿填入密碼或帳號資料。").foregroundStyle(.secondary)
            TextEditor(text:$bodyText).font(.body).frame(height:145).accessibilityLabel(english ? "Feedback":"意見回饋")
            TextField(english ? "Reply email (optional, email drafts only)":"回信信箱（選填，僅加入郵件草稿）",text:$email)
            Text(english ? "GitHub issues may be public. Only the message is copied. No automatic sending or log attachments.":"GitHub 議題可能公開，只會複製上方內文。Prism 不會自動寄送或附加紀錄。").font(.caption).foregroundStyle(.secondary)
            Text(note).font(.caption)
            HStack {
                Button(english ? "Create email draft":"建立郵件草稿"){
                    guard let service=NSSharingService(named:.composeEmail) else {
                        note=english ? "Mail unavailable. Copy the message instead.":"無法開啟郵件，請改用複製內文。";return
                    }
                    service.subject="Prism · "+(english ? "Feedback":"意見回饋")
                    service.perform(withItems:[message+(email.isEmpty ? "":"\n\nEmail: "+email)])
                    note=english ? "Enter the recipient and review before sending.":"請自行填寫收件人並確認後再寄出。"
                }
                Spacer()
                Button(english ? "Copy":"複製內文"){copyText()}
                if let repo=Updates56.repo,let url=URL(string:"https://github.com/"+repo+"/issues/new") {
                    Button(english ? "Copy & open GitHub":"複製並開啟 GitHub"){
                        copyText()
                        NSWorkspace.shared.open(url)
                    }.buttonStyle(.borderedProminent)
                }
            }.disabled(message.isEmpty)
        }.padding(22).frame(width:510)
    }
    private func copyText(){
        NSPasteboard.general.clearContents()
        let ok=NSPasteboard.general.setString(message,forType:.string)
        note=ok ? (english ? "Copied. Paste and review before submitting.":"已複製，貼上後請確認再送出。") : (english ? "Copy failed":"複製失敗")
    }
}
