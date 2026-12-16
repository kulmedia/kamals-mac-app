import Foundation
import IOKit
import Darwin

struct DiskCounters {var read:UInt64;var written:UInt64;var drivers:Int}
enum HardwareReader {
 static func diskCounters()->DiskCounters? {
  var iterator:io_iterator_t=0
  guard IOServiceGetMatchingServices(kIOMainPortDefault,IOServiceMatching("IOBlockStorageDriver"),&iterator)==KERN_SUCCESS else{return nil};defer{IOObjectRelease(iterator)}
  var reads:UInt64=0,writes:UInt64=0,drivers=0
  while true {let service=IOIteratorNext(iterator);if service==0{break};defer{IOObjectRelease(service)}
   guard let stats=IORegistryEntryCreateCFProperty(service,"Statistics" as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() as? [String:Any],let r=stats["Bytes (Read)"] as? NSNumber,let w=stats["Bytes (Write)"] as? NSNumber else{continue}
   let nextRead=reads.addingReportingOverflow(r.uint64Value),nextWrite=writes.addingReportingOverflow(w.uint64Value);guard !nextRead.overflow,!nextWrite.overflow else{return nil}
   reads=nextRead.partialValue;writes=nextWrite.partialValue;drivers+=1
  }
  return drivers>0 ? DiskCounters(read:reads,written:writes,drivers:drivers):nil
 }
 static func gpuPercent()->Double? {
  var iterator:io_iterator_t=0
  guard IOServiceGetMatchingServices(kIOMainPortDefault,IOServiceMatching("IOAccelerator"),&iterator)==KERN_SUCCESS else{return nil};defer{IOObjectRelease(iterator)}
  var found:[Double]=[]
  while true {let service=IOIteratorNext(iterator);if service==0{break};defer{IOObjectRelease(service)}
   guard let stats=IORegistryEntryCreateCFProperty(service,"PerformanceStatistics" as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() as? [String:Any] else{continue}
   for key in ["Device Utilization %","GPU Activity(%)"] {if let n=stats[key] as? NSNumber,n.doubleValue.isFinite,(0...100).contains(n.doubleValue){found.append(n.doubleValue);break}}
  }
  return found.max()
 }
 static func nominalGHz()->Double? {var hz:UInt64=0;var count=MemoryLayout<UInt64>.size;guard sysctlbyname("hw.cpufrequency",&hz,&count,nil,0)==0,hz>0 else{return nil};return Double(hz)/1_000_000_000}
 static func rate(_ now:UInt64,_ old:UInt64,seconds:Double)->Double? {guard seconds>0,now>=old else{return nil};return finite(Double(now-old)/seconds)}
}
