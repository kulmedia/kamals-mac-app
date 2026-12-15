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
print("\(checks) checks passed; no stress workload or internet speed test was run")
