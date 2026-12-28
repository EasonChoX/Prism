import Foundation
import CryptoKit

struct SetupProblem: LocalizedError {
    let message:String
    init(_ message:String){self.message=message}
    var errorDescription:String? {message}
}
enum Bootstrap {
    static let directory="Prism"
    static let stamp="Prism-140-cross-process-v1"
    static let home=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent(directory)
    static let runtime=home.appendingPathComponent("Runtime-11.18-DXMT-081-Prism140")
    static let winePath="wine"
    static let packages=[
        ("https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.18/wine-devel-11.18-macos-x64.tar.xz","aa0ea4c82e636ae7bca2076387cb0a5affa26509ad13f119ecd0d62bd7ba6f82"),
        ("https://github.com/3Shain/dxmt/releases/download/v0.81/dxmt-v0.81.tar.gz","476e59eccd974c3dc74510ea8a9d8d923684414ff1a67c3c76d919cc05eccbe3")]
    static let steamURL=URL(string:"https://cdn.akamai.steamstatic.com/client/installer/SteamSetup.exe")!
    // A single download owns a partial file. Only complete, verified archives
    // may enter the runtime. Ignore symlinks, directories and shared inodes.
    @discardableResult
    static func movePartial74(_ source:URL,to destination:URL)->Bool {
        let fs=FileManager.default
        guard let info=try? fs.attributesOfItem(atPath:source.path),
              info[.type] as? FileAttributeType == .typeRegular,
              (info[.referenceCount] as? NSNumber)?.intValue==1,
              let bytes=(info[.size] as? NSNumber)?.intValue,bytes>0,bytes<=512*1024*1024 else{return false}
        do {try fs.moveItem(at:source,to:destination);return true} catch {return false}
    }
    static func download(_ url:URL,to dest:URL,checkpoint:URL?=nil,progress:@Sendable (String)->Void) async throws {
        let fs=FileManager.default
        let total=url==steamURL ? 0 : url.lastPathComponent.hasPrefix("wine-") ? 190974384 : 35092578
        let name=url.lastPathComponent
        let tmp=dest.deletingLastPathComponent().appendingPathComponent(UUID().uuidString+".part")
        if let checkpoint,url != steamURL {movePartial74(checkpoint,to:tmp)}
        defer {
            if let checkpoint,url != steamURL {movePartial74(tmp,to:checkpoint)}
            try? fs.removeItem(at:tmp)
        }
        for attempt in 1...4 {
            try Task.checkCancellation()
            if url==steamURL {try? fs.removeItem(at:tmp)}
            let resume=fs.fileExists(atPath:tmp.path) ? ["--continue-at","-"]:[]
            let p=Process()
            p.executableURL=URL(fileURLWithPath:"/usr/bin/curl")
            p.arguments=["-q","--fail","--silent","--location","--proto","=https","--proto-redir","=https","--connect-timeout","20","--max-time","1800","--speed-time","35","--speed-limit","128","-o",tmp.path]+resume+(attempt%2==0 ? ["--http1.1"]:[])+[url.absoluteString]
            progress((resume.isEmpty ? "連線中 · ":"接續下載 · ")+name+" · \(attempt)/4")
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
            // Servers without range support return CURLE_RANGE_ERROR or HTTP 416.
            if !resume.isEmpty && [22,33].contains(p.terminationStatus) {try? fs.removeItem(at:tmp)}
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
    static let plainHashes=["d3d10core.dll":"67fb5f0fd34e85fb1b28e53a3df58a7a3f87c3c62eeb9015b37c8eb844df8ae7","d3d11.dll":"7bf726681f71e0249ae04b03897f6af8b7e340ea7f34d69996e77d6746c42b7b","dxgi.dll":"0cd018caada542c6a9fabf2fb60d63c0b6b0e4b9fe8182993f390debe5faf5d6"]
    static func checkPlain(_ dir:URL) throws {
        for (name,hash) in plainHashes {try verify(dir.appendingPathComponent("PlainGraphics/"+name),hash)}
    }
    static let patchHashes = [
        "x86_64-unix/winemac.so":"bc7a1757757d6aa46f72d96587a7cc47870a3d369ced9b1e63773e224d434c92",
        "x86_64-windows/d3d10core.dll":"86b4945cf1cdd3d21dd661f3c24eef9a2431deadde63913fded60374c35d09a4",
        "x86_64-windows/d3d11.dll":"09db54818874ca76b55a442259e2fae28b0ba122ee284b7050fff1cff112a355",
        "x86_64-windows/dxgi.dll":"8d0e7e8ce06c08842c065b8d1edf2df3362fe9d30bdcd6903955ea2c84215f2d"
    ]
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
        try checkPlain(dir)
        let lib=dir.appendingPathComponent(winePath+"/lib/wine")
        for (name,hash) in patchHashes.merging(reference53,uniquingKeysWith:{a,_ in a}) {
            do {try verify(lib.appendingPathComponent(name),hash)}
            catch {throw SetupProblem("Wine 元件與 Build 53 基準不符 · "+name+"，已保留原檔")}
        }
    }
    static func valid(_ dir:URL)->Bool {
        let fs=FileManager.default
        return (try? String(contentsOf:dir.appendingPathComponent("runtime.version"),encoding:.utf8))==stamp &&
        plainHashes.keys.allSatisfy{fs.isReadableFile(atPath:dir.appendingPathComponent("PlainGraphics/"+$0).path)} &&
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
                    try await download(url,to:copy,checkpoint:pinned.appendingPathExtension("part"),progress:progress)
                    do {try verify(copy,hash)}
                    catch {
                        try Task.checkCancellation()
                        // Only retry a freshly staged download, never alter a user import.
                        try fs.removeItem(at:copy)
                        progress("SHA-256 · Retry · "+url.lastPathComponent)
                        try await download(url,to:copy,progress:progress)
                        try verify(copy,hash)
                    }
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
        // Preserve the verified upstream originals locally before applying DXMT.
        let plain=stage.appendingPathComponent("PlainGraphics")
        try fs.createDirectory(at:plain,withIntermediateDirectories:false)
        for name in plainHashes.keys {
            try fs.copyItem(at:lib.appendingPathComponent("x86_64-windows/"+name),to:plain.appendingPathComponent(name))
        }
        try checkPlain(stage)
        let patch=patchRoot ?? Bundle.main.resourceURL!.appendingPathComponent("RuntimePatch")
        progress("正在安裝跨程序圖形修正…")
        for (item,hash) in patchHashes.sorted(by:{$0.key<$1.key}) {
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

