import Foundation

/// Prism Compatibility Engine. Evidence applies to a device test, never gameplay.
struct PCE: Codable {
    let key:String
    let api:String
    let sampled:Date
    let passed:[GraphicsBackend]
    let blocked:Bool
    let details:String
    static let modes:[GraphicsBackend] = [.vk32,.noVulkan]

    init(_ raw:String,key:String,api:String,now:Date=Date()) {
        self.key=key
        self.api=api
        sampled=now
        details=Self.diagnose(raw,api:api)
        blocked=raw.localizedCaseInsensitiveContains("operation not permitted")
        passed=Self.modes.filter { mode in
            Self.select(raw,api:api,failed:nil,excluding:Self.modes.filter{$0 != mode}) == mode
        }
    }

    func fresh(_ fingerprint:String,_ target:String,now:Date=Date())->Bool {
        let age=now.timeIntervalSince(sampled)
        return !blocked && key.count==64 && key==fingerprint && api==target && age>=0 && age<86400 &&
            !passed.isEmpty && passed.allSatisfy(Self.modes.contains)
    }
    static func slot(_ id:String)->String {"PCE67."+id+(Space70.active.map{".dedicated."+$0} ?? "")}
    static func load(_ id:String,_ key:String,_ api:String)->PCE? {
        guard let data=UserDefaults.standard.data(forKey:slot(id)),
              let item=try? JSONDecoder().decode(PCE.self,from:data),item.fresh(key,api) else{return nil}
        return item
    }
    func save(_ id:String) {
        if fresh(key,api),let data=try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data,forKey:Self.slot(id))
        }
    }
    // Prefer a tested alternative when the last attempt failed. Never recycle a
    // rejected route, even if its synthetic probe succeeds on the next run.
    func plan(_ record:CompatibilityRecord,unityRecovery:Bool,id:String="")->[GraphicsBackend] {
        guard !blocked, record.choice == .auto, record.verified==nil,
              record.knownFault?.contains("WoW64") != true else{return []}
        var pool=Engine74.mask(Self.modes.filter(passed.contains)+[.dxmt])
        if unityRecovery && api=="11" {pool |= pce74_bit(Engine74.code(.unityGL))}
        var order=[GraphicsBackend]()
        let preferred=record.recommendation74?.hint74(id)
        while pool != 0 {
            let pick=pce74_route(32,Int32(api) ?? 0,pool,Engine74.excluded(record),0,0,
                                 Engine74.code(preferred),Engine74.flag(unityRecovery),0)
            if pick==0 {break}
            order.append(Engine74.modes[Int(pick)])
            pool &= ~pce74_bit(pick)
        }
        return order
    }
}

