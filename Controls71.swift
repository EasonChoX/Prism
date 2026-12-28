import SwiftUI

struct WindowPanel71:View {
    let en:Bool
    @Environment(\.dismiss) private var dismiss
    @State private var report=""
    @State private var sample=0
    @State private var loading=false
    var body:some View {
        VStack(alignment:.leading,spacing:14){
            HStack {
                Label(en ? "Window owners":"視窗來源",systemImage:"macwindow.on.rectangle").font(.title2.bold())
                Spacer()
                Button(en ? "Done":"完成"){dismiss()}.keyboardShortcut(.cancelAction)
            }
            Text(en ? "Repeated windows of the same size under one process, plus Prism windows. Counts alone cannot tell whether a window is blank.":"列出同一程序的多個同尺寸視窗，以及 Prism 視窗。數量無法判斷畫面是否全黑。")
            ScrollView {
                Text(report).textSelection(.enabled).font(.system(.callout,design:.monospaced)).frame(maxWidth:.infinity,alignment:.leading)
            }.padding(12).background(.quaternary,in:RoundedRectangle(cornerRadius:10))
            HStack {
                Text(en ? "Local only. No screenshots or window titles.":"僅供本機檢查，不擷取畫面或視窗標題。").font(.caption).foregroundStyle(.secondary)
                Spacer()
                if loading {ProgressView().controlSize(.small)}
                Button(en ? "Refresh":"重新檢查"){sample+=1}.disabled(loading)
            }
        }.padding(20).frame(width:570,height:372)
        .task(id:sample){
            loading=true
            let english=en
            report=await Task.detached(priority:.utility){WindowAudit71.summary(english)}.value
            loading=false
        }
    }
}

extension Library {
    var running71:Set<String> {
        var keys=observed69.union(externalRunning)
        if let key=steamEvent71 {keys.insert(key)}
        return keys
    }
    func intent71(_ game:Game,ready:Bool,download:Bool)->Action71 {
        Action71.resolve(game.key69,preparing:pending ? preparing71:nil,launching:playing ? activeID:nil,
            running:running71,stopping:stopping71,ready:ready,downloading:download)
    }
    func mainAction71(_ game:Game,ready:Bool=true,download:Bool=false,launch:@escaping ()->Void)->some View {
        let action=intent71(game,ready:ready,download:download)
        let stop=action == .stop
        let wait=action == .waiting || action == .stopping
        let busyNow=stopping || repairing || setupTask != nil || probeRunning || exporting56
        let blocked=busyNow || wait || (!stop && action != .cancel && (pending || (game.path==nil && (playing || !externalRunning.isEmpty)) || (game.path != nil && busy.contains(game.id))))
        return Button {
            switch intent71(game,ready:ready,download:download) {
            case .cancel:
                launchTask?.cancel()
                status=language=="en" ? "Launch cancelled":"已取消啟動"
            case .stop:
                stopChoice71=game
                confirmStopGame=true
            case .waiting,.stopping:break
            default:guard !blocked else{return};launch()
            }
        } label:{
            HStack(spacing:7) {
                if wait {ProgressView().controlSize(.small)}
                else {Image(systemName:action.icon)}
                Text(action.label(language=="en")).bold()
            }.padding(.horizontal,10).foregroundStyle(Color.black)
        }.buttonStyle(.borderedProminent).controlSize(.large).buttonBorderShape(.capsule)
          .tint(.white)
          .disabled(blocked)
          .accessibilityIdentifier("prism.game.action")
    }

