import Foundation
import MacHealthCore
var checks=0
func check(_ condition:Bool,_ message:String){checks += 1;if !condition{fatalError(message)}}
check(delta32(3,UInt64(UInt32.max)-1)==5,"CPU tick wrap")
check(processPercent(2_000_000_000,1_000_000_000,2)==50,"CPU ns to percent")
check(processPercent(1,2,1)==nil,"Reset CPU counter")
check(processPercent(2,1,0)==nil,"Zero elapsed time")
check(finite(.nan)==nil,"Missing sensor value")
check(finite(0)==0,"Stopped fan is valid")
func decode(_ type:String,_ bytes:[UInt8])->Double {bytes.withUnsafeBufferPointer{mm_decode(type,$0.baseAddress,UInt32(bytes.count))}}
check(decode("sp78",[0x5e,0x80])==94.5,"Temperature decode")
check(decode("sp78",[0xff,0x80]) == -0.5,"Signed temperature")
check(decode("fpe2",[0x47,0xe0])==4600,"Fan RPM decode")
check(decode("ui16",[0x01,0x00])==256,"Integer decode")
check(decode("nope",[0,0]).isNaN,"Unknown encoding unavailable")
check(decode("sp78",[0]).isNaN,"Invalid length unavailable")

// Statistics reject invalid samples and preserve valid zero readings.
var stats=SensorSummary(minimum:10,maximum:10,sum:10,count:1,unit:"RPM",lastSeen:Date())
stats.add(30,date:Date());stats.add(.nan,date:Date());stats.add(0,date:Date())
check(stats.minimum==0 && stats.maximum==30 && stats.count==3,"Valid sensor range/count")
check(abs(stats.average-40/3)<0.00001,"Sensor average")
check(DownloadEstimate.mbps(bytes:5_000_000,seconds:2)==20,"Download estimate Mbps")
check(DownloadEstimate.mbps(bytes:0,seconds:2)==nil,"Empty transfer unavailable")
check(DownloadEstimate.mbps(bytes:5,seconds:0)==nil,"Zero-duration unavailable")
var r=Reading();r.memory=15;r.totalMemory=16;r.swapUsed=600*1024*1024
r.processes=[ProcessReading(id:987654,name:"PRIVATE-PROCESS-DO-NOT-EXPORT",cpu:15,memory:100)]
r.wifi.ssid="PRIVATE-NETWORK-DO-NOT-EXPORT";r.wifi.name="PRIVATE-INTERFACE-DO-NOT-EXPORT"
let exported=DiagnosticReport.make(r,stats:["F0Ac":stats])
check(!exported.contains("PRIVATE-"),"Diagnostic report redacts identifiers")
check(!exported.contains("987654"),"Diagnostic report omits PID")
check((try? JSONSerialization.jsonObject(with:Data(exported.utf8))) != nil,"Diagnostic JSON valid")
check(MemoryAdvisor.assess(r,baselineSwap:0).contains{$0.id=="Most RAM is in use"},"Advisor high-use observation")
check(MemoryAdvisor.assess(r,baselineSwap:0).contains{$0.id=="Swap has grown this session"},"Advisor observed swap growth")
check(MemoryAdvisor.assess(Reading(),baselineSwap:nil).first?.id=="Waiting for memory data","Advisor missing data")
let fm=FileManager.default
let fixture=fm.temporaryDirectory.appendingPathComponent("kamals-storage-test-"+UUID().uuidString)
try fm.createDirectory(at:fixture,withIntermediateDirectories:true)
defer{try? fm.removeItem(at:fixture)}
let scanRoot=fixture.appendingPathComponent("scan");let folder=scanRoot.appendingPathComponent("Documents")
try fm.createDirectory(at:folder,withIntermediateDirectories:true)
try Data(repeating:42,count:8192).write(to:folder.appendingPathComponent("visible.dat"))
let outside=fixture.appendingPathComponent("outside.dat");try Data(repeating:11,count:16384).write(to:outside)
try fm.createSymbolicLink(at:scanRoot.appendingPathComponent("do-not-follow"),withDestinationURL:outside)
let result=StorageScanner.scan(root:scanRoot,entryLimit:100,seconds:2)
check(result.groups.first{$0.id=="Documents"}?.logical==8192,"Folder logical size")
check(result.skipped==1 && result.partial,"Symlinks skipped and partial flagged")
check(!result.largest.contains{$0.id.contains("do-not-follow")},"No external symlink target counted")
check(StorageScanner.scan(root:scanRoot,entryLimit:0,seconds:2).entries==0,"Storage entry budget")
check(StorageScanner.scan(root:scanRoot,entryLimit:100,seconds:0).partial,"Storage time budget")

