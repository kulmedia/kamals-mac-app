import Foundation
struct SensorSummary:Codable {
 var minimum:Double;var maximum:Double;var sum:Double;var count:Int;var unit:String;var lastSeen:Date
 var average:Double {sum/Double(count)}
 mutating func add(_ value:Double,date:Date){guard value.isFinite else{return};minimum=min(minimum,value);maximum=max(maximum,value);sum+=value;count+=1;lastSeen=date}
}
struct Advice:Identifiable {var id:String;var detail:String;var symbol:String}
enum MemoryAdvisor {
 static func assess(_ r:Reading,baselineSwap:Double?)->[Advice] {
 guard let used=r.memory,r.totalMemory>0 else{return [Advice(id:"Waiting for memory data",detail:"No memory reading is available yet.",symbol:"hourglass")]}
 var items:[Advice]=[]
 if used/r.totalMemory>=0.9 {items.append(Advice(id:"Most RAM is in use",detail:"Review the largest processes below. High usage alone is not proof of memory pressure; macOS also uses RAM for useful work.",symbol:"memorychip"))}
 if let before=baselineSwap,let now=r.swapUsed,now-before>256*1024*1024 {items.append(Advice(id:"Swap has grown this session",detail:"Compare this change with sustained process memory growth. Swap use can persist after a busy period.",symbol:"arrow.up.right"))}
 if let p=r.processes.max(by:{$0.memory<$1.memory}) {items.append(Advice(id:"Largest accessible process: \(p.name)",detail:"Resident size: \(ByteCountFormatter.string(fromByteCount:Int64(p.memory),countStyle:.binary)). Shared pages can appear in several processes; adding resident sizes does not equal physical RAM usage.",symbol:"app.badge"))}
 if items.isEmpty {items.append(Advice(id:"No usage rule triggered",detail:"This is a limited observation, not a clean bill of health. Compare RAM, compression, swap and application responsiveness over time.",symbol:"waveform.path.ecg"))}
 return items
 }
}
enum DiagnosticReport {
 static func make(_ r:Reading,stats:[String:SensorSummary],stress:CPUCheckReport?=nil)->String {
 var d:[String:Any] = ["app":"Kamal’s Mac App","version":"0.4","created_at":ISO8601DateFormatter().string(from:Date()),"sample_at":ISO8601DateFormatter().string(from:r.date),"model":r.model,"macOS":ProcessInfo.processInfo.operatingSystemVersionString,"thermal_state":r.thermal,"smc_connected":r.smcAvailable,"accessible_process_count":r.processes.count,"redaction":"Process names/PIDs, network names/addresses, usernames, paths, device identifiers, serial numbers and file inventories omitted."]
 let values:[String:Double?] = ["cpu_percent":r.cpu,"cpu_speed_limit_percent":r.cpuLimit,"ram_used_bytes":r.memory,"ram_total_bytes":r.totalMemory,"compressed_bytes":r.compressed,"swap_used_bytes":r.swapUsed,"battery_percent":r.battery,"adapter_reported_watts":r.adapterWatts,"battery_watts":r.batteryWatts,"storage_free_bytes":r.storageFree]
 for (k,v) in values {d[k]=v.flatMap{$0.isFinite ? $0:nil}.map{ $0 as Any } ?? "unavailable"}
 d["sensors"] = r.sensors.map {s -> [String:Any] in var item:[String:Any] = ["key":s.id,"unit":s.unit,"value":s.value.map{$0 as Any} ?? "unavailable"];if let st=stats[s.id]{item["minimum"]=st.minimum;item["maximum"]=st.maximum;item["average"]=st.average;item["samples"]=st.count;item["last_seen"]=ISO8601DateFormatter().string(from:st.lastSeen)};return item}
 if let stress,let data=try? JSONEncoder().encode(stress),let object=try? JSONSerialization.jsonObject(with:data){d["cpu_check"]=object}
 guard let data=try? JSONSerialization.data(withJSONObject:d,options:[.prettyPrinted,.sortedKeys]),let text=String(data:data,encoding:.utf8) else{return "Report unavailable"};return text
 }
}
