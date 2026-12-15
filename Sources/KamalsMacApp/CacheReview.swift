import Foundation
struct CacheItem:Identifiable {var id:String;var bytes:UInt64}
struct CacheReport {var items:[CacheItem];var summary:String}
enum CacheScanner {
 static func scan()->CacheReport {
 guard let root=FileManager.default.urls(for:.cachesDirectory,in:.userDomainMask).first else{return CacheReport(items:[],summary:"User cache location unavailable")}
 let result=StorageScanner.scan(root:root,entryLimit:10000,seconds:3)
 let items=result.groups.prefix(15).map{CacheItem(id:$0.id,bytes:$0.allocated)}
 return CacheReport(items:items,summary:"\(result.partial ? "Partial scan":"Scan finished") · \(result.entries) entries · \(result.errors) inaccessible · \(result.skipped) skipped · top 15 allocated-size groups; shared blocks may be counted more than once")
 }
}
