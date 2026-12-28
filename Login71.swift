import SwiftUI
import Security
import Foundation

// The only source of an account endpoint in a distributed build is its signed Info.plist.
// Reports, Steam and the game library are deliberately independent of this session.
struct LoginAPI71 {
    let base:URL
    let client:URLSession
    init(base:URL,configuration:URLSessionConfiguration = .ephemeral){
        self.base=base
        configuration.urlCache=nil
        configuration.httpCookieStorage=nil
        configuration.httpShouldSetCookies=false
        configuration.urlCredentialStorage=nil
        configuration.timeoutIntervalForRequest=15
        configuration.timeoutIntervalForResource=22
        client=URLSession(configuration:configuration,delegate:NoFollow71(),delegateQueue:nil)
    }
    static func approved(_ string:String)->URL? {
        guard let u=URLComponents(string:string),u.scheme=="https",let host=u.host,!host.isEmpty,
              u.port==nil,u.user==nil,u.password==nil,u.query==nil,u.fragment==nil,["","/"].contains(u.path),
              !string.contains("\\"),string.rangeOfCharacter(from:.whitespacesAndNewlines)==nil else{return nil}
        return u.url
    }
    static var configured:LoginAPI71? {
        guard let s=Bundle.main.object(forInfoDictionaryKey:"PrismLoginURL") as? String,let u=approved(s) else{return nil}
        return LoginAPI71(base:u)
    }
    static func address(_ input:String)->String? {
        let s=input.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        guard s.utf8.count<=254,(s.split(separator:"@").first?.count ?? 65)<=64,
              s.range(of:#"^[a-z0-9_+-]+(?:\.[a-z0-9_+-]+)*@[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)+$"#,options:.regularExpression) != nil else{return nil}
        return s
    }
    struct Status74:Decodable {let mode:String}
    func serviceMode74() async throws ->String {
        let reply:Status74=try await api("status",method:"GET")
        guard ["public","invite"].contains(reply.mode) else{throw Failure(code:503)}
        return reply.mode
    }
    struct Challenge:Decodable {let challenge:String;let expires:Int64}
    struct Login:Decodable {let token:String;let expires:Int64;let uid:UUID;let created:Bool}
    struct Active:Decodable {let expires:Int64;let uid:UUID}
    struct End:Decodable {let ok:Bool}
    struct Failure:Error {let code:Int}
    static func milliseconds()->Int64 {Int64(Date().timeIntervalSince1970*1000)}
    func api<T:Decodable>(_ route:String,method:String,fields:[String:String]?=nil,token:String?=nil) async throws ->T {
        var request=URLRequest(url:base.appendingPathComponent("auth").appendingPathComponent(route))
        request.httpMethod=method
        request.setValue("no-store",forHTTPHeaderField:"Cache-Control")
        if let token {request.setValue("Bearer "+token,forHTTPHeaderField:"Authorization")}
        if let fields {
            request.setValue("application/json",forHTTPHeaderField:"Content-Type")
            request.httpBody=try JSONEncoder().encode(fields)
        }
        let (data,response)=try await client.data(for:request)
        guard let http=response as? HTTPURLResponse,http.url==request.url,data.count<8192 else{throw Failure(code:0)}
        guard http.statusCode==(method=="POST" ? 201:200),http.mimeType=="application/json" else{throw Failure(code:http.statusCode)}
        return try JSONDecoder().decode(T.self,from:data)
    }
    func begin(_ email:String,en:Bool) async throws ->Challenge {
        guard let email=Self.address(email) else{throw Failure(code:400)}
        let c:Challenge=try await api("request",method:"POST",fields:["email":email,"language":en ? "en":"zh-Hant"])
        guard c.challenge.range(of:"^[0-9a-f]{32}$",options:.regularExpression) != nil,c.expires>Self.milliseconds() else{throw Failure(code:0)}
        return c
    }
    func verify(_ c:Challenge,code:String) async throws ->Login {
        guard code.range(of:"^[0-9]{8}$",options:.regularExpression) != nil,c.expires>Self.milliseconds() else{throw Failure(code:401)}
        let v:Login=try await api("verify",method:"POST",fields:["code":code,"challenge":c.challenge])
        guard v.token.range(of:"^[a-f0-9]{64}$",options:.regularExpression) != nil,v.expires>Self.milliseconds() else{throw Failure(code:0)}
        return v
    }
    func check(_ token:String) async throws ->Active {try await api("session",method:"GET",token:token)}
    func end(_ token:String) async throws {
        let result:End=try await api("session",method:"DELETE",token:token)
        if !result.ok {throw Failure(code:0)}
    }
}
private final class NoFollow71:NSObject,URLSessionTaskDelegate {
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping (URLRequest?)->Void){completionHandler(nil)}
}

