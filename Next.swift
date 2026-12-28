import Foundation
import Darwin

enum Shelf69 {
    static func match(_ needle:String,_ word:String)->Bool {
        guard needle.count>=4,needle.count<=48,abs(needle.count-word.count)<=1 else{return false}
        let a=Array(needle), b=Array(word)
        var i=0,j=0,edits=0
        while i<a.count && j<b.count {
            if a[i]==b[j]{i+=1;j+=1;continue}
            edits+=1
            if edits>1{return false}
            if a.count==b.count && i+1<a.count && a[i+1]==b[j] && a[i]==b[j+1] {i+=2;j+=2}
            else if a.count>b.count {i+=1}
            else if a.count<b.count {j+=1}
            else {i+=1;j+=1}
        }
        return edits+(a.count-i)+(b.count-j)<=1
    }
    static func matches(_ term:String,_ title:String)->Bool {
        if title.contains(term){return true}
        guard term.contains(where:{$0.isLetter}) else{return false}
        return title.split(whereSeparator:{!$0.isLetter && !$0.isNumber}).contains{match(term,String($0))}
    }
    static func note(_ id:String,en:Bool)->String? {
        switch id {
        case "1289310","1714040","1985690","2707930","2719940","2663530": return en ? "Reported playable":"玩家回報可玩"
        case "291550":return en ? "Launch problem reported":"回報啟動異常"
        case "672730":return en ? "No window reported":"回報未出現視窗"
        case "791470":return en ? "Level 1 input crash":"第一關輸入腳本崩潰"
        case "11020":return en ? "Black screen reported":"回報黑畫面"
        case "1210250":return en ? "Crash reported":"回報崩潰"
        case "1943950":return en ? "White screen after death reported":"回報死亡後白畫面"
        default:return nil
        }
    }
    static func elapsed(_ old:Double?,_ now:Double)->Int {
        guard let old,now>=old,now-old<8 else{return 0}
        return Int(now)-Int(old)
    }
}
struct SteamHit:Identifiable,Equatable {
    let id:String
    let name:String
    let image:URL?
    let detail:String
}
struct PlayCheck72:Codable,Equatable {
    let result:String
    let build:Int
    let date:Date
    init?(_ value:String,now:Date=Date()){
        guard IssuePayload69.kinds.contains(value) else{return nil}
        result=value;build=74;date=now
    }
    func text(_ en:Bool)->String {
        let labels=en ? ["Playable","Launch issue","Crash","Display issue","Input issue","Audio issue","Network issue","Other issue"]:["可正常遊玩","無法啟動","崩潰","畫面異常","操作異常","音訊異常","連線異常","其他問題"]
        guard let index=IssuePayload69.kinds.firstIndex(of:result),labels.indices.contains(index) else{return "—"}
        return labels[index]
    }
}
enum SteamCatalog {
    static func suggestions72(_ query:String,en:Bool)->[SteamHit] {
        let key=LibrarySearch.key(query)
        guard (2...72).contains(key.count),key.contains(where:{$0.isLetter}),!key.contains("://") else{return []}
        let words=key.split(separator:" ").map(String.init)
        return GameMetadata.titles.keys.sorted().compactMap{id in
            guard let title=GameMetadata.titles[id],words.allSatisfy({Shelf69.matches($0,LibrarySearch.key(title))}) else{return nil}
            return SteamHit(id:id,name:title,image:nil,detail:(en ? "Local suggestion · ":"本機建議 · ")+id)
        }
    }
    static func url(_ query:String,en:Bool)->URL? {
        let q=query.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !q.isEmpty,q.count<=100 else{return nil}
        let id=StoreLink.parse(q)?.0
        var c=URLComponents(string:"https://store.steampowered.com/api/"+(id==nil ? "storesearch/":"appdetails"))
        c?.queryItems=[URLQueryItem(name:id==nil ? "term":"appids",value:id ?? q),URLQueryItem(name:"l",value:en ? "english":"tchinese"),URLQueryItem(name:"cc",value:"TW")]
        return c?.url
    }
    static func decode(_ data:Data,query:String,en:Bool)throws->[SteamHit] {
        typealias Row=[String:Any]
        guard data.count<=3_000_000,let root=try JSONSerialization.jsonObject(with:data) as? Row else{throw URLError(.cannotParseResponse)}
        var rows=[Row]()
        if let id=StoreLink.parse(query)?.0 {
            guard let wrapper=root[id] as? Row else{throw URLError(.cannotParseResponse)}
            if wrapper["success"] as? Bool==false{return []}
            guard let item=wrapper["data"] as? Row, item["steam_appid"] as? Int == Int(id) else{throw URLError(.cannotParseResponse)}
            rows=[item]
        } else {
            guard let items=root["items"] as? [Row] else{throw URLError(.cannotParseResponse)}
            rows=items
        }
        var hits=[SteamHit](),seen=Set<Int>()
        for row in rows.prefix(24) {
            guard let n=(row["steam_appid"] ?? row["id"]) as? Int,n>0,n<=Int(UInt32.max),
                  let title=row["name"] as? String,!title.isEmpty,title.count<300,
                  ["app","game","demo"].contains(row["type"] as? String ?? ""),
                  let platforms=row["platforms"] as? Row,platforms["windows"] as? Bool==true,seen.insert(n).inserted else{continue}
            let raw=(row["tiny_image"] ?? row["header_image"]) as? String ?? ""
            var image:URL?
            if let u=URL(string:raw),u.scheme=="https",let host=u.host,host.hasSuffix(".steamstatic.com"),u.user==nil,u.password==nil {image=u}
            let extra=(row["is_free"] as? Bool)==true ? (en ? " · Free":" · 免費"):""
            hits.append(SteamHit(id:String(n),name:title,image:image,detail:"Windows · "+String(n)+extra))
        }
        let exact=LibrarySearch.key(query)
        return hits.filter{LibrarySearch.key($0.name)==exact}+hits.filter{LibrarySearch.key($0.name) != exact}
    }
    static func fetch(_ q:String,en:Bool) async throws->[SteamHit] {
        guard let endpoint=url(q,en:en) else{return []}
        let config=URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource=12
        let session=URLSession(configuration:config)
        defer{session.invalidateAndCancel()}
        do {
            let (data,res)=try await session.data(from:endpoint)
            guard let http=res as? HTTPURLResponse,http.statusCode==200,http.url?.scheme=="https",http.url?.host==endpoint.host else{throw URLError(.badServerResponse)}
            return try decode(data,query:q,en:en)
        } catch let e as URLError where e.code == .cannotFindHost || e.code == .dnsLookupFailed {
            try Task.checkCancellation()
            return try decode(try await secondary(endpoint),query:q,en:en)
        }
    }
    // Keep TLS verification, forbid redirects and never put a query in process arguments.
    private static func secondary(_ url:URL) async throws->Data {
        let text=url.absoluteString
        guard url.host=="store.steampowered.com",url.scheme=="https",!text.contains("\""),!text.contains("\\"),!text.contains(where:{$0.isNewline}) else{throw URLError(.badURL)}
        let dir=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
        defer{try? FileManager.default.removeItem(at:dir)}
        let dest=dir.appendingPathComponent("data")
        let p=Process(),input=Pipe(),result=Pipe()
        p.executableURL=URL(fileURLWithPath:"/usr/bin/curl")
        p.standardInput=input;p.standardOutput=result;p.standardError=FileHandle.nullDevice
        p.arguments=["-q","--fail","--silent","--globoff","--proto","=https","--max-time","10","--max-filesize","3000000","--output",dest.path,"--write-out","%{http_code}","--config","-"]
        try p.run()
        defer{if p.isRunning {p.terminate()}}
        try input.fileHandleForWriting.write(contentsOf:Data(("url = \""+text+"\"\n").utf8))
        try input.fileHandleForWriting.close()
        while p.isRunning {try await Task.sleep(nanoseconds:120_000_000)}
        try Task.checkCancellation()
        guard p.terminationStatus==0,result.fileHandleForReading.readDataToEndOfFile()==Data("200".utf8) else{throw URLError(.cannotConnectToHost)}
        return try Data(contentsOf:dest)
    }
}
struct Tuning69:Codable,Equatable {
    var mode=0
    var fps=60
    var width=0
    var limit:Int {
        switch mode {case 1:return 30;case 2:return 60;case 3:return 120;case 4:return min(240,max(24,fps));default:return 0}
    }
    var size:Int {
        switch mode {case 1:return 960;case 2:return 1280;case 3:return 1920;case 4:return [960,1280,1600,1920,2560].contains(width) ? width:0;default:return 0}
    }
    func apply(_ args:[String],_ env:inout [String:String],id:String,retry:Bool,legacy:Bool)->[String] {
        guard !legacy,!retry,Profile.known(id),limit>0 else{return args}
        let key="DXMT_CONFIG"
        let original=env[key] ?? ""
        env[key]=(original.isEmpty ? "":original+";")+"d3d11.preferredMaxFrameRate = "+String(limit)
        guard size>0,args.contains("-windowed") else{return args}
        return args.filter{!$0.hasPrefix("-ResX=") && !$0.hasPrefix("-ResY=")}+["-ResX="+String(size),"-ResY="+String(size*9/16)]
    }
}
enum Health69 {
    static var chip:String {
        var count=0
        guard sysctlbyname("machdep.cpu.brand_string",nil,&count,nil,0)==0,count>1,count<256 else{return "—"}
        var buffer=[CChar](repeating:0,count:count)
        guard sysctlbyname("machdep.cpu.brand_string",&buffer,&count,nil,0)==0 else{return "—"}
        return String(cString:buffer)
    }
    static func inspect73(_ host:Game) async ->SetupSnapshot73 {
        let platform=(try? EnvironmentCheck.platform()) != nil
        let translated=platform ? (try? await Setup56.translated())==true : false
        let legacy=Profile.legacy
        let core=legacy ? MetalRuntime.ready : (Bootstrap.valid(Bootstrap.runtime) && (try? Bootstrap.checkCore(Bootstrap.runtime)) != nil)
        var wine=false
        if translated && core && !Task.isCancelled {
            wine=(try? await EnvironmentCheck.probe(MetalRuntime.wine)) != nil
        }
        let steam=(try? Setup56.validatePE(host.client.appendingPathComponent("steam.exe"))) != nil
        let free=(try? FileManager.default.attributesOfFileSystem(forPath:NSHomeDirectory()))?[.systemFreeSize] as? NSNumber
        return SetupSnapshot73(platform:platform,translated:translated,core:core,wine:wine,steam:steam,legacy:legacy,bytes:free?.int64Value)
    }
    static func scan(_ host:Game,en:Bool) async -> [String] {
        let result=await inspect73(host)
        var lines=[chip+" · "+ProcessInfo.processInfo.operatingSystemVersionString]
        for row in result.components {
            lines.append((row.ready ? "✓ ":"! ")+row.name+(row.ready ? "":(en ? " · Check needed":" · 需要檢查")))
        }
        if let free=result.free {lines.append((en ? "Free on home volume · ":"使用者磁碟可用空間 · ")+free)}
        return lines
    }
}

