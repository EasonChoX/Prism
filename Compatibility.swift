import Foundation
import CryptoKit
import CoreGraphics

enum GraphicsBackend: String, Codable, CaseIterable { case auto, dxmt, dxmtDirect, wined3d, unityGL, noVulkan, vk32
    var title:String { switch self {case .vk32:return "WineD3D · Vulkan (x86)";case .auto: return "自動";case .dxmt:return "Steam 預設（依遊戲架構）";case .dxmtDirect:return "DXMT · 直接啟動（實驗）";case .wined3d:return "WineD3D（實驗）";case .unityGL:return "Unity OpenGL（實驗）";case .noVulkan:return "WineD3D · OpenGL（實驗）"} }
}
extension GraphicsBackend {
    var direct:Bool {self != .auto && self != .dxmt}
    static func options(id:String,unity:Bool,arch:String="未知")->[GraphicsBackend] {
        if arch.hasPrefix("x86"),Route55.api[id] != nil {
            return [.auto,.dxmt,.vk32,.noVulkan,.wined3d]+(unity ? [.unityGL]:[])
        }
        return [.auto,.dxmt,.wined3d]+(id=="791470" && arch.hasPrefix("x64") ? [.dxmtDirect]:[])+(unity ? [.unityGL]:[])+(["791470","1210250"].contains(id) ? [.noVulkan]:[])
    }
}
struct CompatibilityRecord: Codable {
    var choice:GraphicsBackend = .auto
    var verified:GraphicsBackend? = nil
    var failed:GraphicsBackend? = nil
    var rejected56:[GraphicsBackend]?
    mutating func reject56(_ backend:GraphicsBackend) {
        var list=rejected56 ?? []
        if let failed,!list.contains(failed){list.append(failed)}
        if !list.contains(backend){list.append(backend)}
        rejected56=list
        failed=backend
        if verified==backend {verified=nil;confirmedAt74=nil}
    }
    var result:String = "尚未測試"
    var last:GraphicsBackend? = nil
    var crashSignature:String? = nil
    var crashCount:Int? = nil
    var allowProbe74:Bool?
    var recommendation74:Recommendation70?
    var lastDecision74:String?
    var confirmedAt74:Date?
    var wineProbe74:Date?
    var routeRevision:Int? = nil
    var knownFault:String? = nil
    // Old automatic failure history refers to a different routing policy.
    // Preserve verified and explicitly chosen settings.
    var previousVerified:GraphicsBackend?
    var previousContext:String?
    var context:String?
    var session:String?
    var observed:String?
    var issue:String?
    mutating func migrateRouting(id:String, key:String?=nil) {
        guard routeRevision != 54 || (key != nil && key != context) else{return}
        if let verified {previousVerified=verified;previousContext=context}
        confirmedAt74=nil;wineProbe74=nil;lastDecision74=nil;verified=nil;last=nil;result="環境變更 · 待重新確認"
        routeRevision=54;context=key;rejected56=nil;failed=nil;knownFault=nil
        crashCount=nil;crashSignature=nil;observed=nil;session=nil;issue=nil
        if choice == .auto && verified == nil {last=nil;result="環境變更 · 待重新測試"}
    }
    func selected(id:String,available:Bool,preferPlain:Bool=false,unity:Bool=false,arch:String="未知")->GraphicsBackend {
        guard available,arch.hasPrefix("x86") || arch.hasPrefix("x64") else{return .dxmt}
        let allowed=GraphicsBackend.options(id:id,unity:unity,arch:arch)
        if choice != .auto,allowed.contains(choice) {return choice}
        if let verified,verified != .auto,allowed.contains(verified) {return verified}
        // No inferred OpenGL, direct launch or renderer change on ambiguous input.
        return .dxmt
    }
    func fallback(arch:String,apis:[String],early:Bool,retried:Bool)->GraphicsBackend? {
        guard early,!retried,choice == .auto,verified==nil,failed==nil,
              last == .dxmt,arch.hasPrefix("x64"),(apis.contains("Direct3D 11") || knownFault?.contains("0x80004005")==true),
              !apis.contains("Direct3D 12"),knownFault?.hasPrefix("D3D11") == true else{return nil}
        return .wined3d
    }
    mutating func confirm74(_ mode:GraphicsBackend,now:Date=Date()) {
        guard mode != .auto,last==mode,context?.count==64 else{return}
        verified=mode;confirmedAt74=now
        rejected56?.removeAll{$0==mode}
        if failed==mode {failed=nil}
        knownFault=nil;issue=nil;crashCount=nil;crashSignature=nil
        result="使用者確認可遊玩"
    }
    mutating func noteCrash(_ signature:String) {
        if crashSignature==signature {crashCount=(crashCount ?? 0)+1}
        else {crashSignature=signature;crashCount=1}
    }
}
// Only follow Steam library roots registered by this bottle. Resolve Wine
// drive letters, disallow UNC paths, and keep alternate disks read-only here.
final class SteamRoots72: @unchecked Sendable {
    static let shared=SteamRoots72()
    private let lock=NSLock()
    private var cache=[String:(TimeInterval,[URL])]()
    static func locations(_ text:String,drive:(String)->URL?,volumes:URL=URL(fileURLWithPath:"/Volumes"))->[URL] {
        var seen=Set<String>(),result=[URL]()
        let mounts=volumes.resolvingSymlinksInPath().standardizedFileURL.path+"/"
        for l in text.split(whereSeparator:{$0.isNewline}) where result.count<16 {
            guard l.utf8.count<4096,l.lowercased().contains("\"path\""),
                  let value=GameMetadata.field(String(l),"path"),!value.unicodeScalars.contains(where:CharacterSet.controlCharacters.contains) else{continue}
            let path=value.replacingOccurrences(of:"\\",with:"/")
            let chars=Array(path.utf8)
            guard chars.count>=3,chars[1]==58,chars[2]==47,(65...90).contains(chars[0]) || (97...122).contains(chars[0]),
                  let base=drive(String(path.prefix(1)).lowercased()+":") else{continue}
            let parts=path.dropFirst(3).split(separator:"/")
            guard !parts.contains(where:{$0==".." || $0=="." || $0.contains(":")}) else{continue}
            let candidate=parts.reduce(base.resolvingSymlinksInPath().standardizedFileURL){$0.appendingPathComponent(String($1))}
            let root=candidate.resolvingSymlinksInPath().standardizedFileURL
            let apps=root.appendingPathComponent("steamapps")
            guard root.path.hasPrefix(mounts),root.path==candidate.path,
                  apps.resolvingSymlinksInPath().path==apps.path,
                  (try? apps.resourceValues(forKeys:[.isDirectoryKey]))?.isDirectory==true,
                  seen.insert(root.path).inserted else{continue}
            result.append(root)
        }
        return result
    }
    func roots(_ client:URL,refresh:Bool=false)->[URL] {
        let now=ProcessInfo.processInfo.systemUptime
        lock.lock()
        let previous=cache[client.path]
        lock.unlock()
        if !refresh,let row=previous,now-row.0<2 {return row.1}
        let f=FileManager.default
        var list=[client]
        let file=client.appendingPathComponent("steamapps/libraryfolders.vdf")
        let prefix=client.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        if let attr=try? f.attributesOfItem(atPath:file.path),attr[.type] as? FileAttributeType == .typeRegular,
           let n=attr[.size] as? UInt64,n<=2_000_000,let s=try? String(contentsOf:file,encoding:.utf8) {
            let drives=prefix.appendingPathComponent("dosdevices")
            list+=Self.locations(s,drive:{letter in
                let link=drives.appendingPathComponent(letter)
                guard (try? f.destinationOfSymbolicLink(atPath:link.path)) != nil else{return nil}
                return link.resolvingSymlinksInPath()
            }).filter{$0.path != client.path}
        }
        lock.lock()
        if cache.count>16 {cache.removeAll()}
        cache[client.path]=(now,list)
        lock.unlock()
        return list
    }
    static func record(_ roots:[URL],id:String)->(URL,String)? {
        guard let app=UInt32(id),app>0,String(app)==id else{return nil}
        for (index,root) in roots.enumerated(){
            let file=root.appendingPathComponent("steamapps/appmanifest_"+id+".acf")
            guard let raw=ManifestCache54.shared.read(file,id:id) else{continue}
            if index>0 && (GameMetadata.field(raw,"appid") != id || !root.path.hasPrefix("/Volumes/") || file.resolvingSymlinksInPath().path != file.path){continue}
            return (root,raw)
        }
        return nil
    }
}
enum GameMetadata {
    static let titles=["2663530":"POOLS","672730":"Find You","291550":"Brawlhalla","2719940":"The Bonerooms","11020":"TrackMania Nations Forever","1536610":"OpenTTD","1289310":"Helltaker","1714040":"Super Auto Pets","1943950":"Escape the Backrooms","1067310":"Gravitas","1985690":"The Looker","1210250":"Island Saver","791470":"DYO","582500":"We Were Here","2325290":"Sky: Children of the Light","2707930":"Palia","211500":"RaceRoom Racing Experience"]
    static func field(_ text:String,_ key:String)->String? {
        let pattern = "(?im)^\\s*\"" + NSRegularExpression.escapedPattern(for:key) + "\"\\s*\"((?:\\\\.|[^\"\\\\])*)\""
        guard let re=try? NSRegularExpression(pattern:pattern),let m=re.firstMatch(in:text,range:NSRange(text.startIndex...,in:text)),let r=Range(m.range(at:1),in:text) else{return nil}
        let s=String(text[r]).replacingOccurrences(of:"\\\"",with:"\"").replacingOccurrences(of:"\\\\",with:"\\").trimmingCharacters(in:.whitespacesAndNewlines)
        return s.isEmpty ? nil:s
    }
    static func record72(_ client:URL,_ id:String)->(URL,String)? {SteamRoots72.record(SteamRoots72.shared.roots(client),id:id)}
    static func manifest(_ client:URL,_ id:String)->String? {record72(client,id)?.1}
    static func title(_ client:URL,_ id:String)->String? {manifest(client,id).flatMap{field($0,"name")} ?? titles[id]}
    static func install(_ client:URL,_ id:String)->URL? {
        guard let (source,s)=record72(client,id),(field(s,"appid") ?? id)==id,let folder=field(s,"installdir"),!folder.contains("/"),!folder.contains("\\"),folder != ".",folder != ".." else{return nil}
        let raw=source.appendingPathComponent("steamapps/common")
        let root=raw.resolvingSymlinksInPath()
        if source.path != client.path && root.path != raw.path {return nil}
        let dir=root.appendingPathComponent(folder).resolvingSymlinksInPath()
        guard dir.path.hasPrefix(root.path+"/"),FileManager.default.fileExists(atPath:dir.path) else{return nil}
        return dir
    }
    static func architecture(_ exe:URL)->String {
        guard let h=try? FileHandle(forReadingFrom:exe) else{return "未知"};defer{try? h.close()}
        guard let b=try? h.read(upToCount:64),b.count>=64,b[0]==77,b[1]==90 else{return "未知"}
        let offset=(0..<4).reduce(UInt64(0)){$0 | UInt64(b[60+$1]) << UInt64(8*$1)}
        guard offset<16_777_216 else{return "未知"}
        do {try h.seek(toOffset:offset)} catch{return "未知"}
        guard let p=try? h.read(upToCount:6),p.count==6,Array(p.prefix(4))==[80,69,0,0] else{return "未知"}
        switch UInt16(p[4]) | UInt16(p[5])<<8 {case 0x14c:return "x86 (32 位元)";case 0x8664:return "x64 (64 位元)";case 0xaa64:return "ARM64";default:return "未知"}
    }
    static func inspect(_ client:URL,_ id:String)->GameInspection {
        guard let folder=install(client,id) else{return GameInspection()}
        let f=FileManager.default
        let entries=(try? f.contentsOfDirectory(at:folder,includingPropertiesForKeys:[.isRegularFileKey,.isDirectoryKey],options:[.skipsHiddenFiles])) ?? []
        let names=entries.map{$0.lastPathComponent.lowercased()}
        var result=GameInspection()
        // Steam owns the protected launch. Observe only the installed top-level executable.
        if id=="291550" {
            result.steamOnly=true
            let matches=entries.filter{$0.lastPathComponent.lowercased()=="brawlhalla.exe"}
            if matches.count==1,let exe=matches.first,
               let attr=try? exe.resourceValues(forKeys:[.isSymbolicLinkKey,.isRegularFileKey]),
               attr.isSymbolicLink==false,attr.isRegularFile==true,
               exe.resolvingSymlinksInPath().path.hasPrefix(folder.path+"/"),architecture(exe) != "未知" {
                result.exe=exe;result.arch=architecture(exe)
            }
            return result
        }
        if names.contains("unityplayer.dll") || entries.contains(where:{$0.lastPathComponent.lowercased().hasSuffix("_data") && f.fileExists(atPath:$0.appendingPathComponent("globalgamemanagers").path)}) {result.engine="Unity"}
        else if names.contains("engine") || names.contains(where:{$0.hasSuffix(".uproject")}) || id=="1943950" || id=="1067310" {result.engine="Unreal Engine"}
        else if names.contains("data.win") {result.engine="GameMaker"}
        let known=["672730":"find_you.exe","791470":"dyo.exe","1210250":"moneybox.exe","1943950":"backrooms.exe","1067310":"drop-win64-shipping.exe","11020":"tmforever.exe","1536610":"openttd.exe","1289310":"helltaker.exe"]
        var candidates=[URL](),remaining=4096
        func visit(_ dir:URL,_ depth:Int) {
            guard let files=try? f.contentsOfDirectory(at:dir,includingPropertiesForKeys:[.isSymbolicLinkKey,.isDirectoryKey,.isRegularFileKey],options:.skipsHiddenFiles) else{return}
            for file in files {
                remaining-=1
                if remaining<0{return}
                guard let v=try? file.resourceValues(forKeys:[.isSymbolicLinkKey,.isDirectoryKey,.isRegularFileKey]),v.isSymbolicLink==false else{continue}
                let name=file.lastPathComponent.lowercased()
                if v.isDirectory==true,depth<4,!name.hasSuffix("_data"),!["engine","content","_commonredist","redist"].contains(name) {visit(file,depth+1)}
                if v.isRegularFile==true,name.hasSuffix(".exe"),!["unitycrashhandler","unins","setup","crashreport","ue4prereq","vc_redist"].contains(where:name.hasPrefix),architecture(file) != "未知" {candidates.append(file)}
            }
        }
        visit(folder,0)
        guard remaining>=0 else{return result}
        func named(_ name:String)->[URL]{candidates.filter{$0.lastPathComponent.lowercased()==name}}
        let shipping=candidates.filter{$0.lastPathComponent.lowercased().hasSuffix("-win64-shipping.exe")}
        let targets=known[id].map(named) ?? (shipping.isEmpty ? candidates:shipping)
        let exe=targets.count==1 ? targets.first:nil
        if id=="11020",named("tmforeverlauncher.exe").count==1 {result.launcher=named("tmforeverlauncher.exe").first}
        let pair=id=="11020" && (candidates.count==2 || (candidates.count==3 && named("testapp.exe").count==1)) && result.launcher != nil && exe?.deletingLastPathComponent().standardizedFileURL.path==folder.standardizedFileURL.path
        let requiresLauncher=names.contains {name in
            ["easyanticheat","battleye","start_protected_game","easyanticheat_eos","anticheat","ealauncher","ubisoftconnect"].contains(where:name.hasPrefix)
        }
        result.steamOnly=requiresLauncher || ((candidates.count>1 || id=="11020") && !pair)
        if shipping.count==1 {result.engine="Unreal Engine"}
        if id=="672730" {
            // Preserve Steam arguments, even when the secondary dump tool is absent.
            result.steamOnly=true
            if names.contains("find_you.runtimeconfig.json") && f.fileExists(atPath:folder.appendingPathComponent("libraries/MonoGame.Framework.dll").path) {
                result.engine="MonoGame (.NET)"
            }
        }
        if let exe,exe.resolvingSymlinksInPath().path.hasPrefix(folder.path+"/"),architecture(exe) != "未知" {result.exe=exe;result.arch=architecture(exe)
            var imports=PEGraphics.imports(exe)
            if result.engine=="Unity",let dll=entries.first(where:{$0.lastPathComponent.lowercased()=="unityplayer.dll"}),dll.resolvingSymlinksInPath().path.hasPrefix(folder.path+"/") {imports.formUnion(PEGraphics.imports(dll))}
            result.apis=PEGraphics.apis(imports)}
        return result
    }
}
struct GameInspection {var launcher:URL?;var steamOnly=false;var session="";var engine="未知";var arch="未知";var exe:URL?=nil;var apis:[String]=[]
    var apiDescription:String {apis.isEmpty ? "未知（可能動態載入）":apis.joined(separator:", ")+"（匯入線索）"}
    var preferPlain:Bool {engine != "Unity" && PEGraphics.preferPlain(apis) || (engine=="GameMaker" && arch.hasPrefix("x86"))}
    var requirement:String {
        if arch=="ARM64" {return "Windows ARM64 執行支援未驗證"}
        if apis.contains("Direct3D 12") {return "Direct3D 12 可能需要額外後端；本版未實作"}
        if exe==nil {return "未唯一辨識 EXE，交由 Steam 啟動"}
        return arch.hasPrefix("x86") ? "WoW64 · 32 位元 Wine，無 x86 DXMT":"依 Steam 啟動設定，實際後端待確認"
    }
}