struct SessionKey71 {
    struct Item:Codable {let email:String;let uid:UUID;let token:String;let expires:Int64}
    let host:String
    private var key:[String:Any] {
        [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"space.thecgilab.Prism.auth."+host,kSecAttrAccount as String:"active",kSecAttrSynchronizable as String:false]
    }
    func read()throws->Item? {
        var q=key
        q[kSecReturnData as String]=true;q[kSecMatchLimit as String]=kSecMatchLimitOne
        var result:CFTypeRef?
        let rc=SecItemCopyMatching(q as CFDictionary,&result)
        if rc==errSecItemNotFound {return nil}
        guard rc==errSecSuccess,let bytes=result as? Data else{throw LoginAPI71.Failure(code:-1)}
        let item=try JSONDecoder().decode(Item.self,from:bytes)
        guard item.token.range(of:"^[a-f0-9]{64}$",options:.regularExpression) != nil,LoginAPI71.address(item.email) != nil else{throw LoginAPI71.Failure(code:-1)}
        return item
    }
    func save(_ item:Item)throws {
        let value=[kSecValueData as String:try JSONEncoder().encode(item)]
        var rc=SecItemAdd(key.merging(value){_,v in v} as CFDictionary,nil)
        if rc==errSecDuplicateItem {rc=SecItemUpdate(key as CFDictionary,value as CFDictionary)}
        if rc != errSecSuccess {throw LoginAPI71.Failure(code:-1)}
    }
    func erase()throws {
        let rc=SecItemDelete(key as CFDictionary)
        if rc != errSecSuccess && rc != errSecItemNotFound {throw LoginAPI71.Failure(code:-1)}
    }
}