struct SetupSnapshot73 {
    struct Component:Identifiable {
        let name:String
        let ready:Bool
        var id:String {name}
    }
    let platform:Bool
    let translated:Bool
    let core:Bool
    let wine:Bool
    let steam:Bool
    let legacy:Bool
    let bytes:Int64?
    var free:String? {bytes.map{ByteCountFormatter.string(fromByteCount:$0,countStyle:.file)}}
    var ready:Bool {platform && translated && core && wine && steam}
    var components:[Component] {
        var rows=[Component(name:"macOS",ready:platform),Component(name:"Rosetta 2",ready:translated)]
        if !legacy {rows.append(Component(name:"Wine + DXMT",ready:core))}
        if translated && core {rows.append(Component(name:"Wine --version",ready:wine))}
        rows.append(Component(name:"Steam",ready:steam))
        return rows
    }
}

enum SetupPhase73:Int,CaseIterable {
    case rosetta, runtime, steam, verify
    func stepText74(_ en:Bool)->String {
        let current = rawValue + 1
        let total = Self.allCases.count
        let label = en ? "Step" : "步驟"
        return "\(label) \(current) / \(total)"
    }
    func title(_ en:Bool)->String {
        switch self {
        case .rosetta:return en ? "Check Rosetta 2":"檢查 Rosetta 2"
        case .runtime:return en ? "Prepare Wine and graphics":"準備 Wine 和圖形元件"
        case .steam:return en ? "Set up Steam":"設定 Steam"
        case .verify:return en ? "Verify installation":"驗證安裝結果"
        }
    }
}

