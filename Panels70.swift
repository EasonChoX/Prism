import SwiftUI
import GameController
import UniformTypeIdentifiers

@MainActor final class Monitor70:ObservableObject {
    static let shared=Monitor70()
    @Published var summary=""
    @Published var overlay=false
    @Published var history71=History71()
    private var window:NSPanel?
    private var sampler:Task<Void,Never>?
    private var label:NSTextField?
    var open=false
    private var sampleID71=UUID()
    func shutdown71() {
        open=false;overlay=false;history71=History71();summary=""
        sampleID71=UUID();sampler?.cancel();sampler=nil
        window?.orderOut(nil);window?.close();window=nil;label=nil
    }
    func observe(_ en:Bool) {
        guard sampler==nil else{return}
        let id=sampleID71
        sampler=Task {
            var prev=[UInt32]()
            while !Task.isCancelled && (open || overlay) {
                let s=await Task.detached(priority:.utility){Counters70.sample()}.value
                guard !Task.isCancelled,id==sampleID71 else{return}
                var rows=[String]()
                let cpu=Counters70.utilization(prev,s.ticks)
                history71.add(ProcessInfo.processInfo.systemUptime,cpu:cpu,gpu:s.gpu)
                if let value=cpu{rows.append("CPU \(value)%")}
                if let value=s.gpu {rows.append("GPU \(value)%")}
                if let value=s.used {rows.append("RAM "+String(format:"%.1f GB",Double(value)/1073741824))}
                rows.append((en ? "Thermal ":"散熱 ")+Counters70.thermal(ProcessInfo.processInfo.thermalState,en:en))
                summary=rows.joined(separator:"   ·   ")
                label?.stringValue=summary
                prev=s.ticks
                try? await Task.sleep(nanoseconds:1_000_000_000)
            }
            if id==sampleID71 {sampler=nil}
        }
    }
    func position71(_ panel:NSPanel?=nil) {
        guard let target=panel ?? window else{return}
        let bounds=(NSApp.keyWindow?.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x:0,y:0,width:800,height:600)
        let corner=Space70.preferences.integer(forKey:"prism.overlayCorner71")
        let x=corner%2==0 ? bounds.maxX-target.frame.width-16:bounds.minX+16
        let y=corner<2 ? bounds.maxY-target.frame.height-16:bounds.minY+16
        target.setFrameOrigin(NSPoint(x:x,y:y))
    }
    func toggle(_ en:Bool) {
        if overlay {
            window?.orderOut(nil);overlay=false;return
        }
        if let window {position71(window);window.orderFrontRegardless();overlay=true;observe(en);return}
        let bounds=(NSApp.keyWindow?.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x:0,y:0,width:800,height:600)
        let panel=NSPanel(contentRect:NSRect(x:bounds.maxX-500,y:bounds.maxY-52,width:480,height:34),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        panel.isReleasedWhenClosed=false
        panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle,.transient]
        panel.isExcludedFromWindowsMenu=true
        panel.isRestorable=false
        panel.hidesOnDeactivate=false
        panel.level = .floating
        panel.backgroundColor=NSColor.black.withAlphaComponent(0.79)
        panel.isOpaque=false
        panel.ignoresMouseEvents=true
        let l=NSTextField(labelWithString:summary)
        l.frame=NSRect(x:6,y:7,width:468,height:19)
        l.font = .monospacedDigitSystemFont(ofSize:12,weight:.medium)
        l.textColor = .white;l.alignment = .center
        panel.contentView?.addSubview(l)
        position71(panel)
        panel.orderFrontRegardless()
        window=panel;label=l;overlay=true;observe(en)
    }
}
struct Controller70:View {
    let en:Bool
    var body:some View {
        Section(en ? "Controller input test":"控制器輸入測試"){
            TimelineView(.periodic(from:.now,by:0.25)){_ in
                let devices=GCController.controllers()
                if devices.isEmpty {Text(en ? "No controller detected":"尚未偵測到控制器").foregroundStyle(.secondary)}
                ForEach(devices.indices,id:\.self){i in
                    let d=devices[i]
                    if let pad=d.extendedGamepad {
                        let keys=[pad.buttonA,pad.buttonB,pad.buttonX,pad.buttonY,pad.leftShoulder,pad.rightShoulder,pad.dpad.up,pad.dpad.down,pad.dpad.left,pad.dpad.right]
                        let names=["A","B","X","Y","LB","RB","↑","↓","←","→"]
                        let pressed=keys.indices.filter{keys[$0].isPressed}.map{names[$0]}.joined(separator:" ")
                        VStack(alignment:.leading,spacing:4) {
                            LabeledContent(d.vendorName ?? "Gamepad",value:pressed.isEmpty ? "—":pressed)
                            Text(verbatim:String(format:"L %+.2f / %+.2f   R %+.2f / %+.2f   LT %.2f   RT %.2f",pad.leftThumbstick.xAxis.value,pad.leftThumbstick.yAxis.value,pad.rightThumbstick.xAxis.value,pad.rightThumbstick.yAxis.value,pad.leftTrigger.value,pad.rightTrigger.value)).font(.caption.monospacedDigit())
                        }
                    } else {Text(d.vendorName ?? "Controller")}
                }
            }
            Text(en ? "Checks macOS input. Configure game bindings in Steam Input.":"測試 macOS 收到的輸入。遊戲按鍵對應請使用 Steam Input。").font(.caption)
        }
    }
}
struct Instrument70:View {
    @ObservedObject var model=Monitor70.shared
    @AppStorage("prism.overlayCorner71",store:Space70.preferences) private var corner71=0
    let en:Bool
    var body:some View {
        Section(Health69.chip) {
            Text(model.summary).font(.system(.body,design:.monospaced))
            if model.history71.points.count>1 {LoadGraph71(history:model.history71,en:en)}
            Toggle(en ? "Floating system monitor":"浮動系統監看",isOn:Binding(get:{model.overlay},set:{show in if show != model.overlay {model.toggle(en)}}))
            if model.overlay {
                Picker(en ? "Monitor position":"浮窗位置",selection:$corner71){
                    Text(en ? "Top right":"右上").tag(0)
                    Text(en ? "Top left":"左上").tag(1)
                    Text(en ? "Bottom right":"右下").tag(2)
                    Text(en ? "Bottom left":"左下").tag(3)
                }.onChange(of:corner71){_,_ in model.position71()}
            }
            Text(en ? "Mac-wide, sampled each second. RAM is active + wired + compressed memory. Thermal shows pressure, not degrees. Some full-screen games hide panels.":"每秒讀取整台 Mac 的用量。記憶體為活躍、固定與壓縮用量總和。散熱顯示系統壓力等級。部分全螢幕遊戲會遮住浮窗。").font(.caption).foregroundStyle(.secondary)
        }.onAppear{model.open=true;model.observe(en)}.onDisappear{model.open=false}
    }
}

