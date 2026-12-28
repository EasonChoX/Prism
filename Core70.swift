import Foundation
import IOKit
import Darwin

struct Counters70 {
    let ticks:[UInt32]
    let used:UInt64?
    let gpu:Int?
    static func utilization(_ old:[UInt32],_ now:[UInt32])->Int? {
        guard old.count==4,now.count==4 else{return nil}
        let ds=zip(now,old).map{UInt64($0 &- $1)}
        let total=ds.reduce(0,+)
        guard total>0 else{return nil}
        return Int((total-ds[Int(CPU_STATE_IDLE)])*100/total)
    }
    static func sample()->Self {
        let host=mach_host_self()
        defer {mach_port_deallocate(mach_task_self_,host)}
        var cpu=host_cpu_load_info()
        var n=mach_msg_type_number_t(MemoryLayout.size(ofValue:cpu)/4)
        let success=withUnsafeMutablePointer(to:&cpu){p in
            p.withMemoryRebound(to:integer_t.self,capacity:Int(n)){host_statistics(host,HOST_CPU_LOAD_INFO,$0,&n)}
        }==KERN_SUCCESS
        var stats=vm_statistics64()
        n=mach_msg_type_number_t(MemoryLayout.size(ofValue:stats)/4)
        let ok=withUnsafeMutablePointer(to:&stats){p in
            p.withMemoryRebound(to:integer_t.self,capacity:Int(n)){host_statistics64(host,HOST_VM_INFO64,$0,&n)}
        }==KERN_SUCCESS
        let ram=UInt64(vm_page_size)*(UInt64(stats.active_count)+UInt64(stats.wire_count)+UInt64(stats.compressor_page_count))
        let t=cpu.cpu_ticks
        return Self(ticks:success ? [t.0,t.1,t.2,t.3]:[],used:ok ? ram:nil,gpu:gpuUsage())
    }
    static func gpuUsage()->Int? {
        let service=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("IOAccelerator"))
        guard service != 0 else{return nil}
        defer {IOObjectRelease(service)}
        guard let dict=IORegistryEntryCreateCFProperty(service,"PerformanceStatistics" as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() as? [String:Any],
              let pct=dict["Device Utilization %"] as? NSNumber,(0...100).contains(pct.intValue) else{return nil}
        return pct.intValue
    }
    static func thermal(_ state:ProcessInfo.ThermalState,en:Bool)->String {
        switch state {
        case .nominal:return en ? "Normal":"正常"
        case .fair:return en ? "Fair":"微熱"
        case .serious:return en ? "Serious":"過熱"
        case .critical:return en ? "Critical":"危急"
        @unknown default:return "—"
        }
    }
}

enum Capability70 {
    static func direct(_ path:String)->Bool {
        let url=URL(fileURLWithPath:path)
        guard url.pathExtension.lowercased()=="exe",GameMetadata.architecture(url).hasPrefix("x64") else{return false}
        let api=PEGraphics.apis(PEGraphics.imports(url))
        return api.contains("Direct3D 11") && !api.contains("Direct3D 12")
    }
    static func recommended(_ chip:String,ram:UInt64,onBatterySaver:Bool)->Int {
        let brand=chip.lowercased()
        if onBatterySaver || ram<12*1024*1024*1024 {return 1}
        if brand.hasPrefix("apple m") && (brand.hasSuffix(" max") || brand.hasSuffix(" ultra") || brand.hasSuffix(" pro")) && ram>=24*1024*1024*1024 {return 3}
        return 2
    }
    static func preset(_ mode:Int)->Tuning69 {
        let info=ProcessInfo.processInfo
        return Tuning69(mode:mode==5 ? recommended(Health69.chip,ram:info.physicalMemory,onBatterySaver:info.isLowPowerModeEnabled):mode)
    }
}
extension Tuning69 {
    var resolved70:Tuning69 {mode==5 ? Capability70.preset(mode):self}
    func applyLocal70(_ env:inout [String:String],supported:Bool,hud:Bool) {
        guard supported else{return}
        env["MTL_HUD_ENABLED"]=hud ? "1":"0"
        let fps=resolved70.limit
        guard fps>0 else{return}
        let old=env["DXMT_CONFIG"] ?? ""
        env["DXMT_CONFIG"]=(old.isEmpty ? "":old+";")+"d3d11.preferredMaxFrameRate = "+String(fps)
    }
}

