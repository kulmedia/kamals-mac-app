import Foundation
import SQLite3

struct HistorySample:Identifiable,Codable {
 var time:Double;var cpu:Double?;var temperature:Double?;var memoryUsed:Double?;var memoryTotal:Double?;var swap:Double?;var battery:Double?;var cpuLimit:Double?;var storageFree:Double?;var download:Double?;var upload:Double?
 var id:Double{time}
 init(_ reading:Reading){time=reading.date.timeIntervalSince1970;cpu=reading.cpu;temperature=hottestCPU(reading);memoryUsed=reading.memory;memoryTotal=reading.totalMemory;swap=reading.swapUsed;battery=reading.battery;cpuLimit=reading.cpuLimit;storageFree=reading.storageFree;download=reading.networkDown;upload=reading.networkUp}
 var fields:[Double?]{[time,cpu,temperature,memoryUsed,memoryTotal,swap,battery,cpuLimit,storageFree,download,upload]}
}
enum HistoryError:LocalizedError {case unavailable;var errorDescription:String?{"Local history could not be read or saved. Live monitoring continues."}}
actor HistoryStore {
 static let maximumRows=43_200
 private var db:OpaquePointer?
 private var writes=0
 let url:URL
 init(url:URL=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/com.kulmedia.kamalsmacapp/History/metrics.sqlite")){self.url=url}
 deinit{if let db{sqlite3_close(db)}}
 private func open()throws {
  guard db==nil else{return}
  try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
  if let values=try? url.resourceValues(forKeys:[.isSymbolicLinkKey]),values.isSymbolicLink==true{throw HistoryError.unavailable}
  guard sqlite3_open_v2(url.path,&db,SQLITE_OPEN_READWRITE|SQLITE_OPEN_CREATE|SQLITE_OPEN_FULLMUTEX,nil)==SQLITE_OK else{throw HistoryError.unavailable}
  try FileManager.default.setAttributes([.posixPermissions:0o600],ofItemAtPath:url.path)
  sqlite3_busy_timeout(db,1000)
  try execute("PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA temp_store=MEMORY; PRAGMA max_page_count=4096; PRAGMA wal_autocheckpoint=100; CREATE TABLE IF NOT EXISTS metrics(t REAL PRIMARY KEY,cpu REAL,temp REAL,mem REAL,total REAL,swap REAL,battery REAL,lim REAL,free REAL,down REAL,up REAL);")
 }
 private func execute(_ sql:String)throws{guard sqlite3_exec(db,sql,nil,nil,nil)==SQLITE_OK else{throw HistoryError.unavailable}}
 func append(_ sample:HistorySample)throws {
  try open();guard sample.time.isFinite else{throw HistoryError.unavailable}
  var statement:OpaquePointer?;guard sqlite3_prepare_v2(db,"INSERT OR REPLACE INTO metrics VALUES(?,?,?,?,?,?,?,?,?,?,?);",-1,&statement,nil)==SQLITE_OK else{throw HistoryError.unavailable};defer{sqlite3_finalize(statement)}
  for (i,value) in sample.fields.enumerated(){if let value,value.isFinite{sqlite3_bind_double(statement,Int32(i+1),value)}else{sqlite3_bind_null(statement,Int32(i+1))}}
  guard sqlite3_step(statement)==SQLITE_DONE else{throw HistoryError.unavailable}
  writes+=1
  try execute("DELETE FROM metrics WHERE t < \(sample.time-30*86400); DELETE FROM metrics WHERE t <= (SELECT t FROM metrics ORDER BY t DESC LIMIT 1 OFFSET \(Self.maximumRows));")
  if writes%60==0{try execute("PRAGMA wal_checkpoint(PASSIVE);")}
 }
 func read(start:Date,end:Date=Date(),maximumPoints:Int=720,aggregate:Bool=true)throws->[HistorySample] {
  try open();let limit=max(1,min(Self.maximumRows,maximumPoints));let step=max(60,(end.timeIntervalSince(start))/Double(max(1,limit-1)))
  let columns=aggregate ? "MAX(t),AVG(cpu),AVG(temp),AVG(mem),AVG(total),AVG(swap),AVG(battery),AVG(lim),AVG(free),AVG(down),AVG(up)":"t,cpu,temp,mem,total,swap,battery,lim,free,down,up"
  let grouping=aggregate ? " GROUP BY CAST(t/\(step) AS INTEGER)":""
  let sql="SELECT \(columns) FROM metrics WHERE t>=? AND t<=?\(grouping) ORDER BY t DESC LIMIT \(limit);"
  var s:OpaquePointer?;guard sqlite3_prepare_v2(db,sql,-1,&s,nil)==SQLITE_OK else{throw HistoryError.unavailable};defer{sqlite3_finalize(s)}
  sqlite3_bind_double(s,1,start.timeIntervalSince1970);sqlite3_bind_double(s,2,end.timeIntervalSince1970)
  var rows:[HistorySample]=[]
  while sqlite3_step(s)==SQLITE_ROW {
   func v(_ i:Int32)->Double? {sqlite3_column_type(s,i)==SQLITE_NULL ? nil:finite(sqlite3_column_double(s,i))}
   var r=Reading();r.date=Date(timeIntervalSince1970:v(0) ?? 0);var item=HistorySample(r)
   item.cpu=v(1);item.temperature=v(2);item.memoryUsed=v(3);item.memoryTotal=v(4);item.swap=v(5);item.battery=v(6);item.cpuLimit=v(7);item.storageFree=v(8);item.download=v(9);item.upload=v(10);rows.append(item)
  }
  return rows.reversed()
 }
 static func csv(_ rows:[HistorySample])->String {
  let formatter=ISO8601DateFormatter();var lines=["sample_time_utc,cpu_percent,highest_cpu_celsius,memory_used_bytes,memory_total_bytes,swap_used_bytes,battery_percent,cpu_speed_limit_percent,storage_free_bytes,download_bytes_per_second,upload_bytes_per_second"]
  for row in rows {lines.append(([formatter.string(from:Date(timeIntervalSince1970:row.time))]+row.fields.dropFirst().map{$0.flatMap{$0.isFinite ? String($0):nil} ?? ""}).joined(separator:","))}
  return lines.joined(separator:"\n")+"\n"
 }
}