enum AlternativeRuntime {
    static let root=Bootstrap.home.appendingPathComponent("WineD3D-11.18-Prism141")
    static let hashes=Bootstrap.plainHashes
    static let wine=root.appendingPathComponent("wine/bin/wine").path
    static func ready()->Bool {
        guard FileManager.default.isExecutableFile(atPath:wine) else{return false}
        let required=Bootstrap.patchHashes.merging(Bootstrap.reference53){a,_ in a}
        for (name,expected) in required {
            let path=root.appendingPathComponent("wine/lib/wine/"+name)
            let hash=name.hasPrefix("x86_64-windows/") ? hashes[path.lastPathComponent] ?? expected : expected
            guard (try? Bootstrap.verify(path,hash)) != nil else{return false}
        }
        return true
    }
    static func prepare() throws {
        if ready(){return}
        let f=FileManager.default
        guard Bootstrap.valid(Bootstrap.runtime),!f.fileExists(atPath:root.path) else{throw SetupProblem("WineD3D 環境不存在或不完整；保留原有 DXMT。")}
        let stage=Bootstrap.home.appendingPathComponent(".backend-"+UUID().uuidString)
        defer{try? f.removeItem(at:stage)}
        try f.createDirectory(at:stage,withIntermediateDirectories:true)
        try f.copyItem(at:Bootstrap.runtime.appendingPathComponent("wine"),to:stage.appendingPathComponent("wine"))
        let resources=Bootstrap.runtime
        for (name,hash) in hashes {
            let source=resources.appendingPathComponent("PlainGraphics/"+name)
            try Bootstrap.verify(source,hash)
            let dest=stage.appendingPathComponent("wine/lib/wine/x86_64-windows/"+name)
            try f.removeItem(at:dest);try f.copyItem(at:source,to:dest);try Bootstrap.verify(dest,hash)
        }
        try f.moveItem(at:stage,to:root)
    }
}