// Discover explicitly selected files only. Never execute manifest commands or credentials.
struct Import70:Identifiable {
    let url:URL
    let title:String
    let origin:String
    var id:String {url.path}
    static func child(_ rel:String,root:URL)->URL? {
        let s=rel.replacingOccurrences(of:"\\",with:"/")
        let parts=s.split(separator:"/",omittingEmptySubsequences:false)
        guard !parts.contains(where:{$0==".." || $0=="." || $0.isEmpty}),!s.contains(":"),
            s.lowercased().hasSuffix(".exe") else{return nil}
        // Inspect every component below the selected root. macOS may spell
        // the same temporary root as /var or /private/var.
        var u=root
        for (i,part) in parts.enumerated() {
            u=u.appendingPathComponent(String(part))
            let expected:FileAttributeType = i == parts.count-1 ? .typeRegular : .typeDirectory
            guard let attrs=try? FileManager.default.attributesOfItem(atPath:u.path),
                  attrs[.type] as? FileAttributeType == expected else{return nil}
        }
        guard FileManager.default.isReadableFile(atPath:u.path),
              GameMetadata.architecture(u).hasPrefix("x") else{return nil}
        return u
    }
    static func scanLibrary74(_ folder:URL)throws->[Self] {
        let root=folder.resolvingSymlinksInPath()
        var games=Dictionary(uniqueKeysWithValues:try scan(root).map{($0.id,$0)})
        let keys:Set<URLResourceKey>=[.isDirectoryKey,.isSymbolicLinkKey,.isPackageKey]
        let entries=try FileManager.default.contentsOfDirectory(at:root,includingPropertiesForKeys:Array(keys),options:.skipsHiddenFiles)
        var count=0
        for child in entries.sorted(by:{$0.path<$1.path}) {
            try Task.checkCancellation()
            guard let v=try? child.resourceValues(forKeys:keys),v.isDirectory==true,v.isSymbolicLink==false,v.isPackage != true,
                (try? FileManager.default.attributesOfItem(atPath:child.path)[.type] as? FileAttributeType) == .typeDirectory else {continue}
            if count>=128 {break}
            count+=1
            for game in (try? scan(child,manifestsOnly:true)) ?? [] {games[game.id]=game}
        }
        return games.values.sorted{a,b in a.title.localizedStandardCompare(b.title) == .orderedAscending}
    }
    static func scan(_ folder:URL,manifestsOnly:Bool=false)throws->[Self]{
        let root=folder.resolvingSymlinksInPath()
        let f=FileManager.default
        var result=[String:Self]()
        func add(_ exe:String,_ title:String?,_ origin:String) {
            guard let file=child(exe,root:root) else{return}
            let label=file.deletingPathExtension().lastPathComponent
            let text=(title ?? "").components(separatedBy:.controlCharacters).joined(separator:" ").trimmingCharacters(in:.whitespacesAndNewlines)
            result[file.path]=Self(url:file,title:String((text.isEmpty ? label:text).prefix(150)),origin:origin)
        }
        let entries=try f.contentsOfDirectory(at:root,includingPropertiesForKeys:[.fileSizeKey],options:.skipsHiddenFiles)
        for entry in entries where !manifestsOnly && entry.pathExtension.lowercased()=="exe" {
            if !entry.lastPathComponent.lowercased().hasPrefix("unins") {add(entry.lastPathComponent,nil,"Windows")}
        }
        let epic=root.appendingPathComponent(".egstore")
        let items=(try? f.attributesOfItem(atPath:epic.path)[.type] as? FileAttributeType) == .typeDirectory ? ((try? f.contentsOfDirectory(at:epic,includingPropertiesForKeys:nil)) ?? []):[]
        for file in entries+items where ["info","item","mancpn"].contains(file.pathExtension.lowercased()) {
            guard let attrs=try? f.attributesOfItem(atPath:file.path),
                  attrs[.type] as? FileAttributeType == .typeRegular,
                  let n=try? file.resourceValues(forKeys:[.fileSizeKey]).fileSize,n<1_000_000,
                  let d=try? Data(contentsOf:file),let j=try? JSONSerialization.jsonObject(with:d) as? [String:Any] else{continue}
            if file.lastPathComponent.hasPrefix("goggame-"),let tasks=j["playTasks"] as? [[String:Any]]{
                for t in tasks where (t["isPrimary"] as? Bool)==true {
                    if let exe=t["path"] as? String { add(exe,j["name"] as? String,"GOG") }
                }
            } else if let exe=j["LaunchExecutable"] as? String {add(exe,j["DisplayName"] as? String,"Epic")}
        }
        return result.values.sorted{a,b in a.title.localizedStandardCompare(b.title) == .orderedAscending}
    }
}


