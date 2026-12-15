import Foundation
import Combine
import AppKit
import Darwin
struct VolumeDetails {
 var name="Home volume";var format="Unavailable";var total:Double?;var free:Double?;var important:Double?;var opportunistic:Double?;var readOnly=false
 static func read(_ url:URL=FileManager.default.homeDirectoryForCurrentUser)->VolumeDetails {
 var v=VolumeDetails()
 guard let r=try? url.resourceValues(forKeys:[.volumeNameKey,.volumeLocalizedFormatDescriptionKey,.volumeTotalCapacityKey,.volumeAvailableCapacityKey,.volumeAvailableCapacityForImportantUsageKey,.volumeAvailableCapacityForOpportunisticUsageKey,.volumeIsReadOnlyKey]) else{return v}
 v.name=r.volumeName ?? v.name;v.format=r.volumeLocalizedFormatDescription ?? v.format;v.total=r.volumeTotalCapacity.map(Double.init);v.free=r.volumeAvailableCapacity.map(Double.init);v.important=r.volumeAvailableCapacityForImportantUsage.map(Double.init);v.opportunistic=r.volumeAvailableCapacityForOpportunisticUsage.map(Double.init);v.readOnly=r.volumeIsReadOnly ?? false;return v
 }
}
struct FolderUsage:Identifiable {var id:String;var allocated:UInt64;var logical:UInt64;var files:Int;var url:URL}
struct LargeFile:Identifiable {var id:String;var allocated:UInt64;var url:URL}
struct StorageReport {var root:URL;var date=Date();var groups:[FolderUsage];var largest:[LargeFile];var entries:Int;var errors:Int;var skipped:Int;var partial:Bool;var cancelled:Bool}
enum StorageScanner {
 static func scan(root:URL,entryLimit:Int=20000,seconds:Double=5)->StorageReport {
 let fm=FileManager.default
 let canonical=realpath(root.path,nil)
 let rootPath=canonical.map{String(cString:$0)} ?? root.standardizedFileURL.path
 if let canonical{free(canonical)}
 let root=URL(fileURLWithPath:rootPath,isDirectory:true)
 let start=ProcessInfo.processInfo.systemUptime
 var report=StorageReport(root:root,groups:[],largest:[],entries:0,errors:0,skipped:0,partial:false,cancelled:false)
 let keys:Set<URLResourceKey>=[.isDirectoryKey,.isRegularFileKey,.isSymbolicLinkKey,.isUbiquitousItemKey,.fileAllocatedSizeKey,.fileSizeKey]
 guard let e=fm.enumerator(at:root,includingPropertiesForKeys:Array(keys),options:[],errorHandler:{_,_ in report.errors += 1;return true}) else {report.errors=1;report.partial=true;return report}
 var groups:[String:FolderUsage]=[:];var large:[LargeFile]=[]
 for case let file as URL in e {
 if Task.isCancelled {report.cancelled=true;report.partial=true;break}
 if report.entries>=entryLimit || ProcessInfo.processInfo.systemUptime-start>=seconds {report.partial=true;break}
 report.entries += 1
 guard let v=try? file.resourceValues(forKeys:keys) else{report.errors += 1;continue}
 if v.isSymbolicLink==true || v.isUbiquitousItem==true {report.skipped += 1;if v.isDirectory==true{e.skipDescendants()};continue}
 guard file.path.hasPrefix(rootPath+"/") else{report.errors += 1;continue}
 let relative=String(file.path.dropFirst(rootPath.count+1));guard let top=relative.split(separator:"/").first.map(String.init) else{continue}
 if groups[top]==nil {groups[top]=FolderUsage(id:top,allocated:0,logical:0,files:0,url:root.appendingPathComponent(top))}
 guard v.isRegularFile==true else{continue}
 let allocated=UInt64(max(0,v.fileAllocatedSize ?? 0));let logical=UInt64(max(0,v.fileSize ?? 0))
 groups[top]!.allocated += allocated;groups[top]!.logical += logical;groups[top]!.files += 1
 large.append(LargeFile(id:relative,allocated:allocated,url:file));large.sort{$0.allocated>$1.allocated};if large.count>12{large.removeLast()}
 }
 report.groups=groups.values.sorted{$0.allocated>$1.allocated};report.largest=large;report.partial = report.partial || report.errors>0 || report.skipped>0;return report
 }
}
@MainActor final class StorageModel:ObservableObject {
 @Published var volume=VolumeDetails();@Published var report:StorageReport?;@Published var scanning=false
 private var task:Task<StorageReport,Never>?
 func refresh(){volume=VolumeDetails.read()}
 func chooseFolder(){let picker=NSOpenPanel();picker.title="Choose a folder for read-only storage analysis";picker.canChooseDirectories=true;picker.canChooseFiles=false;picker.allowsMultipleSelection=false;picker.directoryURL=FileManager.default.homeDirectoryForCurrentUser
 picker.begin { [weak self] response in if response == .OK,let url=picker.url {self?.scan(url)} }
 }
 func scan(_ url:URL){guard !scanning else{return};scanning=true;let worker=Task.detached(priority:.utility){StorageScanner.scan(root:url)};task=worker;Task {let result=await worker.value;report=result;scanning=false;task=nil}}
 func cancel(){task?.cancel()}
}