struct IssuePayload69:Codable {
    let game:String
    let kind:String
    let detail:String
    let diagnostics:[String]
    static let kinds=["success","launch","crash","display","input","audio","network","other"]
    static func clean(_ text:String)->String {
        var s=CompatibilityLab.redact(text)
        for pattern in [#"(?i)\b(?:token|session|key|secret|pwd|pin|pass|account|login|user(?:name)?|email|api[ _-]?key|cookie|password|authorization|access[ _-]?token)\b[^\r\n]*"#,#"(?:密碼|帳號|信箱|權杖|驗證碼)[^\r\n]*"#,#"(?i)https?://[^\s]+"#,#"(?i)\b[A-Za-z0-9_+/=-]{24,}\b"#,#"\b\d{8,}\b"#,#"(?i)(?:[A-F0-9]*:){3,}[A-F0-9:]+"#] {
            s=s.replacingOccurrences(of:pattern,with:"[已遮蔽]",options:.regularExpression)
        }
        return s.trimmingCharacters(in:.whitespacesAndNewlines)
    }
    func bytes()throws->Data {
        guard !game.isEmpty,game.utf16.count<=160,!detail.isEmpty,detail.utf16.count<=2500,Self.kinds.contains(kind) else{throw SetupProblem("Invalid report")}
        let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys,.withoutEscapingSlashes]
        return try encoder.encode(self)
    }
    static func summary(_ id:String?,record:CompatibilityRecord,rosetta:Bool)->[String]{
        let version=ProcessInfo.processInfo.operatingSystemVersion
        var lines=["Prism 3.0 (74)",Health69.chip,"macOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion)","Rosetta probe: \(rosetta)","Wine target: "+(Profile.legacy ? "legacy":"11.18"),"Choice: "+record.choice.rawValue,"Requested: "+(record.last?.rawValue ?? "unknown")]
        if let id,UInt32(id) != nil {
            lines.append("Steam App ID: "+id)
            if let url=CompatibilityLab.latestLog(id:id),let fh=try? FileHandle(forReadingFrom:url) {
                defer{try? fh.close()}
                if let end=try? fh.seekToEnd(),(try? fh.seek(toOffset:end>524288 ? end-524288:0)) != nil,let b=try? fh.read(upToCount:524288){
                    let text=String(decoding:b,as:UTF8.self)
                    if let label=Fault68.classify(id,text){lines.append(label.rawValue)}
                    if let label=CompatibilityLab.knownFailure(text){lines.append(label)}
                    lines+=CompatibilityLab.evidence(text).prefix(8)
                    lines+=CompatibilityLab.signatures(text).prefix(3)
                }
            }
        }
        return lines
    }
}

