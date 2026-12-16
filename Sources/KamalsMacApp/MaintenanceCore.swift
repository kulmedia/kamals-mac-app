import Foundation
import Darwin

struct CommandResult {var data:Data;var status:Int32;var timedOut:Bool}
enum ReadOnlyCommand {
 static func run(_ executable:String,_ arguments:[String],seconds:Double=8)->CommandResult? {
  let p=Process();p.executableURL=URL(fileURLWithPath:executable);p.arguments=arguments;p.qualityOfService = .utility
  let output=Pipe(),errors=Pipe(),capture=ProgramOutput();p.standardOutput=output;p.standardError=errors
  output.fileHandleForReading.readabilityHandler={capture.append($0.availableData)};errors.fileHandleForReading.readabilityHandler={_ = $0.availableData}
  defer{output.fileHandleForReading.readabilityHandler=nil;errors.fileHandleForReading.readabilityHandler=nil}
  do{try p.run()}catch{return nil}
  let start=ProcessInfo.processInfo.systemUptime;var terminated:Double?;var timedOut=false
  while p.isRunning {
   let elapsed=ProcessInfo.processInfo.systemUptime-start
   if Task.isCancelled || elapsed>seconds {timedOut=true;if terminated==nil{terminated=elapsed;p.terminate()}else if elapsed-terminated!>1,p.isRunning{_ = kill(p.processIdentifier,SIGKILL)}}
   Thread.sleep(forTimeInterval:0.05)
  }
  p.waitUntilExit();output.fileHandleForReading.readabilityHandler=nil;errors.fileHandleForReading.readabilityHandler=nil;capture.append(output.fileHandleForReading.readDataToEndOfFile())
  return CommandResult(data:capture.snapshot(),status:p.terminationStatus,timedOut:timedOut)
 }
}
struct DiskHealth {var date=Date();var smart="Unavailable";var filesystem="Unavailable";var device="Unavailable";var note="No comprehensive hardware health test was performed."}
enum DiskHealthReader {
 static func read()->DiskHealth {
  var r=DiskHealth()
  func info(_ disk:String)->[String:Any]?{guard let output=ReadOnlyCommand.run("/usr/sbin/diskutil",["info","-plist",disk],seconds:3),output.status==0,!output.timedOut else{return nil};return (try? PropertyListSerialization.propertyList(from:output.data,format:nil)) as? [String:Any]}
  guard let root=info("/") else{return r}
  r.filesystem=(root["FilesystemType"] as? String) ?? "Unavailable"
  var candidate=(root["ParentWholeDisk"] as? String) ?? (root["DeviceIdentifier"] as? String)
  if let stores=root["APFSPhysicalStores"] as? [[String:Any]],let store=stores.first?["DeviceIdentifier"] as? String {candidate=store}
  if let disk=candidate,disk.range(of:"^disk[0-9]+(s[0-9]+)*$",options:.regularExpression) != nil,let details=info(disk){
   let whole=details["ParentWholeDisk"] as? String
   let physical=whole.flatMap{info($0)} ?? details
   r.device=physical["DeviceIdentifier"] as? String ?? disk;r.smart=physical["SMARTStatus"] as? String ?? "Unavailable / unsupported"
  }
  r.note="Read-only diskutil information for the startup volume/backing disk. SMART may be unavailable for APFS, NVMe, external adapters or access restrictions. A Verified status does not rule out failure. No First Aid or repair ran."
  return r
 }
}
struct ReviewItem:Identifiable {var id:String;var name:String;var detail:String}
struct MaintenanceReview {var date=Date();var startup:[ReviewItem]=[];var leftovers:[ReviewItem]=[];var backup="Not checked";var partial=false}
enum MaintenanceReader {
 static func review(installedIDs:Set<String>,home:URL=FileManager.default.homeDirectoryForCurrentUser)->MaintenanceReview {
  let fm=FileManager.default;var result=MaintenanceReview();let began=ProcessInfo.processInfo.systemUptime
  for folder in [home.appendingPathComponent("Library/LaunchAgents"),URL(fileURLWithPath:"/Library/LaunchAgents"),URL(fileURLWithPath:"/Library/LaunchDaemons")] {
   let files=(try? fm.contentsOfDirectory(at:folder,includingPropertiesForKeys:[.isSymbolicLinkKey],options:.skipsHiddenFiles)) ?? []
   for file in files.prefix(200) where file.pathExtension=="plist" {
    guard ProcessInfo.processInfo.systemUptime-began<4 else{result.partial=true;break}
    guard let meta=try? file.resourceValues(forKeys:[.isSymbolicLinkKey,.fileSizeKey]),meta.isSymbolicLink != true,(meta.fileSize ?? Int.max)<262_144,let data=try? Data(contentsOf:file),data.count<262_144,let d=(try? PropertyListSerialization.propertyList(from:data,format:nil)) as? [String:Any] else{continue}
    result.startup.append(ReviewItem(id:file.path,name:d["Label"] as? String ?? file.lastPathComponent,detail:"\(folder.lastPathComponent) configuration · presence does not prove it is running"))
   };if files.count>200{result.partial=true}
  }
  for name in (installedIDs.isEmpty ? [] : ["Caches","Application Support"]) {
   let folder=home.appendingPathComponent("Library/"+name);let files=(try? fm.contentsOfDirectory(at:folder,includingPropertiesForKeys:[.isDirectoryKey,.isSymbolicLinkKey],options:.skipsHiddenFiles)) ?? []
   for file in files.prefix(500) {let id=file.lastPathComponent
    guard ProcessInfo.processInfo.systemUptime-began<6 else{result.partial=true;break}
    guard id.hasPrefix("com."),!id.hasPrefix("com.apple."),!id.hasPrefix("com.kulmedia."),!installedIDs.contains(id),(try? file.resourceValues(forKeys:[.isSymbolicLinkKey]).isSymbolicLink) != true else{continue}
    if result.leftovers.count<100{result.leftovers.append(ReviewItem(id:file.path,name:id,detail:"No exact match in the supplied app inventory · may belong to a helper, app elsewhere or shared component; review only"))}
   };if files.count>500{result.partial=true}
  }
  if let backup=ReadOnlyCommand.run("/usr/bin/tmutil",["latestbackup"],seconds:3),backup.status==0,!backup.data.isEmpty {result.backup="Time Machine reports a latest backup. This does not verify its contents or restorability."}else{result.backup="Latest Time Machine backup unavailable; not proof that no backup exists. Check your backup tool manually."}
  return result
 }
}
enum SafeCacheTrash {
 static func validate(_ candidate:URL,root:URL,runningBundleIDs:Set<String>,ownBundleID:String="com.kulmedia.kamalsmacapp")throws {
  let path=candidate.standardizedFileURL,base=root.standardizedFileURL
  guard path.deletingLastPathComponent()==base,path != base,path.path==path.resolvingSymlinksInPath().path,
        base.path==base.resolvingSymlinksInPath().path,!path.lastPathComponent.hasPrefix("com.apple."),!path.lastPathComponent.hasPrefix(ownBundleID),
        !runningBundleIDs.contains(where:{path.lastPathComponent==$0 || path.lastPathComponent.hasPrefix($0+".")}),path.lastPathComponent.contains("."),!path.lastPathComponent.hasPrefix(".") else{throw CocoaError(.fileWriteNoPermission)}
  let v=try path.resourceValues(forKeys:[.isDirectoryKey,.isSymbolicLinkKey]);guard v.isDirectory==true,v.isSymbolicLink != true else{throw CocoaError(.fileWriteNoPermission)}
  let attributes=try FileManager.default.attributesOfItem(atPath:path.path)
  guard (attributes[.ownerAccountID] as? NSNumber)?.uint32Value==getuid() else{throw CocoaError(.fileWriteNoPermission)}
 }
 static func moveToTrash(_ candidate:URL,root:URL,runningBundleIDs:Set<String>)throws {
  try validate(candidate,root:root,runningBundleIDs:runningBundleIDs)
  try FileManager.default.trashItem(at:candidate,resultingItemURL:nil)
 }
}
