import Foundation

struct AppRelease:Codable {
 var version:String;var build:Int;var minimumMacOS:Int;var architectures:[String];var downloadURL:URL;var sha256:String;var bytes:Int;var notes:String;var signed:Bool
 func validate(currentBuild:Int,architecture:String,osMajor:Int)throws->Bool {
  guard version.count<=30,build>0,minimumMacOS>=14,architectures.count<=2,architectures.allSatisfy({["x86_64","arm64"].contains($0)}),
        downloadURL.scheme=="https",downloadURL.host=="kulmedia.com",downloadURL.path.hasPrefix("/kamals-mac-app/downloads/"),downloadURL.path.hasSuffix(".pkg"),
        sha256.range(of:"^[0-9a-f]{64}$",options:.regularExpression) != nil,bytes>0,bytes<200_000_000,notes.count<=8000 else {throw UpdateCheckError.invalid}
  return build>currentBuild && architectures.contains(architecture) && osMajor>=minimumMacOS
 }
}
enum UpdateCheckError:LocalizedError {case invalid;var errorDescription:String?{"Release information is unavailable or invalid. Use the verified project download page."}}
enum UpdateCheck {
 static let endpoint=URL(string:"https://kulmedia.com/kamals-mac-app/updates/stable.json")!
 static func fetch()async throws->AppRelease {
  let configuration=URLSessionConfiguration.ephemeral;configuration.timeoutIntervalForRequest=10;configuration.timeoutIntervalForResource=15;configuration.httpCookieStorage=nil;configuration.urlCache=nil
  let session=URLSession(configuration:configuration);defer{session.invalidateAndCancel()}
  var request=URLRequest(url:endpoint);request.cachePolicy = .reloadIgnoringLocalCacheData
  let (stream,response)=try await session.bytes(for:request)
  guard let response=response as? HTTPURLResponse,response.statusCode==200,response.url?.scheme=="https",response.url?.host=="kulmedia.com" else{throw UpdateCheckError.invalid}
  var data=Data();for try await byte in stream {guard data.count<32_768 else{throw UpdateCheckError.invalid};data.append(byte)}
  return try JSONDecoder().decode(AppRelease.self,from:data)
 }
}
