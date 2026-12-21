import Foundation
import CryptoKit

struct SetupProblem: LocalizedError {
    let message:String
    init(_ message:String){self.message=message}
    var errorDescription:String? {message}
}
enum Bootstrap {
    #if COMMUNITY
    static let directory="PrismCommunity"
    static let stamp="Prism-community-11.18-081-v1"
    #else
    static let directory="Prism"
    static let stamp="Prism-140-cross-process-v1"
    #endif
    static let home=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent(directory)
    static let runtime=home.appendingPathComponent("Runtime-11.18-DXMT-081-Prism140")
    static let winePath="wine"
    static let packages=[
        ("https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.18/wine-devel-11.18-macos-x64.tar.xz","aa0ea4c82e636ae7bca2076387cb0a5affa26509ad13f119ecd0d62bd7ba6f82"),
        ("https://github.com/3Shain/dxmt/releases/download/v0.81/dxmt-v0.81.tar.gz","476e59eccd974c3dc74510ea8a9d8d923684414ff1a67c3c76d919cc05eccbe3")]
    static let steamURL=URL(string:"https://cdn.akamai.steamstatic.com/client/installer/SteamSetup.exe")!
    static func download(_ url:URL,to dest:URL,progress:@Sendable (String)->Void) async throws {
        let fs=FileManager.default
        let total=url==steamURL ? 0 : url.lastPathComponent.hasPrefix("wine-") ? 190974384 : 35092578
        let name=url.lastPathComponent
        let tmp=dest.deletingLastPathComponent().appendingPathComponent(UUID().uuidString+".part")
        defer {try? fs.removeItem(at:tmp)}
        for attempt in 1...4 {
            try Task.checkCancellation()
            if attempt==4 || url==steamURL {try? fs.removeItem(at:tmp)}
            let resume=fs.fileExists(atPath:tmp.path) ? ["--continue-at","-"]:[]
            let p=Process()
            p.executableURL=URL(fileURLWithPath:"/usr/bin/curl")
            p.arguments=["-q","--fail","--silent","--location","--proto","=https","--proto-redir","=https","--connect-timeout","20","--max-time","1800","--speed-time","35","--speed-limit","128","-o",tmp.path]+resume+(attempt%2==0 ? ["--http1.1"]:[])+[url.absoluteString]
            progress("連線中 · "+name+" · \(attempt)/4")
            try p.run()
            do {
                while p.isRunning {
                    try await Task.sleep(nanoseconds:500_000_000)
                    let n=(try? tmp.resourceValues(forKeys:[.fileSizeKey]).fileSize) ?? 0
                    if n>0 {progress(name+" · "+String(format:"%.1f MB",Double(n)/1e6)+(total>0 ? " · \(min(100,n*100/total))%" : ""))}
                }
            } catch {if p.isRunning {p.terminate()};p.waitUntilExit();throw error}
            try Task.checkCancellation()
            if p.terminationStatus==0 {try fs.moveItem(at:tmp,to:dest);return}
            if attempt==4 {throw SetupProblem("下載失敗 · "+name+" · curl \(p.terminationStatus)。請檢查網路或使用手動下載。")}
            try await Task.sleep(nanoseconds:UInt64(1 << (attempt-1))*1_000_000_000)
        }
    }
    static func steamInstaller(progress:@Sendable (String)->Void) async throws -> URL {
        let dir=home.appendingPathComponent("Installers/"+UUID().uuidString)
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        let file=dir.appendingPathComponent("SteamSetup.exe")
        try await download(steamURL,to:file,progress:progress)
        let handle=try FileHandle(forReadingFrom:file)
        defer{try? handle.close()}
        guard try handle.read(upToCount:2)==Data([77,90]) else {throw SetupProblem("Steam 安裝檔格式錯誤")}
        return file
    }
    static func verify(_ url:URL,_ expected:String) throws {
        let f=try FileHandle(forReadingFrom:url)
        defer{try? f.close()}
        var sha=SHA256()
        while let data=try f.read(upToCount:1048576),!data.isEmpty {
            try Task.checkCancellation()
            sha.update(data:data)
        }
        guard sha.finalize().map({String(format:"%02x",$0)}).joined()==expected else {throw SetupProblem("SHA-256 mismatch · "+url.lastPathComponent)}
    }
    static func extract(_ url:URL, to folder:URL) throws {
        let p=Process()
        p.executableURL=URL(fileURLWithPath:"/usr/bin/tar")
        p.arguments=["-xf",url.path,"-C",folder.path]
        try p.run()
        p.waitUntilExit()
        if p.terminationStatus != 0 {throw SetupProblem("Extraction failed · "+url.lastPathComponent)}
    }
    #if COMMUNITY
    static let patchHashes = [
        "x86_64-unix/winemac.so":"a9ec42484c8d97acd36bbeb3e50896a95126cf87392c34d505b7f306cb06a788",
        "x86_64-windows/d3d10core.dll":"b1ae6d474e8dacae443d3d1ce66e8750238dcb2ff941f19876e9904f2ca63664",
        "x86_64-windows/d3d11.dll":"f7a88e0c970063bc5919966e6831ae24a000242c0e4591a2770a07c69ae72dbe",
        "x86_64-windows/dxgi.dll":"92ed6ac27f7c8de575aae0f947df63c7b006b8530ea6cec325f31711af5c21a2"
    ]
    #else
    static let patchHashes = [
        "x86_64-unix/winemac.so":"e6566f1394ab6549fa51e2dedd5c16835c8e3f220143b981a3aab38fc074a4e7",
        "x86_64-windows/d3d10core.dll":"dd41a861921fdc08f85966ff7cf752059fadcb1d2089ff211c6410ae85fc86f0",
        "x86_64-windows/d3d11.dll":"9b1afcd4436956db668db749201f7f8bca29a528d775e83dbb6559ecb2d47122",
        "x86_64-windows/dxgi.dll":"173f5c34af45d72f464388614402884533febdd0c94096864b88687d17d0db23"
    ]
    #endif
    // Reference hashes of unchanged modules on the Build 52 test machine.
    static let reference53=[
        "i386-windows/d3d9.dll":"4d6cc41abf405e990ebe3bd7b687fe6bca33be4b49504c235653ab8087d1f948",
        "i386-windows/d3d11.dll":"ab6d1cf462f7b50f78118d8dd99dcf0a0a3f8bee540eb534c4233e1f0f3a1741",
        "i386-windows/dxgi.dll":"5b7530daf29fb3099f8aeb549f3008b90458f117b3e9125fd9a463a11642031f",
        "i386-windows/wined3d.dll":"09330481e4f5149bd6c12ebbbf3d81bdae333549360458918aabfdf088a3b795",
        "x86_64-windows/wow64.dll":"74c4a4a45ff76babb8d1e2a9f7ef09ea6d8aac9ca49bf9825369bc4095f110f8",
        "x86_64-windows/wow64win.dll":"f5226ea72dabfc7ed39b24b221b666b9469beb2dc65957bfc9b326c09aa30f59",
        "x86_64-windows/wow64cpu.dll":"1479d4dc375016cdc0f9417663169da08a9a761714c72f4a8fe346c6540922af",
        "x86_64-windows/winemetal.dll":"41b5e68aaed2b8625e096faefa6e10aa8a9461b31747232be9cfe968442dbb77",
    ]
    static func checkCore(_ dir:URL) throws {
        let lib=dir.appendingPathComponent(winePath+"/lib/wine")
        for (name,hash) in patchHashes.merging(reference53,uniquingKeysWith:{a,_ in a}) {
            do {try verify(lib.appendingPathComponent(name),hash)}
            catch {throw SetupProblem("Wine 元件與 Build 53 基準不符 · "+name+"，已保留原檔")}
        }
    }
    static func valid(_ dir:URL)->Bool {
        let fs=FileManager.default
        return (try? String(contentsOf:dir.appendingPathComponent("runtime.version"),encoding:.utf8))==stamp &&
        fs.isExecutableFile(atPath:dir.appendingPathComponent(winePath+"/bin/wine").path) &&
        fs.isExecutableFile(atPath:dir.appendingPathComponent(winePath+"/bin/wineserver").path) &&
        (Array(patchHashes.keys)+Array(reference53.keys)+["x86_64-unix/winemetal.so","x86_64-windows/winemetal.dll"]).allSatisfy{fs.isReadableFile(atPath:dir.appendingPathComponent(winePath+"/lib/wine/"+$0).path)}
    }
    static func sign(_ path:URL)throws {
        let p=Process()
        p.executableURL=URL(fileURLWithPath:"/usr/bin/codesign")
        p.arguments=["--force","--sign","-",path.path]
        try p.run();p.waitUntilExit()
        guard p.terminationStatus==0 else {throw SetupProblem("無法簽署相容性元件")}
    }
    static func install(from local:URL?, to target:URL=runtime, patchRoot:URL?=nil, progress:@Sendable (String)->Void) async throws {
        let fs=FileManager.default
        let exists=fs.fileExists(atPath:target.path)
        if exists {
            if valid(target) {
                do {try checkCore(target);return}
                catch {try Task.checkCancellation()}
            }
            if target==runtime {try Setup56.idle()}
            progress("正在重建受損元件，將保留原環境。")
        }
        let stage=target.deletingLastPathComponent().appendingPathComponent(".stage-"+UUID().uuidString)
        try fs.createDirectory(at:stage,withIntermediateDirectories:true)
        defer{try? fs.removeItem(at:stage)}
        for (link,hash) in packages {
            try Task.checkCancellation()
            let url=URL(string:link)!
            progress(url.lastPathComponent)
            let copy=stage.appendingPathComponent(url.lastPathComponent)
            if let local {try fs.copyItem(at:local.appendingPathComponent(url.lastPathComponent),to:copy)}
            else {
                let cache=target.deletingLastPathComponent().appendingPathComponent("VerifiedDownloads")
                try fs.createDirectory(at:cache,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
                let pinned=cache.appendingPathComponent(hash)
                if fs.fileExists(atPath:pinned.path) {
                    do {try fs.copyItem(at:pinned,to:copy);try verify(copy,hash)}
                    catch {try Task.checkCancellation();try? fs.removeItem(at:copy)}
                }
                if !fs.fileExists(atPath:copy.path) {
                    try await download(url,to:copy,progress:progress)
                    try verify(copy,hash)
                    let tmp=cache.appendingPathComponent(UUID().uuidString)
                    defer {try? fs.removeItem(at:tmp)}
                    if (try? fs.copyItem(at:copy,to:tmp)) != nil {_ = rename(tmp.path,pinned.path)}
                }
            }
            progress("驗證 SHA-256 · "+url.lastPathComponent)
            try verify(copy,hash)
            progress("正在解壓縮 · "+url.lastPathComponent)
            try extract(copy,to:stage)
            try fs.removeItem(at:copy)
        }
        let wineApp=stage.appendingPathComponent("Wine Devel.app")
        let wine=stage.appendingPathComponent(winePath)
        try fs.moveItem(at:wineApp.appendingPathComponent("Contents/Resources/wine"),to:wine)
        try fs.removeItem(at:wineApp)
        let dx=stage.appendingPathComponent("v0.81")
        let lib=wine.appendingPathComponent("lib/wine")
        #if COMMUNITY
        let patch=dx
        let original=stage.appendingPathComponent("PlainGraphics")
        try fs.createDirectory(at:original,withIntermediateDirectories:true)
        #else
        let patch=patchRoot ?? Bundle.main.resourceURL!.appendingPathComponent("RuntimePatch")
        progress("正在安裝跨程序圖形修正…")
        #endif
        for (item,hash) in patchHashes.sorted(by:{$0.key<$1.key}) {
            #if COMMUNITY
            if item.hasSuffix(".so") {try verify(lib.appendingPathComponent(item),hash);continue}
            let old=lib.appendingPathComponent(item)
            try fs.copyItem(at:old,to:original.appendingPathComponent(old.lastPathComponent))
            #endif
            let source=patch.appendingPathComponent(item)
            try verify(source,hash)
            let dest=lib.appendingPathComponent(item)
            if fs.fileExists(atPath:dest.path){try fs.removeItem(at:dest)}
            try fs.copyItem(at:source,to:dest)
            try verify(dest,hash)
        }
        for item in ["x86_64-unix/winemetal.so","x86_64-windows/winemetal.dll"] {
            let dest=lib.appendingPathComponent(item)
            if fs.fileExists(atPath:dest.path){try fs.removeItem(at:dest)}
            try fs.copyItem(at:dx.appendingPathComponent(item),to:dest)
        }
        try sign(lib.appendingPathComponent("x86_64-unix/winemetal.so"))
        try fs.removeItem(at:dx)
        try stamp.write(to:stage.appendingPathComponent("runtime.version"),atomically:true,encoding:.utf8)
        try checkCore(stage)
        guard valid(stage) else {throw SetupProblem("Wine / DXMT validation failed")}
        try Task.checkCancellation()
        if target==runtime {
            guard try await Setup56.invoke(wine.appendingPathComponent("bin/wine").path,["--version"],10) else {throw SetupProblem("Wine --version failed")}
            if exists {try Setup56.idle()}
        }
        try Task.checkCancellation()
        try Setup56.commit(stage,target,replace:exists)
    }
}

extension Bootstrap {
    static func setupSteam(_ file:URL, wine:String, prefix:URL, shared:String?) async throws {
        try Task.checkCancellation()
        try Setup56.validatePE(file)
        let fs=FileManager.default
        try fs.createDirectory(at:prefix,withIntermediateDirectories:true)
        let p=Process()
        p.executableURL=URL(fileURLWithPath:wine)
        p.arguments=[file.path,"/S"]
        var env=ProcessInfo.processInfo.environment
        env["WINEPREFIX"]=prefix.path
        env["WINEDEBUG"]="-all"
        env["WINE_SIMULATE_WRITECOPY"]="1"
        env["WINEDLLOVERRIDES"]="mscoree,mshtml=d"
        if shared==nil {PatchedRuntime.configure(&env,wine:wine)}
        if let shared {env["CX_APPLEGPTK_LIBD3DSHARED_PATH"]=shared}
        p.environment=env
        p.standardOutput=FileHandle.nullDevice
        p.standardError=FileHandle.nullDevice
        try p.run()
        for _ in 0..<360 {
            if !p.isRunning {break}
            try await Task.sleep(nanoseconds:500_000_000)
        }
        guard !p.isRunning else {throw SetupProblem("Steam 安裝仍在進行，請等候安裝程式結束。")}
        guard p.terminationStatus==0 && fs.isReadableFile(atPath:prefix.appendingPathComponent("drive_c/Program Files (x86)/Steam/steam.exe").path) else {throw SetupProblem("Steam 未完成安裝，請在其他安裝方式選擇官方安裝檔。")}
    }
}

