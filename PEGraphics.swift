import Foundation

// Read PE import directory, not arbitrary strings in the executable. This is
// evidence of a dependency, not proof of the API used during gameplay.
enum PEGraphics {
    static func imports(_ url:URL)->Set<String> {
        guard let h=try? FileHandle(forReadingFrom:url) else{return []}
        defer{try? h.close()}
        guard let size=try? h.seekToEnd(),size>=64 else{return []}
        func read(_ offset:UInt64,_ count:Int)->Data? {
            guard count>=0,offset<=size,UInt64(count)<=size-offset else{return nil}
            do {try h.seek(toOffset:offset);let d=try h.read(upToCount:count);return d?.count==count ? d:nil} catch{return nil}
        }
        func u16(_ b:Data,_ i:Int)->Int {Int(b[i]) | Int(b[i+1])<<8}
        func u32(_ b:Data,_ i:Int)->UInt64 {(0..<4).reduce(0){$0 | UInt64(b[i+$1])<<UInt64(8*$1)}}
        guard let dos=read(0,64),dos[0]==77,dos[1]==90 else{return []}
        let pe=u32(dos,60)
        guard pe<16_777_216,let coff=read(pe,24),Array(coff.prefix(4))==[80,69,0,0] else{return []}
        let sections=u16(coff,6),optionalSize=u16(coff,20)
        guard sections>0,sections<=96,optionalSize>=112,optionalSize<=4096,let opt=read(pe+24,optionalSize) else{return []}
        let magic=u16(opt,0),directory:Int
        if magic==0x10b {directory=96} else if magic==0x20b {directory=112} else{return []}
        guard optionalSize>=directory+16,u32(opt,directory-4)>=2 else{return []}
        let importRVA=u32(opt,directory+8),importSize=u32(opt,directory+12)
        guard importRVA>0,importSize>=20,let sec=read(pe+24+UInt64(optionalSize),sections*40) else{return []}
        func location(_ rva:UInt64)->(offset:UInt64,remaining:UInt64)? {
            for i in 0..<sections {
                let base=i*40,start=u32(sec,base+12),rawSize=u32(sec,base+16),raw=u32(sec,base+20)
                if rva>=start,rva-start<rawSize,raw<=size,rva-start<=size-raw {
                    let delta=rva-start,offset=raw+delta
                    return (offset,min(rawSize-delta,size-offset))
                }
            }
            return nil
        }
        guard let loc=location(importRVA) else{return []}
        var names=Set<String>()
        for n in 0..<Int(min(256,min(importSize,loc.remaining)/20)) {
            guard let desc=read(loc.offset+UInt64(n*20),20) else{break}
            if desc.allSatisfy({$0==0}){break}
            guard let name=location(u32(desc,12)),let bytes=read(name.offset,Int(min(name.remaining,256))),let end=bytes.firstIndex(of:0),let s=String(data:bytes.prefix(end),encoding:.ascii) else{continue}
            names.insert(s.lowercased())
        }
        return names
    }
    static func apis(_ imports:Set<String>)->[String] {
        let pairs=[("d3d8.dll","Direct3D 8"),("d3d9.dll","Direct3D 9"),("d3d10.dll","Direct3D 10"),("d3d10_1.dll","Direct3D 10"),("d3d11.dll","Direct3D 11"),("d3d12.dll","Direct3D 12"),("opengl32.dll","OpenGL"),("vulkan-1.dll","Vulkan")]
        var values=[String]()
        for (dll,api) in pairs where imports.contains(dll) && !values.contains(api) {values.append(api)}
        return values
    }
    static func preferPlain(_ apis:[String])->Bool {
        !apis.isEmpty && apis.allSatisfy{["Direct3D 8","Direct3D 9","OpenGL"].contains($0)}
    }
}

enum Prerequisites56 {
    static let known:Set<String> = Set((24...43).map{"d3dx9_\($0).dll"} +
        ["d3dx10_43.dll","d3dx11_43.dll","d3dcompiler_43.dll","xinput1_3.dll","xaudio2_7.dll",
         "msvcp100.dll","msvcr100.dll","msvcp110.dll","msvcr110.dll","msvcp120.dll","msvcr120.dll",
         "msvcp140.dll","vcruntime140.dll","vcruntime140_1.dll"])
    static func missing(_ game:GameInspection,prefix:URL)->[String] {
        guard let exe=game.exe,game.arch.hasPrefix("x86") || game.arch.hasPrefix("x64") else{return []}
        let local=exe.deletingLastPathComponent()
        let system=prefix.appendingPathComponent("drive_c/windows/"+(game.arch.hasPrefix("x86") ? "syswow64":"system32"))
        var imports=PEGraphics.imports(exe)
        if game.engine=="Unity" {
            let unity=local.appendingPathComponent("UnityPlayer.dll")
            if unity.resolvingSymlinksInPath().deletingLastPathComponent().path==local.path {imports.formUnion(PEGraphics.imports(unity))}
        }
        return imports.intersection(known).filter { name in
            ![local,system].contains {GameMetadata.architecture($0.appendingPathComponent(name))==game.arch}
        }.sorted()
    }
}