enum GameMonitor {
    static func logURL(_ client:URL)->URL {client.appendingPathComponent("logs/gameprocess_log.txt")}
    static func cursor(_ url:URL)->UInt64 { (try? FileHandle(forReadingFrom:url)).map{h in defer{try? h.close()};return (try? h.seekToEnd()) ?? 0} ?? 0 }
    static func recent(_ url:URL,_ offset:UInt64)->String {
        guard let h=try? FileHandle(forReadingFrom:url) else{return ""};defer{try? h.close()}
        let end=(try? h.seekToEnd()) ?? 0
        let start=offset<=end ? offset:0
        try? h.seek(toOffset:max(start,end>262144 ? end-262144:0))
        return String(decoding:(try? h.readToEnd()) ?? Data(),as:UTF8.self)
    }

    // Snapshot once; do not advance beyond bytes actually read if a writer
    // appends concurrently. Cap the diagnostic tail, not the on-disk raw log.
    static func delta(_ url:URL,cursor:inout UInt64)->String {
        guard let h=try? FileHandle(forReadingFrom:url) else{return ""};defer{try? h.close()}
        guard let end=try? h.seekToEnd() else{return ""}
        let start=max(cursor<=end ? cursor:0,end>262144 ? end-262144:0)
        do {
            try h.seek(toOffset:start)
            let data=try h.read(upToCount:Int(end-start)) ?? Data()
            cursor=start+UInt64(data.count)
            return String(decoding:data,as:UTF8.self)
        } catch{return ""}
    }
    static func outcome(_ text:String,_ id:String)->(started:Bool,exit:Int?,tracked:Set<Int>) {
        var started=false,exit:Int?=nil
        var live=Set<Int>(),tracked=Set<Int>()
        var failure:Int?=nil
        for line in text.split(whereSeparator:{$0.isNewline}) where line.contains("AppID "+id+" ") {
            guard let r=line.range(of:"PID "),let pid=Int(line[r.upperBound...].prefix(while:{$0.isNumber})) else{continue}
            if line.contains("adding PID") {
                if live.isEmpty {failure=nil}
                live.insert(pid);tracked.insert(pid);started=true;exit=nil
            }
            if let r=line.range(of:"exit code "),let code=Int(line[r.upperBound...].split(separator:" ").first ?? "") {
                guard live.remove(pid) != nil else{continue}
                if code != 0 {failure=code}
                if live.isEmpty {exit=failure ?? code} else {exit=nil}
            }
        }
        return (started,exit,tracked)
    }
    static func expired(seconds:Double,seen:Bool,window:Bool,cancelled:Bool)->Bool {
        cancelled || (!window && seconds >= (seen ? 300:120))
    }
    static func processList71()->String? {
        let p=Process();p.executableURL=URL(fileURLWithPath:"/bin/ps");p.arguments=["-ax","-o","pid=,ppid=,uid=,comm="]
        let pipe=Pipe();p.standardOutput=pipe;p.standardError=FileHandle.nullDevice
        do {try p.run()} catch{return nil}
        let d=pipe.fileHandleForReading.readDataToEndOfFile();p.waitUntilExit();guard p.terminationStatus==0 else{return nil}
        return String(decoding:d,as:UTF8.self)
    }
    static func processIDs(_ exeName:String)->[Int32]? {
        guard let rows=processList71() else{return nil}
        return Session67.family(rows,root:exeName,user:getuid())
    }
    static func hasWindow(_ pids:[Int32])->Bool? {
        guard let windows=CGWindowListCopyWindowInfo([.optionAll,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] else{return nil}
        return windows.contains{w in
            guard (w[kCGWindowIsOnscreen as String] as? Bool)==true,let pid=w[kCGWindowOwnerPID as String] as? Int32,pids.contains(pid),(w[kCGWindowLayer as String] as? Int)==0,let bounds=w[kCGWindowBounds as String] as? [String:Any],let width=bounds["Width"] as? Double,let height=bounds["Height"] as? Double else{return false};return width>100 && height>80
        }
    }
    static func crashEvidence(_ text:String)->String? {
        let lower=text.lowercased()
        if lower.contains("unhandled page fault") || lower.contains("unhandled exception") {return "Wine 未處理例外"}
        if lower.contains("initializeenginegraphics failed") || lower.contains("failed to initialize player") {return "Unity 圖形初始化失敗"}
        if lower.contains("lowlevelfatalerror") {return "遊戲引擎致命錯誤"}
        if lower.contains("wineserver crashed") {return "Wine 服務崩潰"}
        return nil
    }
    static func history(_ id:String)->String {
        guard UInt32(id) != nil else{return ""}
        return recent(Space70.dataRoot.appendingPathComponent("Diagnostics/"+id+".txt"),0).split(separator:"\n").suffix(20).joined(separator:"\n")
    }
    static func write(id:String,inspection:GameInspection,backend:GraphicsBackend,result:String) {
        guard UInt32(id) != nil else{return}
        let f=FileManager.default,dir=Space70.dataRoot.appendingPathComponent("Diagnostics")
        try? f.createDirectory(at:dir,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        let text="\(ISO8601DateFormatter().string(from:Date())) · \(id) · \(inspection.session) · \(inspection.engine) · \(inspection.arch) · \(inspection.apiDescription) · \(backend.title) · \(result)\n"
        let url=dir.appendingPathComponent(id+".txt")
        let old=(try? String(contentsOf:url,encoding:.utf8)) ?? ""
        try? (String(CompatibilityLab.redact(old).suffix(16000))+CompatibilityLab.redact(text)).write(to:url,atomically:true,encoding:.utf8)
    }
}

enum Session54 {
    static func digest(_ data:Data)->String {SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()}
    static func key(_ client:URL,_ id:String,_ info:GameInspection,_ option:String)->String? {
        guard let file=info.exe,let root=GameMetadata.install(client,id),
              let build=GameMetadata.manifest(client,id).flatMap({GameMetadata.field($0,"buildid")}),
              file.resolvingSymlinksInPath().path.hasPrefix(root.path+"/"),
              let handle=try? FileHandle(forReadingFrom:file) else{return nil}
        defer{try? handle.close()}
        var hash=SHA256()
        do {while let chunk=try handle.read(upToCount:1048576),!chunk.isEmpty {
            try Task.checkCancellation();hash.update(data:chunk)
        }} catch{return nil}
        var size=0
        sysctlbyname("machdep.cpu.brand_string",nil,&size,nil,0)
        var chip=[CChar](repeating:0,count:max(1,size))
        guard sysctlbyname("machdep.cpu.brand_string",&chip,&size,nil,0)==0 else{return nil}
        let pinned=Bootstrap.patchHashes.merging(Bootstrap.reference53){a,_ in a}.values.sorted()+AlternativeRuntime.hashes.values.sorted()
        let fields=["74",id,build,info.arch,info.engine,info.apis.sorted().joined(separator:","),option,String(file.path.dropFirst(root.path.count)),Data(hash.finalize()).base64EncodedString(),String(cString:chip),ProcessInfo.processInfo.operatingSystemVersionString,Bootstrap.stamp]+pinned
        return digest(Data(fields.joined(separator:"\u{0}").utf8))
    }
    static func download(_ text:String,id:String)->String {
        for row in text.lowercased().split(separator:"\n").reversed() where row.contains("appid "+id+" ") || row.contains("appid "+id+":") {
            for (key,label) in [("disk write","磁碟寫入失敗"),("no subscription","授權未確認"),("not enough disk","磁碟空間不足"),("missing depot","缺少 depot"),("timeout","連線逾時"),("corrupt","內容損毀"),("downloading","下載中"),("fully installed","已安裝")] where row.contains(key){return label}
        }
        return "缺少明確事件，請查看 Steam 下載頁"
    }
}

final class ManifestCache54: @unchecked Sendable {
    static let shared=ManifestCache54()
    private let lock=NSLock()
    private var items=[URL:(Date,UInt64,UInt64,String)]()
    func read(_ file:URL,id:String)->String? {
        lock.lock();defer{lock.unlock()}
        guard let attr=try? FileManager.default.attributesOfItem(atPath:file.path),attr[.type] as? FileAttributeType == .typeRegular,
              let date=attr[.modificationDate] as? Date,let size=attr[.size] as? UInt64,size<8388608,let inode=attr[.systemFileNumber] as? UInt64 else{items[file]=nil;return nil}
        if let prev=items[file],prev.0==date,prev.1==size,prev.2==inode{return prev.3}
        guard let raw=try? String(contentsOf:file,encoding:.utf8),(GameMetadata.field(raw,"appid") ?? id)==id else{return nil}
        if items.count>=512 {items.removeAll(keepingCapacity:true)}
        items[file]=(date,size,inode,raw);return raw
    }
}

// Only consume complete lines for this Steam AppID. A rotated log may still
// close PIDs from the previous file, so never discard live PID state on rotation.
struct SteamEvents54 {
    var offset:UInt64
    var inode:UInt64?
    var tail=Data()
    var tracked=Set<Int>(),live=Set<Int>()
    var failure:Int?
    var exit:Int?
    var started:Bool {!tracked.isEmpty}
    mutating func poll(_ url:URL,id:String) {
        guard let h=try? FileHandle(forReadingFrom:url) else{return}
        defer{try? h.close()}
        var st=stat()
        guard fstat(h.fileDescriptor,&st)==0,st.st_size>=0 else{return}
        if (inode != nil && inode != UInt64(st.st_ino)) || offset>UInt64(st.st_size) {offset=0;tail.removeAll()}
        inode=UInt64(st.st_ino)
        guard UInt64(st.st_size)>offset else{return}
        do {
            try h.seek(toOffset:offset)
            guard let bytes=try h.read(upToCount:262144) else{return}
            offset+=UInt64(bytes.count);tail.append(bytes)
            guard let end=tail.lastIndex(of:10) else{if tail.count>32768 {tail.removeAll()};return}
            let lines=String(decoding:tail[...end],as:UTF8.self)
            tail=Data(tail.dropFirst(tail.distance(from:tail.startIndex,to:end)+1))
            for line in lines.split(whereSeparator:{$0.isNewline}) where line.contains("AppID "+id+" ") {
                guard let r=line.range(of:"PID "),let pid=Int(line[r.upperBound...].prefix(while:{$0.isNumber})) else{continue}
                if line.contains("adding PID") {
                    if live.isEmpty {failure=nil}
                    tracked.insert(pid);live.insert(pid);exit=nil
                } else if let r=line.range(of:"exit code "),let code=Int(line[r.upperBound...].split(separator:" ").first ?? ""),live.remove(pid) != nil {
                    if code != 0 {failure=code}
                    if live.isEmpty {exit=failure ?? 0}
                }
            }
        } catch{return}
    }
}

extension Session54 {
    static let protectedIDs:Set<String>=["1289310","1714040","1985690","1943950","1067310","2663530","3064370","2707930","2719940","791470","11020","1210250"]
    static func canRetry(_ report:String,id:String)->Bool {
        guard !protectedIDs.contains(id),!report.contains("權限受限"),!report.localizedCaseInsensitiveContains("operation not permitted") else{return false}
        func group(_ api:String)->[String] {
            let sections=report.replacingOccurrences(of:"\r\n",with:"\n").components(separatedBy:"=== default x86_64 "+api+" ===")
            guard sections.count==2 else{return []}
            return sections[1].components(separatedBy:"===")[0].components(separatedBy:"\n")
        }
        let cpu=group("cpu"),gpu=group("11")
        for rows in [cpu,gpu] {
            guard rows.filter({$0.hasPrefix("exit=")}).count==1,
                  rows.filter({$0.hasPrefix("arch=")}).count==1,
                  !rows.contains(where:{$0.contains("timeout") || $0.contains("未處理例外") || $0.contains("HRESULT=0x8")}) else{return false}
        }
        return cpu.contains("arch=64") && cpu.contains("exit=0") && gpu.contains("arch=64") && gpu.contains("exit=0") &&
            gpu.contains("stage=resize11 HRESULT=0x00000000") &&
            gpu.filter{$0=="stage=present11 HRESULT=0x00000000"}.count==3 &&
            (0...2).allSatisfy{gpu.contains("pixel=ffff8000 frame="+String($0)) || gpu.contains("pixel=ffff7f00 frame="+String($0))}
    }
}

enum Route55 {
    static func unityFallback57(_ id:String,_ game:GameInspection,_ r:CompatibilityRecord)->Bool {
        eligible(id,game,r) && id=="1210250" && game.engine=="Unity" &&
        game.apis.contains("OpenGL") && r.last == .dxmt && r.failed == .dxmt &&
        r.knownFault?.hasPrefix("D3D11 · 0x80004005")==true &&
        r.rejected56?.contains(.unityGL) != true
    }
    static let api=["791470":"9","11020":"9","1210250":"11"]
    static func eligible(_ id:String,_ game:GameInspection,_ record:CompatibilityRecord)->Bool {
        let expected=["791470":"dyo.exe","11020":"tmforever.exe","1210250":"moneybox.exe"]
        return expected[id] != nil && expected[id]==game.exe?.lastPathComponent.lowercased() &&
            game.arch.hasPrefix("x86") && !game.steamOnly && !game.apis.contains("Direct3D 12") &&
            record.choice == .auto && record.verified==nil && record.knownFault?.contains("WoW64") != true
    }
    static func select(_ raw:String,api:String,failed:GraphicsBackend?,excluding:[GraphicsBackend]=[])->GraphicsBackend? {
        PCE.select(raw,api:api,failed:failed,excluding:excluding)
    }
}
