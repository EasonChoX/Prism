import SwiftUI
import ImageIO

enum Guide72 {
    case none, welcome, setup, ready
    static func entry(existing:Bool,resume:Bool,configured:Bool)->Guide72{
        if existing {return .none}
        if resume {return .setup}
        return configured ? .none:.welcome
    }
}
enum Shelf72: String, CaseIterable, Identifiable {
    case all, installed, transfers
    var id:String {rawValue}
    func title(_ en:Bool)->String {
        switch self {
        case .all:return en ? "Library":"遊戲庫"
        case .installed:return en ? "Installed":"已安裝"
        case .transfers:return en ? "Downloads":"下載與更新"
        }
    }
    var icon:String {
        switch self {
        case .all:return "square.grid.2x2"
        case .installed:return "internaldrive"
        case .transfers:return "arrow.down.circle"
        }
    }
    func filter(_ games:[Game],states:[String:SteamInstallState]=[:])->[Game] {
        switch self {
        case .all:return games
        case .installed:return games.filter{g in g.path.map{fm.isReadableFile(atPath:$0)} ?? (states[g.key69]?.ready==true)}
        case .transfers:return games.filter{states[$0.key69]?.active==true}
        }
    }
    static func time(_ game:Game,en:Bool)->String {
        let seconds=max(0,game.playedSeconds ?? 0)
        if seconds==0 {return game.lastPlayed==nil ? "—":(en ? "< 1 min":"不到 1 分鐘")}
        if seconds<60 {return en ? "< 1 min":"不到 1 分鐘"}
        if seconds<3600 {return "\(seconds/60) "+(en ? "min":"分鐘")}
        return "\(seconds/3600)"+(en ? " hr ":" 小時 ")+"\((seconds%3600)/60)"+(en ? " min":" 分鐘")
    }
}

// Avoid decoding Steam's full-resolution covers every time the process monitor ticks.
actor Art72 {
    static let shared=Art72()
    private let cache=NSCache<NSString,CGImage>()
    private var negative=[String:Date]()
    init(){cache.totalCostLimit=48*1024*1024;cache.countLimit=150}
    static func decode(_ data:Data,side:Int)->CGImage? {
        guard !data.isEmpty,data.count<12_000_000,
              let src=CGImageSourceCreateWithData(data as CFData,nil),
              let props=CGImageSourceCopyPropertiesAtIndex(src,0,nil) as? [String:Any],
              let w=props[kCGImagePropertyPixelWidth as String] as? Int,
              let h=props[kCGImagePropertyPixelHeight as String] as? Int,
              (1...16384).contains(w),(1...16384).contains(h),w*h<60_000_000 else{return nil}
        return CGImageSourceCreateThumbnailAtIndex(src,0,[
            kCGImageSourceCreateThumbnailFromImageAlways:true,
            kCGImageSourceCreateThumbnailWithTransform:true,
            kCGImageSourceThumbnailMaxPixelSize:side] as CFDictionary)
    }
    func cover(client:URL,id:String,file:URL,side:Int,online:Bool) async ->CGImage? {
        guard let n=UInt32(id), n>0,String(n)==id else{return nil}
        let key=client.path+"#"+id+"#"+String(side)+"#"+String(online)
        if let cached=cache.object(forKey:key as NSString){return cached}
        func keep(_ image:CGImage)->CGImage {
            cache.setObject(image,forKey:key as NSString,cost:image.bytesPerRow*image.height)
            return image
        }
        let folder=client.appendingPathComponent("appcache/librarycache")
        let group=folder.appendingPathComponent(id)
        let dirs=[group]+((try? fm.contentsOfDirectory(at:group,includingPropertiesForKeys:[.isDirectoryKey],options:.skipsHiddenFiles)) ?? []).prefix(36)
        let wide=side>1000
        let names=wide ? ["library_hero.jpg","library_hero_2x.jpg"] : side<100 ? ["icon.jpg","logo.png","header.jpg","library_600x900.jpg","library_hero.jpg"]:["library_600x900.jpg","library_600x900_2x.jpg","portrait.png"]
        func read(_ url:URL)->CGImage? {
            guard let p=try? url.resourceValues(forKeys:[.isRegularFileKey,.fileSizeKey]),p.isRegularFile==true,
                  let bytes=p.fileSize,bytes<12_000_000,let d=try? Data(contentsOf:url,options:.mappedIfSafe) else{return nil}
            return Self.decode(d,side:side)
        }
        for name in names {
            if let image=read(folder.appendingPathComponent(id+"_"+name)){return keep(image)}
            for dir in dirs {if let image=read(dir.appendingPathComponent(name)){return keep(image)}}
        }
        let disk=file.deletingLastPathComponent().appendingPathComponent(id+(wide ? "-hero.jpg":"-portrait.jpg"))
        if let image=read(disk){return keep(image)}
        let retryKey=id+(wide ? ".wide":".poster")
        if online && side>=100 && negative[retryKey,default:.distantPast]<Date() {
            negative[retryKey]=Date().addingTimeInterval(300)
            for name in [wide ? "library_hero.jpg":"library_600x900.jpg","header.jpg"] {
                guard !Task.isCancelled,let url=URL(string:"https://shared.fastly.steamstatic.com/store_item_assets/steam/apps/"+id+"/"+name) else{return nil}
                do {
                    let request=URLRequest(url:url,timeoutInterval:8)
                    let (temp,response)=try await URLSession.shared.download(for:request)
                    try Task.checkCancellation()
                    guard (response as? HTTPURLResponse)?.statusCode==200,response.url?.scheme=="https",let image=read(temp) else{continue}
                    let dest=name=="header.jpg" ? file:disk
                    try? fm.createDirectory(at:dest.deletingLastPathComponent(),withIntermediateDirectories:true)
                    if let d=try? Data(contentsOf:temp,options:.mappedIfSafe){try? d.write(to:dest,options:.atomic)}
                    return keep(image)
                }catch {if Task.isCancelled {negative[retryKey]=nil;return nil}}
            }
        }
        if let image=read(file){return image}
        if let image=read(folder.appendingPathComponent(id+"_header.jpg")){return image}
        for dir in dirs {for name in ["header.jpg","library_hero.jpg"] {if let image=read(dir.appendingPathComponent(name)){return image}}}
        return nil
    }
}

