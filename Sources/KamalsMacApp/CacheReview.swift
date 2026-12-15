import Foundation
struct CacheItem: Identifiable {var id:String;var bytes:UInt64}
struct CacheReport {var items:[CacheItem];var summary:String}
enum CacheScanner {
 static func scan() -> CacheReport {
 let fm=FileManager.default
 guard let root=fm.urls(for:.cachesDirectory,in:.userDomainMask).first else{return CacheReport(items:[],summary:"User cache location unavailable")}
 let keys:Set<URLResourceKey>=[.isRegularFileKey,.isSymbolicLinkKey,.isDirectoryKey,.fileAllocatedSizeKey]
 var errors=0
 guard let iterator=fm.enumerator(at:root,includingPropertiesForKeys:Array(keys),options:[.skipsPackageDescendants],errorHandler:{_,_ in errors += 1;return true}) else{return CacheReport(items:[],summary:"User caches inaccessible")}
 let start=ProcessInfo.processInfo.systemUptime;var count=0;var totals:[String:UInt64]=[:];var limited=false
 for case let file as URL in iterator {
 count += 1
 if count>10000 || ProcessInfo.processInfo.systemUptime-start>3 {limited=true;break}
 guard let v=try? file.resourceValues(forKeys:keys) else{errors += 1;continue}
 if v.isSymbolicLink==true {iterator.skipDescendants();continue}
 guard v.isRegularFile==true,let size=v.fileAllocatedSize else{continue}
 let relative=String(file.path.dropFirst(root.path.count+1));let group=relative.split(separator:"/").first.map(String.init) ?? relative
 totals[group,default:0] += UInt64(max(0,size))
 }
 let items=totals.map{CacheItem(id:$0.key,bytes:$0.value)}.sorted{$0.bytes>$1.bytes}
 return CacheReport(items:Array(items.prefix(15)),summary:"\(limited ? "Partial scan (limit reached)":"Scan finished") · \(count) entries · \(errors) inaccessible · allocated bytes, may include shared blocks · top 15 shown")
 }
}
