import Foundation
import Darwin

struct WiFiSpeedResult:Identifiable,Codable {
 var id=UUID();var date=Date();var interface:String
 var downloadMbps:Double?;var uploadMbps:Double?;var idleLatencyMS:Double?;var responsivenessRPM:Double?
 var partial:Bool {downloadMbps==nil || uploadMbps==nil}
}
enum SpeedTestError:LocalizedError {
 case interfaceUnavailable,toolUnavailable,invalidOutput,failed,cancelled,timedOut
 var errorDescription:String? {switch self {
 case .interfaceUnavailable:return "Wi-Fi is unavailable. Connect Wi-Fi and refresh before testing."
 case .toolUnavailable:return "macOS networkQuality is unavailable on this Mac. The small download estimate remains available."
 case .invalidOutput:return "The tester returned no usable measurements. No values were invented."
 case .failed:return "The Wi-Fi test could not complete. Check the connection and try again."
 case .cancelled:return "Speed test stopped. No test-download files were saved."
 case .timedOut:return "The test reached its time limit. No completed result was saved."
 }}
}
enum WiFiSpeedParser {
 static func validInterface(_ text:String)->Bool {text.range(of:"^en[0-9]{1,3}$",options:.regularExpression) != nil}
 static func parse(_ bytes:Data,interface:String)throws->WiFiSpeedResult {
  guard bytes.count<=262_144,let d=(try? JSONSerialization.jsonObject(with:bytes)) as? [String:Any] else{throw SpeedTestError.invalidOutput}
  func number(_ key:String)->Double? {
   guard let n=d[key] as? NSNumber,CFGetTypeID(n) != CFBooleanGetTypeID(),n.doubleValue.isFinite,n.doubleValue>=0 else{return nil}
   return n.doubleValue
  }
  if let code=d["error_code"] as? NSNumber,code.doubleValue != 0 {throw SpeedTestError.failed}
  if let reported=d["interface_name"] as? String,reported != interface {throw SpeedTestError.failed}
  let dl=number("dl_throughput").map{$0/1_000_000},ul=number("ul_throughput").map{$0/1_000_000},latency=number("base_rtt"),rpm=number("responsiveness")
  guard dl != nil || ul != nil || latency != nil || rpm != nil else{throw SpeedTestError.invalidOutput}
  return WiFiSpeedResult(interface:interface,downloadMbps:dl,uploadMbps:ul,idleLatencyMS:latency,responsivenessRPM:rpm)
 }
}
private final class SpeedOutput:@unchecked Sendable {
 private let lock=NSLock();private var data=Data();private var exceeded=false
 func append(_ chunk:Data){lock.lock();defer{lock.unlock()};let room=max(0,262_144-data.count);if chunk.count>room{exceeded=true};data.append(chunk.prefix(room))}
 func snapshot()->(Data,Bool){lock.lock();defer{lock.unlock()};return (data,exceeded)}
}
// One user-started native process; payloads stream through the OS tester, never into app files.
final class WiFiSpeedWorker:@unchecked Sendable {
 private let lock=NSLock();private var process:Process?;private var stopped=false
 func cancel(){lock.lock();defer{lock.unlock()};stopped=true;if let process,process.isRunning{process.terminate()}}
 private var cancelled:Bool {lock.lock();defer{lock.unlock()};return stopped}
 func run(interface:String,maximumDuration:TimeInterval=45,executable:URL=URL(fileURLWithPath:"/usr/bin/networkQuality"))throws->WiFiSpeedResult {
  guard WiFiSpeedParser.validInterface(interface) else{throw SpeedTestError.interfaceUnavailable}
  guard FileManager.default.isExecutableFile(atPath:executable.path) else{throw SpeedTestError.toolUnavailable}
  let child=Process();child.executableURL=executable;child.arguments=["-c","-I",interface,"-M","45"];child.qualityOfService = .utility
  let out=Pipe(),err=Pipe(),capture=SpeedOutput();child.standardOutput=out;child.standardError=err
  out.fileHandleForReading.readabilityHandler={capture.append($0.availableData)}
  err.fileHandleForReading.readabilityHandler={_ = $0.availableData}
  defer{out.fileHandleForReading.readabilityHandler=nil;err.fileHandleForReading.readabilityHandler=nil}
  lock.lock()
  if stopped {lock.unlock();throw SpeedTestError.cancelled}
  do{try child.run();process=child;lock.unlock()}catch{lock.unlock();throw SpeedTestError.failed}
  defer{lock.lock();process=nil;lock.unlock()}
  let start=ProcessInfo.processInfo.systemUptime;var termination:TimeInterval?;var timedOut=false
  while child.isRunning {
   let elapsed=ProcessInfo.processInfo.systemUptime-start
   if cancelled || Task.isCancelled || elapsed>maximumDuration {
    timedOut = timedOut || elapsed>maximumDuration
    if termination==nil {termination=ProcessInfo.processInfo.systemUptime;child.terminate()}
    else if ProcessInfo.processInfo.systemUptime-termination!>1 {if child.isRunning{_ = kill(child.processIdentifier,SIGKILL)}}
   }
   Thread.sleep(forTimeInterval:0.05)
  }
  child.waitUntilExit()
  out.fileHandleForReading.readabilityHandler=nil;err.fileHandleForReading.readabilityHandler=nil
  capture.append(out.fileHandleForReading.readDataToEndOfFile())
  if cancelled || Task.isCancelled {throw SpeedTestError.cancelled}
  if timedOut {throw SpeedTestError.timedOut}
  guard child.terminationStatus==0 else{throw SpeedTestError.failed}
  let (data,exceeded)=capture.snapshot();guard !exceeded else{throw SpeedTestError.invalidOutput}
  return try WiFiSpeedParser.parse(data,interface:interface)
 }
}