struct Poster72:View {
    let game:Game
    let host:Game
    let file:URL
    let online:Bool
    var compact=false
    @State private var art:CGImage?
    var body:some View {
        let seed=game.name.utf8.reduce(17){($0*33+Int($1))%360}
        let hue=Double(seed)/360
        let radius:CGFloat=compact ? 5:11
        ZStack {
            LinearGradient(colors:[Color(hue:hue,saturation:0.53,brightness:0.65),
                                   Color(hue:(hue+0.11).truncatingRemainder(dividingBy:1),saturation:0.64,brightness:0.22)],startPoint:.topLeading,endPoint:.bottomTrailing)
            if let art {
                GeometryReader { geo in
                    let wide = !compact && art.width>art.height
                    Image(decorative:art,scale:1).resizable().scaledToFill().frame(width:geo.size.width,height:geo.size.height)
                        .blur(radius:wide ? 14:0).opacity(wide ? 0.55:1)
                    if wide {
                        VStack(spacing:10){
                            Image(decorative:art,scale:1).resizable().scaledToFit().frame(width:geo.size.width)
                            Text(verbatim:game.name).font(.headline.bold()).multilineTextAlignment(.center).lineLimit(3).foregroundStyle(.white).padding(.horizontal,10)
                        }.frame(width:geo.size.width,height:geo.size.height)
                    }
                }
            } else if compact {
                Text(initials73(game.name)).font(.caption.bold()).foregroundStyle(.white)
            } else {
                GeometryReader { geo in
                    Image(systemName:"square.stack.3d.up.fill").font(.system(size:geo.size.width*0.83)).rotationEffect(.degrees(-22)).foregroundStyle(.white.opacity(0.07)).offset(x:geo.size.width*0.15,y:10)
                }
                Text(verbatim:game.name).font(.title2.bold()).multilineTextAlignment(.center).lineLimit(4).minimumScaleFactor(0.55).padding(12).foregroundStyle(.white)
            }
        }.clipShape(RoundedRectangle(cornerRadius:radius,style:.continuous))
        .overlay(RoundedRectangle(cornerRadius:radius,style:.continuous).strokeBorder(.primary.opacity(0.075)))
        .accessibilityHidden(true)
        .task(id:game.key69+String(online)){
            art=nil
            guard game.path==nil else{return}
            let img=await Art72.shared.cover(client:host.client,id:game.key69,file:file,side:compact ? 64:540,online:online)
            if !Task.isCancelled {art=img}
        }
    }
}

