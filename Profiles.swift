import Foundation
enum Profile {
    static func known(_ id:String)->Bool { ["1943950","1067310"].contains(id) }
    static func backend(_ id:String)->String { known(id) ? "DXMT" : "Steam 預設" }
    static func window(_ small:Bool)->[String] {
        ["-windowed", small ? "-ResX=960":"-ResX=1280",small ? "-ResY=540":"-ResY=720","-WinX=80","-WinY=80"]
    }
    static func retry(enabled:Bool,attempt:Int,code:Int32,seconds:Double)->Bool {
        enabled && attempt==0 && code != 0 && seconds < 45 && ![130,137,143].contains(code)
    }
    static let legacyRoot:URL? = {
        guard ProcessInfo.processInfo.environment["PRISM_CLEAN_TEST"] != "1",
              let path=UserDefaults.standard.persistentDomain(forName:"space.thecgilab.Prism11")?["engineLocation"] as? String,
              path.hasPrefix("/") else {return nil}
        return URL(fileURLWithPath:path)
    }()
    static let legacy:Bool = legacyRoot != nil && !UserDefaults.standard.bool(forKey:"preferPrism140")
    static func runtime()->URL { legacy ? (legacyRoot ?? Bootstrap.runtime) : Bootstrap.runtime }
}

enum SteamIsolation {
    static var mode61:String {Profile.legacy ? "sake" : "patched"}
    static func apply(_ env:inout [String:String],root:URL) {
        env.removeValue(forKey:"CX_APPLEGPTK_LIBD3DSHARED_PATH")
        env.removeValue(forKey:"WINEPATH")
        env["WINEDLLPATH"]=root.appendingPathComponent("lib/wine").path
        env["WINELOADER"]=root.appendingPathComponent("bin/wine").path
        env["WINESERVER"]=root.appendingPathComponent("bin/wineserver").path
        env["WINEDLLOVERRIDES"]="mscoree,mshtml,winemetal=d;dxgi,d3d11,d3d10core,wined3d=b"
    }
    static func report(_ text:String)->String {
        guard let marker=text.range(of:"PRISM-140 Steam ",options:.backwards) else{return "未記錄本版啟動"}
        let part=text[marker.upperBound...]
        let mode=part.hasPrefix("community-ui") ? "Community · CEF software compositing requested" : part.hasPrefix("patched") ? "跨程序修正" : part.hasPrefix("sake") ? "Sake" : part.hasPrefix("plain") ? "分離":"預設"
        return mode+(part.contains("cross-process swapchain not supported") ? " · 交換鏈錯誤" : part.contains("wineserver crashed") ? " · Wine 服務崩潰" : " · 未見交換鏈錯誤")
    }
}

enum StopTargets {
    static func images(activeID:String,selectedID:String?,localPath:String?)->[String] {
        if let localPath {
            let name=URL(fileURLWithPath:localPath).lastPathComponent
            guard name.lowercased().hasSuffix(".exe"), !["steam.exe","steamwebhelper.exe","services.exe","explorer.exe","taskkill.exe"].contains(name.lowercased()) else{return []}
            return [name]
        }
        switch activeID.isEmpty ? (selectedID ?? "1943950") : activeID {
        case "1943950": return ["Backrooms-Win64-Shipping.exe","Backrooms.exe"]
        case "1067310": return ["Drop-Win64-Shipping.exe"]
        default:return []
        }
    }
}

// Repair only the exact DXMT DLLs Prism previously installed. Never touch Steam
// binaries, user data or arbitrary third-party overrides.
enum PrefixGraphics {
    static let names = ["dxgi.dll","d3d11.dll","d3d10core.dll"]
    static func restorePlain(prefix:URL,plain:URL,dxmt:URL) throws -> Int {
        let f=FileManager.default
        let system=prefix.appendingPathComponent("drive_c/windows/system32")
        let lib="lib/wine/x86_64-windows"
        guard f.fileExists(atPath:prefix.appendingPathComponent("system.reg").path) else {
            throw SetupProblem("找不到現有 Wine 環境")
        }
        var changes:[(URL,Data,Data)]=[]
        for name in names {
            let target=system.appendingPathComponent(name)
            let original=plain.appendingPathComponent(lib+"/"+name)
            let patched=dxmt.appendingPathComponent(lib+"/"+name)
            guard f.isReadableFile(atPath:original.path),f.isReadableFile(atPath:patched.path) else {
                throw SetupProblem("無法驗證圖形元件 · "+name)
            }
            if f.contentsEqual(atPath:target.path,andPath:original.path){continue}
            guard f.contentsEqual(atPath:target.path,andPath:patched.path) else {
                throw SetupProblem("未知 System32 元件，未修改 · "+name)
            }
            changes.append((target,try Data(contentsOf:target),try Data(contentsOf:original)))
        }
        if changes.isEmpty{return 0}
        let backup=prefix.appendingPathComponent("PrismGraphicsBackup-"+UUID().uuidString)
        try f.createDirectory(at:backup,withIntermediateDirectories:false)
        for (target,old,_) in changes {
            try old.write(to:backup.appendingPathComponent(target.lastPathComponent),options:.withoutOverwriting)
        }
        var applied:[(URL,Data)]=[]
        do {
            for (target,old,new) in changes {
                try new.write(to:target,options:.atomic)
                applied.append((target,old))
                guard try Data(contentsOf:target)==new else {throw SetupProblem("圖形元件寫入驗證失敗")}
            }
        } catch {
            for (target,old) in applied {try? old.write(to:target,options:.atomic)}
            throw error
        }
        return changes.count
    }
}

// The tested Wine/DXMT pair must always be loaded together.
enum PatchedRuntime {
    static func configure(_ env:inout [String:String],wine:String) {
        let bin=URL(fileURLWithPath:wine).deletingLastPathComponent()
        for key in ["CX_APPLEGPTK_LIBD3DSHARED_PATH","WINEDLLPATH","WINEPATH","WINELOADER","WINESERVER","DYLD_LIBRARY_PATH","DYLD_INSERT_LIBRARIES"] {env.removeValue(forKey:key)}
        env["WINELOADER"]=wine
        env["WINESERVER"]=bin.appendingPathComponent("wineserver").path
        env["WINEDLLOVERRIDES"]="d3d11,dxgi,d3d10core,winemetal=b;mscoree,mshtml=d"
    }
}
