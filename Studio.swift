import SwiftUI
import UniformTypeIdentifiers
import GameController

struct Catalog69:View {
    let query:String
    let en:Bool
    let include:((String,String))->Void
    @AppStorage("prism.steamCatalog") var enabled=false
    @State private var results=[SteamHit]()
    @State private var message=""
    @State private var busy=false
    @State private var retry=0
    @State private var token=UUID()
    var body:some View {
        VStack(alignment:.leading,spacing:8) {
            Toggle(en ? "Search Steam online" : "線上搜尋 Steam",isOn:$enabled).toggleStyle(.switch)
                .controlSize(.small)
            Text(en ? "When enabled, search terms are sent to Steam. Prices and installation are handled by Steam." : "啟用後會將搜尋詞傳給 Steam，售價及安裝以 Steam 為準。").font(.caption).foregroundStyle(.secondary)
            if enabled && !query.isEmpty {
                if busy {ProgressView().controlSize(.small)}
                if !message.isEmpty {HStack{Text(message);Button(en ? "Retry":"重試"){retry+=1}}}
                if !results.isEmpty {
                    ScrollView {
                        LazyVStack(spacing:8) {
                            ForEach(results){hit in
                                Button{include((hit.id,hit.name))} label:{
                                    HStack {
                                        AsyncImage(url:hit.image){img in img.resizable().scaledToFill()} placeholder:{Image(systemName:"gamecontroller")}
                                            .frame(width:108,height:44).clipped().clipShape(RoundedRectangle(cornerRadius:5))
                                        VStack(alignment:.leading) {
                                            Text(verbatim:hit.name).bold().lineLimit(1)
                                            Text(hit.detail).font(.caption).foregroundStyle(.secondary)
                                            if let status=Shelf69.note(hit.id,en:en){Text(status).font(.caption)}
                                        }
                                        Spacer()
                                        Image(systemName:"plus.circle").foregroundStyle(.tint)
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain).help(en ? "Add or view":"加入或查看")
                            }
                        }
                    }.frame(height:min(182,CGFloat(results.count*64)))
                }
            }
        }.task(id:"\(enabled)-\(retry)-\(en)-\(query)") {
            let id=UUID()
            token=id;busy=false;results=[];message=""
            let q=query.trimmingCharacters(in:.whitespacesAndNewlines)
            guard enabled,!q.isEmpty else{return}
            guard q.count<=100 else{message=en ? "Use up to 100 characters":"限 100 字";return}
            busy=true
            defer{if id==token {busy=false}}
            do {
                try await Task.sleep(nanoseconds:450_000_000)
                let hits=try await SteamCatalog.fetch(q,en:en)
                guard token==id,!Task.isCancelled else{return}
                results=hits
                if hits.isEmpty {
                    results=SteamCatalog.suggestions72(q,en:en)
                    if results.isEmpty {message=en ? "No Windows results":"找不到 Windows 遊戲"}
                    else {message=en ? "Similar titles from local list":"本機清單中名稱相近的遊戲"}
                }
            } catch {
                if token==id && !Task.isCancelled {results=SteamCatalog.suggestions72(q,en:en);message=en ? "Steam unavailable. You can still paste a store link.":"無法連線，仍可貼上商店連結。"}
            }
        }
    }
}

struct TunePanel69:View {
    let id:String
    let en:Bool
    let window:Bool
    @Binding var tune:Tuning69
    var body:some View {
        Section(en ? "Performance · Next launch":"效能 · 下次啟動套用"){
            Picker(en ? "Profile":"模式",selection:$tune.mode){
                Text(en ? "Game defaults":"遊戲預設").tag(0)
                Text(en ? "Automatic · Mac & energy mode":"自動 · 依晶片與低耗電模式").tag(5)
                Text(en ? "Save energy":"省電").tag(1)
                Text(en ? "Balanced":"平衡").tag(2)
                Text(en ? "Performance":"高效能").tag(3)
                Text(en ? "Custom":"自訂").tag(4)
            }
            if tune.mode==4 {
                Stepper("FPS · \(tune.fps)",value:$tune.fps,in:24...240)
                if window {
                    Picker(en ? "Window":"視窗",selection:$tune.width){
                        Text(en ? "Default":"預設").tag(0)
                        ForEach([960,1280,1600,1920,2560],id:\.self){w in Text("\(w) × \(w*9/16)").tag(w)}
                    }
                }
            }
            if tune.resolved70.limit>0 {
                Text("DXMT · \(tune.resolved70.limit) FPS"+(window && tune.resolved70.size>0 ? " · \(tune.resolved70.size) × \(tune.resolved70.size*9/16)":"")).monospacedDigit()
                Text(en ? "Target only. Actual speed depends on the game and display.":"此為目標上限，實際幀率取決於遊戲和螢幕。").font(.caption)
            }
        }
    }
}

struct HealthPanel69:View {
    let en:Bool
    let host:Game
    let canRepair:Bool
    let history:[String]
    let repair:()->Void
    @Environment(\.dismiss) private var dismiss
    @State private var lines=[String]()
    @State private var running=false
    @State private var attempt=0
    @State private var note=""
    var body:some View {
        VStack(alignment:.leading,spacing:14){
            HStack{Text(en ? "System check":"環境檢查").font(.title2.bold());Spacer()
                Button(en ? "Done":"完成"){dismiss()}.keyboardShortcut(.cancelAction)}
            if running {ProgressView().controlSize(.small)}
            ScrollView {
                VStack(alignment:.leading,spacing:9){
                    ForEach(lines.indices,id:\.self){i in Text(verbatim:lines[i])}
                    if !history.isEmpty {
                        Divider()
                        Text(en ? "Recent setup steps":"最近安裝紀錄").bold()
                        Text(history.joined(separator:"\n")).font(.callout)
                    }
                }.frame(maxWidth:.infinity,alignment:.leading).textSelection(.enabled)
            }
            if !note.isEmpty {Text(note).textSelection(.enabled)}
            HStack {
                Button(en ? "Run again":"重新檢查"){attempt+=1}.disabled(running)
                if lines.contains("! Rosetta 2"+(en ? " · Check needed":" · 需要檢查")) {
                    Button(en ? "Rosetta in Terminal…":"在終端機安裝 Rosetta…"){
                        if let u=Bundle.main.url(forResource:"InstallRosetta",withExtension:"command"),NSWorkspace.shared.open(u){note=en ? "Run the check again after installation.":"安裝完畢後請重新檢查。"}
                        else {note="/usr/sbin/softwareupdate --install-rosetta"}
                    }
                }
                Spacer()
                if !Profile.legacy {Button(en ? "Repair & open Steam…":"修復並開啟 Steam…"){repair()}.buttonStyle(.borderedProminent).disabled(running || !canRepair)}
            }
        }.padding(22).frame(width:510,height:425).task(id:attempt){
            running=true
            let list=await Health69.scan(host,en:en)
            if !Task.isCancelled {lines=list+[(en ? "Connected controllers · ":"已連接控制器 · ")+String(GCController.controllers().count)];running=false}
        }
    }
}

struct Issue69:View {
    let en:Bool
    let game:Game?
    let record:CompatibilityRecord
    let submitted72:(String)->Void
    @Environment(\.dismiss) private var dismiss
    @State private var title=""
    @State private var kind="launch"
    @State private var detail=""
    @State private var attach=false
    @State private var diag=[String]()
    @State private var photo:Data?
    @State private var logFields=[String]()
    @State private var photoApproved=false
    @State private var processing=false
    @State private var note=""
    @State private var reviewed=false
    @State private var loading=false
    @State private var sending=false
    var payload:IssuePayload69 {
        IssuePayload69(game:IssuePayload69.clean(title),kind:kind,detail:IssuePayload69.clean(detail),diagnostics:Array(((attach ? diag:[])+logFields).prefix(24)))
    }
    var data:Data? { try? payload.bytes() }
    func pick(){
        let p=NSOpenPanel()
        p.allowedContentTypes=[.png,.jpeg]
        guard p.runModal() == .OK,let url=p.url else{return}
        guard let n=try? url.resourceValues(forKeys:[.fileSizeKey]).fileSize,n<=12_000_000,
              let src=CGImageSourceCreateWithURL(url as CFURL,nil),
              let cg=CGImageSourceCreateThumbnailAtIndex(src,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:1440] as CFDictionary) else {
            note=en ? "Use a PNG or JPEG under 12 MB.":"請選擇 12 MB 以內的 PNG 或 JPEG。";return
        }
        photo=nil;reviewed=false;photoApproved=false;processing=true;note=""
        Task {
            defer {processing=false}
            do {photo=try await Task.detached{try Privacy70.cleanPhoto(cg)}.value}
            catch {note=en ? "Cannot redact or compress the image. Try a smaller crop.":"無法遮蔽或壓縮圖片，請縮小截圖範圍。"}
        }
    }
    func pickLog(){
        let p=NSOpenPanel()
        p.allowedContentTypes=[.plainText,UTType(filenameExtension:"log") ?? .plainText]
        guard p.runModal() == .OK,let url=p.url else{return}
        reviewed=false;logFields=[]
        do {
            let fh=try FileHandle(forReadingFrom:url);defer{try? fh.close()}
            let n=try fh.seekToEnd()
            try fh.seek(toOffset:n>524288 ? n-524288:0)
            let fields=Cloud70.extract(String(decoding:try fh.read(upToCount:524288) ?? Data(),as:UTF8.self))
            if fields.isEmpty {note=en ? "No recognized diagnostics in this file.":"這份紀錄沒有可附加的診斷項目。"}
            else {logFields=fields;note=""}
        } catch {note=en ? "Cannot read log.":"無法讀取紀錄。"}
    }
    func save(_ data:Data) {
        let p=NSOpenPanel();p.canChooseDirectories=true;p.canChooseFiles=false
        guard p.runModal() == .OK,let url=p.url else{return}
        let dir=url.appendingPathComponent("Prism-Report-"+UUID().uuidString)
        do {
            try fm.createDirectory(at:dir,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
            do {
                try data.write(to:dir.appendingPathComponent("report.json"),options:.atomic)
                try photo?.write(to:dir.appendingPathComponent("screenshot.jpg"),options:.atomic)
            } catch {try? fm.removeItem(at:dir);throw error}
            NSWorkspace.shared.activateFileViewerSelecting([dir])
            note=en ? "Saved locally. Nothing sent.":"已匯出到本機，未傳送。"
        } catch {note=error.localizedDescription}
    }
    var endpoint:URL? {Cloud70.url?.appendingPathComponent("reports")}
    func send(_ data:Data,_ url:URL) async {
        guard !sending else{return}
        sending=true;defer{sending=false}
        do {
            var req=URLRequest(url:url,timeoutInterval:20)
            req.httpMethod="POST";req.setValue("application/json",forHTTPHeaderField:"Content-Type")
            guard reviewed,self.data==data,!loading,!processing else{return}
            req.httpBody=data
            if let photo {
                guard photoApproved,var j=try JSONSerialization.jsonObject(with:data) as? [String:Any] else{return}
                j["screenshot"]=photo.base64EncodedString()
                j["imageConsent"]=true
                req.httpBody=try JSONSerialization.data(withJSONObject:j)
            }
            let session=URLSession(configuration:.ephemeral,delegate:NoRedirect69(),delegateQueue:nil)
            defer{session.invalidateAndCancel()}
            let (bytes,res)=try await session.data(for:req)
            switch (res as? HTTPURLResponse)?.statusCode {
            case 400,413: note=en ? "Check the preview for private data or an oversized attachment.":"請檢查預覽中是否有私人資料或過大的附件。";return
            case 429: note=en ? "Too many submissions. Wait a minute or export locally.":"傳送太頻繁，請等一分鐘或先匯出副本。";return
            case 507: note=en ? "Test inbox full. Please export locally.":"測試回報空間已滿，請先匯出副本。";return
            default:break
            }
            guard (res as? HTTPURLResponse)?.statusCode==201,let json=try? JSONDecoder().decode([String:String].self,from:bytes),let id=json["id"],UUID(uuidString:id) != nil else{throw URLError(.badServerResponse)}
            if title==game?.name {submitted72(kind)}
            note=(en ? "Received · ":"已收到 · ")+id
            reviewed=false
        }catch{note=en ? "Delivery unconfirmed. Save a local copy.":"無法確認是否送達，請先匯出副本。"}
    }
    var body:some View {
        let labels=en ? ["Playable","Launch","Crash","Display","Input","Audio","Network","Other"]:["成功遊玩","無法啟動","崩潰","畫面","操作","音效","網路","其他"]
        VStack(alignment:.leading,spacing:12) {
            HStack{Text(en ? "Game report":"遊戲回報").font(.title2.bold());Spacer();Button(en ? "Done":"完成"){dismiss()}.keyboardShortcut(.cancelAction)}
            ScrollView { VStack(alignment:.leading,spacing:12) {
            HStack{TextField(en ? "Game":"遊戲名稱",text:$title).disabled(attach && game != nil)
                Picker("",selection:$kind){ForEach(labels.indices,id:\.self){i in Text(labels[i]).tag(IssuePayload69.kinds[i])}}.labelsHidden().frame(width:145)}
            Text(en ? "Steps and result · No personal details or passwords":"操作步驟與結果 · 請勿填入個資或密碼").font(.caption)
            TextEditor(text:$detail).frame(height:75).border(.quaternary)
            HStack{
                Toggle(en ? "Attach diagnostic summary":"附上診斷摘要",isOn:$attach).disabled(game != nil && title != game?.name)
                Spacer()
                if logFields.isEmpty {Button(en ? "Extract log…":"擷取日誌摘要…"){pickLog()}}
                else {Button(en ? "Remove log":"移除日誌摘要"){logFields=[];reviewed=false}}
                Button(en ? "Screenshot…":"附截圖…"){pick()}.disabled(processing)
                if photo != nil {Button(en ? "Remove":"移除"){photo=nil;reviewed=false}}
            }
            if loading || processing {ProgressView().controlSize(.small)}
            if let photo,let img=NSImage(data:photo){
                Image(nsImage:img).resizable().scaledToFit().frame(maxWidth:.infinity,maxHeight:170)
                Text(en ? "Detected text masked. Review for missed details.":"已遮蔽辨識到的文字，請確認沒有遺漏個資。").font(.caption)
                if endpoint != nil {Toggle(en ? "I reviewed and agree to send this image":"已檢查並同意傳送此圖",isOn:$photoApproved)}
            }
            Text(en ? "Preview":"內容預覽").bold()
            if let host=endpoint?.host { Text((en ? "Test inbox · ":"測試回報服務 · ")+host).font(.caption).foregroundStyle(.secondary).textSelection(.enabled) }
            ScrollView{Text(verbatim:data.map{String(decoding:$0,as:UTF8.self)} ?? (en ? "Enter a title (≤160) and description (≤2500).":"請填寫名稱（160 字內）及描述（2500 字內）。")).textSelection(.enabled).font(.system(.caption,design:.monospaced)).frame(maxWidth:.infinity,alignment:.leading)}.frame(minHeight:95,maxHeight:165)
            }.padding(2) }
            if !note.isEmpty {Text(note).textSelection(.enabled)}
            HStack{
                if endpoint==nil {Text(en ? "Local only · no upload":"僅供本機匯出，沒有上傳").font(.caption)}
                else if let url=endpoint {
                    Toggle(en ? "Send this preview to Prism":"同意把預覽內容傳給 Prism",isOn:$reviewed)
                        .help(url.host ?? "").accessibilityHint(Text(url.host ?? ""))
                    Button(en ? "Submit":"傳送"){if let data {Task{await send(data,url)}}}.disabled(!reviewed || data==nil || loading || sending || processing || (photo != nil && !photoApproved))
                }
                Spacer()
                Button(en ? "Export…":"匯出…"){if let data {save(data)}}.disabled(data==nil || loading || sending || processing).buttonStyle(.borderedProminent)
            }
        }.padding(22).frame(width:610,height:540).disabled(sending).interactiveDismissDisabled(sending).onAppear{title=game?.name ?? ""}
        .onChange(of:data){_,_ in reviewed=false;note=""}
        .task(id:attach){
            diag=[];reviewed=false;loading=attach
            if attach {
                let ok=(try? await Setup56.translated())==true
                let id=game?.path==nil ? game?.key69:nil
                let r=record
                let summary=await Task.detached{IssuePayload69.summary(id,record:r,rosetta:ok)}.value
                if !Task.isCancelled {diag=summary;loading=false}
            }
        }
    }
}
private final class NoRedirect69:NSObject,URLSessionTaskDelegate {
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping (URLRequest?)->Void){completionHandler(nil)}
}