@MainActor final class LoginModel71:ObservableObject {
    let api:LoginAPI71?
    @Published private(set) var user:SessionKey71.Item?
    @Published private(set) var pending:LoginAPI71.Challenge?
    @Published private(set) var service74:String?
    @Published var email=""
    @Published var code=""
    @Published var remember=false
    @Published private(set) var busy=false
    @Published private(set) var status=0
    @Published private(set) var retryAfter=Date.distantPast
    @Published private(set) var others72:Int?
    private var cached=false
    private var vault:SessionKey71? {api?.base.host.map{SessionKey71(host:$0)}}
    init(api:LoginAPI71?=LoginAPI71.configured){self.api=api}
    func open74() async {
        guard !busy,let api else{return}
        busy=true
        do {
            service74=try await api.serviceMode74()
            if pending==nil {status=0}
        } catch {
            service74=nil
            status=(error as? LoginAPI71.Failure)?.code==429 ? 429:503
        }
        busy=false
        if service74 != nil {await restore()}
    }
    func restore() async {
        guard let api,!busy,pending==nil else{return}
        busy=true;defer{busy=false}
        do {
            guard let item=try user ?? vault?.read() else{return}
            if user==nil {cached=true}
            if item.expires<=LoginAPI71.milliseconds(){try clear();status=410;return}
            let active=try await api.check(item.token)
            guard active.uid==item.uid,active.expires>LoginAPI71.milliseconds() else{try clear();status=410;return}
            user=item;status=0
        } catch let e as LoginAPI71.Failure where e.code==401 {
            do {try clear();status=410} catch {status = -1}
        } catch {status=(error as? LoginAPI71.Failure)?.code ?? -2}
    }
    func begin(en:Bool) async {
        guard !busy,let api,retryAfter<=Date(),user==nil else{return}
        guard let valid=LoginAPI71.address(email) else{status=400;return}
        busy=true;status=0;code="";email=valid
        defer{busy=false}
        do {
            pending=try await api.begin(valid,en:en)
            retryAfter=Date().addingTimeInterval(60);status=201
        } catch {
            status=(error as? LoginAPI71.Failure)?.code ?? -2
            if status==429 {retryAfter=Date().addingTimeInterval(60)}
        }
    }
    func verify() async {
        guard !busy,let api,let c=pending,user==nil else{return}
        busy=true;status=0
        defer{busy=false;code=""}
        do {
            let v=try await api.verify(c,code:code)
            let item=SessionKey71.Item(email:email,uid:v.uid,token:v.token,expires:v.expires)
            user=item;pending=nil;retryAfter = .distantPast;status=v.created ? 202:203
            if remember {
                do {try vault?.save(item);cached=true} catch {status = -3}
            }
        } catch {status=(error as? LoginAPI71.Failure)?.code ?? -2}
    }
    func reset(){guard !busy else{return};pending=nil;code="";email="";status=0;remember=false}
    private func clear()throws {
        others72=nil;user=nil;pending=nil;email="";code="";retryAfter = .distantPast;remember=false
        if cached {try vault?.erase();cached=false}
    }
    enum Operation72 {case count, revokeOthers, remove}
    func manage72(_ action:Operation72) async {
        guard !busy,let api,let active=user else{return}
        busy=true;defer{busy=false}
        struct Count:Decodable{let others:Int}
        struct Done:Decodable{let ok:Bool}
        do {
            if action == .remove {
                let reply:Done=try await api.api("account",method:"DELETE",fields:["confirmation":"delete-account"],token:active.token)
                guard reply.ok else{status = -2;return}
                do{try clear();status=206}catch{status = -1}
            } else {
                let reply:Count=try await api.api("sessions",method:action == .count ? "GET":"DELETE",token:active.token)
                guard reply.others>=0 else{status = -2;return}
                others72=reply.others;status=action == .count ? 0:205
            }
        } catch let error as LoginAPI71.Failure where error.code==401{
            do {try clear();status=410}catch{status = -1}
        } catch let error as LoginAPI71.Failure where error.code==403{status=412}
        catch{status=(error as? LoginAPI71.Failure)?.code ?? -2}
    }
    func logout() async {
        guard !busy,let api else{return}
        busy=true;defer{busy=false}
        let old=user
        do {
            try clear()
            status=204
            if let old {
                do {try await api.end(old.token)}catch{status = -4}
            }
        } catch {status = -1}
    }
}

