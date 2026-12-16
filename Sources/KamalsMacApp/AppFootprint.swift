import Foundation
import Darwin

struct AppFootprint {
 var cpuPercent:Double?;var residentBytes:Double?
 private static var previous:(cpu:Double,time:Double)?
 // Called only by the collector's serial actor; no extra timer or system-wide process scan.
 static func read()->AppFootprint {
  var result=AppFootprint();var usage=rusage();let time=ProcessInfo.processInfo.systemUptime
  if getrusage(RUSAGE_SELF,&usage)==0 {
   let total=Double(usage.ru_utime.tv_sec)+Double(usage.ru_utime.tv_usec)/1e6+Double(usage.ru_stime.tv_sec)+Double(usage.ru_stime.tv_usec)/1e6
   if let old=previous,time>old.time,total>=old.cpu{result.cpuPercent=finite((total-old.cpu)/(time-old.time)*100)}
   previous=(total,time)
  }
  var info=mach_task_basic_info();var count=mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size/MemoryLayout<natural_t>.size)
  let status=withUnsafeMutablePointer(to:&info){$0.withMemoryRebound(to:integer_t.self,capacity:Int(count)){task_info(mach_task_self_,task_flavor_t(MACH_TASK_BASIC_INFO),$0,&count)}}
  if status==KERN_SUCCESS{result.residentBytes=Double(info.resident_size)}
  return result
 }
}
