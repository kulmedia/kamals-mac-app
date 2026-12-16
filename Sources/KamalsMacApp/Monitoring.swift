import Foundation
import IOKit
import IOKit.ps
import IOKit.pwr_mgt
import Darwin
import MacHealthCore

struct Point: Identifiable { var id: Date; var value: Double }
struct ProcessReading: Identifiable, Codable { var id: Int; var name: String; var cpu: Double?; var memory: UInt64 }
struct SensorReading: Identifiable, Codable { var id: String; var value: Double?; var unit: String }
struct Reading: Codable {
 var date = Date(); var model = "Unknown Mac"; var cpu: Double?; var cpuLimit: Double?; var thermal = "Unavailable"
 var memory: Double?; var totalMemory = Double(ProcessInfo.processInfo.physicalMemory); var compressed: Double?
 var activeMemory:Double?;var inactiveMemory:Double?;var wiredMemory:Double?;var freeMemory:Double?;var speculativeMemory:Double?;var purgeableMemory:Double?;var swapUsed:Double?;var swapTotal:Double?
 var battery: Double?; var batteryState = "Unavailable"; var batteryHealth = "Unavailable"; var cycles: Double?
 var adapterWatts: Double?; var batteryWatts: Double?
 var storageFree: Double?; var storageTotal: Double?
 var sensors: [SensorReading] = []; var processes: [ProcessReading] = []; var processDate: Date?; var processStatus = "Waiting for sample"
 var networkDown: Double?; var networkUp: Double?;var wifiDown:Double?;var wifiUp:Double?
 var wifi=WiFiReading()
 var smcAvailable = false
 var gpuPercent:Double?;var nominalGHz:Double?;var diskReadBytesPerSecond:Double?;var diskWriteBytesPerSecond:Double?;var diskDrivers=0
 var appCPUPercent:Double?;var appResidentBytes:Double?
}
func finite(_ value: Double) -> Double? { value.isFinite ? value : nil }
func delta32(_ new: UInt64, _ old: UInt64) -> UInt64 { UInt64(UInt32(truncatingIfNeeded:new) &- UInt32(truncatingIfNeeded:old)) }
func processPercent(_ now: UInt64, _ before: UInt64, _ elapsed: Double) -> Double? { guard elapsed > 0, now >= before else { return nil }; return Double(now-before)/1e9/elapsed*100 }
actor Collector {
 private var previousCPU: MMCPU?; private var previousProcesses: [Int: (UInt64,UInt64)] = [:]
 private var previousProcessTime: Double?; private var previousNetwork: [String:(UInt64,UInt64)] = [:]; private var networkTime: Double?
 private var lastProcesses: [ProcessReading] = []; private var processDate: Date?; private var processStatus = "Waiting for sample"
 private var count = 0; private var smcStarted = false; private var smcConnected = false
 private var oldDisk:DiskCounters?;private var diskTime:Double?
 func collect() -> Reading {
 var r = Reading();let footprint=AppFootprint.read();r.appCPUPercent=footprint.cpuPercent;r.appResidentBytes=footprint.residentBytes;r.wifi=WiFiReading.read(); var size = 0
 if sysctlbyname("hw.model",nil,&size,nil,0)==0,size>0 { var data=[CChar](repeating:0,count:size); if sysctlbyname("hw.model",&data,&size,nil,0)==0 {r.model=String(cString:data)} }
 var cpu = MMCPU()
 if mm_cpu(&cpu) != 0 { if let old=previousCPU { let busy=delta32(cpu.user,old.user)+delta32(cpu.system,old.system)+delta32(cpu.nice,old.nice); let total=busy+delta32(cpu.idle,old.idle); if total>0 {r.cpu=Double(busy)/Double(total)*100} }; previousCPU=cpu }
 var mem=MMMemory()
 if mm_memory(&mem) != 0 { r.memory=Double(mem.active+mem.wired+mem.compressed);r.compressed=Double(mem.compressed);r.activeMemory=Double(mem.active);r.inactiveMemory=Double(mem.inactive);r.wiredMemory=Double(mem.wired);r.freeMemory=Double(mem.free);r.speculativeMemory=Double(mem.speculative);r.purgeableMemory=Double(mem.purgeable) }
 var swap=xsw_usage();var swapSize=MemoryLayout<xsw_usage>.size
 if sysctlbyname("vm.swapusage",&swap,&swapSize,nil,0)==0 {r.swapUsed=Double(swap.xsu_used);r.swapTotal=Double(swap.xsu_total)}
 r.thermal = [0:"Nominal",1:"Fair",2:"Serious",3:"Critical"][ProcessInfo.processInfo.thermalState.rawValue] ?? "Unknown"
 var status: Unmanaged<CFDictionary>?
 if IOPMCopyCPUPowerStatus(&status)==kIOReturnSuccess, let dict=status?.takeRetainedValue() as? [String:Any] {r.cpuLimit=(dict["CPU_Speed_Limit"] as? NSNumber)?.doubleValue}
 if !smcStarted { smcConnected = mm_smc_open() != 0;smcStarted=true }
 r.smcAvailable = smcConnected
 let keys=["TC0P","TC0D","TC0E","TC0F","TCXC","TCMX","TC1C","TC2C","TC3C","TC4C","TC5C","TC6C","TG0P","TG0D","TGDD","TGDF","TB0T","Ts0P","F0Ac","F1Ac","F0Mx","F1Mx"]
 r.sensors=keys.map { key in let value=finite(mm_smc_read(key));let unit=key.hasPrefix("F") ? "RPM":"°C";return SensorReading(id:key,value:value.flatMap { ($0 >= (unit=="RPM" ? 0:0.1) && $0 < (unit=="RPM" ? 20000:150)) ? $0:nil },unit:unit) }
 if let info=IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),let sources=IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] {
 for source in sources { guard let d=IOPSGetPowerSourceDescription(info,source)?.takeUnretainedValue() as? [String:Any],d[kIOPSTypeKey] as? String==kIOPSInternalBatteryType else {continue}
 let current=(d[kIOPSCurrentCapacityKey] as? NSNumber)?.doubleValue;let max=(d[kIOPSMaxCapacityKey] as? NSNumber)?.doubleValue
 if let current,let max,max>0 {r.battery=current/max*100}
 r.batteryState=(d[kIOPSIsChargingKey] as? Bool)==true ? "Charging":(d[kIOPSPowerSourceStateKey] as? String ?? "Unknown")
 r.batteryHealth=d[kIOPSBatteryHealthKey] as? String ?? "Unavailable"
 }
 }
 if let d=IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() as? [String:Any] {r.adapterWatts=(d[kIOPSPowerAdapterWattsKey] as? NSNumber)?.doubleValue}
 let battery=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("AppleSmartBattery"))
 if battery != 0 { defer {IOObjectRelease(battery)}
 func number(_ key:String)->Double? {(IORegistryEntryCreateCFProperty(battery,key as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() as? NSNumber)?.doubleValue}
 r.cycles=number("CycleCount")
 if let mv=number("Voltage"),let ma=number("Amperage"),mv>0,mv<30000,abs(ma)<30000 {r.batteryWatts=mv*ma/1e6}
 }
 if let values=try? FileManager.default.attributesOfFileSystem(forPath:NSHomeDirectory()) {r.storageFree=(values[.systemFreeSize] as? NSNumber)?.doubleValue;r.storageTotal=(values[.systemSize] as? NSNumber)?.doubleValue}
 let now=ProcessInfo.processInfo.systemUptime
 r.gpuPercent=HardwareReader.gpuPercent();r.nominalGHz=HardwareReader.nominalGHz()
 if let counters=HardwareReader.diskCounters(){r.diskDrivers=counters.drivers;if let old=oldDisk,let before=diskTime,old.drivers==counters.drivers{r.diskReadBytesPerSecond=HardwareReader.rate(counters.read,old.read,seconds:now-before);r.diskWriteBytesPerSecond=HardwareReader.rate(counters.written,old.written,seconds:now-before)};oldDisk=counters;diskTime=now}else{oldDisk=nil;diskTime=nil}
 var ptr: UnsafeMutablePointer<ifaddrs>?
 if getifaddrs(&ptr)==0 { defer {freeifaddrs(ptr)};var current:[String:(UInt64,UInt64)]=[:];var node=ptr
 while let p=node {let v=p.pointee;defer{node=v.ifa_next};guard let addr=v.ifa_addr,Int32(addr.pointee.sa_family)==AF_LINK,let raw=v.ifa_data else{continue};let name=String(cString:v.ifa_name);guard name.hasPrefix("en"),v.ifa_flags & UInt32(IFF_UP) != 0 else{continue};let data=raw.assumingMemoryBound(to:if_data.self).pointee;current[name]=(UInt64(data.ifi_ibytes),UInt64(data.ifi_obytes))}
 if let before=networkTime,now>before {var down:UInt64=0,up:UInt64=0;var matched=false;for (key,v) in current {if let old=previousNetwork[key],v.0>=old.0,v.1>=old.1 {down += v.0-old.0;up += v.1-old.1;matched=true}};if matched {r.networkDown=Double(down)/(now-before);r.networkUp=Double(up)/(now-before)}}
 if let before=networkTime,now>before,let value=current[r.wifi.name],let old=previousNetwork[r.wifi.name],value.0>=old.0,value.1>=old.1 {r.wifiDown=Double(value.0-old.0)/(now-before);r.wifiUp=Double(value.1-old.1)/(now-before)}
 previousNetwork=current;networkTime=now
 }
 if count % 3 == 0 {
 var data=[MMProcess](repeating:MMProcess(),count:4096);let n=mm_processes(&data,Int32(data.count));var current:[Int:(UInt64,UInt64)]=[:];var rows:[ProcessReading]=[]
 if n>=0 {for var p in data.prefix(Int(n)) {let pid=Int(p.pid);let old=previousProcesses[pid];let cpu:Double? = (old?.0==p.start && previousProcessTime != nil) ? processPercent(p.cpu,old!.1,now-previousProcessTime!):nil
 let name=withUnsafePointer(to:&p.name) { $0.withMemoryRebound(to:CChar.self,capacity:256) {String(cString:$0)} }
 current[pid]=(p.start,p.cpu);rows.append(ProcessReading(id:pid,name:name,cpu:cpu,memory:p.resident))}
 previousProcesses=current;previousProcessTime=now;lastProcesses=rows.sorted{($0.cpu ?? -1)>($1.cpu ?? -1)};processDate=r.date;processStatus="Accessible processes only · 100% = one logical core"
 } else {lastProcesses=[];processDate=nil;processStatus="Process access unavailable"}
 }
 count += 1;r.processes=lastProcesses;r.processDate=processDate;r.processStatus=processStatus
 return r
 }
 func inventory() -> [SensorReading] {
 smcConnected = mm_smc_open() != 0;guard smcConnected else{return []};var rows:[SensorReading]=[]
 for i in 0..<mm_smc_key_count() {var key=[CChar](repeating:0,count:5);guard mm_smc_key_at(i,&key) != 0 else{continue};let name=String(cString:key)
 guard name.hasPrefix("T") || (name.hasPrefix("F") && (name.hasSuffix("Ac") || name.hasSuffix("Mn") || name.hasSuffix("Mx"))) else{continue}
 let unit=name.hasPrefix("T") ? "°C":"RPM";let value=finite(mm_smc_read(name)).flatMap{($0 >= (unit=="RPM" ? 0:0.1) && $0 < (unit=="RPM" ? 20000:150)) ? $0:nil};rows.append(SensorReading(id:name,value:value,unit:unit))
 };return rows.sorted{$0.id<$1.id}
 }
}

func hottestCPU(_ reading:Reading)->Double? {reading.sensors.filter{$0.id.hasPrefix("TC")}.compactMap(\.value).max()}
