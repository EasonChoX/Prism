#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
ulimit -c 0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Exercise the actual SwiftUI onAppear lifecycle in a private preferences suite.
# Only the temporary test launcher is instrumented.
python3 - "$tmp/LibraryTest.swift" <<'PYTEST'
from pathlib import Path
s=Path("Prism.swift").read_text()
s=s[:s.index('@main struct Prism')] + s[s.index('struct Library: View'):];s=s.replace(next(i for i in s.splitlines() if i.startswith('let base = ')),'let base = URL(fileURLWithPath:ProcessInfo.processInfo.environment["PRISM_FIXTURE"]!,isDirectory:true)')
s=s.replace('                didCheckLaunch=true','''                didCheckLaunch=true
                Task { @MainActor in
                    do {
                        try await Task.sleep(nanoseconds:500_000_000)
                        guard games.isEmpty,removed70.count==1,removed70[0].id==sample70.id,let host=hostGame else{throw SetupProblem("migration")}
                        let root=host.client.appendingPathComponent("steamapps")
                        try fm.createDirectory(at:root,withIntermediateDirectories:true)
                        try Data().write(to:root.appendingPathComponent("appmanifest_1943950.acf"))
                        scan(host)
                        guard games.isEmpty else{throw SetupProblem("empty file")}
                        let text="\\\"appid\\\" \\\"1943950\\\"\\n\\\"installdir\\\" \\\"EscapeTheBackrooms\\\"\\n\\\"StateFlags\\\" \\\"4\\\""
                        try Data(text.utf8).write(to:root.appendingPathComponent("appmanifest_1943950.acf"))
                        scan(host)
                        guard games.count==1,removed70.isEmpty,games[0].id==sample70.id else{throw SetupProblem("rescan real install")}
                        games[0].favorite=true;save();removeFromList59(games[0])
                        scan(host);scan(host)
                        guard games.isEmpty,removed70.count==1,removed70[0].favorite==true else{throw SetupProblem("hide on rescan")}
                        include(("1943950","Escape the Backrooms"))
                        guard games.count==1,games[0].favorite==true,games[0].id==sample70.id else{throw SetupProblem("restore")}
                        removeFromList59(games[0])
                        try await Task.sleep(nanoseconds:500_000_000)
                        guard prefUI.data(forKey:"library")==Data("[]".utf8) else{throw SetupProblem("persist empty")}
                        guard Guide72.entry(existing:false,resume:false,configured:false) == .welcome,
                              Guide72.entry(existing:false,resume:true,configured:true) == .setup,
                              Guide72.entry(existing:true,resume:false,configured:false) == .none,
                              guide72 == .none,finished72,selection==nil else{throw SetupProblem("upgrade")}
                        let first=Game(name:"Helltaker",steamID:"1289310",favorite:true,lastPlayed:Date(timeIntervalSince1970:2000),playedSeconds:3790)
                        let second=Game(name:"POOLS",steamID:"2663530",lastPlayed:Date(timeIntervalSince1970:3000))
                        let third=Game(name:"The Looker",steamID:"1985690")
                        games=[first,second,third]
                        browse72(.all)
                        savedSelection73=second.id.uuidString
                        guard initialGame73()==second.id else{throw SetupProblem("restore selection")}
                        savedSelection73=UUID().uuidString
                        lastSteamSelection=""
                        sort69=0
                        guard initialGame73()==first.id,Shelf72.time(first,en:true)=="1 hr 3 min" else{throw SetupProblem("selection fallback")}
                        sort69=1
                        favorite74(first);favorite74(second)
                        guard shelf69.first?.id==second.id,games[0].favorite==false,games[1].favorite==true else{throw SetupProblem("favorite sort")}
                        favorite74(second);favorite74(first)
                        sort69=4
                        guard shelf69.first?.id==first.id else{throw SetupProblem("time sort")}
                        sort69=2
                        guard shelf69.first?.id==second.id else{throw SetupProblem("recent sort")}
                        let unknown73=Game(name:"Unknown",steamID:"4294967294")
                        guard GameStatus73.compatibility(unknown73,verified:nil,en:true).value=="Untested",
                              GameStatus73.compatibility(first,verified:nil,en:false).value=="玩家回報可玩" else{throw SetupProblem("historical evidence")}
                        let active72=SteamInstallState(manifest:"\\\"StateFlags\\\" \\\"1048576\\\"")
                        let installed72=SteamInstallState(manifest:"\\\"StateFlags\\\" \\\"4\\\"")
                        let samples72=[first.key69:active72,second.key69:installed72]
                        guard Shelf72.installed.filter(games,states:samples72).map({$0.id})==[second.id],
                              Shelf72.transfers.filter(games,states:samples72).map({$0.id})==[first.id] else{throw SetupProblem("download filters")}
                        setCheck72(second,"display")
                        hudFor72(first.key69).wrappedValue=true
                        guard games[1].lastCheck72?.result=="display",games[0].lastCheck72==nil,
                            hudFor72(first.key69).wrappedValue,games[1].showHUD72==nil else{throw SetupProblem("per-game state")}
                        guard GameStatus73.compatibility(games[1],verified:.dxmt,en:true).value=="Display issue" else{throw SetupProblem("local failure priority")}
                        setCheck72(second,"success")
                        guard GameStatus73.compatibility(games[1],verified:nil,en:true).value=="Playable" else{throw SetupProblem("local success")}
                        let prior73=Data(#"{"result":"success","build":72,"date":0}"#.utf8)
                        games[1].lastCheck72=try JSONDecoder().decode(PlayCheck72.self,from:prior73)
                        guard GameStatus73.compatibility(games[1],verified:nil,en:true).value=="B72 · Playable" else{throw SetupProblem("old verdict")}
                        setCheck72(second,nil)
                        guard LibrarySearch.results(games,"https://store.steampowered.com/app/1289310/").first?.id==first.id else{throw SetupProblem("url match")}
                        print("PASS 72 per-game HUD and local verdict, library URL, installed and downloads tabs")
                        sort69=3
                        chooseResult(second)
                        query="no-such-game-9999999"
                        guard shelf69.isEmpty,selection==second.id,unfiltered74.count==games.count else{throw SetupProblem("no matches changed selection")}
                        closeSearch74()
                        guard query.isEmpty,selection==second.id,shelf69.count==games.count else{throw SetupProblem("clear sidebar filter")}
                        query="helltkaer"
                        guard selection==second.id else{throw SetupProblem("filter changed cover")}
                        guard shelf69.map({$0.id})==[first.id] else{throw SetupProblem("fuzzy")}
                        query="1289310"
                        guard shelf69.first?.id==first.id else{throw SetupProblem("id")}
                        chooseResult(first)
                        guard query.isEmpty,selection==first.id else{throw SetupProblem("selection")}
                        scan(host)
                        browse72(.transfers);scan(host)
                        guard scope72 == .transfers && selection==nil else{throw SetupProblem("scan hijacked navigation")}
                        language="zh-Hant";browse72(.all)
                        @MainActor func layout(_ name:String,_ width:CGFloat=1040,_ height:CGFloat=680) async throws {
                            try await Task.sleep(nanoseconds:360_000_000)
                            guard let w=sampleWindow72,let view=w.contentView else {throw SetupProblem("layout")}
                            w.setContentSize(NSSize(width:width,height:height));view.setFrameSize(NSSize(width:width,height:height));print("layout",name,view.bounds)
                            guard abs(view.bounds.width-width)<1,abs(view.bounds.height-height)<1 else{throw SetupProblem("no content")}
                            view.layoutSubtreeIfNeeded()
                            if let dir=ProcessInfo.processInfo.environment["PRISM_TEST_RENDERS"],let bmp=view.bitmapImageRepForCachingDisplay(in:view.bounds) {
                                view.cacheDisplay(in:view.bounds,to:bmp)
                                try bmp.representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:dir).appendingPathComponent(name+".png"))
                            }
                        }
                        grid72=true;try await layout("grid")
                        grid72=false;try await layout("list")
                        chooseResult(first);try await layout("detail")
                        language="en"
                        sampleWindow72?.appearance=NSAppearance(named:.aqua)
                        chooseResult(second);try await layout("compact-light",780,510)
                        language="zh-Hant"
                        sampleWindow72?.appearance=NSAppearance(named:.darkAqua)
                        chooseResult(first);try await layout("wide-dark",1340,820)
                        guide72 = .welcome;try await layout("welcome")
                        guide72 = .setup;try await layout("setup")
                        let savedSetupStatus = status
                        setupTask=Task<Void,Never>{}
                        phase73 = .rosetta
                        status="macOS 未開啟 Rosetta 提示，請按下方按鈕安裝。"
                        guard shouldOfferRosettaTerminal74 else{throw SetupProblem("missing Rosetta fallback")}
                        try await layout("rosetta-fallback")
                        rosettaTerminal65=true
                        guard !shouldOfferRosettaTerminal74 else{throw SetupProblem("duplicate Terminal prompt")}
                        rosettaTerminal65=false
                        phase73 = .runtime
                        guard !shouldOfferRosettaTerminal74 else{throw SetupProblem("wrong setup phase")}
                        phase73 = .rosetta
                        status=""
                        guard !shouldOfferRosettaTerminal74 else{throw SetupProblem("unexpected Terminal prompt")}
                        status=savedSetupStatus
                        setupTask=nil
                        try fm.removeItem(at:root.appendingPathComponent("appmanifest_1943950.acf"))
                        games=[];selection=nil;done72();try await layout("empty")
                        guard finished72 && guide72 == .none && !searching && games.isEmpty && selection==nil else{throw SetupProblem("walkthrough")}
                        print("PASS 74 R1 upgrade, legacy favorite, recent sort, time, fuzzy, ID, selection, scan, Rosetta fallback and nine SwiftUI layouts")
                        let panel71=Monitor70.shared
                        panel71.toggle(false)
                        guard panel71.overlay,let win71=NSApp.windows.first(where:{$0 is NSPanel && $0.isExcludedFromWindowsMenu && $0.ignoresMouseEvents}) else{throw SetupProblem("missing overlay")}
                        for _ in 0..<8 {panel71.toggle(false);panel71.toggle(false)}
                        guard win71.isVisible,NSApp.windows.filter({$0 is NSPanel && $0.isExcludedFromWindowsMenu && $0.ignoresMouseEvents && $0.isVisible}).count==1 else{throw SetupProblem("duplicate overlay")}
                        panel71.shutdown71()
                        guard !panel71.overlay,!win71.isVisible else{throw SetupProblem("overlay cleanup")}
                        print("PASS 71 reuse same panel across 8 cycles and close")
                        print("PASS SwiftUI isolated library lifecycle, legacy archive, invalid manifest, valid rescan, favorite, remove, rescan twice, include, restore UUID, persist empty")
                        prefUI.removePersistentDomain(forName:domainUI);exit(0)
                    }catch{print("FAIL",error);prefUI.removePersistentDomain(forName:domainUI);exit(2)}
                }''')