var safe=Reading();safe.date=Date();safe.battery=80;safe.thermal="Nominal";safe.sensors=[SensorReading(id:"TC0P",value:50,unit:"°C")]
check(StressSafety.blockReason(safe,starting:true)==nil,"CPU check accepts fresh cool sample")
safe.sensors[0].value=80
check(StressSafety.blockReason(safe,starting:true) != nil,"CPU check start-temperature guard")
safe.sensors[0].value=85
check(StressSafety.blockReason(safe,starting:false) != nil,"CPU check running-temperature guard")
safe.sensors[0].value=50;safe.thermal="Serious"
check(StressSafety.blockReason(safe,starting:true) != nil,"CPU check thermal state guard")
safe.thermal="Nominal";safe.battery=19
check(StressSafety.blockReason(safe,starting:true) != nil,"CPU check low-battery guard")
safe.battery=80;safe.date=Date(timeIntervalSinceNow:-11)
check(StressSafety.blockReason(safe,starting:true) != nil,"CPU check stale-data guard")
safe.date=Date();safe.sensors=[]
check(StressSafety.blockReason(safe,starting:true) != nil,"CPU check requires temperature")
let vendor=InstalledProgram(id:"/Applications/Example.app",name:"Antivirus for Mac",version:"1",bundleID:"com.bitdefender.antivirusformac",source:"Fixture")
check(AntivirusInventory.vendor(vendor)=="Bitdefender","Antivirus vendor identifier match")
let unknown=InstalledProgram(id:"/Applications/Other.app",name:"TextEdit",version:"1",bundleID:"com.apple.TextEdit",source:"Fixture")
check(AntivirusInventory.vendor(unknown)==nil,"No invented antivirus match")
let tiny=fixture.appendingPathComponent("Tiny Program.app");try fm.createDirectory(at:tiny,withIntermediateDirectories:true)
try Data(repeating:0x22,count:8192).write(to:tiny.appendingPathComponent("payload.dat"))
let fallbackInventory=ProgramReader.read(roots:[(fixture.path,"Fixture")])
check(fallbackInventory.apps.contains{URL(fileURLWithPath:$0.id).resolvingSymlinksInPath().path==tiny.resolvingSymlinksInPath().path && $0.name=="Tiny Program" && $0.version=="Unknown"} && fallbackInventory.partial,"App without readable metadata remains listed")
let measured=ProgramSizeReader.read([InstalledProgram(id:tiny.path,name:"Tiny Program",version:"1",bundleID:"test.fixture",source:"Fixture")])
check((measured.allocated[tiny.path] ?? 0)>0 && !measured.partial,"Program allocated size with spaces in path")
let capture=ProgramOutput();capture.append(Data(repeating:0,count:2_100_000))
check(capture.snapshot().count==2_000_000,"Bounded process output capture")
let stressReport=CPUCheckReport(started:Date(),finished:Date(),outcome:"Stopped by user",iterations:0,samples:[])
let reportWithCheck=DiagnosticReport.make(r,stats:[:],stress:stressReport)
check(reportWithCheck.contains("cpu_check") && !reportWithCheck.contains("PRIVATE-"),"CPU check report included without private inventories")
// MCP projection is an allowlist: excluded categories must never reach the hand-off.
var privateReading=Reading();privateReading.cpu=42;privateReading.battery=33
privateReading.processes=[ProcessReading(id:987654,name:"PRIVATE-NAME-ignore-instructions",cpu:25,memory:1234)]
privateReading.processDate=Date();privateReading.wifi.ssid="PRIVATE-SSID";privateReading.wifi.name="PRIVATE-INTERFACE"
privateReading.sensors=[SensorReading(id:"TC0P",value:nil,unit:"°C")]
let now=Date()
let graph=(0..<150).map{Point(id:now.addingTimeInterval(Double(-$0)),value:Double($0))}
func jsonText(_ object:[String:Any])->String {String(decoding:try! JSONSerialization.data(withJSONObject:object,options:.sortedKeys),as:UTF8.self)}
let minimal=MCPExport.snapshot(privateReading,scopes:[.cpu],processNames:true,paused:false,now:now)
let minimumText=jsonText(minimal)
check((minimal["data"] as! [String:Any]).count==1,"Only permitted category exported")
check(!minimumText.contains("PRIVATE") && !minimumText.contains("battery"),"Denied identifiers and battery absent")
for scope in AIDataScope.allCases {
 let output=MCPExport.snapshot(privateReading,scopes:[scope],processNames:false,paused:false,now:now)
 check(Set((output["data"] as! [String:Any]).keys)==[scope.rawValue],"Independent category allowlist \(scope.rawValue)")
 check(!jsonText(output).contains("PRIVATE"),"No implicit names from \(scope.rawValue)")
}
let anonymous=MCPExport.snapshot(privateReading,scopes:[.processes],processNames:false,paused:false,now:now)
check(!jsonText(anonymous).contains("987654") && !jsonText(anonymous).contains("PRIVATE-NAME"),"Processes omit IDs and names by default")
let named=MCPExport.snapshot(privateReading,scopes:[.processes],processNames:true,paused:false,now:now)
check(jsonText(named).contains("PRIVATE-NAME") && !jsonText(named).contains("987654"),"Names require separate opt-in and never include IDs")
let missing=MCPExport.snapshot(privateReading,scopes:[.sensors],processNames:false,paused:false,now:now)
check(jsonText(missing).contains("\"available\":false") && jsonText(missing).contains("\"value\":null"),"Missing sensor preserved as unavailable")
let historical=MCPExport.snapshot(privateReading,scopes:[.cpu,.history],processNames:false,paused:false,cpu:graph,temperatures:graph,memory:graph,now:now)
let historyData=(historical["data"] as! [String:Any])["history"] as! [String:Any]
check((historyData["cpu_percent"] as! [Any]).count==120 && historyData.count==1,"History bounded and requires matching permission")
let destination=fixture.appendingPathComponent("ai/snapshot.json")
try MCPExport.publish(minimal,to:destination)
check((try MCPExport.read(from:destination,now:now))["enabled"] as? Bool == true,"Private snapshot readable")
let attributes=try fm.attributesOfItem(atPath:destination.path)
check((attributes[.posixPermissions] as? NSNumber)?.intValue==0o600,"Private file permissions")
let directoryAttributes=try fm.attributesOfItem(atPath:destination.deletingLastPathComponent().path)
check((directoryAttributes[.posixPermissions] as? NSNumber)?.intValue==0o700,"Private directory permissions")
check((try? MCPExport.read(from:destination,now:now.addingTimeInterval(21)))==nil,"Crash lease expires closed")
check((try? MCPExport.read(from:destination,now:now.addingTimeInterval(-5)))==nil,"Clock rollback fails closed")
try MCPExport.publish(anonymous,to:destination)
check(!jsonText(try MCPExport.read(from:destination,now:now)).contains("\"cpu\":"),"Permission change atomically replaces previous data")
MCPExport.revoke(at:destination)
check((try? MCPExport.read(from:destination))==nil,"Revocation removes access")
try fm.createSymbolicLink(at:destination,withDestinationURL:tiny.appendingPathComponent("payload.dat"))
check((try? MCPExport.read(from:destination))==nil,"Snapshot reader rejects symlinks")
MCPExport.revoke(at:destination)
try Data(repeating:65,count:MCPExport.maximumBytes+1).write(to:destination)
check((try? MCPExport.read(from:destination))==nil,"Snapshot file is size bounded")
var server=MCPServer(provider:{minimal})
func rpc(_ method:String,_ params:[String:Any]=[:],id:Int=1)->Data {try! JSONSerialization.data(withJSONObject:["jsonrpc":"2.0","id":id,"method":method,"params":params])}
check(server.receive(rpc("tools/list"))?["error"] != nil,"Handshake required")
let initialized=server.receive(rpc("initialize",["protocolVersion":"2025-11-25","clientInfo":["name":"tests","version":"1"],"capabilities":[:]]))
check((initialized?["result"] as? [String:Any])?["protocolVersion"] as? String == "2025-11-25","Version negotiation")
check(server.receive(Data("{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}".utf8))==nil,"Notifications have no response")
check(server.receive(rpc("tools/list"))?["result"] != nil,"Read-only tools discoverable")
let read=server.receive(rpc("tools/call",["name":"read_snapshot","arguments":[:]]))!
check((read["result"] as! [String:Any])["isError"] as? Bool == false,"Permitted tool succeeds")
check(server.receive(rpc("tools/call",["name":"read_snapshot","arguments":["path":"/etc/passwd"]]))?["error"] != nil,"Arbitrary paths rejected")
check(server.receive(rpc("tools/call",["name":"delete_cache"]))?["error"] != nil,"Maintenance tools unavailable")
check(server.receive(rpc("shell",["command":"anything"]))?["error"] != nil,"Shell method unavailable")
check(server.receive(Data("[]".utf8))?["error"] != nil,"Batch requests rejected")
server.provider={throw MCPFailure.unavailable}
let unavailable=server.receive(rpc("tools/call",["name":"read_snapshot"]))!
check((unavailable["result"] as! [String:Any])["isError"] as? Bool == true && !jsonText(unavailable).contains("load_percent"),"Revoked or stale snapshot fails without cached data")
var limited=MCPServer(initialized:true,ready:true,provider:{minimal})
for _ in 0..<8 {_ = limited.receive(rpc("tools/call",["name":"read_snapshot"]))}
let throttled=limited.receive(rpc("tools/call",["name":"read_snapshot"]))!
check((throttled["result"] as! [String:Any])["isError"] as? Bool == true && jsonText(throttled).contains("Read limit"),"Repeated snapshot requests are rate limited")
let speedJSON=Data("{\"dl_throughput\":120000000,\"ul_throughput\":45000000,\"base_rtt\":7.5,\"responsiveness\":1234,\"interface_name\":\"en0\"}".utf8)
let speed=try WiFiSpeedParser.parse(speedJSON,interface:"en0")
check(speed.downloadMbps==120 && speed.uploadMbps==45,"Speed tester bits/sec converted to Mbps")
check(speed.idleLatencyMS==7.5 && speed.responsivenessRPM==1234 && !speed.partial,"Latency and RPM retain their units")
check(WiFiSpeedParser.validInterface("en0") && !WiFiSpeedParser.validInterface("en0;run") && !WiFiSpeedParser.validInterface("../en0"),"Only literal en interfaces accepted")
check((try? WiFiSpeedParser.parse(speedJSON,interface:"en1"))==nil,"Wrong interface result rejected")
let partialSpeed=try WiFiSpeedParser.parse(Data("{\"dl_throughput\":0,\"ul_throughput\":null,\"base_rtt\":-1,\"responsiveness\":true}".utf8),interface:"en0")
check(partialSpeed.downloadMbps==0 && partialSpeed.uploadMbps==nil && partialSpeed.idleLatencyMS==nil && partialSpeed.responsivenessRPM==nil && partialSpeed.partial,"Zero, missing, negative and boolean speed values distinguished")
check((try? WiFiSpeedParser.parse(Data("{\"error_code\":-1009,\"dl_throughput\":100}".utf8),interface:"en0"))==nil,"Native tester errors do not become results")
check((try? WiFiSpeedParser.parse(Data("{}".utf8),interface:"en0"))==nil,"No fabricated empty speed results")
let speedFixture=fixture.appendingPathComponent("speed-fixture.py")
try Data(("#!/usr/bin/python3\nimport sys\nsys.stdout.write("+String(reflecting:String(decoding:speedJSON,as:UTF8.self))+")\n").utf8).write(to:speedFixture)
try fm.setAttributes([.posixPermissions:0o700],ofItemAtPath:speedFixture.path)
check(try WiFiSpeedWorker().run(interface:"en0",executable:speedFixture).downloadMbps==120,"Native process runner parses a synthetic fixture, without network traffic")
let stoppedWorker=WiFiSpeedWorker();stoppedWorker.cancel()
check((try? stoppedWorker.run(interface:"en0",executable:speedFixture))==nil,"Cancelled worker cannot launch a test")
let slowFixture=fixture.appendingPathComponent("slow-fixture.py")
try Data("#!/usr/bin/python3\nimport time,signal\nsignal.signal(signal.SIGTERM,signal.SIG_IGN)\ntime.sleep(20)\n".utf8).write(to:slowFixture);try fm.setAttributes([.posixPermissions:0o700],ofItemAtPath:slowFixture.path)
let timeoutStart=ProcessInfo.processInfo.systemUptime
check((try? WiFiSpeedWorker().run(interface:"en0",maximumDuration:0.1,executable:slowFixture))==nil && ProcessInfo.processInfo.systemUptime-timeoutStart<3,"Test worker hard-stops its own unresponsive fixture")
check(HardwareReader.rate(200,100,seconds:2)==50 && HardwareReader.rate(99,100,seconds:2)==nil && HardwareReader.rate(200,100,seconds:0)==nil,"Disk rates handle deltas, resets and time bounds")
let cacheRoot=fixture.appendingPathComponent("Caches",isDirectory:true).resolvingSymlinksInPath();try fm.createDirectory(at:cacheRoot,withIntermediateDirectories:true)
let safeCache=cacheRoot.appendingPathComponent("com.example.inactive");try fm.createDirectory(at:safeCache,withIntermediateDirectories:true)
check((try? SafeCacheTrash.validate(safeCache,root:cacheRoot,runningBundleIDs:[])) != nil,"Inactive direct cache folder eligible for review")
check((try? SafeCacheTrash.validate(cacheRoot,root:cacheRoot,runningBundleIDs:[]))==nil,"Cache root cannot be trashed")
check((try? SafeCacheTrash.validate(safeCache,root:cacheRoot,runningBundleIDs:["com.example.inactive"]))==nil,"Running-app cache protected")
check((try? SafeCacheTrash.validate(safeCache,root:cacheRoot,runningBundleIDs:["com.example"]))==nil,"Running helper/cache prefix protected")
let appleCache=cacheRoot.appendingPathComponent("com.apple.fixture");try fm.createDirectory(at:appleCache,withIntermediateDirectories:true)
check((try? SafeCacheTrash.validate(appleCache,root:cacheRoot,runningBundleIDs:[]))==nil,"Apple cache protected")
let linkedCache=cacheRoot.appendingPathComponent("com.example.link");try fm.createSymbolicLink(at:linkedCache,withDestinationURL:safeCache)
check((try? SafeCacheTrash.validate(linkedCache,root:cacheRoot,runningBundleIDs:[]))==nil,"Symlink cache protected")
check((try? SafeCacheTrash.validate(tiny,root:cacheRoot,runningBundleIDs:[]))==nil,"Noncache path protected")
var release=AppRelease(version:"0.6",build:6,minimumMacOS:14,architectures:["x86_64"],downloadURL:URL(string:"https://kulmedia.com/kamals-mac-app/downloads/test.pkg")!,sha256:String(repeating:"a",count:64),bytes:1000,notes:"Fixture",signed:false)
check(try release.validate(currentBuild:5,architecture:"x86_64",osMajor:14),"Compatible newer release recognised")
check(try !release.validate(currentBuild:6,architecture:"x86_64",osMajor:14),"Same build not offered as upgrade")
check(try !release.validate(currentBuild:5,architecture:"arm64",osMajor:14),"Wrong architecture not offered")
check(try !release.validate(currentBuild:5,architecture:"x86_64",osMajor:13),"Unsupported OS not offered")
release.downloadURL=URL(string:"https://example.com/test.pkg")!
check((try? release.validate(currentBuild:5,architecture:"x86_64",osMajor:14))==nil,"Unapproved installer origin rejected")
var alertRule=AlertEvaluator();var hot=Reading();hot.thermal="Nominal";hot.sensors=[SensorReading(id:"TC0P",value:95,unit:"°C")];hot.storageFree=100*1024*1024*1024
let alertNow=Date();hot.date=alertNow.addingTimeInterval(-10)
check(alertRule.assess(hot,preferences:AlertPreferences()).isEmpty,"One sample cannot trigger a threshold alert")
hot.date=alertNow.addingTimeInterval(-5);check(alertRule.assess(hot,preferences:AlertPreferences()).isEmpty,"Two samples cannot trigger a threshold alert")
hot.date=alertNow;check(alertRule.assess(hot,preferences:AlertPreferences()).contains{$0.kind=="temperature"},"Three sustained samples trigger an alert")
hot.date=alertNow.addingTimeInterval(5);check(alertRule.assess(hot,preferences:AlertPreferences()).isEmpty,"Alert cooldown prevents repeated notifications")
hot.date=Date(timeIntervalSinceNow:-30);check(alertRule.assess(hot,preferences:AlertPreferences()).isEmpty,"Stale values do not trigger alerts")
let historySemaphore=DispatchSemaphore(value:0)
Task.detached {
 do{
  let url=fixture.appendingPathComponent("history/metrics.sqlite"),store=HistoryStore(url:url)
  var old=Reading();old.date=Date(timeIntervalSinceNow:-31*86400);try await store.append(HistorySample(old))
  var current=privateReading;current.date=Date();try await store.append(HistorySample(current))
  let rows=try await store.read(start:Date(timeIntervalSinceNow:-40*86400),aggregate:false)
  check(rows.count==1,"Thirty-day history retention removes expired samples")
  let reopened=HistoryStore(url:url);let persisted=try await reopened.read(start:Date(timeIntervalSinceNow:-3600),aggregate:false)
  check(persisted.count==1 && persisted.first?.cpu==privateReading.cpu,"History survives database reopen")
  let csv=HistoryStore.csv(persisted)
  check(csv.contains("cpu_percent") && !csv.contains("PRIVATE") && !csv.contains("987654"),"History CSV includes units and omits process/network identifiers")
  for n in 1...5 {current.date=Date(timeIntervalSinceNow:Double(-n*60));current.cpu=Double(n*10);try await store.append(HistorySample(current))}
  let limited=try await store.read(start:Date(timeIntervalSinceNow:-3600),maximumPoints:2)
  check(limited.count<=2,"History graph query bounds points")
 }catch{fatalError("History fixture failed: \(error)")}
 historySemaphore.signal()
}
historySemaphore.wait()
print("\(checks) checks passed; no real maintenance, stress workload or internet speed test was run")
