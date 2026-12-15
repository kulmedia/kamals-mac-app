import Foundation
struct CPUCheckSample:Codable {var date:Date;var cpu:Double?;var temperature:Double?;var fan0:Double?;var fan1:Double?;var thermal:String
 init(_ r:Reading){date=r.date;cpu=r.cpu;temperature=hottestCPU(r);fan0=r.sensors.first{$0.id=="F0Ac"}?.value;fan1=r.sensors.first{$0.id=="F1Ac"}?.value;thermal=r.thermal}}
struct CPUCheckReport:Codable {var started:Date;var finished:Date;var outcome:String;var workload="One utility-priority CPU worker; at most ten seconds";var iterations:Int;var samples:[CPUCheckSample]}
enum StressSafety {
 static func blockReason(_ r:Reading,now:Date=Date(),starting:Bool)->String? {
 guard now.timeIntervalSince(r.date)<=10 else{return "A fresh sensor reading is required."}
 guard let temp=hottestCPU(r) else{return "CPU temperature is unavailable; the test is blocked."}
 if temp >= (starting ? 80:85) {return starting ? "CPU is already at 80°C or above. Let it cool before testing.":"Stopped at the 85°C guard."}
 if ["Serious","Critical"].contains(r.thermal){return "macOS reports serious or critical thermal pressure."}
 if let battery=r.battery,battery<20{return "Battery is below 20%; testing is blocked."};return nil
 }
}