struct Recommendation70:Codable {
    let appid:String
    let build:Int
    let profile:String
    let result:String
    let updated:Int64
    static func read(_ bytes:Data,id:String,now:Date=Date())throws->Self {
        guard bytes.count<2048,let j=try JSONSerialization.jsonObject(with:bytes) as? [String:Any],
              Set(j.keys)==Set(["appid","build","profile","result","updated"]),
              let r=try? JSONDecoder().decode(Self.self,from:bytes),id==r.appid,
              UInt32(id) != nil, r.build==74, (r.mode != nil || r.hint74(id,now:now) != nil),
              ["playable","partial","blocked","unknown"].contains(r.result),
              abs(now.timeIntervalSince1970-Double(r.updated)/1000)<86400*90, Double(r.updated)/1000<=now.timeIntervalSince1970+300
              else {throw URLError(.cannotParseResponse)}
        return r
    }
    func hint74(_ id:String,now:Date=Date())->GraphicsBackend? {
        let age=now.timeIntervalSince1970-Double(updated)/1000
        guard id==appid,build==74,result=="playable",age >= -300,age<90*86400 else{return nil}
        switch profile {case "prefer-gl32":return .noVulkan;case "prefer-vk32":return .vk32;default:return nil}
    }
    var mode:Int? {["default","battery","balanced","performance"].firstIndex(of:profile)}
}
enum Cloud70 {
    static var url:URL? {
        guard let text=Bundle.main.object(forInfoDictionaryKey:"PrismCloudURL") as? String,
              let url=URL(string:text),url.scheme=="https",let host=url.host,!host.isEmpty,
              url.user==nil,url.password==nil,url.query==nil,url.fragment==nil else{return nil}
        return url
    }
    static func stats(_ event:String) {
        guard Space70.preferences.bool(forKey:"prism.metrics72"),let url=url?.appendingPathComponent("stats"),
              ["setup_ok","setup_error","launch_ok","launch_error"].contains(event) else{return}
        Task {
            let session=URLSession(configuration:.ephemeral,delegate:Redirect70(),delegateQueue:nil)
            defer{session.invalidateAndCancel()}
            var request=URLRequest(url:url,timeoutInterval:6)
            request.httpMethod="POST";request.setValue("application/json",forHTTPHeaderField:"Content-Type")
            request.httpBody=try? JSONSerialization.data(withJSONObject:["event":event,"consent":true])
            guard Space70.preferences.bool(forKey:"prism.metrics72") else{return}
            _=try? await session.data(for:request)
        }
    }
    static func extract(_ text:String)->[String] {
        var output=CompatibilityLab.evidence(text)
        if let f=CompatibilityLab.knownFailure(text){output.insert(f,at:0)}
        if let f=Fault68.classify("791470",text){output.append(f.rawValue)}
        output+=CompatibilityLab.signatures(text).prefix(3)
        return Array(output.prefix(6))
    }
}
final class Redirect70:NSObject,URLSessionTaskDelegate {
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping (URLRequest?)->Void){completionHandler(nil)}
}

