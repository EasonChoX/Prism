import Foundation
@main struct BootstrapTest {
    static func main() async throws {
        let dir=URL(fileURLWithPath:CommandLine.arguments[1])
        let dest=URL(fileURLWithPath:CommandLine.arguments[2])
        let patch=URL(fileURLWithPath:CommandLine.arguments[3])
        do {try Bootstrap.verify(dir.appendingPathComponent("dxmt-v0.81.tar.gz"),"incorrect");fatalError()} catch is SetupProblem {}
        try await Bootstrap.install(from:dir,to:dest,patchRoot:patch){print($0)}
        precondition(Bootstrap.valid(dest))
        for (name,hash) in Bootstrap.patchHashes {
            try Bootstrap.verify(dest.appendingPathComponent("wine/lib/wine/"+name),hash)
        }
        try await Bootstrap.install(from:nil,to:dest,patchRoot:patch){_ in fatalError()}
        try Bootstrap.checkPlain(dest)
        let broken=dest.appendingPathComponent("wine/lib/wine/i386-windows/d3d9.dll")
        try Data([0]).write(to:broken,options:.atomic)
        do {try Bootstrap.checkCore(dest);fatalError("corruption accepted")} catch is SetupProblem {}
        try await Bootstrap.install(from:dir,to:dest,patchRoot:patch){_ in}
        try Bootstrap.checkCore(dest)
        let backups=try FileManager.default.contentsOfDirectory(at:dest.deletingLastPathComponent(),includingPropertiesForKeys:nil).filter{$0.lastPathComponent.hasPrefix("RuntimeBackup-")}
        precondition(backups.count==1)
        let preserved=try Data(contentsOf:backups[0].appendingPathComponent("wine/lib/wine/i386-windows/d3d9.dll"))
        precondition(preserved==Data([0]))
        print("PASS · staged corruption repair and prior runtime preservation")
        print("PASS · patched offline install, integrity, idempotence")
    }
}
