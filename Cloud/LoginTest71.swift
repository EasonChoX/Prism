// macOS integration harness. The test driver supplies only a private loopback port
// and forwards two codes from an ephemeral, in-memory fake mailbox via stdin.
import Foundation
@main struct LocalLoginTest71 {
    @MainActor static func main() async throws {
        guard CommandLine.arguments.count==2,let port=UInt16(CommandLine.arguments[1]),port>1024 else{exit(2)}
        precondition(LoginAPI71.approved("https://example.invalid") != nil)
        for u in ["http://example.invalid","https://a:pass@example.invalid","https://example.invalid?secret","https://example.invalid/test","https://example.invalid#id"] {
            precondition(LoginAPI71.approved(u)==nil)
        }
        precondition(LoginAPI71.address("  Prism.QA@example.invalid ")=="prism.qa@example.invalid")
        precondition(LoginAPI71.address("a\nb@c.invalid")==nil)
        let api=LoginAPI71(base:URL(string:"http://127.0.0.1:\(port)")!)
        let service=try await api.serviceMode74()
        precondition(service=="invite")
        let m=LoginModel71(api:api)
        var original:UUID?
        for i in 0..<2 {
            m.email="prism.qa@example.invalid"
            await m.begin(en:i==1)
            guard m.status==201, m.user==nil,m.pending != nil else{print("Request status",m.status);exit(3)}
            guard let code=readLine(),code.count==8 else{exit(4)}
            m.code=code
            await m.verify()
            guard let user=m.user,m.status==(i==0 ? 202:203),m.code.isEmpty,m.pending==nil else{print("Verify status",m.status);exit(5)}
            if let original {precondition(original==user.uid)}
            original=user.uid
            await m.restore()
            precondition(m.status==0 && m.user?.uid==original)
            await m.manage72(.count)
            precondition(m.others72==0)
            await m.manage72(.revokeOthers)
            precondition(m.status==205)
            if i==1 {
                await m.manage72(.remove)
                precondition(m.status==206 && m.user==nil)
            } else {
            await m.logout()
            precondition(m.status==204 && m.user==nil)
            }
            do {_=try await api.check(user.token);exit(6)}
            catch let err as LoginAPI71.Failure {precondition(err.code==401)}
        }
        print("PASS Swift client to local Worker + D1, registration, returning identity, validation, logout and revocation")
    }
}