private func initials73(_ title:String)->String {
    let words=title.split(whereSeparator:{$0.isWhitespace})
    let letters=words.prefix(2).compactMap{$0.first}
    return String((letters.count>1 ? String(letters):title).uppercased().prefix(2))
}

private struct HeroArt73:View {
    let game:Game
    let host:Game
    let file:URL
    let online:Bool
    let revision:Int
    @State private var art:CGImage?
    var body:some View {
        ZStack {
            LinearGradient(colors:[Color(red:0.06,green:0.09,blue:0.20),.indigo,.cyan],
                           startPoint:.bottomLeading,endPoint:.topTrailing)
            if let art {
                GeometryReader { geo in
                    Image(decorative:art,scale:1).resizable().scaledToFill()
                        .frame(width:geo.size.width,height:geo.size.height).clipped()
                }
            } else {
                GeometryReader { geo in
                    Image(systemName:"gyroscope").font(.system(size:min(200,geo.size.height*0.68),weight:.thin))
                        .foregroundStyle(.white.opacity(0.24)).padding(24)
                        .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.trailing)
                }
            }
            LinearGradient(colors:[.clear,.black.opacity(0.65)],startPoint:.top,endPoint:.bottom)
        }.accessibilityHidden(true).task(id:game.key69+String(online)+"-"+String(revision)){
            guard game.path==nil else{return}
            let image=await Art72.shared.cover(client:host.client,id:game.key69,file:file,side:1920,online:online)
            if !Task.isCancelled {art=image}
        }
    }
}

struct GameStatus73 {
    let value:String
    let icon:String
    let tint:Color
    let source:String

    static func compatibility(_ g:Game,verified:GraphicsBackend?,en:Bool)->Self {
        if let check=g.lastCheck72 {
            let ok=check.result=="success"
            let prior=check.build != 74
            let prefix=prior ? "B"+String(check.build)+" · ":""
            let origin=(en ? "My test · ":"我的測試 · ")+"B"+String(check.build)+" · "+check.date.formatted()
            return Self(value:prefix+check.text(en),icon:ok ? "checkmark.circle":"exclamationmark.triangle",
                        tint:prior ? .secondary:(ok ? .green:.orange),source:origin)
        }
        if g.path==nil,let verified {
            return Self(value:en ? "Previously confirmed":"曾在本機確認",icon:"checkmark.circle",
                        tint:.secondary,source:verified.title)
        }
        if g.path==nil,let note=Shelf69.note(g.key69,en:en) {
            return Self(value:note,icon:"person.2",tint:.secondary,
                        source:en ? "Previous player report":"歷史玩家回報")
        }
        return Self(value:en ? "Untested":"尚未測試",icon:"questionmark.circle",tint:.secondary,
                    source:en ? "Record a test from the game menu":"可在遊戲右鍵選單記錄測試結果")
    }
}