extension Library {
    func shortcut69(_ game:Game) {
        let panel=NSSavePanel()
        panel.directoryURL=fm.urls(for:.desktopDirectory,in:.userDomainMask).first
        let title=game.name.components(separatedBy:CharacterSet(charactersIn:"/:").union(.controlCharacters)).joined(separator:" ")
        panel.nameFieldStringValue=String(title.prefix(50))+".webloc"
        panel.message=language=="en" ? "Opens the library entry without starting the game.":"捷徑會開啟遊戲頁面，遊戲不會自行啟動。"
        guard panel.runModal() == .OK,let url=panel.url else{return}
        do {
            guard url.pathExtension=="webloc" else{throw SetupProblem("請保留 .webloc / Keep .webloc")}
            try GameLink69.encode(game.id).write(to:url,options:.atomic)
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }catch{self.error=error.localizedDescription}
    }
    func screenshots69(_ id:String,_ host:Game) {
        guard UInt32(id) != nil else{return}
        let root=host.client.appendingPathComponent("userdata").resolvingSymlinksInPath()
        let folders=((try? fm.contentsOfDirectory(at:root,includingPropertiesForKeys:nil)) ?? []).compactMap{user->URL? in
            guard UInt64(user.lastPathComponent) != nil else{return nil}
            let dir=user.appendingPathComponent("760/remote/"+id+"/screenshots")
            guard dir.resolvingSymlinksInPath().path==dir.path,(try? dir.resourceValues(forKeys:[.isDirectoryKey]).isDirectory)==true else{return nil}
            return dir
        }
        if folders.isEmpty {error=language=="en" ? "No local Steam screenshots found.":"未找到這款遊戲的 Steam 本機截圖。"}
        else{NSWorkspace.shared.activateFileViewerSelecting(folders)}
    }
}