enum Restore69 {
    struct Entry {
        let file:URL
        let target:URL
        let relative:String
    }
    static func files(_ backup:URL,_ prefix:URL)throws->[Entry] {
        let fs=FileManager.default
        let src=backup.standardizedFileURL, root=prefix.standardizedFileURL.resolvingSymlinksInPath()
        let invalid=SetupProblem("備份格式或路徑不符 / Unsupported save path")
        guard src.lastPathComponent.hasPrefix("Prism-Saves-"),(try src.resourceValues(forKeys:[.isSymbolicLinkKey])).isSymbolicLink != true else{throw invalid}
        var list=[Entry](),seen=Set<String>()
        var total=0
        func walk(_ folder:URL,_ parents:[String])throws{
            guard parents.count<40 else{throw invalid}
            for child in try fs.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil) {
                let v=try child.resourceValues(forKeys:[.isSymbolicLinkKey,.isDirectoryKey,.isRegularFileKey,.fileSizeKey])
                guard v.isSymbolicLink != true else{throw invalid}
                let part=child.lastPathComponent
                if part==".DS_Store" {continue}
                guard !part.contains("\\"),!part.contains(":"),part != ".",part != ".." else{throw invalid}
                let path=parents+[part]
                if v.isDirectory==true {try walk(child,path);continue}
                let clean=path.count>4 && path.starts(with:["drive_c","PrismClean","Saved","SaveGames"])
                let remote=path.count>7 && path.starts(with:["drive_c","Program Files (x86)","Steam","userdata"]) && UInt64(path[4]) != nil && UInt32(path[5]) != nil && path[6]=="remote"
                guard clean || remote,v.isRegularFile==true,let bytes=v.fileSize,bytes<=256*1024*1024,list.count<10000 else{throw invalid}
                total+=bytes
                let rel=path.joined(separator:"/")
                guard total<=2*1024*1024*1024,seen.insert(rel.precomposedStringWithCanonicalMapping.lowercased()).inserted else{throw invalid}
                var dest=root
                for component in path {
                    dest=dest.appendingPathComponent(component)
                    let attr=try fs.attributesOfItem(atPath:dest.path)
                    guard attr[.type] as? FileAttributeType == (dest==root.appendingPathComponent(rel) ? .typeRegular:.typeDirectory) else{throw invalid}
                }
                list.append(Entry(file:child,target:dest,relative:rel))
            }
        }
        try walk(src,[])
        guard !list.isEmpty else{throw invalid}
        return list
    }
    // Replacement only. No deletion of unrelated or newer save slots.
    static func restore(_ backup:URL,_ prefix:URL,_ parent:URL,check:()throws->Void=Setup56.idle)throws->URL {
        try check()
        let plan=try files(backup,prefix)
        let rollback=try Setup56.snapshot(prefix,parent)
        for item in plan {
            guard FileManager.default.contentsEqual(atPath:item.target.path,andPath:rollback.appendingPathComponent(item.relative).path) else{throw SetupProblem("存檔已變更 / Save changed")}
        }
        try check()
        var written=[Entry]()
        do {
            for item in plan {
                try Data(contentsOf:item.file).write(to:item.target,options:.atomic)
                written.append(item)
            }
        } catch {
            for item in written.reversed(){
                do {try Data(contentsOf:rollback.appendingPathComponent(item.relative)).write(to:item.target,options:.atomic)}
                catch {throw SetupProblem("請手動還原 / Recover manually · "+rollback.lastPathComponent)}
            }
            throw error
        }
        return rollback
    }
}