struct AccountPanel71:View {
    let en:Bool
    @ObservedObject var model:LoginModel71
    @State private var confirm72=false
    var note:String {
        switch model.status {
        case 0:return ""
        case 201:return en ? "Check your inbox. The latest code is valid for 10 minutes.":"請查看信箱。最新驗證碼 10 分鐘內有效。"
        case 202:return en ? "Prism account created.":"已建立 Prism 帳號。"
        case 203:return en ? "Signed in.":"已登入原有帳號。"
        case 205:return en ? "Other sessions signed out.":"已登出其他連線。"
        case 206:return en ? "Account removed. Your games are still on this Mac.":"已刪除帳號，遊戲與存檔已保留。"
        case 412:return en ? "Sign out and sign in again before deleting your account.":"請先登出並重新驗證，在 10 分鐘內刪除帳號。"
        case 204:return en ? "Signed out.":"已登出。"
        case 400:return en ? "Check the email address.":"請確認電子郵件格式。"
        case 401:return en ? "Incorrect or expired code. After five failures request another code.":"驗證碼錯誤或已過期，錯誤五次後請重新取得。"
        case 403:return en ? "Sign-in is by invitation during testing.":"測試期間僅開放受邀信箱。"
        case 410:return en ? "Session expired. Sign in again.":"登入已過期，請重新登入。"
        case 429:return en ? "Too many requests. Wait a minute.":"要求次數過多，請稍候一分鐘。"
        case 502:return en ? "Delivery failed. Please try again later.":"寄送失敗，請稍後再試。"
        case 404,503:return en ? "Email sign-in is currently unavailable.":"電子郵件登入服務暫未開放。"
        case -1:return en ? "Check Keychain access. Local sign-out could not be verified.":"請檢查鑰匙圈權限，無法確認本機登入狀態。"
        case -3:return en ? "Signed in for this launch only. Keychain is unavailable.":"無法使用鑰匙圈，本次開啟期間仍可登入。"
        case -4:return en ? "Local sign-out complete. Server revocation unconfirmed.":"已清除本機登入，尚未確認伺服器撤銷。"
        default:return en ? "Cannot verify your account. Local games remain available.":"無法確認帳號狀態，仍可使用本機遊戲庫。"
        }
    }
    var body:some View {
        Section(en ? "Prism account":"Prism 帳號"){
            if model.api==nil {
                LabeledContent(en ? "Local mode":"本機模式",value:en ? "Email sign-in is not enabled":"尚未開放電子郵件註冊與登入")
            } else if model.service74==nil && model.user==nil {
                if !model.busy {
                    Button(en ? "Check again":"重新檢查"){Task{await model.open74()}}
                }
            } else if let u=model.user {
                LabeledContent(en ? "Email":"電子郵件",value:u.email)
                if let n=model.others72 {
                    LabeledContent(en ? "Other active sessions":"其他有效登入",value:String(n))
                    if n>0 {Button(en ? "Sign out other sessions":"登出其他裝置"){Task{await model.manage72(.revokeOthers)}}}
                }
                Button(en ? "Check active sessions":"檢查登入狀態"){Task{await model.manage72(.count)}}
                Button(en ? "Sign out":"登出"){Task{await model.logout()}}
                Button(en ? "Delete Prism account…":"刪除 Prism 帳號…",role:.destructive){confirm72=true}
                    .alert(en ? "Permanently delete this account?":"永久刪除這個帳號？",isPresented:$confirm72){
                        Button(en ? "Delete account":"刪除帳號",role:.destructive){Task{await model.manage72(.remove)}}
                        Button(en ? "Cancel":"取消",role:.cancel){}
                    } message:{
                        Text(en ? "This removes your Prism identity and sessions. Local games, Steam, saves and separate reports are unchanged. An abuse-prevention quota can remain for 24 hours.":"會移除 Prism 帳號並登出所有裝置。本機遊戲、Steam、存檔與獨立回報不受影響。防止濫寄的額度紀錄另保留 24 小時。")
                    }
            } else {
                if model.pending==nil {
                    TextField(en ? "Email address":"電子郵件",text:$model.email).textContentType(.emailAddress)
                    if model.service74=="invite" {Text(en ? "Invited addresses only.":"目前僅限受邀信箱。").font(.caption)}
                    Text(en ? "First verification creates your Prism account. Only your email and interface language are sent to request the code.":"首次通過驗證會建立 Prism 帳號。取得驗證碼時會送出信箱與介面語言。").font(.caption)
                } else {
                    LabeledContent(en ? "Email":"電子郵件",value:model.email)
                    SecureField(en ? "8-digit code":"8 位數驗證碼",text:$model.code).textContentType(.oneTimeCode)
                        .onChange(of:model.code){_,s in model.code=String(s.filter{$0.isASCII && $0.isNumber}.prefix(8))}
                    Toggle(en ? "Remember me in Keychain":"使用鑰匙圈保持登入",isOn:$model.remember)
                    HStack {
                        Button(en ? "Verify & continue":"驗證並繼續"){Task{await model.verify()}}.disabled(model.code.count != 8).buttonStyle(.borderedProminent)
                        Button(en ? "Change email":"更換信箱"){model.reset()}
                    }
                }
                TimelineView(.periodic(from:.now,by:1)){context in
                    let wait=max(0,Int(ceil(model.retryAfter.timeIntervalSince(context.date))))
                    let label=model.pending==nil ? (en ? "Send code":"取得驗證碼"):(en ? "Resend code":"重新寄送")
                    Button(wait>0 ? label+" (\(wait)s)":label){Task{await model.begin(en:en)}}.disabled(wait>0 || LoginAPI71.address(model.email)==nil)
                }
            }
            if model.busy {ProgressView().controlSize(.small)}
            if !note.isEmpty {Text(note).font(.callout)}
            Text(en ? "Optional. Steam sign-in and your local library stay separate.":"不登入也可以使用 Prism。Steam 登入與本機遊戲庫維持獨立。").font(.caption).foregroundStyle(.secondary)
        }.disabled(model.busy).task{await model.open74()}
    }
}
