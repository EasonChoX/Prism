import Foundation
@main struct SetupTests56 {
    static func main() async throws {
        var polls=0, prompts=0
        try await Setup56.ensure(attempts:4,pause:{},check:{polls+=1;return polls==4},request:{prompts+=1})
        precondition(polls==4 && prompts==1)
        print("PASS delayed Rosetta, single request")
        var alt67=0
        try await Setup56.requestInstaller(open:{false},alternate:{alt67+=1})
        try await Setup56.requestInstaller(open:{true},alternate:{alt67+=1})
        precondition(alt67==1)
        print("PASS 67 Rosetta alternate prompt")
        var requests=0
        var checks=0
        try await Setup56.ensure(check:{true},request:{requests+=1})
        precondition(requests==0)
        try await Setup56.ensure(check:{checks+=1;return checks>1},request:{requests+=1})
        precondition(checks==2 && requests==1)
        do {
            try await Setup56.ensure(check:{false},request:{requests+=1})
            fatalError("accepted unavailable translation")
        } catch is SetupProblem {}
        precondition(requests==2)
        do {
            try await Setup56.ensure(check:{false},request:{throw CancellationError()})
            fatalError("ignored cancellation")
        } catch is CancellationError {}
        let fs=FileManager.default
        let folder=fs.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {try? fs.removeItem(at:folder)}
        let dest=folder.appendingPathComponent("test")
        let stage=folder.appendingPathComponent("stage")
        for url in [dest,stage] {
            try fs.createDirectory(at:url,withIntermediateDirectories:true)
            try Data(url.lastPathComponent.utf8).write(to:url.appendingPathComponent("tag"))
        }
        try Setup56.commit(stage,dest,replace:true)
        let dirs=try fs.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil)
        let backup=dirs.first{$0.lastPathComponent.hasPrefix("RuntimeBackup-")}!
        let old=try Data(contentsOf:backup.appendingPathComponent("tag"))
        let new=try Data(contentsOf:dest.appendingPathComponent("tag"))
        precondition(old==Data("test".utf8) && new==Data("stage".utf8))
        do {try Setup56.validatePE(dest.appendingPathComponent("tag"));fatalError()} catch is SetupProblem {}
        print("PASS · Build 56 Rosetta simulation, cancellation, atomic switch, backup and invalid PE")
    }
}