    private var steamReady71:Bool {
        guard let host=hostGame else{return false}
        return !needsSetup56 && MetalRuntime.ready && fm.isReadableFile(atPath:host.client.appendingPathComponent("steam.exe").path)
    }
    func openSteam71() {
        guard let host=hostGame,!steamOpening71,!stopping,!repairing,setupTask==nil,!pending else{return}
        guard steamReady71 else {showHealth=true;return}
        steamOpening71=true
        sendSteam(host,steamVisible71==false ? []:["steam://open/games"])
        Task{@MainActor in
            try? await Task.sleep(nanoseconds:2_000_000_000)
            steamOpening71=false
        }
    }
    var steamButton74:some View {
        let running = steamVisible71 == true
        let blocked = playing || !running71.isEmpty
        let title = running ? (english72 ? "Quit Steam":"結束 Steam") : (english72 ? "Open Steam":"開啟 Steam")
        return Button(title){
            if running {
                guard steamVisible71 == true, !playing, running71.isEmpty else{return}
                confirmStopSteam=true
            } else if steamReady71 {openSteam71()}
            else if canRepair69 {guide72 = .setup}
            else {showHealth=true}
        }.buttonStyle(.bordered)
            .disabled(stopping || repairing || setupTask != nil || pending || probeRunning || steamOpening71)
            .disabled(running && blocked)
            .help(running && blocked ? (english72 ? "Quit the game first.":"請先結束遊戲。") : title)
            .accessibilityIdentifier("prism.steam")
    }
    var steamTools74:some View {
        Menu(language=="en" ? "Steam tools":"Steam 管理"){
            Button(Shelf72.transfers.title(english72)){browse72(.transfers)}
            if let host=hostGame,steamReady71 {
                Button(ui("重新開啟 Steam")){restartClient(host)}.disabled(playing || !externalRunning.isEmpty)
                Button(ui("強制結束 Steam 環境…"),role:.destructive){confirmForce=true}
            }
        }.disabled(stopping || repairing || setupTask != nil || pending || probeRunning || steamOpening71)
    }

    func stopSelected71(_ game:Game,force:Control71.Confirm?=nil) {
        guard !stopping,!repairing,setupTask==nil,let host=hostGame,
              games.contains(where:{$0.id==game.id}),running71.contains(game.key69) else{return}
        let key=game.key69
        let active=playing && key==activeID
        let engine=stopEngine(game.path != nil ? game:host)
        if active {stopRequested=true}
        stopping71=key;stopping=true
        status=language=="en" ? "Waiting for the game to quit…":"正在等待遊戲結束…"
        Task { @MainActor in
            defer{stopping71=nil;stopping=false}
            do {
                let result=try await Control71.run(game,host:host,wine:engine,force:force)
                switch result {
                case .exited:
                    status=language=="en" ? "Game process exited.":"遊戲程序已結束。"
                    externalRunning.remove(key)
                    if active && activeID==key {steamEvent71=nil}
                case .missing:
                    status=language=="en" ? "No unique game process was found. Quit in game or in Steam.":"找不到可確認的遊戲程序，請在遊戲內或 Steam 結束。"
                case .needsConfirmation(let challenge):
                    if running71.contains(key) {forceGame71=challenge}
                    status=language=="en" ? "Check for a save prompt in the game.":"請確認遊戲內是否正在等待儲存。"
                }
            } catch {self.error=error.localizedDescription;status=self.error}
        }
    }

    func windowLifecycle71() {
        Monitor70.shared.shutdown71()
        launchTask?.cancel()
        monitor?.cancel()
        watch58?.cancel()
    }
}

struct LoadGraph71:View {
    let history:History71
    let en:Bool
    private func series(_ name:String,_ channel:KeyPath<History71.Point,Int?>,_ color:Color)->some View {
        let samples=history.points
        return Group {
            if let range=history.range(channel),let now=samples.last?.seconds {
                HStack(spacing:12) {
                    Text(verbatim:name).font(.caption.bold()).frame(width:32,alignment:.leading)
                    Canvas {ctx,size in
                        let w=size.width,h=size.height-4
                        var path=Path(),prev:Double?
                        for p in samples {
                            guard let value=p[keyPath:channel] else{prev=nil;continue}
                            let xy=CGPoint(x:w*(1-(now-p.seconds)/60),y:2+h*(1-Double(value)/100))
                            if let t=prev,p.seconds-t<2.5 {path.addLine(to:xy)}
                            else {path.move(to:xy)}
                            ctx.fill(Path(ellipseIn:CGRect(x:xy.x-1.3,y:xy.y-1.3,width:2.6,height:2.6)),with:.color(color))
                            prev=p.seconds
                        }
                        ctx.stroke(path,with:.color(color),lineWidth:1.7)
                    }.frame(height:34).background(.quaternary.opacity(0.45),in:RoundedRectangle(cornerRadius:5)).accessibilityHidden(true)
                    Text((en ? "Avg ":"平均 ")+"\(range.mean)%   "+(en ? "Peak ":"峰值 ")+"\(range.peak)%")
                      .font(.caption.monospacedDigit()).frame(minWidth:128,alignment:.trailing)
                }
            }
        }
    }
    var body:some View {
        VStack(alignment:.leading,spacing:5){
            Text(en ? "Last 60 seconds · system load":"最近 60 秒 · 系統用量").font(.caption).foregroundStyle(.secondary)
            series("CPU",\.cpu,.blue)
            series("GPU",\.gpu,.green)
        }
    }
}
