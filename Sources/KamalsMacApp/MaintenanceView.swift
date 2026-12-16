import SwiftUI
import AppKit

struct CacheTrashPreview:Identifiable {var url:URL;var bytes:UInt64;var inode:UInt64;var modified:Date?;var id:String{url.path}}
@MainActor final class CareModel:ObservableObject {
 @Published var review:MaintenanceReview?;@Published var disk:DiskHealth?;@Published var busy=false;@Published var error:String?;@Published var completed:String?
 @Published var preview:[CacheTrashPreview]=[];@Published var showingPreview=false
 var cacheRoot:URL {FileManager.default.urls(for:.cachesDirectory,in:.userDomainMask).first!}
 var runningIDs:Set<String>{Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))}
 func inspect(installedIDs:Set<String>){guard !busy else{return};busy=true;error=nil;Task{let result=await Task.detached(priority:.utility){(MaintenanceReader.review(installedIDs:installedIDs),DiskHealthReader.read())}.value;review=result.0;disk=result.1;busy=false}}
 func prepare(names:Set<String>,items:[CacheItem]){
  error=nil;preview=[]
  for item in items where names.contains(item.id) {
   let url=cacheRoot.appendingPathComponent(item.id,isDirectory:true)
   do{try SafeCacheTrash.validate(url,root:cacheRoot,runningBundleIDs:runningIDs);let a=try FileManager.default.attributesOfItem(atPath:url.path);preview.append(CacheTrashPreview(url:url,bytes:item.bytes,inode:(a[.systemFileNumber] as? NSNumber)?.uint64Value ?? 0,modified:a[.modificationDate] as? Date))}
   catch{self.error="Some selected folders cannot be offered for Trash: protected, active, symlinked or unavailable."}
  }
  showingPreview = !preview.isEmpty
 }
 func trashReviewed(){
  var moved=0;error=nil
  for item in preview {
   do{
    let a=try FileManager.default.attributesOfItem(atPath:item.url.path)
    guard item.inode != 0,(a[.systemFileNumber] as? NSNumber)?.uint64Value==item.inode,(a[.modificationDate] as? Date)==item.modified else{throw CocoaError(.fileWriteNoPermission)}
    try SafeCacheTrash.moveToTrash(item.url,root:cacheRoot,runningBundleIDs:runningIDs);moved+=1
   }catch{self.error="Stopped: a folder changed, is active/protected, or could not be moved to Trash. Review again.";break}
  }
  completed="Moved \(moved) reviewed cache folders to macOS Trash. Restore from Trash if needed. Caches may regenerate; moved bytes are not guaranteed space savings."
  preview=[];showingPreview=false
 }
}
struct MaintenanceView:View {
 @EnvironmentObject var monitor:Monitor;@EnvironmentObject var inventory:InventoryModel
 @StateObject private var care=CareModel();@State private var selected:Set<String>=[]
 var body:some View{VStack(alignment:.leading,spacing:18){
  ReleasePanel(title:"Review before you act"){
   Note(text:"Monitoring is read-only. This separate area can move selected user cache folders to Trash after an exact preview and another confirmation. It never clears RAM, deletes system caches, changes settings, disables services or removes app support/preferences. Save work, quit the owning app and confirm a suitable backup before cleanup.")
   Button(care.busy ? "Reviewing…":"Review disk health, startup & possible leftovers"){care.inspect(installedIDs:Set(inventory.programs.apps.map(\.bundleID)))}.disabled(care.busy)
   Note(text:"Uses read-only diskutil information, a bounded launch-configuration/folder review and Time Machine's latest-backup query. Scan Programs first to improve app-ID comparisons. Incomplete discovery is labelled; a candidate is not proof of an unused component.")
   if care.busy{ProgressView()}
  }
  if let disk=care.disk{ReleasePanel(title:"Disk health information"){
   Row(name:"SMART report",value:disk.smart);Row(name:"Backing disk / filesystem",value:disk.device+" / "+disk.filesystem);Note(text:disk.note)
   Button("Open Disk Utility for your review"){NSWorkspace.shared.open(URL(fileURLWithPath:"/System/Applications/Utilities/Disk Utility.app"))}
  }}
  if let review=care.review{
   ReleasePanel(title:"Backup & startup review"){
    Note(text:review.backup);Note(text:"\(review.partial ? "Partial review":"Bounded review finished") · \(review.date.formatted()). Launch configuration presence does not prove running state. Modern login/background items and apps registered elsewhere may be missing.")
    ForEach(review.startup.prefix(30)){item in VStack(alignment:.leading,spacing:4){Text(item.name).font(.headline);Note(text:item.detail);Text(item.id).font(.caption).textSelection(.enabled)}}
   }
   ReleasePanel(title:"Possible app leftovers - review only"){
    if review.leftovers.isEmpty{Note(text:"No candidates found in the limited review. This is not a complete leftover inventory.")}
    ForEach(review.leftovers.prefix(30)){item in VStack(alignment:.leading,spacing:4){Text(item.name).font(.headline);Note(text:item.detail);Button("Reveal candidate in Finder"){NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath:item.id)])}}}
    Note(text:"No automatic removal here. Support files can contain documents, shared data or settings. This app offers Trash only for separately reviewed cache folders below.")
   }
  }
  ReleasePanel(title:"User cache folders to Trash"){
   Button(monitor.scanning ? "Measuring…":"Review cache sizes"){selected=[];monitor.scanCaches()}.disabled(monitor.scanning)
   if let report=monitor.cacheReport{
    Note(text:report.summary)
    ForEach(report.items){item in Toggle(isOn:Binding(get:{selected.contains(item.id)},set:{if $0{selected.insert(item.id)}else{selected.remove(item.id)}})){HStack{Text(item.id).font(.callout);Spacer();Text(bytes(Double(item.bytes))).monospacedDigit().foregroundStyle(cyan)}}.toggleStyle(.checkbox)}
    Button("Preview \(selected.count) selected cache folders…"){care.prepare(names:selected,items:report.items)}.disabled(selected.isEmpty)
   }
   Note(text:"Only direct user-cache folders are eligible. Apple folders, this app's folders, running-app matches, symlinks and nonfolders are blocked again at confirmation. Other apps can use caches for important working state; estimates and app-ID matching are limited. No automatic scheduled cleaning.")
   if let error=care.error{Text(error).foregroundStyle(.orange)}
   if let completed=care.completed{Text(completed).foregroundStyle(cyan)}
  }
 }.sheet(isPresented:$care.showingPreview){VStack(alignment:.leading,spacing:18){Text("Review exact folders before moving to Trash").font(.title2.bold());Note(text:"This is a file-changing action. Save work and quit the owning apps. The folders can be restored from macOS Trash; caches may regenerate. No files are permanently erased.");ScrollView{VStack(alignment:.leading,spacing:14){ForEach(care.preview){item in VStack(alignment:.leading,spacing:4){Text(item.url.path).font(.system(size:11,design:.monospaced)).textSelection(.enabled);Text("Estimated allocated size: "+bytes(Double(item.bytes))).font(.caption).foregroundStyle(cyan)}}}};HStack{Button("Cancel"){care.showingPreview=false};Spacer();Button("Move \(care.preview.count) folders to Trash"){care.trashReviewed();selected=[];monitor.cacheReport=nil}.tint(.orange)}}.padding(26).frame(width:760,height:540).preferredColorScheme(.dark).buttonStyle(NeonButtonStyle())}
 }
}
