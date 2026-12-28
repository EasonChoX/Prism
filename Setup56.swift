import Foundation
import Darwin
enum Setup56 {
    static func invoke(_ path:String,_ args:[String],_ seconds:Int) async throws ->Bool {
        try Task.checkCancellation()
        let p=Process()
        p.executableURL=URL(fileURLWithPath:path)
        p.arguments=args
        p.standardOutput=FileHandle.nullDevice
        p.standardError=FileHandle.nullDevice
        do {try p.run()} catch {return false}
        defer {if p.isRunning {p.terminate()}}
        for _ in 0..<(seconds*4) {
            if !p.isRunning {return p.terminationReason == .exit && p.terminationStatus==0}
            try await Task.sleep(nanoseconds:250_000_000)
        }
        return false
    }
    static func translated() async throws ->Bool {
        try await invoke("/usr/bin/arch",["-x86_64","/usr/bin/true"],6)
    }
    static func ensure(attempts:Int=1,pause:() async throws ->Void = {try await Task.sleep(nanoseconds:2_000_000_000)},check:() async throws ->Bool,request:() async throws ->Void) async throws {
        if try await check(){return}
        try Task.checkCancellation()
        try await request()
        try Task.checkCancellation()
        for i in 0..<attempts {
            if i>0 {try await pause()}
            try Task.checkCancellation()
            if try await check(){return}
        }
        throw SetupProblem("Rosetta 尚未就緒。請完成系統安裝後重試。")
    }
    static func requestInstaller(open:() async throws ->Bool,alternate:() ->Void) async throws {
        let opened=try await open()
        try Task.checkCancellation()
        if !opened {alternate()}
    }
    @MainActor static func rosetta(_ progress:(String)->Void) async throws {
        progress("正在檢查 Rosetta…")
        var waits=0
        try await ensure(attempts:90,pause:{
            try await Task.sleep(nanoseconds:2_000_000_000)
            waits+=1
            if waits==6 {progress("尚未偵測到 Rosetta。若沒有安裝視窗，可在終端機繼續。")}
        },check:translated,request:{
            progress("正在要求 macOS 開啟 Rosetta 安裝視窗…")
            let app=Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/IntelCheck.app")
            guard FileManager.default.isExecutableFile(atPath:app.appendingPathComponent("Contents/MacOS/IntelCheck").path) else {throw SetupProblem("IntelCheck.app missing")}
            try await requestInstaller(open:{
                try await invoke("/usr/bin/open",["-n",app.path],15)
            },alternate:{
                progress("macOS 未開啟 Rosetta 提示，請按下方按鈕安裝。")
            })
            try Task.checkCancellation()
        })
    }
    static func idle() throws {
        let p=Process()
        p.executableURL=URL(fileURLWithPath:"/usr/bin/pgrep")
        p.arguments=["-u",String(getuid()),"-i","-x","(wineserver|wineserver64|steam[.]exe|steamwebhelper[.]exe)"]
        p.standardOutput=FileHandle.nullDevice
        p.standardError=FileHandle.nullDevice
        try p.run();p.waitUntilExit()
        guard p.terminationReason == .exit && p.terminationStatus==1 else {throw SetupProblem("請先結束 Steam 和 Wine。")}
    }
    static func commit(_ stage:URL,_ dest:URL,replace:Bool) throws {
        let fs=FileManager.default
        if !replace {try fs.moveItem(at:stage,to:dest);return}
        guard (try fs.attributesOfItem(atPath:dest.path)[.type] as? FileAttributeType) == .typeDirectory else {throw SetupProblem("Unexpected runtime path")}
        let backup=dest.deletingLastPathComponent().appendingPathComponent("RuntimeBackup-"+UUID().uuidString)
        try fs.moveItem(at:stage,to:backup)
        guard renamex_np(backup.path,dest.path,UInt32(RENAME_SWAP))==0 else {
            try? fs.removeItem(at:backup)
            throw SetupProblem("無法切換執行環境，原環境仍保留。")
        }
    }
    static func validatePE(_ url:URL) throws {
        let f=try FileHandle(forReadingFrom:url)
        defer {try? f.close()}
        let bad=SetupProblem("Steam 安裝檔格式錯誤")
        guard let data=try f.read(upToCount:64),data.count==64,data.prefix(2)==Data([77,90]) else{throw bad}
        let offset=(0..<4).reduce(UInt64(0)){$0 | UInt64(data[60+$1]) << UInt64(8*$1)}
        guard offset>=64,offset<16777216 else{throw bad}
        try f.seek(toOffset:offset)
        guard let h=try f.read(upToCount:24),h.count==24,h.prefix(4)==Data([80,69,0,0]),
            (h[4]==76 && h[5]==1) || (h[4]==100 && h[5]==134) else {throw bad}
    }
    static func snapshot(_ prefix:URL,_ parent:URL) throws ->URL {
        let fs=FileManager.default
        let root=prefix.resolvingSymlinksInPath().standardizedFileURL
        let temp=parent.appendingPathComponent(".pending-"+UUID().uuidString)
        try fs.createDirectory(at:temp,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        defer {try? fs.removeItem(at:temp)}
        var count=0
        func safe(_ u:URL)->Bool {
            u.standardizedFileURL.path.hasPrefix(root.path+"/") && u.resolvingSymlinksInPath().standardizedFileURL.path==u.standardizedFileURL.path
        }
        func children(_ u:URL) throws ->[URL] {
            guard safe(u),fs.fileExists(atPath:u.path) else{return []}
            return try fs.contentsOfDirectory(at:u,includingPropertiesForKeys:nil).filter{safe($0)}
        }
        func copy(_ dir:URL,_ depth:Int=0) throws {
            try Task.checkCancellation()
            guard depth<40 else{throw SetupProblem("Save depth limit")}
            for file in try children(dir) {
                let v=try file.resourceValues(forKeys:[.isDirectoryKey,.isRegularFileKey,.isSymbolicLinkKey])
                if v.isSymbolicLink==true {continue}
                if v.isDirectory==true {try copy(file,depth+1)}
                else if v.isRegularFile==true {
                    let dest=temp.appendingPathComponent(file.standardizedFileURL.pathComponents.dropFirst(root.pathComponents.count).joined(separator:"/"))
                    try fs.createDirectory(at:dest.deletingLastPathComponent(),withIntermediateDirectories:true)
                    try fs.copyItem(at:file,to:dest)
                    count+=1
                }
            }
        }
        try copy(root.appendingPathComponent("drive_c/PrismClean/Saved/SaveGames"))
        let users=root.appendingPathComponent("drive_c/Program Files (x86)/Steam/userdata")
        for user in try children(users) where UInt64(user.lastPathComponent) != nil {
            for game in try children(user) where (UInt64(game.lastPathComponent) ?? 0)>0 {
                try copy(game.appendingPathComponent("remote"))
            }
        }
        guard count>0 else {throw SetupProblem("找不到支援的本機存檔。")}
        let out=parent.appendingPathComponent("Prism-Saves-"+UUID().uuidString)
        try fs.moveItem(at:temp,to:out)
        return out
    }
}

// Maintainers may configure a trusted release repository before signing.
// The launch check can be disabled. Never run code from an update response.
enum Updates56 {
    static var repo:String? {
        guard let name=Bundle.main.object(forInfoDictionaryKey:"PrismReleaseRepository") as? String,
              name.range(of:"^[A-Za-z0-9_-]+/[A-Za-z0-9_-]+$",options:.regularExpression) != nil else{return nil}
        return name
    }
    static func newer(_ tag:String,than current:String)->Bool {
        func parts(_ s:String)->[Int]? {
            guard s.range(of:"^v?[0-9]+[.][0-9]+(?:[.][0-9]+)?$",options:.regularExpression) != nil else{return nil}
            let fields=s.drop(while:{$0=="v"}).split(separator:".")
            let result=fields.compactMap{Int($0)}
            guard result.count==fields.count else{return nil}
            if result.count==2 {return result+[0]}
            return result.count==3 ? result:nil
        }
        guard let a=parts(tag),let b=parts(current) else{return false}
        return b.lexicographicallyPrecedes(a)
    }
    struct Release:Decodable {
        let tag_name:String
        let prerelease:Bool
        let draft:Bool
    }
    static func candidate(_ data:Data,current:String) throws -> String? {
        let release=try JSONDecoder().decode(Release.self,from:data)
        guard !release.prerelease,!release.draft,
              release.tag_name.range(of:"^v?[0-9]+[.][0-9]+(?:[.][0-9]+)?$",options:.regularExpression) != nil else{throw URLError(.cannotParseResponse)}
        return newer(release.tag_name,than:current) ? release.tag_name:nil
    }
    static func check() async throws -> String? {
        guard let repo,let api=URL(string:"https://api.github.com/repos/"+repo+"/releases/latest"),
              let current=Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String else{return nil}
        let config=URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource=15
        let session=URLSession(configuration:config)
        defer {session.invalidateAndCancel()}
        let (data,response)=try await session.data(from:api)

        guard let http=response as? HTTPURLResponse,http.statusCode==200,http.url?.host=="api.github.com",data.count<2_000_000 else {throw URLError(.badServerResponse)}
        return try candidate(data,current:current)
    }
}