extension Library {
    private var en70:Bool {language=="en"}
    @ViewBuilder func performanceHistory70(_ g:Game)->some View {
        let en=en70
        let value=g.tuning ?? Tuning69()
        if let i=games.firstIndex(where:{$0.id==g.id}) {
            Section(en ? "Performance recovery":"效能設定還原"){
                if let old=g.previous70 {
                    Text(en ? "An early failure restored your previous settings.":"上次啟動提早失敗，已回復至先前確認的設定或遊戲預設。")
                    Button(en ? "Reuse the attempted mode":"重用上次嘗試的模式"){games[i].tuning=old;games[i].previous70=nil;save()}
                }
                if let verified=g.confirmed70,verified != value {
                    Button(en ? "Restore confirmed settings":"還原確認過的設定"){games[i].tuning=verified;games[i].previous70=nil;save()}
                }
                if recentLaunch70[g.key69]==value,g.confirmed70 != value {
                    Button(en ? "I played successfully with this mode":"我已用此模式正常遊玩"){
                        games[i].confirmed70=value;games[i].previous70=nil;save()
                    }
                } else {
                    Text(g.confirmed70==value ? (en ? "Confirmed by you":"已由你確認"):(en ? "Confirm here after testing. Early startup failures revert new modes.":"實際遊玩後可在這裡確認。新模式啟動後短時間內異常退出時會自動回復。")).font(.caption)
                }
            }
        }
    }
    var performance70:some View {
        let g=games.first{$0.id==selection}
        let en=en70
        return VStack(spacing:0) {
            HStack {
                Label(en ? "Performance":"效能控制中心",systemImage:"gauge.with.dots.needle.50percent").font(.title2.bold())
                Spacer()
                Button(ui("完成")){center70=false}.keyboardShortcut(.cancelAction)
            }.padding()
            Form {
                Instrument70(en:en)
                if let g {
                    Section {LabeledContent(en ? "Game":"遊戲",value:g.name)}
                    if !Profile.legacy && ((Profile.known(g.key69) && (g.key69 != "1943950" || captureFix)) || (g.path.map(Capability70.direct) ?? false)) {
                        if g.path==nil {
                            Toggle(ui("視窗模式"),isOn:g.key69=="1943950" ? $backroomsWindow:$windowed)
                        }
                        TunePanel69(id:g.key69,en:en,window:g.path==nil && (g.key69=="1943950" ? backroomsWindow:windowed),tune:tune(g.key69))
                        performanceHistory70(g)
                        Section("Metal") {
                            Toggle(en ? "Show Metal HUD for this game":"這款遊戲顯示 Metal HUD",isOn:hudFor72(g.key69))
                            Text(en ? "Show frame statistics on the next compatible Metal launch.":"下次啟動時在支援的 Metal 畫面顯示幀率與幀時間。").font(.caption)
                        }
                    } else {
                        Text(en ? "No verified frame or resolution controls for this launch path. Use in-game settings.":"此啟動方式沒有可確認的限幀或解析度控制，請使用遊戲內設定。").foregroundStyle(.secondary)
                    }
                    if g.path==nil {
                        ProfilePanel70(id:g.key69,en:en,eligible:Profile.known(g.key69) && !Profile.legacy && (g.key69 != "1943950" || captureFix) && record(g.key69).verified==nil,tune:tune(g.key69),
                            recommendation:Binding(get:{record(g.key69).recommendation74},set:{value in updateRecord(g.key69){$0.recommendation74=value}})).id(g.key69)
                        if let result=Shelf69.note(g.key69,en:en){LabeledContent(en ? "Player reports":"玩家回報",value:result)}
                        if let v=record(g.key69).verified {LabeledContent(en ? "Verified locally":"本機已確認",value:v.title)}
                    }
                } else {Text(en ? "Select a game to see supported settings.":"選擇遊戲後會顯示可用設定。")}
                Controller70(en:en)
            }.formStyle(.grouped)
        }.frame(width:555,height:515)
    }