s+='''
@MainActor var sampleWindow72:NSWindow?\nlet sample70=Game(name:"Escape the Backrooms")
let domainUI="prismUITest."+UUID().uuidString
let prefUI=UserDefaults(suiteName:domainUI)!
@main struct Audit {
    @MainActor static func main() {
        prefUI.set(try! JSONEncoder().encode([sample70]),forKey:"library")
        prefUI.set(false,forKey:"checkUpdates56")
        prefUI.set(false,forKey:"fetchArtwork")
        let app=NSApplication.shared
        app.setActivationPolicy(.prohibited);app.appearance=NSAppearance(named:.darkAqua)
        let view=NSHostingView(rootView: Library().defaultAppStorage(prefUI).frame(minWidth:780,minHeight:510).background(Color(nsColor:.windowBackgroundColor)))
        let w=NSWindow(contentRect:NSRect(x:-6000,y:-6000,width:880,height:560),styleMask:[.titled,.closable,.resizable],backing:.buffered,defer:false)
        sampleWindow72=w\n        w.contentView=view\n        w.appearance=NSAppearance(named:.darkAqua)
        w.setContentSize(NSSize(width:1040,height:680))\n        w.orderBack(nil)\n        view.setFrameSize(NSSize(width:1040,height:680))
        DispatchQueue.main.asyncAfter(deadline:.now()+20){print("No window lifecycle");prefUI.removePersistentDomain(forName:domainUI);exit(3)}
        app.run()
    }
}
'''
a=s.index("                Task { @MainActor in\n                    do {\n                        try await Task.sleep(nanoseconds:500_000_000)")
b=s.index('                columns = .all',a)
worker='extension Library { @MainActor func runAudit70() {\n'+s[a:b]+'\n} }\n'
s=s[:a]+'                runAudit70()\n'+s[b:]+worker

assert 'runAudit70()' in s and 'let base = URL(fileURLWithPath:ProcessInfo.processInfo.environment["PRISM_FIXTURE"]!' in s
import sys
Path(sys.argv[1]).write_text(s)
PYTEST
swiftc -import-objc-header "$PWD/Engine74.h" -sdk "$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null || xcrun --sdk macosx --show-sdk-path)" -target "$(uname -m)-apple-macosx14.0" -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/lumenmodules" "$tmp/LibraryTest.swift" Setup56.swift Language.swift Profiles.swift Bootstrap.swift Compatibility.swift PCE.swift CompatibilityLab.swift PEGraphics.swift Environment.swift Next.swift Core70.swift Lifecycle71.swift Controls71.swift Login71.swift Library72.swift Panels70.swift Studio.swift -o "$tmp/check"
PRISM_FIXTURE="$tmp/bottles" PRISM_CLEAN_TEST=1 "$tmp/check"