extension Library {
    var english72:Bool {language=="en"}
    func focusSearch72(){
        columns = .all
        DispatchQueue.main.async {focus72=true}
    }
    func closeSearch74(){
        focus72=false
        query=""
    }
    func browse72(_ target:Shelf72){
        selection=nil;query="";focus72=false;scope72=target
    }
    @ViewBuilder func actions72(_ g:Game)->some View {
        let en=english72
        Button(en ? "Game details…":"詳細資訊…"){detailItem73=g}
        Button(en ? "Performance…":"效能控制中心…"){chooseResult(g);center70=true}
        if g.path==nil {Button(ui("遊戲設定")){chooseResult(g);settings=true}}
        Divider()
        Button(en ? "Create shortcut…":"建立捷徑…"){shortcut69(g)}
        if let host=hostGame,g.path==nil {
            Button(en ? "Reveal Steam screenshots":"在 Finder 顯示 Steam 截圖"){screenshots69(g.key69,host)}
            Button(en ? "Manage screenshots…":"管理截圖…"){media70=g}
            if !Profile.legacy && Space70.active==nil {
                Button(en ? "Dedicated environment…":"獨立遊戲環境…"){switchSpace70(g)}.disabled(!canRepair69)
            }
        } else if let path=g.path {
            Button(en ? "Show in Finder":"在 Finder 顯示"){NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath:path)])}
            if Media70.folder(URL(fileURLWithPath:path)) != nil {Button(en ? "Manage mods…":"管理模組…"){media70=g}.disabled(locked70(g))}
        }
        Menu(en ? "My test result":"我的測試結果"){
            ForEach(["success","launch","crash","display","input","audio","network","other"],id:\.self){kind in
                if let item=PlayCheck72(kind) {
                    Button{setCheck72(g,kind)}label:{
                        if g.lastCheck72?.result==kind {Label(item.text(en),systemImage:"checkmark")}
                        else {Text(item.text(en))}
                    }
                }
            }
            Divider()
            Text(en ? "Saved on this Mac only":"僅記錄於這台 Mac")
            if g.lastCheck72 != nil {Button(en ? "Clear result":"清除結果"){setCheck72(g,nil)}}
        }
        Button{favorite74(g)}label:{
            Label(g.favorite==true ? (en ? "Remove from favorites":"取消收藏"):(en ? "Add to favorites":"加入收藏"),
                  systemImage:g.favorite==true ? "star.slash":"star")
        }
        Divider()
        Button(en ? "Remove from library":"從遊戲庫移除",role:.destructive){removeFromList59(g)}.disabled(locked70(g))
    }
    @ViewBuilder func marker72(_ g:Game)->some View {
        if running71.contains(g.key69){Image(systemName:"play.circle.fill").foregroundStyle(.green).help(ui("遊戲執行中"))}
        else if let install=installStates[g.key69],install.active {
            if let progress=install.progress {ProgressView(value:progress).frame(width:34).help(ui(install.label))}
            else {Image(systemName:"arrow.down.circle").foregroundStyle(.secondary).help(ui(install.label))}
        }
    }
    var searchField72:some View {
        HStack(spacing:7){
            Image(systemName:"magnifyingglass")
                .foregroundStyle(focus72 ? Color.accentColor : Color.secondary)
                .accessibilityHidden(true)
            TextField(english72 ? "Search games":"搜尋遊戲",text:$query)
                .textFieldStyle(.plain).focused($focus72)
                .accessibilityIdentifier("prism.search.input")
                .onSubmit {
                    let matches=shelf69
                    if searching,matches.count==1,let game=matches.first {chooseResult(game)}
                }
                .onExitCommand{closeSearch74()}
            if !query.isEmpty {
                Button{query="";focus72=true} label:{Image(systemName:"xmark.circle.fill")}
                    .buttonStyle(.plain).foregroundStyle(.secondary).help(ui("清除搜尋"))
            }
        }
        .frame(maxWidth:.infinity,minHeight:32,alignment:.leading)
        .padding(.horizontal,15).padding(.top,8).padding(.bottom,2)
        .contentShape(Rectangle())
        .onTapGesture{focus72=true}
    }
    var sidebar72:some View {
        let matches=shelf69
        let visibleSelection=matches.first(where:{$0.id==selection})?.id
        return List(selection:Binding<UUID?>(get:{visibleSelection},set:{key in
            if let key,let game=matches.first(where:{$0.id==key}) {chooseResult(game)}
        })){
            Section(ui("遊戲庫")){
                if searching && matches.isEmpty {
                    Text(english72 ? "No games found":"找不到遊戲")
                        .foregroundStyle(.secondary).font(.callout)
                }
                ForEach(matches){g in
                    HStack {
                        Label(g.name,systemImage:"gamecontroller").lineLimit(2)
                        Spacer(minLength:0)
                        if g.favorite==true {Image(systemName:"star.fill").font(.caption).foregroundStyle(.yellow)}
                        marker72(g)
                    }.tag(g.id).contentShape(Rectangle()).help(g.name).contextMenu{actions72(g)}
                }
            }
        }.listStyle(.sidebar).navigationSplitViewColumnWidth(min:185,ideal:225,max:350)
        .safeAreaInset(edge:.top,spacing:0){
            searchField72
        }
    }

    @ViewBuilder func canvas72(_ host:Game)->some View {
        if libraryLocked56 {
            ContentUnavailableView(ui("遊戲庫無法讀取，已保留原始資料。"),systemImage:"externaldrive.badge.exclamationmark")
        } else if setupTask != nil || needsSetup56 {
            ScrollView{welcome(host).frame(maxWidth:.infinity)}
        } else if let game=games.first(where:{$0.id==selection}) {
            if Profile.legacy && !MetalRuntime.ready && game.path==nil {Text(ui("找不到舊版 Steam 引擎。請保留原本的 Sake 執行環境。"))}
            else {detail72(game,host).id(game.id)}
        } else {overview72(host)}
    }
    func subline72(_ g:Game)->String {
        if running71.contains(g.key69) {return ui("遊戲執行中")}
        if let path=g.path {return fm.isReadableFile(atPath:path) ? (english72 ? "On this Mac":"本機遊戲"):(english72 ? "File unavailable":"讀不到檔案")}
        guard let state=installStates[g.key69] else{return "Steam"}
        return ui(state.label)+(state.progress.map{" · \(Int($0*100))%"} ?? "")
    }
    @ViewBuilder func overview72(_ host:Game)->some View {
        let en=english72
        let items=scope72.filter(unfiltered74,states:installStates)
        let setup = !MetalRuntime.ready || !fm.isReadableFile(atPath:host.client.appendingPathComponent("steam.exe").path)
        VStack(alignment:.leading,spacing:0){
            HStack(alignment:.center,spacing:12) {
                Text(scope72.title(en)).font(.largeTitle.weight(.bold))
                Text(String(items.count)).font(.title3).foregroundStyle(.secondary).monospacedDigit()
                Spacer()
                Picker(en ? "View":"檢視",selection:$grid72){
                    Image(systemName:"square.grid.2x2").help(en ? "Covers":"封面").tag(true)
                    Image(systemName:"list.bullet").help(en ? "List":"清單").tag(false)
                }.labelsHidden().pickerStyle(.segmented).frame(width:78)
                if scope72 == .transfers && !setup {
                    Button(en ? "Steam downloads":"管理下載"){sendSteam(host,["steam://open/downloads"])}.disabled(steamOpening71 || repairing)
                }
            }.padding(.horizontal,26).padding(.vertical,20)
            if setup {
                HStack{
                    Label(en ? "Finish setting up Steam":"完成 Steam 環境設定",systemImage:"arrow.down.circle")
                    Spacer()
                    Button(en ? "Set up…":"立即設定…"){guide72 = .setup}.disabled(!canRepair69)
                }.padding(12).background(.quaternary,in:RoundedRectangle(cornerRadius:10)).padding(.horizontal,26).padding(.bottom,12)
            }
            if !status.isEmpty {Text(ui(status)).font(.callout).foregroundStyle(.secondary).padding(.horizontal,26).padding(.bottom,8)}
            if items.isEmpty {
                VStack(spacing:12){
                    Image(systemName:scope72 == .all ? "gamecontroller":scope72.icon).font(.system(size:54,weight:.light)).foregroundStyle(.secondary)
                    if scope72 == .all {
                        Text(en ? "Add your first game":"加入你的第一款遊戲").font(.title2.bold())
                        Text(en ? "Use + in the toolbar to search Steam, or drag a Windows app here.":"按上方的「＋」搜尋 Steam 遊戲，或把 Windows 執行檔拖到這裡。")
                            .foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button(en ? "Import installed games…":"匯入已安裝的遊戲…"){scan(host);manage70=true}.buttonStyle(.link)
                        if !setup {steamButton74}
                    } else if scope72 == .installed || scope72 == .transfers {
                        Text(scope72 == .installed ? (en ? "No installed games found":"未偵測到已安裝的遊戲"):(en ? "No active downloads or updates":"目前沒有下載或更新")).font(.title3.weight(.semibold))
                        Button(en ? "Scan Steam library":"重新掃描 Steam 遊戲庫"){scan(host)}
                        Button(Shelf72.all.title(en)){browse72(.all)}
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity).padding(.bottom,40)
            } else {
                ScrollView {
                    LazyVGrid(columns:grid72 ? [GridItem(.adaptive(minimum:140,maximum:220),spacing:19,alignment:.top)]:[GridItem(.flexible())],alignment:.leading,spacing:grid72 ? 23:0) {
                        ForEach(items){g in
                            Button{chooseResult(g)}label:{
                                if grid72 {
                                    VStack(alignment:.leading,spacing:7){
                                        Poster72(game:g,host:host,file:artwork(g.key69),online:fetch).aspectRatio(2/3,contentMode:.fit)
                                            .shadow(color:.black.opacity(0.12),radius:4,y:2)
                                        HStack{Text(verbatim:g.name).font(.headline).lineLimit(1);Spacer(minLength:0);marker72(g)}
                                        Text(subline72(g)).lineLimit(1).font(.caption).foregroundStyle(.secondary)
                                    }.contentShape(Rectangle())
                                } else {
                                    VStack(spacing:0) {
                                        HStack(spacing:12){
                                            Poster72(game:g,host:host,file:artwork(g.key69),online:fetch).frame(width:40,height:54)
                                            metadata69(g)
                                            Spacer()
                                            marker72(g)
                                            Text(subline72(g)).font(.callout).foregroundStyle(.secondary)
                                            Image(systemName:"chevron.right").font(.caption).foregroundStyle(.tertiary)
                                        }.padding(.vertical,9).contentShape(Rectangle())
                                        Divider()
                                    }
                                }
                            }.buttonStyle(.plain).contextMenu{actions72(g)}
                        }
                    }.padding(.horizontal,26).padding(.bottom,24)
                }.id(scope72)
            }
        }
    }

    func gameButton72(_ g:Game,_ host:Game,_ state:SteamInstallState)->some View {
        let id=g.key69
        return mainAction71(g,ready:g.path != nil || state.ready,download:g.path == nil && state.active){
            if let path=g.path {
                guard fm.isReadableFile(atPath:path) else{
                    error=english72 ? "File unavailable. Reconnect the drive or check the game folder.":"讀不到遊戲檔案，請重新接上外接磁碟或確認遊戲資料夾。"
                    return
                }
                run(g,[path],alternate:Profile.legacy ? BackroomsRuntime.voiceWine:BackroomsRuntime.wine)
            } else if state.active {sendSteam(host,["steam://open/downloads"])}
            else if id=="1943950" {start(host)}
            else if state.ready && id != "1067310" {launchGeneric(host,id)}
            else {sendSteam(host,StoreLink.args(id,state.ready))}
        }
    }
    func banner73(_ g:Game,_ host:Game,_ state:SteamInstallState,_ compact:Bool)->some View {
        let ready=MetalRuntime.ready && (g.path != nil || fm.isReadableFile(atPath:host.client.appendingPathComponent("steam.exe").path))
        return HeroArt73(game:g,host:host,file:artwork(g.key69),online:fetch,revision:revision)
            .overlay(alignment:.bottomLeading){
                VStack(alignment:.leading,spacing:compact ? 9:13){
                    Text(verbatim:g.path==nil ? "STEAM   /   WINDOWS":(g.origin74.map{$0.uppercased()+"   /   WINDOWS"} ?? "WINDOWS"))
                        .tracking(2.3).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.90))
                    Text(verbatim:g.name).font(.system(size:compact ? 32:38,weight:.bold))
                        .foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.58).shadow(color:.black.opacity(0.5),radius:5,y:1)
                    if ready || running71.contains(g.key69) {
                        gameButton72(g,host,state)
                    } else {
                        Button(english72 ? "Set up Prism":"設定 Prism"){guide72 = .setup}
                            .buttonStyle(.borderedProminent).controlSize(.large).tint(.blue).disabled(!canRepair69)
                    }
                }.padding(compact ? 22:28)
            }.clipShape(RoundedRectangle(cornerRadius:22))
    }
    func detail72(_ g:Game,_ host:Game)->some View {
        let state=installState(host,g.key69)
        let installed=g.path.map{fm.isReadableFile(atPath:$0)} ?? state.ready
        let note=detailNote74(g,installed:installed)
        return GeometryReader{geo in
            let compact=geo.size.width<560 || geo.size.height<445
            VStack(alignment:.leading,spacing:compact ? 13:20){
                banner73(g,host,state,compact).frame(maxWidth:.infinity,maxHeight:.infinity)
                if g.path==nil,state.active,let progress=state.progress {
                    ProgressView(value:progress).progressViewStyle(.linear)
                }
                HStack {
                    Label(subline72(g),systemImage:installed ? "checkmark.circle.fill":"arrow.down.circle")
                        .lineLimit(2)
                    Spacer()
                    steamButton74
                }
                Text(verbatim:note).foregroundStyle(.secondary).lineLimit(2).help(note)
            }.padding(compact ? 16:22).frame(width:geo.size.width,height:geo.size.height)
        }
    }
    func detailNote74(_ g:Game,installed:Bool)->String {
        if !status.isEmpty {return ui(status)}
        if g.path != nil {return ui("只執行可信任的程式。Wine 無法隔離惡意程式。")}
        if running71.contains(g.key69) {return english72 ? "Save your progress before quitting.":"結束遊戲前請先儲存進度。"}
        if !installed {return english72 ? "Manage installation and downloads in Steam.":"可在 Steam 管理安裝與下載。"}
        if let result=g.lastCheck72 {
            let prefix=result.build==74 ? "":"B"+String(result.build)+" · "
            return prefix+result.text(english72)+" · "+Shelf72.time(g,en:english72)
        }
        return ui("已準備好，按開始遊戲即可啟動。")
    }
    func details73(_ g:Game,_ host:Game)->some View {
        let id=g.key69,en=english72
        let check=GameStatus73.compatibility(g,verified:record(id).verified,en:en)
        return VStack(alignment:.leading,spacing:12){
            HStack{
                Text(verbatim:g.name).font(.title2.bold()).lineLimit(2)
                Spacer()
                Button(en ? "Done":"完成"){detailItem73=nil}.keyboardShortcut(.cancelAction)
            }
            Form {
                LabeledContent(en ? "Time played":"遊玩時間",value:Shelf72.time(g,en:en))
                LabeledContent(en ? "Test result":"測試結果",value:check.value)
                LabeledContent(en ? "Source":"資料來源",value:check.source)
                if let date=g.lastPlayed {LabeledContent(en ? "Last played":"最近遊玩",value:date.formatted())}
                if !status.isEmpty {Text(ui(status)).textSelection(.enabled)}
                if let path=g.path {Text(verbatim:path).textSelection(.enabled)}
                else {
                    LabeledContent("Steam App ID",value:id).textSelection(.enabled)
                    if id=="791470" {
                        Text(en ? "Check both players’ controls before starting level one.":"進入第一關前，請先確認兩位玩家的方向鍵設定。")
                    }
                    if let observed=record(id).observed {LabeledContent(en ? "Graphics evidence":"繪圖紀錄",value:observed)}
                    if let folder=GameMetadata.install(host.client,id) {
                        if let drive=try? folder.resourceValues(forKeys:[.volumeNameKey]).volumeName {
                            LabeledContent(en ? "Drive":"所在磁碟",value:drive)
                        }
                        Button(en ? "Open game folder":"開啟遊戲資料夾"){NSWorkspace.shared.open(folder)}
                    } else {
                        Text(ui("若未出現安裝視窗，請打開 Steam 商店頁面，選擇「開始遊戲」或 Play Game。"))
                    }
                }
            }.formStyle(.grouped)
        }.padding(20).frame(width:480,height:385)
    }

    @ViewBuilder private var setupProgress74:some View {
        let en = english72
        let phase = phase73
        let stepText:String = phase.stepText74(en)
        Text(phase.title(en)).font(.title.bold())
        HStack(spacing:6){
            ForEach(SetupPhase73.allCases,id:\.rawValue){step in
                let color:Color = step.rawValue <= phase.rawValue ? .accentColor : .secondary.opacity(0.20)
                Capsule().fill(color).frame(height:5)
            }
        }.accessibilityHidden(true)
        HStack(spacing:10){
            ProgressView().controlSize(.small)
            Text(verbatim:stepText).font(.callout.monospacedDigit()).foregroundStyle(.secondary)
        }
        Text(ui(status)).multilineTextAlignment(.center).textSelection(.enabled)
        if shouldOfferRosettaTerminal74 {
            Button(en ? "Open Terminal":"開啟終端機"){openRosetta73()}.buttonStyle(.link)
        }
        if installingSteam {
            Text(en ? "Wait for Steam setup to finish before closing Prism.":"Steam 正在安裝，請等安裝完成再關閉 Prism。")
                .font(.callout).foregroundStyle(.secondary)
        }
    }
    func readiness72(_ host:Game)->some View {
        let en=english72
        return VStack(spacing:14){
            if setupTask != nil {
                setupProgress74
            } else if scanBusy72 || snapshot73==nil {
                ProgressView(en ? "Checking this Mac…":"正在檢查這台 Mac…")
            } else if let snapshot=snapshot73 {
                Text(snapshot.ready ? (en ? "Ready to play":"遊戲環境已就緒"):(en ? "Prepare your Mac":"準備遊戲環境"))
                    .font(.title.bold())
                if !snapshot.platform {
                    Text(en ? "Requires Apple silicon and macOS 14 or later.":"需要 Apple Silicon 與 macOS 14 或更新版本。")
                } else if !snapshot.ready {
                    Text(en ? "Prism will ask before installing missing components.":"Prism 會先徵求同意，再安裝缺少或需要修復的元件。")
                        .foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                VStack(alignment:.leading,spacing:10){
                    ForEach(snapshot.components){row in
                        HStack{
                            Image(systemName:row.ready ? "checkmark.circle.fill":"arrow.down.circle")
                                .foregroundStyle(row.ready ? Color.green:Color.secondary)
                            Text(verbatim:row.name)
                            Spacer()
                            Text(row.ready ? (en ? "Ready":"已就緒"):(en ? "Check needed":"待處理")).foregroundStyle(.secondary)
                        }
                    }
                    DisclosureGroup(en ? "Details and download sources":"詳細資料與下載來源",isExpanded:$showHealthRows72){
                        VStack(alignment:.leading,spacing:6){
                            Text(Health69.chip+" · "+ProcessInfo.processInfo.operatingSystemVersionString)
                            if let free=snapshot.free {Text((en ? "Available space · ":"可用空間 · ")+free)}
                            Text("Apple · Rosetta 2\nGcenx · Wine 11.18\n3Shain · DXMT 0.81\nValve · Steam")
                        }.font(.caption).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading)
                    }
                }.padding(16).background(.quaternary,in:RoundedRectangle(cornerRadius:14))
            }
        }.frame(maxWidth:420).task(id:String(scanAttempt73)+"-"+String(setupTask != nil)) {
            guard setupTask==nil else {snapshot73=nil;scanBusy72=false;return}
            scanBusy72=true
            let snapshot=await Health69.inspect73(host)
            if !Task.isCancelled {snapshot73=snapshot;scanBusy72=false}
        }
    }
    func done72(){
        finished72=true;guide72 = .none;query="";scope72 = .all
        if selection==nil {selection=initialGame73()}
    }
    func onboarding72(_ host:Game)->some View {
        let en=english72
        return VStack(spacing:0) {
            HStack{
                if guide72 == .setup && setupTask==nil {Button{guide72 = .welcome}label:{Label(en ? "Back":"返回",systemImage:"chevron.left")}.buttonStyle(.plain)}
                Spacer()
                languagePicker.labelsHidden().fixedSize()
            }.padding(.horizontal,20).padding(.top,14)
            GeometryReader {geo in
                ScrollView {
                    VStack(spacing:17){
                        switch guide72 {
                        case .welcome:
                            if let image=Bundle.main.url(forResource:"Prism",withExtension:"icns").flatMap({NSImage(contentsOf:$0)}) {
                                Image(nsImage:image).resizable().frame(width:112,height:112)
                            } else {
                                Image(systemName:"gamecontroller.fill").font(.system(size:66)).foregroundStyle(.tint).frame(width:112,height:112)
                            }
                            Text(ui("歡迎使用 Prism")).font(.system(size:32,weight:.bold))
                            Text(en ? "Play Windows games on your Mac.":"在 Mac 上暢玩 Windows 遊戲。").font(.title3).foregroundStyle(.secondary)
                            Button(en ? "Get Started":"開始使用"){guide72 = .setup}
                                .buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction).padding(.top,14)
                            Text("The CGI Lab").font(.caption).foregroundStyle(.tertiary)
                        case .setup:
                            welcome(host)
                        case .ready:
                            Image(systemName:"checkmark.circle.fill").font(.system(size:62)).foregroundStyle(.green)
                            Text(en ? "Ready to play":"遊戲環境已就緒").font(.largeTitle.bold())
                            Text(en ? "Sign in to Steam to install games. Installed titles appear automatically.":"登入 Steam 安裝遊戲，安裝完成後會自動加入遊戲庫。").foregroundStyle(.secondary)
                            if steamVisible71 == true {
                                Button(en ? "Go to Library":"前往遊戲庫"){done72()}.buttonStyle(.borderedProminent).controlSize(.large)
                            } else {
                                Button(en ? "Open Steam":"開啟 Steam"){done72();openSteam71()}.buttonStyle(.borderedProminent).controlSize(.large)
                            }
                            Button(en ? "Go to Library":"進入遊戲庫"){done72()}.buttonStyle(.link)
                        case .none:EmptyView()
                        }
                    }.padding(14).frame(maxWidth:.infinity).frame(minHeight:geo.size.height)
                }
            }
            if (guide72 == .welcome || guide72 == .setup) && setupTask==nil {
                Button(en ? "Go to library and set up later":"先進入遊戲庫，稍後設定"){needsSetup56=false;status="";done72()}.buttonStyle(.link).padding(.bottom,16)
            }
        }.frame(maxWidth:.infinity,maxHeight:.infinity).navigationTitle("Prism")
    }
}