enum JPEG70 {
    // ImageIO can add new EXIF and APP13 segments even to a fresh bitmap.
    static func strip(_ data:Data)throws->Data {
        let b=[UInt8](data)
        guard b.count>4,b.prefix(2)==[255,216],b.suffix(2)==[255,217] else{throw URLError(.cannotDecodeContentData)}
        var out=Data([255,216]),i=2
        while i+4<b.count {
            guard b[i]==255 else{break}
            let tag=b[i+1],n=Int(b[i+2])*256+Int(b[i+3])
            guard n>=2,i+n+2<=b.count else{break}
            if tag==218 {out.append(contentsOf:b[i...]);return out}
            if !(224...239).contains(tag) && tag != 254 {out.append(contentsOf:b[i..<(i+2+n)])}
            i+=2+n
        }
        throw URLError(.cannotDecodeContentData)
    }
}

// Manage only files users have already placed in a local game's dedicated mod directory.
enum Media70 {
    static func folder(_ exe:URL)->URL? {
        let root=exe.deletingLastPathComponent().resolvingSymlinksInPath()
        var dirs=[root]
        if root.lastPathComponent.lowercased()=="win64",root.deletingLastPathComponent().lastPathComponent.lowercased()=="binaries" {
            dirs.append(root.deletingLastPathComponent().deletingLastPathComponent())
        }
        for dir in dirs {
            let folder=dir.appendingPathComponent("Content/Paks/~mods")
            if folder.path==folder.resolvingSymlinksInPath().path,(try? folder.resourceValues(forKeys:[.isDirectoryKey]).isDirectory)==true {return folder}
        }
        return nil
    }
    static func files(_ folder:URL)throws->[URL] {
        guard folder.lastPathComponent=="~mods",folder.path==folder.resolvingSymlinksInPath().path else{throw SetupProblem("Invalid mod folder")}
        return try FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:[.isRegularFileKey],options:.skipsHiddenFiles).filter{file in
            (file.lastPathComponent.hasSuffix(".pak") || file.lastPathComponent.hasSuffix(".pak.prism-off")) &&
            (try? file.resourceValues(forKeys:[.isRegularFileKey]).isRegularFile)==true
        }.map{$0.resolvingSymlinksInPath()}.sorted{$0.path<$1.path}
    }
    static func toggle(_ source:URL,exe:URL)throws {
        guard let dir=folder(exe),try files(dir).contains(where:{$0.path==source.path}) else{throw SetupProblem("Mod changed / 模組已變更")}
        let off=source.pathExtension=="prism-off"
        let pak=off ? source.deletingPathExtension():source
        let base=pak.deletingPathExtension()
        let f=FileManager.default
        guard !["utoc","ucas","sig"].contains(where:{f.fileExists(atPath:base.appendingPathExtension($0).path)}) else{throw SetupProblem("Multi-file mod / 不支援多檔模組")}
        let dest=off ? pak:pak.appendingPathExtension("prism-off")
        guard !f.fileExists(atPath:dest.path) else{throw SetupProblem("Name conflict / 檔名衝突")}
        try f.moveItem(at:source,to:dest)
    }
    static func images(_ client:URL,id:String)throws->[URL] {
        guard UInt32(id) != nil else{return []}
        let root=client.resolvingSymlinksInPath().appendingPathComponent("userdata")
        guard root.path==root.resolvingSymlinksInPath().path else{return []}
        let fm=FileManager.default
        var images=[(URL,Date)]()
        for dir in try fm.contentsOfDirectory(at:root,includingPropertiesForKeys:nil) where UInt64(dir.lastPathComponent) != nil {
            let folder=root.appendingPathComponent(dir.lastPathComponent+"/760/remote/"+id+"/screenshots")
            guard folder.resolvingSymlinksInPath().path==folder.path else{continue}
            for f in (try? fm.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil,options:.skipsHiddenFiles)) ?? [] {
                guard ["jpeg","jpg","png"].contains(f.pathExtension.lowercased()),
                      let attr=try? f.resourceValues(forKeys:[.isRegularFileKey,.contentModificationDateKey,.fileSizeKey]),
                      attr.isRegularFile==true,(attr.fileSize ?? 0)<32_000_000 else{continue}
                images.append((f.resolvingSymlinksInPath(),attr.contentModificationDate ?? .distantPast))
            }
        }
        return images.sorted{$0.1>$1.1}.map{$0.0}
    }
}

