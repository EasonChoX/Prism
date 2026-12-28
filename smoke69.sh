#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed '/^@main/,$d' Prism.swift > "$tmp/live.swift"
cat >> "$tmp/live.swift" <<'SWIFT'
@main struct Smoke69 {
    static func main() async {
        do {
        let a=Counters70.sample()
        try await Task.sleep(nanoseconds:1_100_000_000)
        let b=Counters70.sample()
        guard let cpu=Counters70.utilization(a.ticks,b.ticks),let ram=b.used else{throw SetupProblem("Counters unavailable")}
        print("PASS CPU",cpu,"RAM",ram,"GPU",b.gpu.map(String.init) ?? "unavailable","Thermal",Counters70.thermal(ProcessInfo.processInfo.thermalState,en:true))
        if ProcessInfo.processInfo.environment["PRISM_TEST_COPY"]=="1" {
            let fm=FileManager.default
            let tmp=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try fm.createDirectory(at:tmp,withIntermediateDirectories:true)
            defer{try? fm.removeItem(at:tmp)}
            let original=URL(fileURLWithPath:fm.currentDirectoryPath).appendingPathComponent("Prism.app")
            let app=try await Release70.snapshot(original,into:tmp)
            guard await Release70.canRestore72(app) else {throw SetupProblem("Backup failed to open for restore")}
            print("PASS verified app copy and restore eligibility")
            guard try await Setup56.invoke("/usr/bin/xattr",["-wx","com.apple.FinderInfo","0000000000000000200000000000000000000000000000000000000000000000",app.path],10),
                  await Release70.canRestore72(app),
                  try await Setup56.invoke("/usr/bin/xattr",["-p","com.apple.FinderInfo",app.path],10)
            else {throw SetupProblem("Finder backup rejected or original metadata lost")}
            print("PASS Finder metadata preserved and copy accepted")
            try Data("changed".utf8).write(to:app.appendingPathComponent("Contents/Resources/Prism.icns"))
            guard !(await Release70.canRestore72(app)) else {throw SetupProblem("Modified backup accepted")}
            var accepted=false
            do {_ = try await Release70.snapshot(app,into:tmp);accepted=true} catch {}
            guard !accepted,try fm.contentsOfDirectory(atPath:tmp.path).count==1 else {
                throw SetupProblem("Tampered copy accepted or cleanup incomplete")
            }
            print("PASS rejected modified copy and cleaned staging")
        }
        let host=Game(name:"Steam")
        let health=await Health69.scan(host,en:true)
        print(health.joined(separator:" / "))
        for q in ["Helltaker","1289310"] {
            let hits=try await SteamCatalog.fetch(q,en:false)
            guard hits.first?.id=="1289310" else{throw SetupProblem("Steam search mismatch")}
            print("PASS Steam lookup",q,hits[0].name,hits[0].detail)
        }
        } catch { print("FAIL Live check",error.localizedDescription);exit(1) }
    }
}
SWIFT
swiftc -import-objc-header "$PWD/Engine74.h" -sdk "$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null || xcrun --sdk macosx --show-sdk-path)" -target arm64-apple-macosx14.0 -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/lumenmodules" "$tmp/live.swift" Language.swift Setup56.swift Bootstrap.swift Profiles.swift Compatibility.swift PCE.swift CompatibilityLab.swift PEGraphics.swift Environment.swift Next.swift Core70.swift Lifecycle71.swift -o "$tmp/live"
ulimit -c 0
"$tmp/live"
