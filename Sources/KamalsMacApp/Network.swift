import Foundation
import Combine
import CoreWLAN
struct WiFiReading:Codable {
 var name="Unavailable";var powered:Bool?;var ssid:String?;var linkMbps:Double?;var rssi:Double?;var noise:Double?;var channel:Int?
 static func read()->WiFiReading {var r=WiFiReading();guard let i=CWWiFiClient.shared().interface() else{return r};r.name=i.interfaceName ?? "Wi-Fi";r.powered=i.powerOn();r.ssid=i.ssid();let rate=i.transmitRate();if rate>0 {r.linkMbps=rate};let signal=i.rssiValue();if signal<0 && signal > -130 {r.rssi=Double(signal)};let noise=i.noiseMeasurement();if noise<0 && noise > -150 {r.noise=Double(noise)};r.channel=i.wlanChannel().map{Int($0.channelNumber)};return r}
}
struct SpeedResult {var mbps:Double;var bytes:Int;var seconds:Double;var date=Date()}
enum DownloadEstimate {
 static func mbps(bytes:Int,seconds:Double)->Double? {guard bytes>0,seconds>0 else{return nil};return Double(bytes)*8/seconds/1_000_000}
 static func run() async throws -> SpeedResult {
 let config=URLSessionConfiguration.ephemeral;config.timeoutIntervalForRequest=15;config.timeoutIntervalForResource=20;config.requestCachePolicy = .reloadIgnoringLocalCacheData;config.httpCookieStorage=nil;config.urlCache=nil
 let session=URLSession(configuration:config);defer{session.invalidateAndCancel()}
 let url=URL(string:"https://speed.cloudflare.com/__down?bytes=5000000")!;let start=ProcessInfo.processInfo.systemUptime
 let (data,response)=try await session.data(from:url)
 guard let response=response as? HTTPURLResponse,response.statusCode==200,data.count==5_000_000 else{throw URLError(.badServerResponse)}
 let elapsed=ProcessInfo.processInfo.systemUptime-start
 guard let rate=mbps(bytes:data.count,seconds:elapsed) else{throw URLError(.cannotParseResponse)}
 return SpeedResult(mbps:rate,bytes:data.count,seconds:elapsed)
 }
}
@MainActor final class NetworkModel:ObservableObject {
 @Published var result:SpeedResult?;@Published var running=false;@Published var error:String?
 @Published var qualityResult:WiFiSpeedResult?;@Published var qualityRunning=false;@Published var qualityError:String?
 private var qualityTask:Task<WiFiSpeedResult,Error>?;private var worker:WiFiSpeedWorker?
 private var task:Task<Void,Never>?
 func start(){guard !running,!qualityRunning else{return};running=true;error=nil;task=Task {do{result=try await DownloadEstimate.run()}catch{self.error=Task.isCancelled ? "Test cancelled":"Test unavailable: \(error.localizedDescription)"};running=false;task=nil}}
 func cancel(){task?.cancel()}
 func startQuality(interface:String){guard !qualityRunning,!running else{return};qualityRunning=true;qualityError=nil;qualityResult=nil;let worker=WiFiSpeedWorker();self.worker=worker;let task=Task.detached(priority:.utility){try worker.run(interface:interface)};qualityTask=task
 Task{do{qualityResult=try await task.value}catch{qualityError=error.localizedDescription};qualityRunning=false;qualityTask=nil;self.worker=nil}}
 func cancelQuality(){worker?.cancel();qualityTask?.cancel()}
 func stopAll(){cancel();cancelQuality()}
}