// Stage release archives only. A repository digest cannot identify an Apple developer.
struct Release70:Decodable {
    let tag_name:String
    let draft:Bool
    let prerelease:Bool
    let assets:[Asset]
    struct Asset:Decodable {
        let name:String
        let digest:String?
        let browser_download_url:String
        let size:Int
    }
    func asset(_ current:String,build:Int,repo:String)->Asset? {
        let version=tag_name.hasPrefix("v") ? String(tag_name.dropFirst()):tag_name
        guard !draft,!prerelease,version.range(of:#"^[0-9]+\.[0-9]+(\.[0-9]+)?$"#,options:.regularExpression) != nil else{return nil}
        let newer=Updates56.newer(version,than:current)
        let prefix="Prism-"+version+"-B"
        let valid=assets.compactMap{a->(Int,Asset)? in
            guard a.name.hasPrefix(prefix),a.name.hasSuffix("-Finder.zip"),a.size>0,a.size<=128*1024*1024,
                  a.browser_download_url=="https://github.com/"+repo+"/releases/download/"+tag_name+"/"+a.name,
                  let n=Int(a.name.dropFirst(prefix.count).dropLast("-Finder.zip".count)),
                  n>0,a.name==prefix+String(n)+"-Finder.zip",
                  (newer || (version==current && n>build)),
                  let d=a.digest,d.count==71,d.range(of:"^sha256:[0-9a-f]{64}$",options:.regularExpression) != nil else{return nil}
            return (n,a)
        }
        return valid.max{$0.0<$1.0}?.1
    }
    static func stage(_ asset:Asset) async throws->URL {
        guard let u=URL(string:asset.browser_download_url),let digest=asset.digest else{throw URLError(.badURL)}
        let fs=FileManager.default
        let parent=Bootstrap.home.appendingPathComponent("Updates")
        try fs.createDirectory(at:parent,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        let target=parent.appendingPathComponent(asset.name)
        let hash=String(digest.dropFirst(7))
        if fs.fileExists(atPath:target.path) {try Bootstrap.verify(target,hash);return target}
        let session=URLSession(configuration:.ephemeral,delegate:ReleaseRedirect70(),delegateQueue:nil)
        defer{session.invalidateAndCancel()}
        let (tmp,response)=try await session.download(for:URLRequest(url:u,timeoutInterval:60))
        defer{try? fs.removeItem(at:tmp)}
        guard (response as? HTTPURLResponse)?.statusCode==200,
            (try tmp.resourceValues(forKeys:[.fileSizeKey])).fileSize==asset.size else{throw URLError(.badServerResponse)}
        try Bootstrap.verify(tmp,hash)
        try fs.moveItem(at:tmp,to:target)
        return target
    }
    static func canRestore72(_ file:URL) async->Bool {
        guard file.lastPathComponent=="Prism.app",file.resolvingSymlinksInPath().path==file.standardizedFileURL.path,
              Bundle(url:file)?.bundleIdentifier=="space.thecgilab.Prism12" else{return false}
        if (try? await Setup56.invoke("/usr/bin/codesign",["--verify","--deep","--strict",file.path],60))==true {return true}
        // Finder may reattach display metadata after a backup has been revealed.
        // Verify the original first and repeat strict verification on an isolated
        // copy. Only snapshot's two FinderInfo attributes can be normalized.
        guard getxattr(file.path,"com.apple.FinderInfo",nil,0,0,XATTR_NOFOLLOW) >= 0 ||
              getxattr(file.appendingPathComponent("Contents/Helpers/IntelCheck.app").path,"com.apple.FinderInfo",nil,0,0,XATTR_NOFOLLOW) >= 0,
              (try? await Setup56.invoke("/usr/bin/codesign",["--verify","--deep",file.path],60))==true else{return false}
        let fm=FileManager.default
        let tmp=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        do {
            try fm.createDirectory(at:tmp,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
            defer{try? fm.removeItem(at:tmp)}
            _ = try await snapshot(file,into:tmp)
            return true
        } catch {return false}
    }
    static func snapshot(_ source:URL,into parent:URL) async throws->URL {
        let base=source.resolvingSymlinksInPath().standardizedFileURL
        let parent=parent.resolvingSymlinksInPath().standardizedFileURL
        guard !parent.pathComponents.starts(with:base.pathComponents) else {
            throw SetupProblem("Select a folder outside the app / 請選擇 App 以外的資料夾")
        }
        let target=parent.appendingPathComponent("Prism-"+UUID().uuidString,isDirectory:true)
        let f=FileManager.default
        try f.createDirectory(at:target,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
        do {
            let dest=target.appendingPathComponent("Prism.app")
            try f.copyItem(at:base,to:dest)
            // Finder adds display metadata to bundle directories. Keep quarantine and
            // all security metadata. Do not follow a helper symlink outside the copy.
            var component=dest
            for name in ["","Contents","Helpers","IntelCheck.app"] {
                if !name.isEmpty {component.appendPathComponent(name)}
                let props=try component.resourceValues(forKeys:[.isSymbolicLinkKey,.isDirectoryKey])
                guard props.isSymbolicLink==false,props.isDirectory==true else {
                    throw SetupProblem("Unexpected bundle layout / App 目錄結構異常")
                }
                if name.isEmpty || name=="IntelCheck.app" {
                    if removexattr(component.path,"com.apple.FinderInfo",XATTR_NOFOLLOW) != 0 && errno != ENOATTR {
                        throw SetupProblem("Copy metadata error / 副本中繼資料處理失敗")
                    }
                }
            }
            guard Bundle(url:dest)?.bundleIdentifier=="space.thecgilab.Prism12",
                  try await Setup56.invoke("/usr/bin/codesign",["--verify","--deep","--strict",dest.path],60)
            else {throw SetupProblem("App verification failed / App 完整性驗證失敗")}
            return dest
        }catch{try? f.removeItem(at:target);throw error}
    }
}
final class ReleaseRedirect70:NSObject,URLSessionTaskDelegate {
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping (URLRequest?)->Void){
        guard let u=request.url,u.scheme=="https",u.user==nil,u.password==nil,
            ["release-assets.githubusercontent.com","objects.githubusercontent.com"].contains(u.host ?? "") else{completionHandler(nil);return}
        completionHandler(request)
    }
}

// Freeze both the settings domain and the prefix root at process start.
enum Space70 {
    static let key="prism.space70"
    static func valid(_ id:String?)->String? {
        guard let id,let number=UInt32(id),number>0,String(number)==id else{return nil}
        return id
    }
    static func root(_ shared:URL,id:String?)->URL {
        guard let id=valid(id) else{return shared}
        return shared.appendingPathComponent("Dedicated/"+id)
    }
    static func suite(_ id:String)->UserDefaults? {
        guard let id=valid(id) else{return nil}
        return UserDefaults(suiteName:"space.thecgilab.Prism12.game."+id)
    }
    static let active:String? = {
        if Profile.legacy || ProcessInfo.processInfo.environment["PRISM_CLEAN_TEST"]=="1" {return nil}
        guard let id=valid(UserDefaults.standard.string(forKey:key)),suite(id) != nil else{return nil}
        return id
    }()
    static let dataRoot=root(Bootstrap.home,id:active)
    static let preferences=active.flatMap{suite($0)} ?? UserDefaults.standard
    static func seed(_ game:Game,language:String,into prefs:UserDefaults)throws {
        guard game.path==nil,valid(game.key69) != nil else{throw SetupProblem("Invalid game")}
        if prefs.data(forKey:"library")==nil {
            let item=Game(name:game.name,steamID:game.steamID)
            prefs.set(try JSONEncoder().encode([item]),forKey:"library")
            prefs.set(true,forKey:"prism.migration70")
            prefs.set(language,forKey:"prismLanguage")
        }
    }
}

extension Game {
    mutating func failedTuning70(_ tried:Tuning69,exit:Int32,seconds:Double,stopped:Bool)->Bool {
        guard !stopped,Profile.retry(enabled:true,attempt:0,code:exit,seconds:seconds),
              tried.mode != 0, tuning==tried,tried != confirmed70 else{return false}
        previous70=tried
        tuning=confirmed70 ?? Tuning69()
        return true
    }
}