enum GameLink69 {
    static func encode(_ id:UUID)throws->Data {
        try PropertyListSerialization.data(fromPropertyList:["URL":"prismgame://library/"+id.uuidString],format:.xml,options:0)
    }
    static func decode(_ url:URL)->UUID? {
        guard let id=UUID(uuidString:url.lastPathComponent),url.absoluteString=="prismgame://library/"+id.uuidString else{return nil}
        return id
    }
}

// Retain the original UUID and prefix on removal. No disk operations.
enum Library70 {
    static func visible(_ game:Game, hidden:String)->Bool {
        game.path != nil || !hidden.split(separator:",").contains(Substring(game.key69))
    }
    static func hidden(_ text:String,id:String,hide:Bool)->String {
        var ids=Set(text.split(separator:",").map(String.init))
        if hide {ids.insert(id)} else {ids.remove(id)}
        return ids.sorted().joined(separator:",")
    }
    static func valid(_ text:String?,_ id:String)->Bool {
        guard let text,GameMetadata.field(text,"appid")==id,
              let dir=GameMetadata.field(text,"installdir"), ![".",".."].contains(dir),
              !dir.contains("/"),!dir.contains("\\") else{return false}
        return GameMetadata.field(text,"name") != nil || GameMetadata.field(text,"StateFlags") != nil
    }
    static func placeholder(_ game:Game, manifest:String?)->Bool {
        game.path==nil && game.steamID==nil && game.name=="Escape the Backrooms" &&
        game.lastPlayed==nil && game.favorite != true && game.tuning==nil && (game.playedSeconds ?? 0)==0 &&
        !valid(manifest,game.key69) && !game.playable
    }
}
