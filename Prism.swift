import SwiftUI
import UniformTypeIdentifiers

let fm = FileManager.default
let base = Profile.legacy ? fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Lumen") : Space70.root(Bootstrap.home.appendingPathComponent("Bottles"),id:Space70.active)
struct Game: Codable, Identifiable {
    var id = UUID()
    var name: String
    var path: String?
    var steamID:String?
    var favorite:Bool?
    var origin74:String?
    var lastPlayed:Date?
    var playedSeconds:Int?
    var tuning:Tuning69?
    var confirmed70:Tuning69?
    var previous70:Tuning69?
    var showHUD72:Bool?
    var lastCheck72:PlayCheck72?
    var key69:String {steamID ?? (path==nil ? "1943950":id.uuidString)}
    var prefix: URL { base.appendingPathComponent(id.uuidString) }
    var steam: String { self.prefix.appendingPathComponent("drive_c/Program Files (x86)/Steam/steam.exe").path }
    var installed: Bool { fm.fileExists(atPath: steam) }
    var trial:String? = nil
    var metalPrefix: URL { if let trial {return Bootstrap.home.appendingPathComponent("SteamTests/"+trial)};return base.appendingPathComponent(Profile.legacy ? "Prism-D3DMetal-"+id.uuidString+"/prefix" : "Steam-140") }
    var activeFolder: URL { path == nil && installed ? metalPrefix : prefix }
    var client: URL { metalPrefix.appendingPathComponent("drive_c/Program Files (x86)/Steam") }
    var playable: Bool {
        return StoreLink.ready(self,"1943950") && fm.fileExists(atPath:backrooms72.path)
    }
    var backrooms72:URL {
        (GameMetadata.install(client,"1943950") ?? client.appendingPathComponent("steamapps/common/EscapeTheBackrooms")).appendingPathComponent("Backrooms.exe")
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
        [game.backrooms72.path,"-nohmd","-dx11","-UserDir=C:/PrismClean"] + (windowed ? ["-windowed","-ResX=1280","-ResY=720","-WinX=80","-WinY=80"] : ["-fullscreen"])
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
        if let id=StoreLink.parse(query)?.0, q.contains("://") {return games.filter{$0.key69==id}}
        let words=q.split(separator:" ").map(String.init)
        return games.filter { game in
            let extra=game.path.map{URL(fileURLWithPath:$0).lastPathComponent} ?? game.steamID ?? "1943950"
            let text=key(game.name+" "+extra)
            return words.allSatisfy{Shelf69.matches($0,text)}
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
        Window(prismTitle,id:"main") { Library().defaultAppStorage(Space70.preferences).frame(minWidth:780,minHeight:510) }
        .defaultSize(width:890,height:570)
        .commands{ToolbarCommands()}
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
    @AppStorage("prism.steamHost70") var persistentHost70=""
    @AppStorage("prism.removed70") var archived70=Data()
    @AppStorage("prism.migration70") var migrated70=false
    @State var center70=false
    @State var preparing71:String?
    @State var stopping71:String?
    @State var steamEvent71:String?
    @State var steamVisible71:Bool?
    @State var steamOpening71=false
    @State var stopChoice71:Game?
    @State var forceGame71:Control71.Confirm?
    @State var showWindows71=false
    @State var manage70=false
    @State var media70:Game?
    @AppStorage("prism.metrics72") var metrics72=false
    @State var preferences70=false
    @State private var steamHost = Game(name:"Steam")
    @State var selection: UUID?
    @State var query = ""
    @FocusState var focus72:Bool
    @Environment(\.colorScheme) var scheme72
    @State var scope72=Shelf72.all
    @AppStorage("Prism.started72") var started72=false
    @State var guide72=Guide72.none
    @AppStorage("Prism.coverGrid72") var grid72=true
    @AppStorage("Prism.welcome72") var finished72=false
    @State var detailItem73:Game?
    @AppStorage("Prism.selection73") var savedSelection73=""
    @State var scanAttempt73=0
    @State var phase73=SetupPhase73.rosetta
    @State var showProgressLog73=false
    @State var showHealthRows72=false
    @State var snapshot73:SetupSnapshot73?
    @State var scanBusy72=false

    @State var showHealth=false
    @State var showIssue=false
    @State var accountOpen74=false
    @StateObject private var account74=LoginModel71()
    @State var importPanel74=false
    @State var setupNotes=[String]()
    @State var observed69=Set<String>()
    @State var recentLaunch70=[String:Tuning69]()
    @State var ticks69=[String:Double]()
    @AppStorage("Prism.sort69") var sort69=0
    func logSetup(_ message:String){
        status=message
        let line=CompatibilityLab.redact(ui(message))
        if setupNotes.last != line {setupNotes=Array((setupNotes+[line]).suffix(50))}
    }
    func tune(_ id:String)->Binding<Tuning69> {
        Binding(get:{games.first{$0.key69==id}?.tuning ?? Tuning69()},set:{v in
            guard let i=games.firstIndex(where:{$0.key69==id}) else{return}
            games[i].tuning=v;save()
        })
    }
    func tick69(_ running:Set<String>) {
        let now=ProcessInfo.processInfo.systemUptime
        var dirty=false
        for i in games.indices {
            let key=games[i].key69
            guard running.contains(key) else{ticks69[key]=nil;continue}
            if ticks69[key]==nil {games[i].lastPlayed=Date();dirty=true}
            let n=Shelf69.elapsed(ticks69[key],now)
            if n>0 {
                games[i].playedSeconds=min(2_000_000_000,max(0,games[i].playedSeconds ?? 0))+n
                dirty=true
            }
            ticks69[key]=now
        }
        if dirty {save()}
    }
    func favorite74(_ game:Game) {
        guard let i=games.firstIndex(where:{$0.id==game.id}),!libraryLocked56 else{return}
        games[i].favorite = games[i].favorite != true
        save()
    }
    var shelf69:[Game] {sorted74(LibrarySearch.results(games,query))}
    var unfiltered74:[Game] {sorted74(games)}
    func sorted74(_ all:[Game])->[Game] {
        if sort69==1 {return all.filter{$0.favorite==true}+all.filter{$0.favorite != true}}
        if sort69==2 {return all.sorted{($0.lastPlayed ?? .distantPast)>($1.lastPlayed ?? .distantPast)}}
        if sort69==3 {return all.sorted{$0.name.localizedStandardCompare($1.name) == .orderedAscending}}
        if sort69==4 {return all.sorted{($0.playedSeconds ?? 0)>($1.playedSeconds ?? 0)}}
        return all
    }
    var canRepair69:Bool {!pending && !playing && !repairing && !stopping && !probeRunning && !exporting56 && externalRunning.isEmpty && setupTask==nil && busy.isEmpty}
    @ViewBuilder func metadata69(_ g:Game)->some View {
        VStack(alignment:.leading,spacing:3){
            Text(verbatim:g.name).lineLimit(1)
            if let date=g.lastPlayed {
                Text(date.formatted(.dateTime.month().day())+" · "+Shelf72.time(g,en:english72)).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
    var reportButton74:some View {
        Button{showIssue=true}label:{Label(english72 ? "Report a game issue or success…":"問題與相容性回報…",systemImage:"bubble.left.and.exclamationmark.bubble.right")}
            .accessibilityIdentifier("prism.settings.report")
    }
    var issuePanel74:some View {
        let selected=games.first{$0.id==selection}
        return Issue69(en:english72,game:selected,record:record(selected?.key69 ?? "")){result in
            if let selected {setCheck72(selected,result)}
        }
    }
    private var accountSheet74:some View {
        VStack(spacing:0) {
            HStack {
                Text(english72 ? "Prism Account":"Prism 帳號").font(.title2.bold())
                Spacer()
                Button(ui("完成")){accountOpen74=false}.keyboardShortcut(.cancelAction)
            }.padding()
            Form {AccountPanel71(en:english72,model:account74)}.formStyle(.grouped)
        }.frame(width:480,height:400)
    }
    private var tools69:some View {
        Menu {
            Button(ui("遊戲庫")){browse72(.all)}.keyboardShortcut("[")
            if let game=games.first(where:{$0.id==selection}) {
                Menu(english72 ? "Selected game":"目前遊戲"){actions72(game)}
            }
            Button(english72 ? "Performance…":"效能控制中心…"){center70=true}.keyboardShortcut("p",modifiers:[.command,.shift])
            Button(english72 ? "Search library":"搜尋遊戲庫"){focusSearch72()}.keyboardShortcut("f")
            Menu(english72 ? "Sort by":"排序方式"){
                Picker(english72 ? "Sort by":"排序方式",selection:$sort69){
                    Text(english72 ? "Date added":"加入順序").tag(0)
                    Text(english72 ? "Favorites first":"收藏優先").tag(1)
                    Text(english72 ? "Recently played":"最近遊玩").tag(2)
                    Text(english72 ? "Name":"遊戲名稱").tag(3)
                    Text(english72 ? "Time played":"遊玩時間").tag(4)
                }
            }
            Button(Shelf72.installed.title(english72)){browse72(.installed)}
            Divider()
            if Space70.active != nil {
                Button(language=="en" ? "Return to shared library…":"回到共用遊戲庫…"){switchSpace70(nil)}.disabled(!canRepair69)
            }
            Button(language=="en" ? "Manage library…":"管理遊戲庫…"){manage70=true}
            Button(english72 ? "Import GOG / Epic games…":"匯入 GOG／Epic 遊戲…"){importPanel74=true}
            Divider()
            Button(language=="en" ? "Window owners…":"視窗來源…"){showWindows71=true}
            Button(ui("Steam 診斷")){diagnose()}.keyboardShortcut("d",modifiers:[.command,.shift])
            Button(language=="en" ? "System check & repair…":"環境檢查與修復…"){showHealth=true}
            steamTools74
            Button(english72 ? "Prism settings…":"Prism 設定…"){preferences70=true}.keyboardShortcut(",")
            Divider()
            languagePicker
        } label:{Label(language=="en" ? "More":"更多",systemImage:"ellipsis")}.menuIndicator(.hidden)
    }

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
    func cancelMonitor() {if !activeID.isEmpty{observed69.remove(activeID)};steamEvent71=nil;monitor?.cancel();monitor=nil;monitorToken=UUID()}
    func observe(_ host:Game,_ id:String,_ info:GameInspection,_ choice:GraphicsBackend,_ offset:UInt64,_ launchLog:URL,_ retried:Bool,_ baseline:Set<Int32>,_ unityLog:URL?) {
        cancelMonitor();let token=monitorToken
        monitor=Task { @MainActor in
            defer{if monitorToken==token {observed69.remove(id);steamEvent71=nil}}
            let begin=Date();var seen=false;var window=false;var warned=false;var missing=0;var nonZero:Int?=nil
            let log=GameMonitor.logURL(host.client)
            var crashLogged=false
            var recordedSignals=Set<String>()
            var fault68:Fault68?
            var protection67=false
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
                steamEvent71=outcome.live.isEmpty ? nil:id
                let ids=info.exe.flatMap{GameMonitor.processIDs($0.lastPathComponent)}?.filter{!baseline.contains($0)}
                if !outcome.tracked.isSubset(of:tracked) || !(Set(ids ?? []).isSubset(of:macPids)) {
                    tracked.formUnion(outcome.tracked);macPids.formUnion(ids ?? [])
                    let detail="Steam PID "+String(describing:tracked.sorted())+" · Mac PID "+String(describing:macPids.sorted())
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:detail)
                }
                if let ids,!ids.isEmpty {seen=true;missing=0;observed69.insert(id)
                    if !window,GameMonitor.hasWindow(ids)==true {
                        window=true;visibleAt=Date();status="已偵測遊戲視窗 · "+choice.title
                        updateRecord(id){$0.result="偵測到視窗（待確認遊玩）"}
                        GameMonitor.write(id:id,inspection:info,backend:choice,result:"偵測到視窗")
                    }
                } else if ids != nil && seen {missing+=1;observed69.remove(id)}
                if outcome.started {nonZero=outcome.exit.flatMap{$0==0 ? nil:$0}}
                if !outcome.started,let code=genericExit,code != 0 {nonZero=Int(code)}
                let duration=Date().timeIntervalSince(begin)
                let newOutput=GameMonitor.delta(launchLog,cursor:&outputCursor)
                let gameOutput=unityLog.map{GameMonitor.delta($0,cursor:&unityCursor)} ?? ""
                let attributable=choice.direct || !gameOutput.isEmpty
                let combined=logCarry+(choice.direct ? newOutput:"")+gameOutput
                let output=combined
                if attributable && fault68==nil,let found=Fault68.classify(id,output) {
                    fault68=found
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:"PCE68 fault="+found.rawValue)
                }
                if attributable && !protection67 && Session67.warning(output) {
                    protection67=true
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:"PCE68 protection-warning")
                }
                if attributable,let reason=CompatibilityLab.knownFailure(output),!deterministicFault {
                    deterministicFault=reason.contains("WoW64")
                    if record(id).knownFault != reason && (deterministicFault || record(id).knownFault?.contains("0x80004005") != true) {updateRecord(id){$0.knownFault=reason}}
                }
                logCarry=String(combined.suffix(2048))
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
                let stale=Processes71.stale(seen:seen,missing:missing,readable:ids != nil,folderLive:externalRunning.contains(id),duration:duration)
                let ended=stale || outcome.exit != nil || (!outcome.started && choice.direct && genericExit != nil) || (!outcome.started && seen && missing>=3)
                endedPolls=ended && (ids?.isEmpty ?? true) ? endedPolls+1:0
                if endedPolls>=2 {
                    let failed=((fault68 != nil || protection67 || nonZero != nil || crashLogged || deterministicFault || record(id).knownFault != nil) && !stopRequested)
                    let category=fault68?.rawValue ?? Session67.outcome(exit:nonZero ?? outcome.exit,seconds:duration,visible:window,live:false,stopped:stopRequested,protection:protection67)
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:"PCE68 "+category+" elapsed="+String(Int(duration))+"s tracked="+String(tracked.count))
                    let noWindow=category.contains("exit-no-visible-window")
                    var message=protection67 ? (language=="en" ? "Game protection warning. Retry stopped.":"遊戲保護機制警告，已停止重試。") : noWindow ? (language=="en" ? "Exited before a visible window was detected.":"程序已退出，未偵測到可見視窗。") : failed ? "異常結束（代碼 \(nonZero.map(String.init) ?? "未知")）" : stopRequested ? "已要求結束" : "程序已結束（未確認遊玩結果）"
                    if let fault68,!stopRequested {message=fault68.label(language=="en")}
                    let before=record(id)
                    let confirmedExit=nonZero != nil || crashLogged
                    let devicesFailed=before.knownFault?.hasPrefix("D3D11")==true || before.knownFault?.hasPrefix("D3D9")==true
                    let inactive=ids?.isEmpty==true && outcome.live.isEmpty && baseline.isEmpty && !externalRunning.contains(id)
                    let forbidden=protection67 || fault68 != nil || deterministicFault || timedOut || info.steamOnly || Profile.legacy || info.exe==nil || id=="291550"
                    let retry=Engine74.canRetry(before,failed:failed && confirmedExit,elapsed:duration,retried:retried,
                        exited:inactive,window:window,stopped:stopRequested,blocked:forbidden,enabled:recover)
                    updateRecord(id){r in
                        r.result=message
                        if let fault68 {r.knownFault=fault68.rawValue}
                        if !forbidden && failed && confirmedExit && devicesFailed && duration<45 && !window,
                           let verified=r.verified,verified != choice,r.choice==choice {
                            r.reject56(choice)
                            r.choice = .auto
                            r.result=english72 ? "Trial failed. Restored confirmed settings for next launch.":"試用模式失敗，下次啟動將恢復已確認的設定。"
                            message=r.result
                        }
                        if !forbidden && failed && confirmedExit && devicesFailed && duration<45 && !window && r.choice == .auto && r.verified==nil && (Engine74.target(id,info) != nil || Engine74.api(info)==11 && !Session54.protectedIDs.contains(id)) {r.reject56(choice)}
                    }
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:message+" "+(nonZero.map{String(format:"exit=0x%08X",UInt32(truncatingIfNeeded:$0))} ?? ""))
                    status=deterministicFault ? "已辨識底層相容性錯誤，請查看診斷。" : message
                    playing=false;activeID="";genericExe=nil;monitor=nil
                    if retry,let key=before.context,record(id).failed==choice {
                        let use64=Engine74.width(info)==64 && Engine74.api(info)==11 && choice == .dxmt && !Session54.protectedIDs.contains(id) && !(before.rejected56 ?? []).contains(.wined3d)
                        var use32=false
                        if let api=Engine74.probe(id,info,record(id)),let evidence=PCE.load(id,key,api) {
                            use32=evidence.plan(record(id),unityRecovery:false,id:id).contains(where:{$0.direct})
                        }
                        if use64 || use32 {
                            status=english72 ? "Checking one alternate renderer…":"正在檢查備用圖形模式…"
                            launchGeneric(host,id,retryKey:key)
                        }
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
                    let category=Session67.outcome(exit:nil,seconds:duration,visible:false,live:ids?.isEmpty==false || !outcome.live.isEmpty,stopped:stopRequested,protection:protection67)
                    GameMonitor.write(id:id,inspection:info,backend:choice,result:"PCE68 "+category)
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
                do {try await Task.sleep(nanoseconds:duration<15 && !window ? 500_000_000:3_000_000_000)} catch{return}
            }
        }
    }
    func launchGeneric(_ host:Game,_ id:String,retryKey:String?=nil) {
        guard !probeRunning && !pending && !playing && !repairing && externalRunning.isEmpty else{return}
        guard StoreLink.ready(host,id) else {status="Steam 尚未完成安裝或更新。";scan(host);return}
        if Profile.legacy {sendSteam(host,StoreLink.args(id,true));return}
        genericExit=nil
        preparing71=id;pending=true;status="正在確認遊戲版本…"
        let option=Engine74.option(windowed)
        let requested=record(id).choice
        launchTask=Task<Void,Never> { @MainActor in
            await prepareLaunch59(host,id,option,requested,retryKey)
        }
    }
    @MainActor private func prepareLaunch59(_ host:Game,_ id:String,_ option:String,_ requested:GraphicsBackend,_ retryKey:String?) async {
        let retried=retryKey != nil
        defer{pending=false;preparing71=nil}
        let inspected:(GameInspection,String?,[String])=await Task.detached {
            let item=GameMetadata.inspect(host.client,id)
            return (item,Session54.key(host.client,id,item,option),Prerequisites56.missing(item,prefix:host.metalPrefix))
        }.value
        guard !Task.isCancelled else{return}
        let info=inspected.0
        let key=inspected.1 ?? UUID().uuidString
        guard requested==record(id).choice,option==Engine74.option(windowed) else{return}
        if let retryKey {
            guard retryKey==key,record(id).context==key,record(id).choice == .auto,
                  record(id).verified==nil,record(id).failed != nil,!info.steamOnly,
                  !stopRequested,recover,inspected.2.isEmpty else{
                status=english72 ? "Retry cancelled. Launch conditions changed.":"啟動條件已變更，已取消重試。";return
            }
        }
        updateRecord(id){$0.migrateRouting(id:id,key:key)}
        let initial=record(id)
        var decision66="PCE74 "+(initial.choice != .auto ? "manual":initial.verified != nil ? "confirmed":"steam-default")
        var choice:GraphicsBackend = .dxmt
        if !inspected.2.isEmpty && initial.choice == .auto {
            decision66="PCE74 Steam prerequisites · "+inspected.2.joined(separator:", ")
            GameMonitor.write(id:id,inspection:info,backend:.dxmt,result:decision66)
        } else if let api=Engine74.probe(id,info,initial),key.count==64 {
            if id=="791470",let previous=record(id).session,record(id).failed == .noVulkan {
                let log=await Task.detached{Fault68.previous(previous)}.value
                guard !Task.isCancelled else{return}
                updateRecord(id){Fault68.recover(&$0,session:previous,log:log)}
            }
            let evidence:PCE
            let source:String
            if let cache=PCE.load(id,key,api),!cache.plan(record(id),unityRecovery:false).filter({$0 != .dxmt}).isEmpty {
                evidence=cache
                source="cache"
            } else {
                guard !retried else{status=english72 ? "No fresh test result.":"沒有有效的圖形測試結果。";return}
                status=language=="en" ? "Testing 32-bit Direct3D "+api+" in isolation…" : "正在隔離測試 32 位元 Direct3D "+api+"…"
                let job=Task.detached(priority:.utility){try ArchitectureProbe.run(target:api)}
                do {
                    let raw=try await withTaskCancellationHandler(operation:{try await job.value},onCancel:{job.cancel()})
                    evidence=PCE(raw,key:key,api:api)
                    source=evidence.blocked ? "restricted":"probe"
                } catch {
                    guard !Task.isCancelled else{return}
                    evidence=PCE("",key:key,api:api)
                    source="probe-unavailable"
                }
            }
            guard !Task.isCancelled else{return}
            let current=await Task.detached {
                let item=GameMetadata.inspect(host.client,id)
                return Session54.key(host.client,id,item,option)
            }.value
            let prior=record(id)
            guard current==key,!Task.isCancelled,Engine74.probe(id,info,prior)==api,
                  option==Engine74.option(windowed),!Profile.legacy else{
                status=language=="en" ? "Launch cancelled. Check current settings.":"已取消啟動，請確認目前設定。"
                return
            }
            if source != "cache" {evidence.save(id)}
            let plan=evidence.plan(prior,unityRecovery:Route55.unityFallback57(id,info,prior) && !retried,id:id)
            let reason="PCE74 "+source+" D3D"+api+" "+evidence.details
            var skipped=[String]()
            guard let selected=plan.first(where:{ mode in
                if mode == .dxmt {return !retried}
                do {
                    try CompatibilityLab.preflight(runtime:Bootstrap.runtime,prefix:host.metalPrefix,game:info,mode:mode)
                    return true
                } catch {skipped.append(mode.rawValue);return false}
            }) else {
                GameMonitor.write(id:id,inspection:info,backend:.auto,result:reason+" preflightRejected="+skipped.joined(separator:",")+" no route")
                if evidence.blocked || source=="probe-unavailable" {
                    status=language=="en" ? "Could not complete graphics checks. See diagnostics.":"圖形檢查受阻，請查看診斷。"
                } else if evidence.passed.isEmpty {
                    status=language=="en" ? "No passing Direct3D "+api+" test. See diagnostics.":"Direct3D "+api+" 測試沒有通過的模式，請查看診斷。"
                } else {
                    status=language=="en" ? "Passing modes were rejected previously or failed validation.":"通過測試的模式曾執行失敗或未通過檔案檢查。"
                }
                updateRecord(id){$0.result=status}
                return
            }
            choice=selected
            decision66=reason+" selected="+selected.rawValue+(skipped.isEmpty ? "":" skipped="+skipped.joined(separator:","))
        } else {
            if retried {
                guard initial.failed == .dxmt,Engine74.width(info)==64,Engine74.api(info)==11,
                      !Session54.protectedIDs.contains(id) else{return}
                status=english72 ? "Testing the alternate Wine runtime…":"正在測試備用 Wine 執行環境…"
                let job=Task.detached(priority:.utility){() throws -> String in
                    try AlternativeRuntime.prepare()
                    try Task.checkCancellation()
                    return try ArchitectureProbe.run(retry64:true)
                }
                let proof=try? await withTaskCancellationHandler(operation:{try await job.value},onCancel:{job.cancel()})
                guard let proof,Session54.canRetry(proof,id:id),!Task.isCancelled else{
                    status=english72 ? "Alternative not verified. Retry stopped.":"備用環境未通過驗證，已停止重試。";return
                }
                generalProbe55=proof
                let current=await Task.detached {Session54.key(host.client,id,GameMetadata.inspect(host.client,id),option)}.value
                guard current==key,record(id).context==key,record(id).failed == .dxmt,record(id).verified==nil else{return}
                updateRecord(id){$0.wineProbe74=Date()}
                decision66="PCE74 D3D11 x64 · WineD3D probe passed"
            }
            guard let pick=Engine74.standard(id,info,record(id),allowWine:retried),!retried || pick == .wined3d else{
                status=english72 ? "No eligible route. Review compatibility settings.":"沒有合適的啟動方式，請查看遊戲設定中的本機相容性紀錄。"
                GameMonitor.write(id:id,inspection:info,backend:.auto,result:"PCE74 no safe route")
                updateRecord(id){$0.result=status;$0.lastDecision74="PCE74 · no safe route"}
                return
            }
            choice=pick
            if !retried && initial.choice == .auto && initial.verified==nil && pick == .wined3d {
                decision66="PCE74 D3D11 x64 · cached WineD3D probe"
            }
        }
        guard !Task.isCancelled,!playing,externalRunning.isEmpty,StoreLink.ready(host,id),
              requested==record(id).choice,option==Engine74.option(windowed),
              !retried || (!stopRequested && recover && record(id).context==retryKey) else{return}
        await dispatchLaunch59(host,id,info,choice,retried,decision66)
    }
    @MainActor private func dispatchLaunch59(_ host:Game,_ id:String,_ inspected:GameInspection,_ choice:GraphicsBackend,_ retried:Bool,_ decision66:String) async {
        var info=inspected
        let baseline:Set<Int32>=Set(info.exe.flatMap{GameMonitor.processIDs($0.lastPathComponent)} ?? [])
        guard baseline.isEmpty else{status="已偵測到相同遊戲程序，取消重複啟動";return}
        let offset=GameMonitor.cursor(GameMonitor.logURL(host.client))
        guard let launchLog=CompatibilityLab.privateLog(id:id) else{error="無法建立獨立診斷紀錄";return}
        info.session=launchLog.deletingPathExtension().lastPathComponent
        let trace74=recover && !info.steamOnly && Engine74.api(info)==11 && !Session54.protectedIDs.contains(id) && record(id).choice == .auto
        let unityLog:URL?=info.engine=="Unity" && (unityTrace || ((trace74 || ["1289310","1210250"].contains(id)) && record(id).verified==nil)) ? launchLog.deletingPathExtension().appendingPathExtension("unity"):nil
        let traceArgs:[String]=unityLog.map{["-logFile","Z:"+$0.path.replacingOccurrences(of:"/",with:"\\")]} ?? []
        do {
            let handle=try FileHandle(forWritingTo:launchLog);defer{try? handle.close()}
            let route=choice == .dxmt ? "steam-default":"direct-"+choice.rawValue
            GameMonitor.write(id:id,inspection:info,backend:choice,result:decision66+" requested="+route)
            let header=["PRISM-30-74","AppID "+id,"requested="+route,"observed=unknown",decision66,info.arch,Date().description].joined(separator:" · ")+"\n"
            try handle.write(contentsOf:Data(header.utf8))
        } catch {self.error="無法寫入獨立診斷紀錄";return}
        pending=true;status="正在準備 · "+choice.title
        do {
                try await Task.detached{try Bootstrap.checkCore(Bootstrap.runtime)}.value
                try Task.checkCancellation()
                if choice.direct {
                    guard let exe=info.exe else{throw SetupProblem("無法辨識遊戲執行檔；請選自動或 DXMT。")}
                    let current=try await Session.probe(host)
                    try Task.checkCancellation()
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
                updateRecord(id){$0.lastDecision74=decision66;$0.session=info.session;$0.issue=nil;$0.observed=nil;$0.knownFault=nil;$0.last=choice;$0.result="已送出啟動要求"}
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
    @State private var rosettaTerminal65=false
    func resetPCE(){for id in Set(Route55.api.keys).union(records.keys) {UserDefaults.standard.removeObject(forKey:PCE.slot(id))}}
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
        let option=Engine74.option(windowed)
        let client=host.client
        if target != nil {UserDefaults.standard.removeObject(forKey:PCE.slot(id))}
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
                        PCE(raw,key:key,api:api).save(id)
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
            if let decision=r.lastDecision74 {report += "\n"+decision}
            report += "\nSession · "+(r.session ?? "未知")+"\n觀測後端 · "+(r.observed ?? "未知")
            report += "\n監控目標 · "+(info.exe?.lastPathComponent ?? "未知")+" · 啟動器 · "+(info.launcher?.lastPathComponent ?? "由 Steam 管理")
            if UInt32(id) != nil {
                let file=Bootstrap.home.appendingPathComponent("Diagnostics/"+id+".txt")
                let history=(try? String(contentsOf:file,encoding:.utf8)) ?? ""
                let lines=history.components(separatedBy:"\n")
                if let start=lines.lastIndex(where:{$0.contains(" · PCE68 routing=") || $0.contains(" · PCE68 probe") || $0.contains(" · PCE68 cache") || $0.contains(" · PCE68 restricted")}) {
                    report += "\nPCE68 · "+lines[start...].suffix(24).joined(separator:"\n")
                }
            }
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
        report=CompatibilityLab.redact("Prism 3.0 (74) · "+ISO8601DateFormatter().string(from:Date())+"\n"+report)
        showReport=true
    }
    @State var settings = false
    @State var launchTask:Task<Void,Never>?
    @AppStorage("metalHUD") var hud=false
    func hudFor72(_ key:String)->Binding<Bool> {
        Binding(get:{games.first{$0.key69==key}?.showHUD72 ?? hud},set:{v in
            guard let i=games.firstIndex(where:{$0.key69==key}) else{return}
            games[i].showHUD72=v;save()
        })
    }
    func setCheck72(_ g:Game,_ result:String?) {
        guard let i=games.firstIndex(where:{$0.id==g.id}),!libraryLocked56 else{return}
        games[i].lastCheck72=result.flatMap{PlayCheck72($0)}
        if result=="success",g.path==nil,!pending,!Profile.known(g.key69),
           let last=record(g.key69).last,record(g.key69).session != nil {
            updateRecord(g.key69){$0.confirm74(last)}
        }
        save()
    }
    @AppStorage("recoverOnce") var recover=true
    @AppStorage("fetchArtwork") var fetch=false
    @State var activeID=""
    @State var revision=0
    @State var installStates:[String:SteamInstallState]=[:]
    @State var externalRunning=Set<String>()
    func installState(_ host:Game,_ id:String)->SteamInstallState {installStates[id] ?? StoreLink.snapshot(host,id)}
    func artwork(_ id:String)->URL {
        fm.urls(for:.cachesDirectory,in:.userDomainMask)[0].appendingPathComponent((Bundle.main.bundleIdentifier ?? "space.thecgilab.Prism12")+"/Art/"+id+".jpg")
    }
    func saves(_ g:Game)->URL { g.metalPrefix.appendingPathComponent("drive_c/PrismClean/Saved/SaveGames") }
    func start(_ g:Game, gravitas:Bool = false) {
        guard !pending && !playing && !repairing else {return}
        guard gravitas || (g.playable && captureFix) else {metal(g,play:true);return}
        guard BackroomsRuntime.ready && MetalRuntime.ready else {error="找不到相容元件，請完成環境設定。";return}
        preparing71=gravitas ? "1067310":"1943950"
        pending=true
        status="正在檢查 Steam…"
        launchTask=Task { @MainActor in
            defer {pending=false;preparing71=nil}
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
                    try Task.checkCancellation()
                    guard check.steam && !check.game else {status=check.game ? "遊戲已開啟" : "Steam 已結束，請重新開啟。";return}
                }
                try Task.checkCancellation()
                if gravitas {
                    let exe=(GameMetadata.install(g.client,"1067310") ?? g.client.appendingPathComponent("steamapps/common/Gravitas")).appendingPathComponent("SkyArk/Binaries/Win64/Drop-Win64-Shipping.exe").path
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
        if let old=removed70.first(where:{$0.path==nil && $0.key69==info.0}) {restoreEntry70(old);adding=false;entry="";return}
        hiddenIDs=Library70.hidden(hiddenIDs,id:info.0,hide:false)
        let title=hostGame.flatMap{GameMetadata.title($0.client,info.0)} ?? info.1
        let g=games.first{$0.steamID == info.0 || (info.0=="1943950" && $0.path==nil && $0.steamID==nil)} ?? (info.0=="1943950" ? Game(id:steamHost.id,name:"Escape the Backrooms") : Game(name:title,steamID:info.0))
        if !games.contains(where:{$0.id==g.id}) {games.append(g);save()}
        else if let i=games.firstIndex(where:{$0.id==g.id}),games[i].name=="Steam "+info.0,!title.hasPrefix("Steam ") {
            games[i].name=title;save()
        }
        query=""
        selection=g.id
        columns = .all
        adding=false
        entry=""
        if let host=hostGame {scan(host)}
        if title.hasPrefix("Steam ") {
            Task { @MainActor in
                guard let url=URL(string:"https://store.steampowered.com/api/appdetails?appids="+info.0+"&filters=basic"),let (bytes,response)=try? await URLSession.shared.data(from:url),(response as? HTTPURLResponse)?.statusCode==200,bytes.count<1_000_000,let object=try? JSONSerialization.jsonObject(with:bytes) as? [String:Any],let item=object[info.0] as? [String:Any],item["success"] as? Bool==true,let payload=item["data"] as? [String:Any],let name=payload["name"] as? String,!name.isEmpty,name.count<300,let i=games.firstIndex(where:{$0.steamID==info.0 && $0.name.hasPrefix("Steam ")}) else{return}
                games[i].name=name;save()
            }
        }
    }
    var plusPanel:some View {
        VStack(alignment:.leading,spacing:18){
            HStack{Text(ui("加入遊戲")).font(.title.bold());Spacer();Button(ui("取消")){adding=false}.keyboardShortcut(.cancelAction)}
            TextField(language=="en" ? "Game, Steam URL or ID":"遊戲名稱、Steam 網址或編號",text:$entry).textFieldStyle(.roundedBorder).controlSize(.large)
            if let info=StoreLink.parse(entry) {
                HStack {
                    Image(systemName:"gamecontroller.fill").font(.title).foregroundStyle(.indigo)
                    VStack(alignment:.leading){Text(info.1).bold();Text(ui(info.0=="1067310" ? "免費 · 第一人稱解謎 · 8 GB":"Steam · "+info.0)).foregroundStyle(.secondary)}
                    Spacer()
                    Button(ui(games.contains{$0.steamID==info.0 || (info.0=="1943950" && $0.path==nil && $0.steamID==nil)} ? "查看遊戲":"加入遊戲")){include(info)}.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                }.padding().background(.quaternary,in:RoundedRectangle(cornerRadius:14))
            }
            Catalog69(query:entry,en:language=="en",include:include)
            Divider()
            Button {adding=false;DispatchQueue.main.async{add()}} label:{Label(ui("選取本機 Windows 程式（.exe）"),systemImage:"folder")}
        }.padding(26).frame(width:480)
    }
    func sendSteam(_ host:Game,_ args:[String]){
        if args.starts(with:["-applaunch","1067310"]) {start(host,gravitas:true);return}
        let exe=host.client.appendingPathComponent("steam.exe").path
        guard MetalRuntime.ready && fm.isReadableFile(atPath:exe) else {error="找不到 Windows 版 Steam";return}
        let full=args.prefix(2).elementsEqual(["-applaunch","1943950"]) && !backroomsWindow
        run(host,[exe]+args+(full ? ["-fullscreen"] : args.first=="-applaunch" && (args.dropFirst().first=="1943950" ? backroomsWindow : windowed) && !args.contains("-windowed") ? ["-windowed","-ResX=1280","-ResY=720"] : []),alternate:MetalRuntime.wine,folder:host.metalPrefix)
    }
    @State var exporting56=false
    @State var exportMessage56=""
    @State var updateURL56:URL?
    @AppStorage("checkUpdates56") var checkUpdates56=true
    @State var tag59=""
    @State var checking59=false
    @State var updateState59=""
    @AppStorage("prism.download70") var download70=false
    @State var savingCopy70=false
    @State var copyStatus70=""
    @State var staged70:URL?
    @AppStorage("prism.rollback72") var rollback72=""
    @State var validatingCopy72=false
    @State var checkID59=UUID()
    @State var dismissed59=false
    @MainActor func checkRelease59() async {
        let request=UUID()
        staged70=nil
        checkID59=request
        checking59=true
        updateState59=""
        defer {if request==checkID59 {checking59=false}}
        do {
            guard let repo=Updates56.repo,let url=URL(string:"https://api.github.com/repos/"+repo+"/releases/latest") else{throw URLError(.badURL)}
            let session=URLSession(configuration:.ephemeral,delegate:Redirect70(),delegateQueue:nil)
            defer{session.invalidateAndCancel()}
            let (bytes,res)=try await session.data(for:URLRequest(url:url,timeoutInterval:15))
            guard (res as? HTTPURLResponse)?.statusCode==200,bytes.count<2_000_000 else{throw URLError(.badServerResponse)}
            let release=try? JSONDecoder().decode(Release70.self,from:bytes)
            let asset=release?.asset("3.0",build:74,repo:repo)
            let tag=try Updates56.candidate(bytes,current:"3.0") ?? (asset==nil ? nil:release?.tag_name)
            guard request==checkID59,!Task.isCancelled else{return}
            tag59=tag ?? ""
            updateURL56=tag.flatMap{URL(string:"https://github.com/"+repo+"/releases/tag/"+$0)}
            dismissed59=false
            if let asset,checkUpdates56,download70 {
                updateState59=language=="en" ? "Downloading…":"正在下載更新…"
                do {
                    let file=try await Release70.stage(asset)
                    guard request==checkID59,!Task.isCancelled,download70 else{return}
                    staged70=file
                    updateState59=language=="en" ? "ZIP checksum verified.":"更新包雜湊核對完成。"
                }catch{updateState59=language=="en" ? "Download or verification failed. Use the release page.":"下載或校驗失敗，請檢查發行頁面。"}
            }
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
                if let staged70 {Button(language=="en" ? "Show ZIP":"顯示更新包"){NSWorkspace.shared.activateFileViewerSelecting([staged70])}}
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
                            return try Setup56.snapshot(prefix,Space70.dataRoot.appendingPathComponent("SaveExports"))
                        }.value
                        NSWorkspace.shared.activateFileViewerSelecting([url])
                        exportMessage56="已在 Finder 顯示備份。"
                    } catch {exportMessage56=error.localizedDescription}
                }
            }.disabled(exporting56 || playing || pending || !externalRunning.isEmpty || setupTask != nil)
            Button(language=="en" ? "Restore matching saves…" : "還原同名存檔…"){
                let p=NSOpenPanel();p.canChooseDirectories=true;p.canChooseFiles=false
                p.directoryURL=Space70.dataRoot.appendingPathComponent("SaveExports")
                guard p.runModal() == .OK,let source=p.url else{return}
                let alert=NSAlert()
                alert.messageText=language=="en" ? "Replace matching saves?" : "要覆寫同名存檔嗎？"
                alert.informativeText=source.lastPathComponent+"・"+(language=="en" ? "Use your own trusted backup only. Close Steam and games. Current files are backed up first. New paths are refused.":"只選自己信任的備份。先關閉遊戲與 Steam。會先備份現有檔案，若路徑不存在則取消。")
                alert.addButton(withTitle:language=="en" ? "Cancel":"取消")
                alert.addButton(withTitle:language=="en" ? "Restore":"還原")
                guard alert.runModal() == .alertSecondButtonReturn else{return}
                let prefix=host.metalPrefix
                exporting56=true;exportMessage56=""
                Task { @MainActor in
                    defer{exporting56=false}
                    do {
                        let old=try await Task.detached{try Restore69.restore(source,prefix,Space70.dataRoot.appendingPathComponent("SaveExports"))}.value
                        exportMessage56=language=="en" ? "Restored. Finder shows the previous saves.":"還原完成，已在 Finder 顯示還原前備份。"
                        NSWorkspace.shared.activateFileViewerSelecting([old])
                    }catch{exportMessage56=error.localizedDescription}
                }
            }.disabled(!canRepair69)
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
                    if !Profile.known(id) && !Profile.legacy && (record(id).last != nil || record(id).failed != nil) {Menu(english72 ? "Local compatibility settings":"本機相容性設定"){
                        Button(ui("清除失敗紀錄供下次重測")) {
                            UserDefaults.standard.removeObject(forKey:PCE.slot(id))
                            updateRecord(id){$0.failed=nil;$0.rejected56=nil;$0.knownFault=nil;$0.issue=nil;$0.crashCount=nil;$0.crashSignature=nil;$0.lastDecision74=nil;$0.wineProbe74=nil}
                        }.disabled(playing || pending)
                        Button(ui("可以正常遊玩")) {if let last=record(id).last {updateRecord(id){$0.confirm74(last)};storeVerdict73(id,"success");GameMonitor.write(id:id,inspection:GameMetadata.inspect(g.client,id),backend:last,result:"使用者確認可遊玩")}}
                        ForEach(["白畫面","黑畫面","無視窗"],id:\.self){issue in
                            Button(ui(issue)){
                                guard let last=record(id).last else{return}
                                var current=GameMetadata.inspect(g.client,id)
                                current.session=record(id).session ?? ""
                                updateRecord(id){$0.issue=issue;$0.result="使用者回報 · "+issue;$0.reject56(last)}
                                GameMonitor.write(id:id,inspection:current,backend:last,result:"使用者回報 · "+issue)
                                storeVerdict73(id,issue=="無視窗" ? "launch":"display")
                                status="已記錄 · "+issue
                            }
                        }
                        Button(ui("無法正常遊玩")) {if let last=record(id).last {updateRecord(id){$0.reject56(last);$0.result="使用者確認失敗"};storeVerdict73(id,"other");GameMonitor.write(id:id,inspection:GameMetadata.inspect(g.client,id),backend:last,result:"使用者回報失敗（含白畫面）");status=record(id).choice == .auto ? "已記錄；若為已知底層錯誤，不會自動重試；可查看診斷。" : "已記錄；手動模式請在遊戲設定選擇其他後端。"}}
                    }}

    }
    func options(_ g:Game,_ id:String)->some View {
        Group {
            VStack(alignment:.leading,spacing:16){
                HStack {Text(ui("遊戲設定")).font(.title2.bold());Spacer();Button(ui("完成")){settings=false}.keyboardShortcut(.defaultAction)}
                Form {
                    languagePicker
                    Section("Prism") {
                        LabeledContent(language=="en" ? "Version":"版本",value:"3.0 (74)")
                        Button(language=="en" ? "First launch & security…" : "首次開啟與安全性說明…"){_ = setupGuide62(start:false)}
                        reportButton74
                        Button {showFeedback60=true} label:{Label(language=="en" ? "Write feedback…":"撰寫回饋…",systemImage:"bubble.left")}
                    }
                    Section(language=="en" ? "Environment":"執行環境"){
                        Button(language=="en" ? "System check & repair…":"檢查與修復…"){settings=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.35){showHealth=true}}
                        if let note=Shelf69.note(id,en:language=="en"){LabeledContent(language=="en" ? "Player reports":"玩家回報",value:note)}
                        if let verified=record(id).verified {
                            LabeledContent(language=="en" ? "Verified locally":"本機已確認",value:ui(verified.title))
                            if let d=record(id).confirmedAt74 {Text(d.formatted(date:.abbreviated,time:.shortened)).font(.caption)}
                            if record(id).choice != .auto && record(id).choice != verified {
                                Button(english72 ? "Restore confirmed route":"恢復已確認的啟動方式"){updateRecord(id){$0.choice = .auto}}.disabled(playing || pending)
                            }
                        }
                    }
                    recovery56(g)
                    if Profile.known(id) && !Profile.legacy && (id != "1943950" || captureFix) {
                        TunePanel69(id:id,en:language=="en",window:id=="1943950" ? backroomsWindow:windowed,tune:tune(id))
                    }
                    Section(ui("遊戲")){
                        if Profile.known(id) || (GameMetadata.inspect(g.client,id).engine=="Unreal Engine" && !record(id).choice.direct) {
                            Toggle(ui("視窗模式"),isOn:id=="1943950" ? $backroomsWindow : $windowed)
                        }
                        if Profile.known(id) {
                            Toggle(ui("自動鎖定滑鼠"),isOn:$confinePointer).disabled(!(id=="1943950" ? backroomsWindow : windowed))
                            if (id=="1943950" ? backroomsWindow : windowed) && confinePointer {Text(ui("遊戲視窗取得焦點後自動限制；F8 或 Esc 暫停／恢復，切換 App 自動解除。")).font(.caption).foregroundStyle(.secondary)}
                            if !Profile.legacy && (id != "1943950" || captureFix) {Toggle("Metal HUD",isOn:hudFor72(id))}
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
                            LabeledContent(english72 ? "Last requested route":"上次要求的啟動方式",value:record(id).last.map{ui($0.title)} ?? "—")
                            if let reason=record(id).lastDecision74 {Text(verbatim:reason).font(.caption).textSelection(.enabled)}
                            if Route55.api[id]==nil,Engine74.target(id,inspection) != nil {
                                Toggle(english72 ? "Test 32-bit graphics before launch":"啟動前測試 32 位元圖形模式",isOn:Binding(get:{record(id).allowProbe74==true},set:{v in updateRecord(id){$0.allowProbe74=v}})).disabled(playing || pending)
                                Text(english72 ? "Can start the game executable directly after the test passes. Leave off for games needing launchers.":"通過測試後可直接啟動遊戲執行檔。需要啟動器的遊戲請保持關閉。").font(.caption)
                            }
                            if inspection.engine=="Unity" {Toggle(ui("本機 Unity 診斷紀錄"),isOn:$unityTrace)}
                            LabeledContent(ui("觀測後端"),value:ui(record(id).observed ?? "未知"))
                            LabeledContent(ui("遊戲引擎"),value:ui(inspection.engine))
                            LabeledContent(ui("執行檔"),value:ui(inspection.arch))
                            LabeledContent(ui("圖形 API"),value:ui(inspection.apiDescription))
                            if !Profile.legacy && Bundle.main.url(forResource:"cpu-i686",withExtension:"exe",subdirectory:"DiagnosticsLab") != nil {
                                Button(ui(probeRunning ? "正在檢查架構…" : "檢查 32 / 64 位元相容性")){runArchitectureProbe(g,id)}.disabled(probeRunning || playing || pending || repairing)
                                if probeRunning {
                                    Button(language=="en" ? "Cancel test":"取消測試"){worker57?.cancel()}
                                } else if let api=Engine74.target(id,inspection) {
                                    Button("x86 · Direct3D "+api+(language=="en" ? " · Test now":" · 立即測試")){runArchitectureProbe(g,id,target:api)}
                                        .disabled(playing || pending || repairing || !externalRunning.isEmpty)
                                    Text(language=="en" ? "Manual tests may show Wine setup windows. Passing results are cached for up to 24 hours.":"手動測試可能顯示 Wine 設定視窗，通過的結果最多快取 24 小時。").font(.caption)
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
                                            storeVerdict73(id,issue=="無視窗" ? "launch":"display")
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
            .sheet(isPresented:$showIssue){issuePanel74}
            .sheet(isPresented:$showFeedback60){Feedback60(english:language=="en")}
        }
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
    func importGame(_ url:URL,title:String?=nil,origin:String?=nil){
        if let existing=games.first(where:{$0.path==url.path}){query="";selection=existing.id;return}
        if let old=removed70.first(where:{$0.path==url.path}) {restoreEntry70(old);return}
        let game = Game(name:title ?? url.deletingPathExtension().lastPathComponent,path:url.path,origin74:origin)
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
        error=""
        do {
            try fm.createDirectory(at:folder ?? game.prefix,withIntermediateDirectories:true)
            let client = (game.trial != nil || (!Profile.legacy && args[0].lowercased().hasSuffix("/steam.exe"))) && !args.contains("-shutdown")
            let isBackrooms = game.path == nil && !gravitas && args[0].lowercased().hasSuffix("/backrooms.exe")
            let collectSpectator = isBackrooms && spectatorDiagnostics
            var diagnosticLog:URL?
            if collectSpectator {
                guard let url=CompatibilityLab.privateLog(id:"1943950") else {throw SetupProblem("無法建立後室觀戰診斷日誌；可關閉診斷後重新啟動。")}
                diagnosticLog=url
            }
            let log = diagnosticLog ?? launchLog ?? (folder ?? game.prefix).appendingPathComponent(client ? "steam-prism.log":"wine.log")
            if !fm.fileExists(atPath:log.path){ fm.createFile(atPath:log.path,contents:nil) }
            let handle = try FileHandle(forWritingTo:log)
            defer{try? handle.close()}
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
                let marker="PRISM-30-74 · AppID "+compatID+" · "+compatMode.rawValue+" · "+Date().description+"\n"
                try handle.write(contentsOf:Data(marker.utf8))
            }
            if client {
                let marker="\nPRISM-140 Steam "+SteamIsolation.mode61+" "+Date().description+"\n"
                try handle.write(contentsOf:Data(marker.utf8))
            }
            let isGame = gravitas || isBackrooms
            let voiceLaunch = isGame && !gravitas && alternate == BackroomsRuntime.voiceWine
            if isGame {BackroomsRuntime.configure(&env,voice:voiceLaunch,appID:gravitas ? "1067310":"1943950")}
            if collectSpectator {
                env["WINEDEBUG"]=BackroomsSpectatorDiagnostics.channels
                let header="PRISM-30-74 SPECTATOR_DIAGNOSTICS · "+ISO8601DateFormatter().string(from:Date())+" · requested DX11 · "+(Profile.legacy ? "legacy runtime":SteamIsolation.mode61)+"\n"
                try handle.write(contentsOf:Data(header.utf8))
            }
            env["WINEPREFIX"] = (folder ?? game.prefix).path
            env["PATH"] = URL(fileURLWithPath:engine).deletingLastPathComponent().path + ":" + (env["PATH"] ?? "/usr/bin:/bin")
            let currentID=gravitas ? "1067310":"1943950"
            if isGame {
                env["MTL_HUD_ENABLED"] = hudFor72(currentID).wrappedValue && attempt==0 ? "1":"0"
                if let t=games.first(where:{$0.key69==currentID})?.tuning {
                    task.arguments=t.resolved70.apply(args,&env,id:currentID,retry:attempt>0,legacy:Profile.legacy)
                }
            }
            let localDXMT=game.path.map{!client && !Profile.legacy && compatID==nil && Capability70.direct($0)} ?? false
            let trackedKey=localDXMT ? game.key69:currentID
            let tracked=(isGame || localDXMT) && !Profile.legacy && attempt==0
            let tried=games.first{$0.key69==trackedKey}?.tuning ?? Tuning69()
            if localDXMT {tried.applyLocal70(&env,supported:true,hud:hudFor72(trackedKey).wrappedValue)}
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
                    if game.path != nil {observed69.remove(game.key69)}
                    if tracked,let idx=games.firstIndex(where:{$0.key69==trackedKey}) {
                        var item=games[idx]
                        if item.failedTuning70(tried,exit:p.terminationStatus,seconds:Date().timeIntervalSince(launched),stopped:stopping || (isGame && stopRequested)) {
                            games[idx]=item;recentLaunch70[trackedKey]=nil;save()
                        }
                    }
                    if isGame {
                        observed69.remove(currentID)
                        if isBackrooms {watch58?.cancel();backroomsConnectionReport=connectionEvidence(game)}
                        playing=false
                        activeID=""
                        status="遊戲已結束"
                        if !args.contains("-fullscreen") && !stopRequested && !stopping && p.terminationReason == .exit && Profile.retry(enabled:recover,attempt:attempt,code:p.terminationStatus,seconds:Date().timeIntervalSince(launched)) {
                            let next=args.filter{arg in !["-windowed","-ResX=","-ResY=","-WinX=","-WinY="].contains(where:{arg.hasPrefix($0)})} + Profile.window(true)
                            preparing71=currentID;pending=true
                            status="啟動失敗，3 秒後以 960 × 540 視窗重試一次…"
                            launchTask=Task { @MainActor in
                                do {
                                    try await Task.sleep(nanoseconds:3_000_000_000)
                                    let session=try await Session.probe(game)
                                    try Task.checkCancellation()
                                    pending=false;preparing71=nil
                                    guard session.steam && !session.game else {status="已略過重試，請檢查 Steam 與遊戲狀態。";return}
                                    run(game,next,alternate:engine,folder:folder,gravitas:gravitas,attempt:1)
                                } catch {pending=false;preparing71=nil;status="已停止重試"}
                            }
                            return
                        }
                    }
                    if let compatID,activeID==compatID,record(compatID).session==launchLog?.deletingPathExtension().lastPathComponent {genericExit=p.terminationStatus}
                    if compatID == nil && p.terminationStatus != 0 && !(isGame && stopRequested) && game.key69 != stopping71 { error = (gravitas ? "Gravitas":game.name) + " 程序結束，回傳代碼 " + String(p.terminationStatus) + "。請查看環境中的 " + log.lastPathComponent + "。" }
                }
            }
            let manualOffset71=args.contains("-applaunch") && launchLog==nil ? GameMonitor.cursor(GameMonitor.logURL(game.client)):0
            try task.run(); if isBackrooms {beginIncidentWatch(collectSpectator ? diagnosticLog:nil)}; busy.insert(game.id); status = args.contains("-nosound") ? "已送出無音效測試要求" : args.contains("steam://install/1943950") ? "請在 Steam 確認安裝" : args.contains("-shutdown") ? "已要求 Steam 結束" : "已送出啟動要求 · " + (args.count == 1 && game.path==nil ? "Steam" : game.name)
            if tracked {recentLaunch70[trackedKey]=tried}
            if game.path != nil || isGame || compatID != nil || args.contains("-applaunch") {Cloud70.stats("launch_ok")}
            if game.path != nil {observed69.insert(game.key69)}
            if args.contains("-applaunch") && launchLog==nil,let id=args.dropFirst(2).first,UInt32(id) != nil {
                let title=GameMetadata.inspect(game.client,id)
                if let log=CompatibilityLab.privateLog(id:id) {
                    playing=true;activeID=id;genericExe=title.exe?.lastPathComponent;stopRequested=false
                    observe(game,id,title,.dxmt,manualOffset71,log,true,[],nil)
                }
            }
            if isGame {observed69.insert(currentID);stopRequested=false;playing=true;activeID=currentID; status=attempt==1 ? "已重試 · 960 × 540 · 效能顯示已關閉" : voiceLaunch ? "遊戲已啟動，已允許使用麥克風。" : "遊戲已啟動，請稍候。"}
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
        } catch {
            if game.path != nil || gravitas || compatID != nil {Cloud70.stats("launch_error")}
            self.error=error.localizedDescription
        }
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
        if !force && (playing || !externalRunning.isEmpty || pending) {status="請先結束遊戲。";return}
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
                    guard !playing && running71.isEmpty else{status="請先結束遊戲。";return}
                    if !Profile.legacy {
                        let session=try await Session.probe(t)
                        guard session.steam else{steamVisible71=false;status=english72 ? "Steam has already quit.":"Steam 已結束。";return}
                        guard !session.game,!playing,!pending,running71.isEmpty else{status="請先結束遊戲。";return}
                    }
                    try await scopedCommand(t,[exe.path,"-shutdown"])
                    status="已送出 Steam 結束要求。如果仍卡住，使用強制結束環境。"
                }
            } catch {status="未能結束 Steam · "+error.localizedDescription;self.error=status}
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
    func storeVerdict73(_ id:String,_ kind:String){
        if let game=games.first(where:{$0.path==nil && $0.key69==id}) {setCheck72(game,kind)}
    }
    @State var installingSteam=false
    @State var fallback=false
    @AppStorage("prismOpenedSetupGuide62") private var sawGuide62=false
    func setupGuide62(start:Bool)->Bool {
        let en=language=="en"
        let alert=NSAlert()
        alert.messageText=en ? "Opening Prism and Wine for the first time" : "首次開啟 Prism 和 Wine"
        alert.informativeText=en ? "For a verified official download blocked as an unidentified developer, go to System Settings → Privacy & Security → Open Anyway." : "若官方下載的檔案因無法驗證開發者而被阻擋，請到「系統設定」→「隱私權與安全性」→「強制開啟」。"
        alert.addButton(withTitle:start ? (en ? "Continue Setup":"繼續設定") : (en ? "Done":"完成"))
        if start {alert.addButton(withTitle:en ? "Cancel":"取消").keyEquivalent="\u{1b}"}
        return alert.runModal() == .alertFirstButtonReturn
    }
    func prepare(_ host:Game,_ folder:URL?=nil,manual:URL?=nil) {
        guard canRepair69 else{return}
        let consent=NSAlert()
        consent.messageText=language=="en" ? "Check and install missing components?" : "檢查並安裝缺少的元件？"
        consent.informativeText=language=="en" ? "Prism checks Rosetta, Wine, graphics and Steam. Missing components may be downloaded. Follow Apple’s prompt if needed. Steam is available after verification." : "檢查 Rosetta、Wine、圖形元件和 Steam，略過正常元件並下載缺少的項目。若需要 Rosetta，請在 Apple 的提示中確認。驗證後即可開啟 Steam。"
        if !sawGuide62 {
            consent.informativeText += language=="en" ? "\nIf macOS cannot verify the developer, check the source before using Privacy & Security → Open Anyway." : "\n若 macOS 無法驗證開發者，確認來源後可到「隱私權與安全性」選「強制開啟」。"
        }
        consent.addButton(withTitle:language=="en" ? "Continue":"繼續")
        consent.addButton(withTitle:language=="en" ? "Cancel":"取消").keyEquivalent="\u{1b}"
        guard consent.runModal() == .alertFirstButtonReturn else{return}
        setupNotes=[]
        phase73 = .rosetta
        showProgressLog73=false
        fallback=false
        sawGuide62=true
        query=""
        let token=UUID()
        rosettaTerminal65=false
        setupID56=token
        error=""
        resetPCE();generalProbe55=""
        logSetup("正在檢查環境…")
        setupTask=Task { @MainActor in
            defer{logSetup(status);setupID56=UUID();setupTask=nil;installingSteam=false;revision+=1}
            do {
                try EnvironmentCheck.platform()
                do {try await Setup56.rosetta {message in
                    logSetup(message)
                    if message.hasPrefix("尚未偵測到 Rosetta"),!rosettaTerminal65 {
                        let a=NSAlert()
                        a.messageText=language=="en" ? "No Apple installer visible?":"沒有看到 Apple 安裝視窗？"
                        a.informativeText=language=="en" ? "Use Terminal to start Apple's Rosetta installer, or keep waiting if installation has started.":"如果還沒有開始，請在終端機啟動 Apple 的 Rosetta 安裝程式。若已在安裝，請選繼續等待。"
                        a.addButton(withTitle:language=="en" ? "Keep waiting":"繼續等待")
                        a.addButton(withTitle:language=="en" ? "Open Terminal":"開啟終端機")
                        if a.runModal() == .alertSecondButtonReturn {
                            openRosetta73()
                        }
                    }
                }}
                catch is CancellationError {throw CancellationError()}
                catch {
                    let hint=language=="en" ? "Rosetta not detected. Use Terminal, then retry.":"尚未偵測到 Rosetta，請在終端機安裝後重試。"
                    throw SetupProblem(hint)
                }
                try Task.checkCancellation()
                logSetup(language=="en" ? "Rosetta ready":"Rosetta 已就緒")
                try Task.checkCancellation()
                phase73 = .runtime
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
                    logSetup(language=="en" ? "Verifying components…":"正在驗證元件…")
                    try await Bootstrap.install(from:folder){message in
                        DispatchQueue.main.async {if setupID56==token && !installingSteam {logSetup(message)}}
                    }

                }
                try Task.checkCancellation()
                setupID56=UUID()
                logSetup("正在檢查 Wine…")
                try await EnvironmentCheck.probe(MetalRuntime.wine)
                if newClient {
                    phase73 = .steam
                    let downloadID=UUID()
                    setupID56=downloadID
                    logSetup(manual==nil ? "正在下載 Steam…":"正在檢查 Steam…")
                    let file:URL
                    if let manual {file=manual}
                    else {file=try await Bootstrap.steamInstaller {message in
                        DispatchQueue.main.async {if setupID56==downloadID && !installingSteam {logSetup(message)}}
                    }}
                    try Task.checkCancellation()
                    installingSteam=true
                    logSetup("正在安裝 Steam…")
                    try await Bootstrap.setupSteam(file,wine:MetalRuntime.wine,prefix:host.metalPrefix,shared:Profile.legacy ? MetalRuntime.shared:nil)
                }
                try Task.checkCancellation()
                phase73 = .verify
                logSetup("正在檢查 Steam…")
                try Setup56.validatePE(steamFile)
                Cloud70.stats("setup_ok")
                logSetup(language=="en" ? "Steam verified":"Steam 已驗證")
                needsSetup56=false
                scan(host)
                if guide72 == .setup {
                    guide72 = .ready
                    status=""
                } else {
                    sendSteam(host,[])
                    if error.isEmpty {status="請在 Steam 登入，安裝完成的遊戲會自動加入。"}
                }
            } catch is CancellationError {status="已取消"}
            catch {
                Cloud70.stats("setup_error")
                needsSetup56=true
                status=error.localizedDescription
                fallback=false
            }
        }
    }
    var shouldOfferRosettaTerminal74:Bool {
        phase73 == .rosetta && !rosettaTerminal65 && status.hasPrefix("macOS 未開啟")
    }
    func openRosetta73() {
        guard !rosettaTerminal65 else{return}
        if let url=Bundle.main.url(forResource:"InstallRosetta",withExtension:"command"),NSWorkspace.shared.open(url) {
            rosettaTerminal65=true
        } else {error="Terminal: /usr/sbin/softwareupdate --install-rosetta"}
    }
    func continueSetup73(_ host:Game){
        guard canRepair69,!scanBusy72,let snapshot=snapshot73,snapshot.platform else{return}
        guard snapshot.ready else {prepare(host);return}
        needsSetup56=false
        status=""
        scan(host)
        if guide72 == .setup {guide72 = .ready}
        else {openSteam71()}
    }
    func alternate73(_ host:Game)->some View {
        DisclosureGroup(ui("其他安裝方式"),isExpanded:$fallback){
            VStack(spacing:10) {
                if !Profile.legacy && snapshot73?.core != true {
                    Button(ui("匯入元件資料夾…")){
                        let panel=NSOpenPanel();panel.canChooseFiles=false;panel.canChooseDirectories=true
                        if panel.runModal() == .OK,let u=panel.url {prepare(host,u)}
                    }.disabled(!canRepair69)
                    HStack{
                        ForEach(Bootstrap.packages.map{$0.0},id:\.self){link in
                            Link(link.contains("dxmt") ? "DXMT":"Wine",destination:URL(string:link)!)
                        }
                    }
                } else {
                    Link(ui("下載 Steam"),destination:Bootstrap.steamURL)
                    Button(ui("選擇 SteamSetup.exe…")){
                        guard let file=choose(),file.lastPathComponent.lowercased()=="steamsetup.exe" else{return}
                        prepare(host,manual:file)
                    }.disabled(!canRepair69)
                }
                Button(english72 ? "Help opening Prism or Wine" : "Prism 或 Wine 無法開啟？"){_ = setupGuide62(start:false)}.buttonStyle(.link)
            }.padding(.top,8)
        }.frame(maxWidth:360)
    }
    func welcome(_ host:Game)->some View {
        let en=english72
        return VStack(spacing:16){
            readiness72(host)
            if setupTask != nil {
                if !installingSteam {Button(ui("取消")){setupTask?.cancel()}}
                if !setupNotes.isEmpty {
                    DisclosureGroup(en ? "Installation log":"安裝紀錄",isExpanded:$showProgressLog73){
                        ScrollView{Text(setupNotes.suffix(8).joined(separator:"\n")).font(.caption.monospaced()).textSelection(.enabled)}
                            .frame(height:108)
                    }.frame(maxWidth:420)
                }
            } else if let snapshot=snapshot73,!scanBusy72 {
                if !status.isEmpty && !snapshot.ready {
                    Text(ui(status)).font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        .textSelection(.enabled).frame(maxWidth:430)
                }
                if !snapshot.translated && snapshot.platform {
                    if rosettaTerminal65 {
                        Text(en ? "Finish the Apple installer in Terminal, then check again.":"請依終端機的 Apple 提示完成安裝，再按「重新檢查」。")
                            .font(.callout)
                    } else {
                        Button(en ? "Install Rosetta in Terminal…":"在終端機安裝 Rosetta…"){openRosetta73()}.buttonStyle(.link)
                    }
                }
                HStack(spacing:14){
                    Button(en ? "Check again":"重新檢查"){
                        rosettaTerminal65=false;scanBusy72=true;scanAttempt73+=1
                    }.controlSize(.large)
                    let next=snapshot.ready ? (en ? "Continue":"繼續") :
                        needsSetup56 ? (en ? "Retry setup":"重試設定"):(en ? "Install & continue":"安裝並繼續")
                    Button(next){continueSetup73(host)}.controlSize(.large).buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction).disabled(!canRepair69 || !snapshot.platform)
                }
                if !snapshot.ready && snapshot.platform {alternate73(host)}
                if setupNotes.count>1 {Button(en ? "Setup history":"查看安裝紀錄"){showHealth=true}.buttonStyle(.link)}
                if guide72 == .none && needsSetup56 {
                    Button(en ? "Return to library":"回到遊戲庫"){needsSetup56=false;status="";browse72(.all)}.buttonStyle(.link)
                }
            }
        }.padding(20)
    }
    func scan(_ host:Game){
        var changed=false
        let roots=SteamRoots72.shared.roots(host.client,refresh:true)
        let manifests=Set(roots.flatMap{(try? fm.contentsOfDirectory(atPath:$0.appendingPathComponent("steamapps").path)) ?? []})
        for f in manifests.sorted() where f.hasPrefix("appmanifest_") && f.hasSuffix(".acf") {
            let id=String(f.dropFirst(12).dropLast(4))
            guard !hiddenIDs.split(separator:",").contains(Substring(id)),StoreLink.parse(id)?.0==id,id != "228980",Library70.valid(GameMetadata.manifest(host.client,id),id),let title=GameMetadata.title(host.client,id) else{continue}
            if id=="1943950" {
                if !games.contains(where:{$0.path==nil && ($0.steamID==nil || $0.steamID==id)}) {
                    games.append(Game(id:host.id,name:title))
                    if removed70.contains(where:{$0.id==host.id}) {archived70=(try? JSONEncoder().encode(removed70.filter{$0.id != host.id})) ?? archived70}
                    changed=true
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
        // A nil selection intentionally keeps the collection visible.
        if next != installStates {installStates=next;revision+=1}
        else if changed {revision+=1}
    }
    var removed70:[Game] {(try? JSONDecoder().decode([Game].self,from:archived70)) ?? []}
    func locked70(_ g:Game)->Bool {
        libraryLocked56 || (g.path != nil && busy.contains(g.id)) || observed69.contains(g.key69) || externalRunning.contains(g.key69) ||
        ((pending || playing) && (activeID.isEmpty || activeID==g.key69)) || setupTask != nil || repairing || stopping
    }
    func removeFromList59(_ game:Game,placeholder:Bool=false) {
        guard !locked70(game),games.contains(where:{$0.id==game.id}),
            archived70.isEmpty || (try? JSONDecoder().decode([Game].self,from:archived70)) != nil,
            let bytes=try? JSONEncoder().encode([game]+removed70.filter{$0.key69 != game.key69}) else{
            error=language=="en" ? "Cannot change this library entry right now.":"暫時無法更動此項目。";return
        }
        archived70=bytes
        if game.path==nil && !placeholder {hiddenIDs=Library70.hidden(hiddenIDs,id:game.key69,hide:true)}
        if game.path==nil && game.steamID==nil {steamHost=Game(id:game.id,name:"Steam");persistentHost70=game.id.uuidString}
        games.removeAll{$0.id==game.id}
        if selection==game.id {selection=nil}
        save()
    }
    func restoreEntry70(_ g:Game) {
        guard !libraryLocked56 else{return}
        hiddenIDs=Library70.hidden(hiddenIDs,id:g.key69,hide:false)
        let restored=games.first(where:{$0.key69==g.key69}) ?? g
        if !games.contains(where:{$0.id==restored.id}) {games.append(restored);save()}
        archived70=(try? JSONEncoder().encode(removed70.filter{$0.id != g.id})) ?? archived70
        chooseResult(restored)
    }
    func initialGame73()->UUID? {
        let ordered=unfiltered74
        if let id=UUID(uuidString:savedSelection73),ordered.contains(where:{$0.id==id}) {return id}
        if let game=ordered.first(where:{$0.path==nil && $0.key69==lastSteamSelection}) {return game.id}
        return ordered.first?.id
    }
    var searching:Bool {!LibrarySearch.key(query).isEmpty}
    func chooseResult(_ game:Game) {
        closeSearch74()
        selection=game.id
    }
    var workspace72:some View {
        NavigationSplitView(columnVisibility:$columns) {
            sidebar72
        } detail: {
            Group {
                if let host=hostGame {canvas72(host)}
            }.navigationTitle(Space70.active == nil ? prismTitle:prismTitle+(language=="en" ? " · Dedicated":" · 獨立環境"))
            .toolbar {
                ToolbarItemGroup(placement:.primaryAction){
                    Button{entry="";adding=true}label:{Label(ui("加入遊戲"),systemImage:"plus")}
                        .help(ui("加入遊戲")).keyboardShortcut("o").accessibilityIdentifier("prism.library.add")
                    Button{if let host=hostGame {scan(host)}}label:{Label(ui("掃描已安裝的 Steam 遊戲"),systemImage:"arrow.clockwise")}
                        .help(ui("掃描已安裝的 Steam 遊戲")).keyboardShortcut("r").disabled(libraryLocked56)
                    Button{
                        if games.contains(where:{$0.id==selection && $0.path==nil}) {settings=true}
                        else {preferences70=true}
                    }label:{Label(english72 ? "Settings":"設定",systemImage:"gearshape")}
                        .help(english72 ? "Settings":"設定").accessibilityIdentifier("prism.settings")
                    tools69
                }
                ToolbarItem(placement:.primaryAction){
                    Button{accountOpen74=true}label:{
                        Label(english72 ? "Prism Account":"Prism 帳號",systemImage:account74.user==nil ? "person.crop.circle":"person.crop.circle.fill")
                    }.help(english72 ? "Prism Account":"Prism 帳號").accessibilityIdentifier("prism.account")
                }
            }
        }
    }
    var body:some View {
        ZStack {
            if guide72 != .none, let host=hostGame {onboarding72(host)}
            else {workspace72}
        }
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.willTerminateNotification)){_ in windowLifecycle71()}
        .onDisappear{Monitor70.shared.shutdown71()}
        .sheet(item:$detailItem73){game in
            if let host=hostGame {details73(game,host)}
        }
        .sheet(isPresented:$showWindows71){WindowPanel71(en:language=="en")}
        .onOpenURL{u in
            guard let id=GameLink69.decode(u) else{return}
            if let game=games.first(where:{$0.id==id}) {chooseResult(game)}
            else {error=language=="en" ? "This shortcut no longer matches a game.":"遊戲庫已經沒有這個捷徑對應的遊戲。"}
        }.onChange(of:status){_,v in
            if setupTask != nil && !v.isEmpty && setupNotes.last != ui(v) {setupNotes=Array((setupNotes+[CompatibilityLab.redact(ui(v))]).suffix(50))}
        }.dropDestination(for:URL.self){ urls,_ in
            guard guide72 == .none else{return false}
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
            Button(ui("結束遊戲"),role:.destructive){if let game=stopChoice71{stopSelected71(game)}}
        } message:{Text((stopChoice71?.name ?? "")+(language=="en" ? " · Save progress first. Steam stays open.":" · 請先儲存進度。Steam 會保持開啟。"))}
        .confirmationDialog(language=="en" ? "Force quit this game?":"要強制結束這款遊戲嗎？",isPresented:Binding(get:{forceGame71 != nil},set:{if !$0{forceGame71=nil}}),titleVisibility:.visible,presenting:forceGame71){ item in
            Button(ui("強制結束"),role:.destructive){stopSelected71(item.game,force:item)}
            Button(ui("取消"),role:.cancel){}
        } message:{item in
            Text(item.game.name+(language=="en" ? " is still running. Check for a save prompt. Force quit loses unsaved progress.":" 仍在執行，請先確認遊戲是否正在等待儲存。強制結束會遺失未儲存的進度。"))
        }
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
        .sheet(isPresented:$center70){performance70}
        .sheet(isPresented:$manage70){management70}
        .sheet(item:$media70){game in if let host=hostGame {MediaPanel70(en:language=="en",game:game,client:host.client)}}
        .sheet(isPresented:$preferences70){generalPreferences70}
        .sheet(isPresented:$showHealth){
            if let host=hostGame {HealthPanel69(en:language=="en",host:host,canRepair:canRepair69,history:setupNotes){
                showHealth=false
                DispatchQueue.main.async{query="";prepare(host)}
            }}
        }
        .sheet(isPresented:$accountOpen74){accountSheet74}
        .sheet(isPresented:$importPanel74){manager74(importing:true)}
        .onChange(of:selection){_,id in
            savedSelection73=id?.uuidString ?? ""
            let selected=games.first{$0.id==id}
            lastSteamSelection=selected?.path==nil ? (selected?.key69 ?? ""):""
            if !pending && !playing && setupTask==nil && !needsSetup56 {status=""}
        }
        .onAppear{
            guard !didCheckLaunch else{return}
            let upgraded72 = !started72 && !data.isEmpty
            if compatibilityData.isEmpty && !earlierData55.isEmpty {compatibilityData=earlierData55}
            if !compatibilityData.isEmpty {
                if backup54.isEmpty {backup54=compatibilityData}
                if let old=try? JSONDecoder().decode([String:CompatibilityRecord].self,from:compatibilityData) {records=old}
                else {recordsWritable=false;error="相容性資料無法讀取，已保留原檔並暫停寫入。"}
            }
            if let saved = try? JSONDecoder().decode([Game].self,from:data) {games = saved}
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
            if let g=games.first(where:{$0.path==nil && $0.steamID==nil}) {persistentHost70=g.id.uuidString}
            if let uuid=UUID(uuidString:persistentHost70) {steamHost=Game(id:uuid,name:"Steam")}
            else {persistentHost70=steamHost.id.uuidString}
            games=games.filter{Library70.visible($0,hidden:hiddenIDs)}
            if !migrated70 {
                if let g=games.first(where:{$0.path==nil && $0.steamID==nil}),
                   Library70.placeholder(g,manifest:GameMetadata.manifest(g.client,g.key69)) {
                    removeFromList59(g,placeholder:true)
                }
                migrated70=true
            }
            save(); if let host=hostGame {scan(host)}
            if !didCheckLaunch {
                didCheckLaunch=true
                columns = .all
                if ![0,1,2,3,4].contains(sort69) {sort69=0}
                if selection==nil {
                    selection=initialGame73()
                }
                if let host=hostGame, !finished72 {
                    let existing72 = upgraded72 || !games.isEmpty || Profile.legacy || Space70.active != nil
                    guide72=Guide72.entry(existing:existing72,resume:started72,configured:MetalRuntime.ready && fm.fileExists(atPath:host.client.appendingPathComponent("steam.exe").path))
                    started72=true
                    if guide72 == .none {finished72=true}
                }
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
                    let keys=games.filter{$0.path==nil}.map(\.key69)
                    let (live,steam)=await Task.detached(priority:.utility){()->(Set<String>?,Bool?) in
                        guard let processes=Processes71.read() else{return (nil,nil)}
                        let ids=keys.filter { id in
                            guard let folder=GameMetadata.install(host.client,id) else{return false}
                            return processes.matches(folder.lastPathComponent)
                        }
                        return (Set(ids),processes.steam)
                    }.value
                    if !Task.isCancelled {
                        if let live {externalRunning=live}
                        if let steam {steamVisible71=steam}
                        tick69(running71)
                    }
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