    var management70:some View {manager74(importing:false)}
    func manager74(importing:Bool)->some View {
        LibraryManager70(en:en70,games:games,removed:removed70,locked:locked70,remove:{removeFromList59($0)},recover:restoreEntry70,add:{item in
            importGame(item.url,title:item.title,origin:item.origin=="Windows" ? nil:item.origin)
        },host:hostGame ?? Game(name:"Steam"),openImports:importing)
    }
}
struct LibraryManager70:View {
    let en:Bool
    let games:[Game]
    let removed:[Game]
    let locked:(Game)->Bool
    let remove:(Game)->Void
    let recover:(Game)->Void
    let add:(Import70)->Void
    let host:Game
    var openImports=false
    @Environment(\.dismiss) var dismiss
    @State private var tab=0
    @State private var imports=[Import70]()
    @State private var message=""
    @State private var running=false
    @State private var volume=""
    func choose(){
        let p=NSOpenPanel()
        p.canChooseDirectories=true;p.canChooseFiles=false
        p.message=en ? "Select a game or a library folder. Scans manifests in up to 128 immediate subfolders.":"選取遊戲或遊戲庫資料夾。會檢查第一層最多 128 個子資料夾的遊戲資訊檔。"
        guard p.runModal() == .OK,let url=p.url else{return}
        running=true;message="";imports=[]
        volume=url.lastPathComponent
        if let bytes=(try? fm.attributesOfFileSystem(forPath:url.path))?[.systemFreeSize] as? NSNumber {
            volume+=" · "+ByteCountFormatter.string(fromByteCount:bytes.int64Value,countStyle:.file)+(en ? " free":" 可用")
        }
        Task {
            defer{running=false}
            do {
                imports=try await Task.detached{try Import70.scanLibrary74(url)}.value
                if imports.isEmpty {message=en ? "No supported Windows executable found.":"沒有找到支援的 Windows 執行檔。"}
            } catch {message=error.localizedDescription}
        }
    }
    var body:some View {
        VStack(alignment:.leading,spacing:14){
            HStack{Text(en ? "Manage library":"管理遊戲庫").font(.title2.bold());Spacer();Button(en ? "Done":"完成"){dismiss()}.keyboardShortcut(.cancelAction)}
            Picker("",selection:$tab){
                Text(en ? "Library":"遊戲庫").tag(0)
                Text(en ? "Removed":"已移除").tag(1)
                Text(en ? "Drives & import":"磁碟與匯入").tag(2)
            }.pickerStyle(.segmented).labelsHidden().onAppear{if openImports {tab=2}}
            if tab==2 {
                Text(en ? "Import local Windows games from a folder, including GOG and Epic manifests. No files are copied. Games requiring a launcher still need that launcher. Only import trusted games.":"從資料夾匯入 Windows 遊戲，可辨識 GOG 和 Epic 的本機資訊檔。原檔留在磁碟上。需要商店啟動器的遊戲仍須使用啟動器。請僅匯入可信來源。").font(.callout)
                HStack {
                    Button(en ? "Select folder…":"選擇資料夾…"){choose()}.disabled(running)
                    if running {ProgressView().controlSize(.small)}
                    Text(volume).foregroundStyle(.secondary)
                }
                let roots=SteamRoots72.shared.roots(host.client)
                ForEach(roots,id:\.path){root in
                    if let values=try? root.resourceValues(forKeys:[.volumeNameKey,.volumeAvailableCapacityKey,.volumeTotalCapacityKey]),
                       let total=values.volumeTotalCapacity,total>0,let available=values.volumeAvailableCapacity {
                        HStack{
                            Label(values.volumeName ?? root.lastPathComponent,systemImage:root.path.hasPrefix("/Volumes/") ? "externaldrive":"internaldrive").lineLimit(1)
                            ProgressView(value:max(0,min(1,1-Double(available)/Double(total)))).frame(width:110)
                            Text(ByteCountFormatter.string(fromByteCount:Int64(available),countStyle:.file)+(en ? " free":" 可用")).foregroundStyle(.secondary)
                            Button("Finder"){NSWorkspace.shared.open(root)}
                        }.help(root.path)
                    }
                }
                if !message.isEmpty {Text(message)}
                List(imports){item in
                    HStack{
                        VStack(alignment:.leading){ Text(item.title);Text(item.origin+" · "+item.url.lastPathComponent).font(.caption).foregroundStyle(.secondary)}
                        Spacer()
                        if games.contains(where:{$0.path==item.url.path}) {Image(systemName:"checkmark")}
                        else {Button(en ? "Import":"匯入"){add(item);dismiss()}}
                    }
                }
            } else {
                Text(en ? "Removal only hides the entry. It keeps installations, saves and play history. Restore it from Removed.":"移除只會隱藏項目，保留遊戲、存檔及遊玩紀錄。可從「已移除」還原。").font(.callout)
                let list=tab==0 ? games:removed
                List(list){g in
                    HStack {
                        VStack(alignment:.leading){
                            Text(verbatim:g.name)
                            if let file=g.path {Text(URL(fileURLWithPath:file).lastPathComponent).font(.caption).foregroundStyle(.secondary)}
                            else if let size=GameMetadata.manifest(host.client,g.key69).flatMap({GameMetadata.field($0,"SizeOnDisk")}).flatMap(Int64.init),size>0 {
                                Text(ByteCountFormatter.string(fromByteCount:size,countStyle:.file)).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if tab==0 {
                            if let dir=g.path.map({URL(fileURLWithPath:$0)}) ?? GameMetadata.install(host.client,g.key69) {
                                Button("Finder"){NSWorkspace.shared.activateFileViewerSelecting([dir])}
                            }
                            Button(en ? "Remove":"移除"){remove(g)}.disabled(locked(g))
                        } else {Button(en ? "Restore":"還原"){recover(g)}}
                    }
                }.overlay{if list.isEmpty {Text(en ? "No entries":"沒有項目").foregroundStyle(.secondary)}}
            }
        }.padding(20).frame(width:565,height:440)
    }
}

import Vision
enum Privacy70 {
    // Re-render only the pixels. Hide all recognized text. Preview is still required.
    static func cleanPhoto(_ image:CGImage)throws->Data {
        let request=VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection=false
        request.automaticallyDetectsLanguage=true
        try VNImageRequestHandler(cgImage:image).perform([request])
        guard let ctx=CGContext(data:nil,width:image.width,height:image.height,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else{throw URLError(.cannotDecodeContentData)}
        ctx.draw(image,in:CGRect(x:0,y:0,width:image.width,height:image.height))
        ctx.setFillColor(gray:0,alpha:1)
        for line in request.results ?? [] {ctx.fill(VNImageRectForNormalizedRect(line.boundingBox,image.width,image.height).insetBy(dx:-6,dy:-5))}
        guard let redacted=ctx.makeImage(),let d=CFDataCreateMutable(nil,0),
              let target=CGImageDestinationCreateWithData(d,"public.jpeg" as CFString,1,nil) else{throw URLError(.cannotDecodeContentData)}
        CGImageDestinationAddImage(target,redacted,[kCGImageDestinationLossyCompressionQuality:0.72] as CFDictionary)
        guard CGImageDestinationFinalize(target),CFDataGetLength(d)<=524288 else{throw URLError(.dataLengthExceedsMaximum)}
        return try JPEG70.strip(d as Data)
    }
}

struct ProfilePanel70:View {
    let id:String
    let en:Bool
    let eligible:Bool
    @Binding var tune:Tuning69
    @Binding var recommendation:Recommendation70?
    @State var profile:Recommendation70?
    @State var status=""
    @State var busy=false
    var body:some View {
        if let base=Cloud70.url {
            Section("Prism Cloud") {
                if UInt32(id) != nil {
                    Button(en ? "Look up compatibility (shares game ID)":"查詢相容性（傳送遊戲編號）"){
                        busy=true
                        Task {
                            defer{busy=false}
                            do {
                                let session=URLSession(configuration:.ephemeral,delegate:Redirect70(),delegateQueue:nil)
                                defer{session.invalidateAndCancel()}
                                let u=base.appendingPathComponent("compatibility/"+id)
                                let (d,res)=try await session.data(for:URLRequest(url:u,timeoutInterval:12))
                                guard (res as? HTTPURLResponse)?.statusCode==200 else{throw URLError(.badServerResponse)}
                                profile=try Recommendation70.read(d,id:id)
                                status=""
                            }catch{profile=nil;status=en ? "No current profile. Local settings unchanged.":"無法取得本版設定，保留本機選項。"}
                        }
                    }.disabled(busy)
                    if let active=recommendation,let mode=active.hint74(id) {
                        LabeledContent(en ? "Preferred after a local test":"通過本機測試後優先使用",value:mode.title)
                        Button(en ? "Remove preference":"取消優先設定"){recommendation=nil}
                    }
                    if let p=profile,p.appid==id {
                        if let mode=p.hint74(id),recommendation?.profile != p.profile {
                            Button((en ? "Prefer after a successful 32-bit test · ":"32 位元測試通過後優先使用 · ")+mode.title){recommendation=p}
                            Text(en ? "Applies only to 32-bit tests. Manual and confirmed choices take priority.":"僅調整 32 位元測試順序。手動和本機確認的設定優先。").font(.caption)
                        }
                        Text("Build \(p.build) · \(p.result) · \(p.profile)")
                        if eligible,p.result=="playable",let mode=p.mode,mode>0,tune.mode==0 {
                            Button(en ? "Use recommended performance mode":"套用建議的效能模式"){tune=Tuning69(mode:mode)}
                        }
                    }
                    if !status.isEmpty {Text(status)}
                }
            }
        }
    }
}

struct MediaPanel70:View {
    let en:Bool
    let game:Game
    let client:URL
    @Environment(\.dismiss) var dismiss
    @State var urls=[URL]()
    @State var message=""
    @State var chosen:URL?
    @State var revision=0
    @State var busy=false
    var body:some View {
        VStack(alignment:.leading,spacing:12){
            HStack{
                Text(verbatim:game.name).font(.headline)
                Spacer()
                Button(en ? "Refresh":"重新整理"){revision+=1}
                Button(en ? "Done":"完成"){dismiss()}.keyboardShortcut(.cancelAction)
            }
            Text(game.path==nil ? (en ? "Local Steam screenshots · newest first":"Steam 本機截圖 · 由新到舊"):(en ? "Close the game before toggling standalone .pak files in ~mods.":"切換前請先關閉遊戲。僅支援 ~mods 內的單檔 .pak。")).foregroundStyle(.secondary)
            if busy {ProgressView().controlSize(.small)}
            List(urls,id:\.self){url in
                HStack{
                    if game.path==nil {
                        if let src=CGImageSourceCreateWithURL(url as CFURL,nil),let image=CGImageSourceCreateThumbnailAtIndex(src,0,[kCGImageSourceThumbnailMaxPixelSize:160,kCGImageSourceCreateThumbnailFromImageAlways:true] as CFDictionary) {
                            Image(decorative:image,scale:1).resizable().scaledToFit().frame(width:90,height:54)
                        }
                    }
                    Text(verbatim:url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Button("Finder"){NSWorkspace.shared.activateFileViewerSelecting([url])}
                    if game.path==nil {
                        Button(en ? "Export…":"匯出…"){
                            let p=NSSavePanel()
                            p.nameFieldStringValue=url.lastPathComponent
                            guard p.runModal() == .OK,let dest=p.url else{return}
                            do {
                                guard url.path==url.resolvingSymlinksInPath().path else{throw CocoaError(.fileReadNoPermission)}
                                try fm.copyItem(at:url,to:dest)
                                NSWorkspace.shared.activateFileViewerSelecting([dest])
                            }catch{message=error.localizedDescription}
                        }
                    } else {
                        let off=url.pathExtension=="prism-off"
                        Button(off ? (en ? "Enable":"啟用"):(en ? "Disable":"停用")){chosen=url}
                    }
                }
            }
            if !message.isEmpty {Text(message).font(.callout)}
        }.padding().frame(width:540,height:410)
        .task(id:revision){
            busy=true;message=""
            defer{busy=false}
            do {
                let rows=try await Task.detached{[client,game] in
                    if let path=game.path {
                        guard let folder=Media70.folder(URL(fileURLWithPath:path)) else{return [URL]()}
                        return try Media70.files(folder)
                    }
                    return try Media70.images(client,id:game.key69)
                }.value
                if !Task.isCancelled {urls=rows;if rows.isEmpty {message=en ? "No matching files.":"沒有相符的檔案。"}}
            }catch{message=error.localizedDescription}
        }
        .alert(en ? "Rename this mod file?":"更改此模組檔案名稱？",isPresented:Binding(get:{chosen != nil},set:{if !$0 {chosen=nil}}),presenting:chosen){url in
            Button(en ? "Cancel":"取消",role:.cancel){}
            Button(en ? "Continue":"繼續"){
                guard let path=game.path else{return}
                do {try Setup56.idle();try Media70.toggle(url,exe:URL(fileURLWithPath:path));revision+=1}
                catch{message=error.localizedDescription}
            }
        } message:{url in Text(verbatim:url.lastPathComponent+" · "+(en ? "Quit Steam and all games. Only toggle trusted mods.":"請退出 Steam 與所有遊戲。只切換可信來源的模組。"))}
    }
}

extension Library {
    var generalPreferences70:some View {
        let en=language=="en"
        return VStack(spacing:0){
            HStack{
                Text(en ? "Prism settings":"Prism 設定").font(.title2.bold())
                Spacer()
                Button(ui("完成")){preferences70=false}.keyboardShortcut(.cancelAction)
            }.padding()
            Form{
                Section(en ? "Support":"支援"){reportButton74}
                Section(en ? "General":"一般"){
                    languagePicker
                    Toggle(en ? "Download missing Steam artwork":"下載缺少的 Steam 封面",isOn:$fetch)
                    Text(en ? "Sends the displayed game IDs to Steam for artwork.":"僅為取得封面，向 Steam 傳送顯示中遊戲的編號。").font(.caption).foregroundStyle(.secondary)
                    LabeledContent(en ? "Version":"版本",value:"3.0 (74)")
                    Button(en ? "Show welcome guide…":"重新開啟使用引導…"){
                        preferences70=false
                        guide72 = .welcome
                    }.disabled(!canRepair69)
                }
                Button(en ? "System check & repair…":"環境檢查與修復…"){
                    preferences70=false
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.35){showHealth=true}
                }
                Button(en ? "First launch & security…":"首次開啟與安全性說明…"){_ = setupGuide62(start:false)}
                if let host=Cloud70.url?.host {
                    Section(en ? "Privacy":"隱私權"){
                        Toggle(en ? "Share anonymous setup and launch counts":"分享匿名安裝與啟動次數",isOn:$metrics72)
                        Text(en ? "Optional. Only the event type is counted. No game or device identifiers. Reports and pictures require separate review.":"僅計算事件類型，不附遊戲或裝置識別碼。遊戲回報與截圖須另行確認。").font(.caption)
                        Text(host).textSelection(.enabled).font(.caption).foregroundStyle(.secondary)
                    }
                }
                if let host=hostGame {recovery56(host)}
                Section(en ? "Updates and rollback":"更新與版本回退"){
                    Toggle(en ? "Download verified ZIPs automatically":"自動下載核對過雜湊的 ZIP",isOn:$download70).disabled(!checkUpdates56)
                    Text(en ? "Downloads to a separate folder. Keep a copy before upgrading. To roll back, quit Prism and open your saved copy. Settings and saves stay shared.":"更新包另存，不會覆蓋執行中的 App。升級前請保留目前版本。回退時退出 Prism，再開啟保留的副本。設定與存檔仍是共用的。").font(.caption)
                    if let staged70 {Button(en ? "Reveal download":"顯示已下載的版本"){NSWorkspace.shared.activateFileViewerSelecting([staged70])}}
                    if fm.fileExists(atPath:Bootstrap.home.appendingPathComponent("Updates").path){
                        Button(en ? "Show updates folder":"顯示更新資料夾"){NSWorkspace.shared.open(Bootstrap.home.appendingPathComponent("Updates"))}
                    }
                    Button(en ? "Keep a verified copy of this app…":"保留此版本並驗證副本…"){
                        let p=NSOpenPanel()
                        p.canChooseFiles=false;p.canChooseDirectories=true
                        guard p.runModal() == .OK,let folder=p.url else{return}
                        savingCopy70=true
                        Task {
                            defer{savingCopy70=false}
                            do{
                                let saved=try await Release70.snapshot(Bundle.main.bundleURL,into:folder)
                                NSWorkspace.shared.activateFileViewerSelecting([saved])
                                rollback72=saved.path
                                copyStatus70=en ? "Copy verified.":"副本已驗證。"
                            } catch{copyStatus70=error.localizedDescription}
                        }
                    }.disabled(savingCopy70)
                    if !rollback72.isEmpty {
                        Button(en ? "Check and reveal rollback copy":"檢查並顯示回退版本"){
                            validatingCopy72=true
                            let url=URL(fileURLWithPath:rollback72)
                            Task {
                                defer{validatingCopy72=false}
                                if await Release70.canRestore72(url) {
                                    NSWorkspace.shared.activateFileViewerSelecting([url])
                                    copyStatus70=en ? "Verified. Quit this version before opening that copy.":"副本已驗證。請結束目前版本，再開啟該副本。"
                                }else {copyStatus70=en ? "Backup unavailable or modified.":"找不到副本，或副本已被更動。"}
                            }
                        }.disabled(validatingCopy72 || savingCopy70)
                    }
                    if !copyStatus70.isEmpty {Text(copyStatus70)}
                }
            }.formStyle(.grouped)
        }.frame(width:520,height:510).sheet(isPresented:$showIssue){issuePanel74}
    }
}

extension Library {
    func switchSpace70(_ game:Game?) {
        let en=language=="en"
        let a=NSAlert()
        a.messageText=game==nil ? (en ? "Return to shared library?":"回到共用遊戲庫？"):(en ? "Use a separate Steam installation?":"使用獨立的 Steam 環境？")
        a.informativeText=(game?.name ?? "Prism")+" · "+(en ? "Quit Steam and games first. Prism will quit. Open it again to switch. Each environment has its own Steam installation, sign-in, library and saves. A new installation takes extra space. No existing files will be moved.":"請先退出 Steam 和遊戲。確認後 Prism 會退出，下次開啟時切換。獨立環境需另行安裝 Steam、登入與下載遊戲，存檔分開保存，會佔額外空間。現有檔案不會搬移。")
        a.addButton(withTitle:en ? "Cancel":"取消")
        a.addButton(withTitle:en ? "Switch & quit":"切換並退出")
        guard a.runModal() == .alertSecondButtonReturn else{return}
        do {
            guard canRepair69 else{throw SetupProblem(en ? "Wait for active operations.":"請等待目前作業完成。")}
            try Setup56.idle()
            if let game {
                guard let prefs=Space70.suite(game.key69) else{throw SetupProblem("Invalid environment")}
                try Space70.seed(game,language:language,into:prefs)
                UserDefaults.standard.set(game.key69,forKey:Space70.key)
            } else {UserDefaults.standard.removeObject(forKey:Space70.key)}
            NSApp.terminate(nil)
        }catch{self.error=error.localizedDescription}
    }
}
