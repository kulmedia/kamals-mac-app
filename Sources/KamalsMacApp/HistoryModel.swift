import SwiftUI
import AppKit

@MainActor final class HistoryModel:ObservableObject {
 let store=HistoryStore()
 @Published var samples:[HistorySample]=[];@Published var loading=false;@Published var error:String?;@Published var savedAt:Date?
 private var lastWrite:Date?
 func record(_ reading:Reading){guard lastWrite.map({reading.date.timeIntervalSince($0)>=60}) ?? true else{return};lastWrite=reading.date
 Task{do{try await store.append(HistorySample(reading));savedAt=reading.date;error=nil}catch{self.error=error.localizedDescription}}}
 func load(hours:Int){guard !loading else{return};loading=true;Task{do{samples=try await store.read(start:Date().addingTimeInterval(-Double(hours)*3600));error=nil}catch{self.error=error.localizedDescription};loading=false}}
 func exportCSV(hours:Int){guard !loading else{return};loading=true;Task{
  do{let rows=try await store.read(start:Date().addingTimeInterval(-Double(hours)*3600),maximumPoints:HistoryStore.maximumRows,aggregate:false);let csv=HistoryStore.csv(rows)
   let panel=NSSavePanel();panel.nameFieldStringValue="Kamals-Mac-App-history.csv";panel.title="Export \(rows.count) metric samples - review destination";if panel.runModal() == .OK,let url=panel.url{try csv.write(to:url,atomically:true,encoding:.utf8)}
  }catch{self.error=error.localizedDescription};loading=false
 }}
}
