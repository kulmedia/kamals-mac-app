import SwiftUI
import AppKit
@MainActor final class Monitor:ObservableObject {
 @Published var reading=Reading();@Published var history:[Point]=[];@Published var temperatures:[Point]=[];@Published var memoryHistory:[Point]=[]
 @Published var stats:[String:SensorSummary]=[:];@Published var inventory:[SensorReading]=[];@Published var inventoryDate:Date?;@Published var discovering=false
 @Published var cacheReport:CacheReport?;@Published var scanning=false;@Published var paused=false;@Published var busy=false;@Published var hasSample=false
 var baselineSwap:Double?
 private let collector=Collector();private var timer:Timer?
 let ai=AIConnection()
 func start(){guard timer==nil else{return};refresh();timer=Timer.scheduledTimer(withTimeInterval:5,repeats:true){[weak self] _ in Task{@MainActor in guard let self,!self.paused,(NSApp.isActive || self.ai.enabled) else{return};self.refresh()}};timer?.tolerance=1}
 func refresh(){guard !busy else{return};busy=true;Task {let r=await collector.collect();reading=r;hasSample=true;if baselineSwap==nil{baselineSwap=r.swapUsed}
 append(r.cpu,to:&history,date:r.date);append(hottestCPU(r),to:&temperatures,date:r.date);append(r.memory.map{$0/r.totalMemory*100},to:&memoryHistory,date:r.date)
 var updated=stats
 for s in r.sensors {guard let v=s.value else{continue};if updated[s.id]==nil{updated[s.id]=SensorSummary(minimum:v,maximum:v,sum:0,count:0,unit:s.unit,lastSeen:r.date)};updated[s.id]?.add(v,date:r.date)}
 stats=updated;busy=false;ai.update(self)}}
 private func append(_ value:Double?,to points:inout [Point],date:Date){if let value{points.append(Point(id:date,value:value))};if points.count>720{points.removeFirst(points.count-720)}}
 func discover(){guard !discovering else{return};discovering=true;Task{inventory=await collector.inventory();inventoryDate=Date();discovering=false}}
 func scanCaches(){guard !scanning else{return};scanning=true;Task{cacheReport=await Task.detached(priority:.utility){CacheScanner.scan()}.value;scanning=false}}
}
