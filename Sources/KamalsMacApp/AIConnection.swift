import Foundation
import SwiftUI
import AppKit

@MainActor final class AIConnection:ObservableObject {
 @Published var enabled=false
 @Published var scopes:Set<AIDataScope>=[] {didSet{saveChoices()}}
 @Published var processNames=false {didSet{saveChoices()}}
 @Published var status="Sharing is off. No measurements are available to MCP."
 init(){MCPExport.revoke();if let data=LocalPreferences.defaults.data(forKey:"ai.savedChoices"),let saved=try? JSONDecoder().decode(SavedAIChoices.self,from:data){scopes=Set(saved.categories.compactMap(AIDataScope.init(rawValue:)));processNames=saved.processNames && scopes.contains(.processes)}}
 private func saveChoices(){if let data=try? JSONEncoder().encode(SavedAIChoices(categories:scopes.map(\.rawValue).sorted(),processNames:processNames)){LocalPreferences.defaults.set(data,forKey:"ai.savedChoices")}}
 func update(_ monitor:Monitor) {
  guard enabled,!scopes.isEmpty,!monitor.paused,monitor.hasSample,
        Date().timeIntervalSince(monitor.reading.date)<10 else {
   MCPExport.revoke()
   status = !enabled ? "Sharing is off. No measurements are available to MCP." : scopes.isEmpty ? "Choose at least one category to share." : "Waiting for fresh readings. Keep this app open and unpaused."
   return
  }
  do {
   try MCPExport.publish(MCPExport.snapshot(monitor.reading,scopes:scopes,processNames:processNames && scopes.contains(.processes),paused:monitor.paused,cpu:monitor.history,temperatures:monitor.temperatures,memory:monitor.memoryHistory))
   status="Sharing \(scopes.count) selected categories · updated \(monitor.reading.date.formatted(date:.omitted,time:.standard))"
  } catch {MCPExport.revoke();status="Sharing unavailable: the private snapshot could not be saved."}
 }
 var configuration:String {
  let object:[String:Any]=["mcpServers":["kamals-mac-app":["command":Bundle.main.executableURL?.path ?? "/Applications/KamalsMacApp.app/Contents/MacOS/KamalsMacApp","args":["--mcp"]]]]
  return String(decoding:(try? JSONSerialization.data(withJSONObject:object,options:[.prettyPrinted,.sortedKeys,.withoutEscapingSlashes])) ?? Data(),as:UTF8.self)
 }
}

struct AIConnectionView:View {
 @EnvironmentObject var monitor:Monitor
 @EnvironmentObject var ai:AIConnection
 @State private var copied=false
 var body:some View {
  VStack(alignment:.leading,spacing:20){
   VStack(alignment:.leading,spacing:12){
    Label("Your AI. Your choice of data.",systemImage:"lock.shield").font(.title2.bold()).foregroundStyle(cyan)
    Note(text:"Optional MCP connection · no built-in AI model. A compatible AI client can read only the measurements you select below. It cannot run scans, stress tests, commands or repairs through this connection.")
    Toggle("Allow AI access this session",isOn:$ai.enabled).toggleStyle(.switch).tint(purple)
    Text(ai.status).font(.callout).foregroundStyle(ai.enabled ? cyan:muted).fixedSize(horizontal:false,vertical:true)
    Note(text:"Your category and process-name choices are saved locally. Sharing itself always starts off. Turning it off removes the snapshot immediately. Data already received by an AI client cannot be recalled.")
   }.padding(22).background(panel,in:RoundedRectangle(cornerRadius:26)).overlay(RoundedRectangle(cornerRadius:26).stroke(purple.opacity(0.35)))
   VStack(alignment:.leading,spacing:16){
    HStack{Text("Choose what the AI can see").font(.headline);Spacer();Button("Select all"){ai.scopes=Set(AIDataScope.allCases);ai.processNames=false};Button("Deselect all"){ai.scopes=[];ai.processNames=false}}
    Note(text:"Select all includes every category with anonymous process rows. Sharing process names always requires the separate switch below.")
    ForEach(AIDataScope.allCases){scope in
     VStack(alignment:.leading,spacing:5){
      Toggle(scope.title,isOn:Binding(get:{ai.scopes.contains(scope)},set:{if $0{ai.scopes.insert(scope)}else{ai.scopes.remove(scope)}})).font(.body.weight(.semibold)).toggleStyle(.switch).tint(purple)
      Note(text:scope.detail)
     }
     if scope != AIDataScope.allCases.last {Divider().overlay(.white.opacity(0.06))}
    }
    Toggle("Also share process names",isOn:$ai.processNames).toggleStyle(.switch).tint(cyan).disabled(!ai.scopes.contains(.processes))
    Note(text:"Names can reveal which software you use. Without names, rows are labelled Process 1, Process 2, etc.; these labels are not stable identities. Process IDs, paths, Wi-Fi names, IP addresses, file lists and serial numbers are never included.")
   }.padding(22).background(panel,in:RoundedRectangle(cornerRadius:26))
   VStack(alignment:.leading,spacing:12){
    Text("Connect your AI client").font(.headline)
    Note(text:"Install this test app first. Copy this configuration into a client that supports local MCP servers over stdio, then restart its MCP connection. This is an example configuration format; your client’s setup screen may differ. No Python, Node, model download or network port is required by this connection.")
    Text(ai.configuration).font(.system(size:11,design:.monospaced)).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).padding(14).background(.black.opacity(0.25),in:RoundedRectangle(cornerRadius:14))
    Button(copied ? "Copied configuration":"Copy MCP configuration"){NSPasteboard.general.clearContents();NSPasteboard.general.setString(ai.configuration,forType:.string);copied=true}
    Note(text:"For low resource use, the companion reads a small private snapshot on request and never starts its own sensor polling. Keep this app open and unpaused during testing. While sharing is enabled, the existing five-second sampler continues when you switch to your AI client. A crashed app’s last snapshot expires within 20 seconds. Recent graphs require both History and their corresponding category.")
    Note(text:"A local AI model can keep analysis on your Mac. A cloud AI client may send shared data to its provider. Other software running as your macOS user may also access user-owned files; this connection is not a boundary against a compromised account.")
   }.padding(22).background(panel,in:RoundedRectangle(cornerRadius:26))
   VStack(alignment:.leading,spacing:12){Text("First questions to try").font(.headline)
    Text("“Check sharing_status first. Using only the categories I allow, explain any heat, throttling or memory concerns. Quote sample times and say what is unavailable. Recommend checks; make no changes.”").font(.callout).textSelection(.enabled)
    Note(text:"Test privacy too: disable Battery, then ask for charger power. The AI should report that this category is not shared rather than reuse an earlier value. Start a fresh conversation to test what the client can currently access.")
   }.padding(22).background(panel,in:RoundedRectangle(cornerRadius:26))
  }
  .onChange(of:ai.enabled){ai.update(monitor)}
  .onChange(of:ai.scopes){if !ai.scopes.contains(.processes){ai.processNames=false};ai.update(monitor)}
  .onChange(of:ai.processNames){ai.update(monitor)}
 }
}
