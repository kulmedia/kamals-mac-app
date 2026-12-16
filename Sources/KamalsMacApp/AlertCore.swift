import Foundation

struct AlertPreferences:Codable,Equatable {
 var temperature=90.0;var battery=20.0;var freeGiB=10.0;var cpu=95.0
}
struct HealthAlert:Identifiable,Codable {
 var id=UUID();var date:Date;var kind:String;var title:String;var detail:String
}
struct AlertEvaluator {
 private var streak:[String:Int]=[:];private var lastSample:Date?;private var emitted:[String:Date]=[:]
 mutating func assess(_ r:Reading,preferences:AlertPreferences)->[HealthAlert] {
  guard abs(r.date.timeIntervalSinceNow)<15 else{return []}
  if let old=lastSample,r.date.timeIntervalSince(old)>15 || r.date<=old{streak=[:]}
  lastSample=r.date
  let checks:[(String,Bool,String,String)]=[
   ("temperature",hottestCPU(r).map{$0>=preferences.temperature} ?? false,"CPU temperature threshold", "Highest available CPU probe reached your configured threshold. Review workload and cooling; this does not establish a cause."),
   ("battery",r.battery.map{$0<=preferences.battery && r.batteryState != "Charging" && r.batteryState != "AC Power"} ?? false,"Battery threshold", "Battery charge is at or below your configured level while not reported on AC/charging."),
   ("storage",r.storageFree.map{$0/(1024*1024*1024)<=preferences.freeGiB} ?? false,"Low free storage", "Available bytes on the monitored volume are below your configured threshold. Review files before taking action."),
   ("cpu",r.cpu.map{$0>=preferences.cpu} ?? false,"Sustained CPU activity", "Overall CPU load remained above your configured threshold across three samples. Busy work is not necessarily a fault."),
   ("thermal",["Serious","Critical"].contains(r.thermal),"macOS thermal pressure", "macOS reports elevated thermal pressure. Review current workload and conditions.")]
  var alerts:[HealthAlert]=[]
  for (kind,active,title,detail) in checks {
   streak[kind]=active ? (streak[kind] ?? 0)+1:0
   if (streak[kind] ?? 0)>=3,r.date.timeIntervalSince(emitted[kind] ?? .distantPast)>=600 {
    emitted[kind]=r.date;alerts.append(HealthAlert(date:r.date,kind:kind,title:title,detail:detail))
   }
  }
  return alerts
 }
 mutating func reset(){streak=[:];lastSample=nil}
}