extension PCE {
    // Wine CRT emits CRLF and bash emits LF. Swift treats CRLF as one Character.
    static func check(_ raw:String,mode:GraphicsBackend,api:String)->String {
        guard ["9","11"].contains(api),modes.contains(mode) else{return "unsupported"}
        let name=mode == .vk32 ? "vk32":"gl32"
        let renderer=mode == .vk32 ? "vulkan":"opengl"
        let text=raw.replacingOccurrences(of:"\r\n",with:"\n").lowercased()
        for kind in ["cpu",api] {
            let parts=text.components(separatedBy:"=== "+name+" i686 "+kind+" ===")
            let prefix=kind+"."
            guard parts.count==2 else{return prefix+"missing-or-duplicate"}
            let rows=parts[1].components(separatedBy:"===")[0].components(separatedBy:"\n")
            for flag in ["operation not permitted","timeout","unhandled page fault"] {
                if rows.contains(where:{$0.contains(flag)}) {return prefix+flag}
            }
            if let failure=rows.first(where:{$0.hasPrefix("stage=") && $0.contains("hresult=") && !$0.hasSuffix("hresult=0x00000000")}),
               failure.range(of:#"^stage=[a-z0-9]{1,24} hresult=0x[0-9a-f]{8}$"#,options:.regularExpression) != nil {
                return prefix+failure
            }
            let codes=rows.filter{$0.hasPrefix("exit=")}
            guard codes.count==1,let code=Int32(codes[0].dropFirst(5)) else{return prefix+"invalid-exit"}
            if code != 0 {
                let last=rows.last(where:{$0.range(of:#"^stage=[a-z0-9]{1,24} hresult=0x[0-9a-f]{8}$"#,options:.regularExpression) != nil})
                let pixel=rows.last(where:{$0.range(of:#"^pixel=[a-f0-9]{6,8} frame=[012]$"#,options:.regularExpression) != nil})
                let evidence=[last,pixel].compactMap{$0}.joined(separator:" ")
                return prefix+"exit="+String(code)+(evidence.isEmpty ? "":" "+evidence)
            }
            guard rows.filter({$0.hasPrefix("arch=")})==["arch=32"] else{return prefix+"arch"}
            if kind=="cpu" {continue}
            let other=renderer=="vulkan" ? "opengl":"vulkan"
            guard rows.contains(where:{$0.contains("using the "+renderer+" renderer")}),
                  !rows.contains(where:{$0.contains("using the "+other+" renderer")}) else{return prefix+"renderer"}
            let resize=api=="9" ? "reset9":"resize11"
            guard rows.contains("stage="+resize+" hresult=0x00000000") else{return prefix+resize}
            guard !rows.contains(where:{$0.contains("hresult=") && !$0.hasSuffix("hresult=0x00000000")}) else{return prefix+"hresult"}
            guard rows.filter({$0=="stage=present"+api+" hresult=0x00000000"}).count==3 else{return prefix+"present"}
            let colors=api=="9" ? ["0080ff"]:["ffff8000","ffff7f00"]
            guard rows.filter({$0.hasPrefix("pixel=")}).count==3,
                (0...2).allSatisfy({frame in colors.contains{rows.contains("pixel="+$0+" frame="+String(frame))}}) else{return prefix+"pixel"}
        }
        return "pass"
    }
    static func diagnose(_ raw:String,api:String)->String {
        modes.map{($0 == .vk32 ? "vk32":"gl32")+"="+check(raw,mode:$0,api:api)}.joined(separator:" ")
    }
    static func select(_ raw:String,api:String,failed:GraphicsBackend?,excluding:[GraphicsBackend]=[])->GraphicsBackend? {
        modes.first{$0 != failed && !excluding.contains($0) && check(raw,mode:$0,api:api)=="pass"}
    }
}

// Session observations never certify a successful game or alter saved preferences.
enum Session67 {
    static func outcome(exit:Int?,seconds:Double,visible:Bool,live:Bool,stopped:Bool,protection:Bool)->String {
        if stopped {return "user-stop"}
        if protection {return "protection-warning"}
        if let code=exit {
            if UInt32(truncatingIfNeeded:code)==0xc0000005 {return "access-violation"}
            if code != 0 {return "nonzero-exit"}
            if !visible {return seconds<20 ? "early-exit-no-visible-window":"exit-no-visible-window"}
            return "exit-after-window"
        }
        if live && !visible && seconds>=45 {return "running-no-visible-window"}
        return visible ? "window-seen":"unconfirmed"
    }

    static func warning(_ text:String)->Bool {
        let s=text.lowercased()
        return ["a debugger has been found running","debugger detected","anti-cheat initialization failed","easy anti-cheat is not installed"].contains(where:s.contains)
    }

    // Only follow descendants under the exact same Steam game folder as a known root.
    static func family(_ rows:String,root:String,user:UInt32)->[Int32] {
        var entries=[(Int32,Int32,String)]()
        var ids=Set<Int32>(),folders=Set<String>()
        for line in rows.split(whereSeparator:{$0.isNewline}) {
            let p=line.split(maxSplits:3,whereSeparator:{$0.isWhitespace})
            guard p.count==4,UInt32(p[2])==user,let pid=Int32(p[0]),let parent=Int32(p[1]) else{continue}
            let path=p[3].replacingOccurrences(of:"\\",with:"/").lowercased()
            guard path.hasSuffix(".exe"),!path.contains("/../") else{continue}
            let name=String(path.split(separator:"/").last ?? "")
            let folder=String(path.dropLast(name.count))
            if name==root.lowercased() {
                ids.insert(pid)
                if folder.contains("/steamapps/common/") {folders.insert(folder)}
            } else if !["createdump.exe","unitycrashhandler64.exe","unitycrashhandler32.exe","crashreportclient.exe"].contains(name) {
                entries.append((pid,parent,path))
            }
        }
        for _ in 0..<6 {
            let before=ids.count
            for (pid,parent,path) in entries where ids.contains(parent) && folders.contains(where:path.hasPrefix) {ids.insert(pid)}
            if ids.count==before {break}
        }
        return ids.sorted()
    }
}

// Only classify output belonging to this launch. Never infer the cause from a shared Steam log.
enum Fault68:String {
    case controls="gamemaker-control-unset"
    case signal="wine-nested-signal"
    static func classify(_ id:String,_ text:String)->Self? {
        let s=text.lowercased()
        if id=="791470",s.contains("fatal error in"),s.contains("variable objplayer1.k_right("),
           s.contains("not set before reading it"),s.contains("gml_script_oplayer_control") {return .controls}
        if s.contains("err:virtual:virtual_setup_exception nested exception on signal stack") {return .signal}
        return nil
    }
    func label(_ en:Bool)->String {
        switch self {
        case .controls:return en ? "DYO control script stopped (k_right unset). Graphics mode retained." : "DYO 控制腳本中止（k_right 未初始化），保留圖形模式。"
        case .signal:return en ? "Wine reported a nested signal exception. No automatic retry." : "Wine 發生巢狀訊號例外，已停止自動重試。"
        }
    }

    // Build 67 conflated a script exception with a failed GL test. Only reverse
    // that precise automatic rejection. Do not erase any explicit user feedback.
    static func recover(_ r:inout CompatibilityRecord,session:String,log:String) {
        guard r.choice == .auto,r.verified==nil,r.issue==nil,r.session==session,
              r.last == .noVulkan,r.failed == .noVulkan,r.result.hasPrefix("異常結束"),
              log.hasPrefix("PRISM-27-67 · AppID 791470 · requested=direct-noVulkan ·"),
              log.contains("Using the OpenGL renderer."),classify("791470",log) == .controls else{return}
        r.rejected56?.removeAll{$0 == .noVulkan}
        r.failed=nil
        r.knownFault=Self.controls.rawValue
    }
    static func previous(_ session:String)->String {
        guard UUID(uuidString:session)?.uuidString==session else{return ""}
        let url=Space70.dataRoot.appendingPathComponent("PrivateGameLogs/791470/"+session+".log")
        guard let attr=try? url.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey]),
              attr.isRegularFile==true,attr.isSymbolicLink==false,let h=try? FileHandle(forReadingFrom:url) else{return ""}
        defer{try? h.close()}
        guard let head=try? h.read(upToCount:1024) else{return ""}
        return String(decoding:head,as:UTF8.self)+"\n"+GameMonitor.recent(url,0)
    }
}

// The native policy is shared with EngineTest74.c. No raw server value becomes
// a launch argument. A recommendation can reorder only locally passing modes.
enum Engine74 {
    static let modes:[GraphicsBackend]=[.auto,.dxmt,.vk32,.noVulkan,.unityGL,.wined3d,.dxmtDirect]
    static func code(_ mode:GraphicsBackend?)->Int32 {Int32(modes.firstIndex(of:mode ?? .auto) ?? 0)}
    static func flag(_ value:Bool)->Int32 {value ? 1:0}
    static func mask(_ list:[GraphicsBackend])->Int32 {list.reduce(Int32(0)){$0 | pce74_bit(code($1))}}
    static func excluded(_ r:CompatibilityRecord)->Int32 {
        mask(r.rejected56 ?? []) | pce74_bit(code(r.failed))
    }
    static func api(_ g:GameInspection)->Int32 {
        if g.apis.contains("Direct3D 12") {return 12}
        let ds=Set(g.apis.filter{$0.hasPrefix("Direct3D ")})
        if ds.count==1 && ds.contains("Direct3D 9") {return 9}
        if ds.count==1 && ds.contains("Direct3D 11") {return 11}
        return 0
    }
    static func width(_ g:GameInspection)->Int32 {
        g.arch.hasPrefix("x86") ? 32 : g.arch.hasPrefix("x64") ? 64:0
    }
    static func option(_ windowed:Bool)->String {"PCE74/"+String(windowed)+"/"+(Space70.active ?? "shared")}
    static func target(_ id:String,_ g:GameInspection)->String? {
        guard width(g)==32,g.exe != nil,!g.steamOnly,api(g) != 12 else{return nil}
        if let fixed=Route55.api[id] {
            guard Route55.eligible(id,g,CompatibilityRecord()) else{return nil}
            return fixed
        }
        guard !Session54.protectedIDs.contains(id),[9,11].contains(api(g)),
              !g.apis.contains("Vulkan") else{return nil}
        return String(api(g))
    }
    static func probe(_ id:String,_ g:GameInspection,_ r:CompatibilityRecord)->String? {
        guard r.choice == .auto,r.verified==nil,r.knownFault?.contains("WoW64") != true,
              let api=target(id,g) else{return nil}
        // Keep Steam as the first launch for unprofiled games. Don't bypass
        // launcher arguments just because we found a PE import.
        if Route55.api[id]==nil && !(r.allowProbe74==true || r.issue != nil && r.failed == .dxmt) {return nil}
        return api
    }
    static func standard(_ id:String,_ g:GameInspection,_ r:CompatibilityRecord,allowWine:Bool=false)->GraphicsBackend? {
        let restricted=g.exe==nil || g.steamOnly || api(g)==12 || width(g)==0
        let options=GraphicsBackend.options(id:id,unity:g.engine=="Unity",arch:g.arch)
        var list:[GraphicsBackend]=[.dxmt]
        if r.choice != .auto && options.contains(r.choice) {list.append(r.choice)}
        if let v=r.verified,options.contains(v) || (width(g)==32 && target(id,g) != nil && PCE.modes.contains(v)) {list.append(v)}
        let age=r.wineProbe74.map{Date().timeIntervalSince($0)} ?? .infinity
        let warm=age>=0 && age<86400 && r.context?.count==64 && r.last == .wined3d && r.failed == .dxmt && r.issue==nil
        if (allowWine || warm) && api(g)==11 && width(g)==64 && !Session54.protectedIDs.contains(id) {list.append(.wined3d)}
        let pick=pce74_route(width(g),api(g),mask(list),excluded(r),code(r.choice),code(r.verified),0,0,flag(restricted))
        return pick>0 ? modes[Int(pick)]:nil
    }
    static func canRetry(_ r:CompatibilityRecord,failed:Bool,elapsed:TimeInterval,retried:Bool,exited:Bool,window:Bool,stopped:Bool,blocked:Bool,enabled:Bool)->Bool {
        let graphics=r.knownFault?.hasPrefix("D3D11")==true || r.knownFault?.hasPrefix("D3D9")==true
        let restricted=blocked || r.choice != .auto || r.verified != nil || r.issue != nil
        let ms:Int32=elapsed>=0 && elapsed<45 ? Int32(elapsed*1000):45000
        return pce74_retry(flag(retried),ms,flag(failed),flag(graphics),flag(exited),flag(window),
                           flag(stopped),flag(restricted),flag(r.context?.count==64),flag(enabled),flag((r.crashCount ?? 0)>1)) != 0
    }
}
