import Foundation
import Combine
import MacHealthCore
struct InstalledProgram:Identifiable {var id:String;var name:String;var version:String;var bundleID:String;var source:String}
struct ProgramSnapshot {var date=Date();var apps:[InstalledProgram]=[];var partial=false;var errors=0}
enum ProgramReader {
 static func read(roots customRoots:[(String,String)]?=nil)->ProgramSnapshot {
 var r=ProgramSnapshot();let fm=FileManager.default;let start=ProcessInfo.processInfo.systemUptime;var count=0;var seen=Set<String>()
 let roots=customRoots ?? [("/Applications","Applications"),("/System/Applications","System"),("/System/Library/CoreServices","System helpers"),(fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path,"User")]
 for (path,source) in roots {
 let root=URL(fileURLWithPath:path,isDirectory:true);guard fm.fileExists(atPath:path) else{continue}
 guard let iterator=fm.enumerator(at:root,includingPropertiesForKeys:[.isDirectoryKey,.isSymbolicLinkKey],options:[.skipsHiddenFiles],errorHandler:{_,_ in r.errors+=1;return true}) else{r.errors+=1;continue}
 for case let url as URL in iterator {count+=1;if count>10000 || ProcessInfo.processInfo.systemUptime-start>6 {r.partial=true;break}
 guard url.pathExtension.lowercased()=="app" else{continue};iterator.skipDescendants();guard !seen.contains(url.path) else{continue};seen.insert(url.path)
 let plist=url.appendingPathComponent("Contents/Info.plist");var info:[String:Any]=[:];if let data=try? Data(contentsOf:plist,options:.mappedIfSafe),data.count<2_000_000,let parsed=(try? PropertyListSerialization.propertyList(from:data,format:nil)) as? [String:Any]{info=parsed}else{r.errors+=1}
 r.apps.append(InstalledProgram(id:url.path,name:(info["CFBundleDisplayName"] as? String) ?? (info["CFBundleName"] as? String) ?? url.deletingPathExtension().lastPathComponent,version:(info["CFBundleShortVersionString"] as? String) ?? (info["CFBundleVersion"] as? String) ?? "Unknown",bundleID:info["CFBundleIdentifier"] as? String ?? "Unknown",source:source))
 };if r.partial{break}
 };r.apps.sort{$0.name.localizedStandardCompare($1.name) == .orderedAscending};r.partial = r.partial || r.errors>0;return r
 }
}
struct ProgramSizes {var allocated:[String:Double]=[:];var partial=true;var cancelled=false;var date=Date()}
final class ProgramOutput:@unchecked Sendable {
 private let lock=NSLock();private var data=Data()
 func append(_ chunk:Data){lock.lock();defer{lock.unlock()};if data.count<2_000_000{data.append(chunk.prefix(2_000_000-data.count))}}
 func snapshot()->Data{lock.lock();defer{lock.unlock()};return data}
}
enum ProgramSizeReader {
 static func read(_ apps:[InstalledProgram])->ProgramSizes {
 guard !apps.isEmpty else{return ProgramSizes(partial:false)}
 let process=Process();process.executableURL=URL(fileURLWithPath:"/usr/bin/du");process.arguments=["-sk"]+apps.map(\.id);process.qualityOfService = .utility
 let output=Pipe();let errors=Pipe();process.standardOutput=output;process.standardError=errors
 let capturedOutput=ProgramOutput()
 output.fileHandleForReading.readabilityHandler={handle in capturedOutput.append(handle.availableData)}
 errors.fileHandleForReading.readabilityHandler={handle in _ = handle.availableData}
 do{try process.run()}catch{return ProgramSizes()}
 let start=ProcessInfo.processInfo.systemUptime;var cancelled=false
 while process.isRunning {if Task.isCancelled || ProcessInfo.processInfo.systemUptime-start>20 {cancelled=Task.isCancelled;process.terminate();break};Thread.sleep(forTimeInterval:0.05)}
 process.waitUntilExit();output.fileHandleForReading.readabilityHandler=nil;errors.fileHandleForReading.readabilityHandler=nil
 let tail=output.fileHandleForReading.readDataToEndOfFile();capturedOutput.append(tail);let captured=capturedOutput.snapshot()
 var sizes:[String:Double]=[:]
 for line in String(decoding:captured,as:UTF8.self).split(separator:"\n") {let fields=line.split(separator:"\t",maxSplits:1,omittingEmptySubsequences:false);if fields.count==2,let kb=Double(fields[0]),kb>=0 {sizes[String(fields[1])]=kb*1024}}
 return ProgramSizes(allocated:sizes,partial:sizes.count<apps.count || process.terminationStatus != 0,cancelled:cancelled)
 }
}
struct PrinterQueue:Identifiable {var id:String;var info:String;var isDefault:Bool;var state:String}
enum PrinterReader {
 static func read()->(queues:[PrinterQueue],available:Bool) {var buffer=[MMPrinter](repeating:MMPrinter(),count:128);let n=mm_printers(&buffer,128);guard n>=0 else{return ([],false)};let queues=buffer.prefix(Int(n)).map{var p=$0;let name=withUnsafePointer(to:&p.name){$0.withMemoryRebound(to:CChar.self,capacity:256){String(cString:$0)}};let info=withUnsafePointer(to:&p.info){$0.withMemoryRebound(to:CChar.self,capacity:256){String(cString:$0)}};return PrinterQueue(id:name,info:info,isDefault:p.is_default != 0,state:[3:"Idle",4:"Printing",5:"Stopped"][Int(p.state)] ?? "Unknown")};return (queues,true)}
}
enum AntivirusInventory {
 static func vendor(_ app:InstalledProgram)->String? {let text=(app.name+" "+app.bundleID).lowercased();let vendors=[("bitdefender","Bitdefender"),("malwarebytes","Malwarebytes"),("avast","Avast"),("sophos","Sophos"),("norton","Norton"),("symantec","Norton / Symantec"),("mcafee","McAfee"),("eset","ESET"),("intego","Intego"),("clamxav","ClamXAV"),("kaspersky","Kaspersky"),("trendmicro","Trend Micro"),("crowdstrike","CrowdStrike"),("sentinelone","SentinelOne")];return vendors.first{text.contains($0.0)}?.1}
}
@MainActor final class InventoryModel:ObservableObject {
 @Published var programs=ProgramSnapshot();@Published var printers:[PrinterQueue]=[];@Published var programRefreshing=false;@Published var printerRefreshing=false;@Published var sizes:ProgramSizes?;@Published var measuring=false;@Published var printerDate:Date?;@Published var printerAvailable:Bool?;@Published var programDate:Date?
 private var sizeTask:Task<ProgramSizes,Never>?
 func refreshPrograms(measureSizes:Bool=false){guard !programRefreshing,!measuring else{return};programRefreshing=true;Task{programs=await Task.detached(priority:.utility){ProgramReader.read()}.value;sizes=nil;programDate=Date();programRefreshing=false;if measureSizes{measure()}}}
 func measure(){guard !measuring else{return};let existing=sizes?.partial==false ? [:]:(sizes?.allocated ?? [:]);let pending=programs.apps.filter{existing[$0.id]==nil};guard !pending.isEmpty else{return};measuring=true;let worker=Task.detached(priority:.utility){ProgramSizeReader.read(pending)};sizeTask=worker;Task{var result=await worker.value;result.allocated.merge(existing){new,_ in new};result.partial=result.allocated.count<programs.apps.count;sizes=result;measuring=false;sizeTask=nil}}
 func cancel(){sizeTask?.cancel()}
 func refreshPrinters(){guard !printerRefreshing else{return};printerRefreshing=true;Task{let result=await Task.detached(priority:.utility){PrinterReader.read()}.value;printers=result.queues;printerAvailable=result.available;printerDate=Date();printerRefreshing=false}}
}
