import SwiftUI
import Charts
import AppKit

struct ReleasePanel<Content:View>:View {
 var title:String;@ViewBuilder var content:()->Content
 var body:some View{VStack(alignment:.leading,spacing:16){Text(title).font(.title2.bold()).foregroundStyle(cyan);content()}.padding(22).frame(maxWidth:.infinity,alignment:.leading).background(panel,in:RoundedRectangle(cornerRadius:26)).overlay(RoundedRectangle(cornerRadius:26).stroke(purple.opacity(0.22))).shadow(color:.black.opacity(0.15),radius:8,y:4)}
}
struct LocalHistoryView:View {
 @EnvironmentObject var model:HistoryModel;@EnvironmentObject var preferences:AppPreferences
 @State private var hours=24
 struct PlotSample:Identifiable {var sample:HistorySample;var segment:Int;var id:Double{sample.time}}
 var plotted:[PlotSample]{var segment=0;var previous:HistorySample?;let interval=max(60,Double(hours)*3600/719);return model.samples.map{sample in if let previous,sample.time-previous.time>interval*2.5 || previous.cpu==nil || previous.temperature==nil || previous.memoryUsed==nil || previous.battery==nil{segment+=1};previous=sample;return PlotSample(sample:sample,segment:segment)}}
 var body:some View{VStack(alignment:.leading,spacing:18){
  ReleasePanel(title:"Your Mac over time"){
   HStack{Picker("Time range",selection:$hours){Text("1 hour").tag(1);Text("24 hours").tag(24);Text("7 days").tag(168);Text("30 days").tag(720)}.frame(maxWidth:330);Button("Refresh"){model.load(hours:hours)}.disabled(model.loading);Spacer();Button("Export raw samples to CSV…"){model.exportCSV(hours:hours)}.disabled(model.loading || model.samples.isEmpty)}
   Toggle("Save local history",isOn:$preferences.saveHistory).toggleStyle(.switch).tint(purple)
   Note(text:"One metric sample per minute while sampling runs. Up to 30 days / 43,200 rows in a bounded local SQLite database. Charts use bucket averages with at most 720 points; gaps are not filled. CSV exports available raw rows in the selected period. No process names, file lists, network names or addresses are stored.")
   if let saved=model.savedAt{Row(name:"Last saved this session",value:saved.formatted())}
   if model.loading{ProgressView("Reading local metrics…")}
   if let error=model.error{Text(error).foregroundStyle(.orange)}
  }
  ReleasePanel(title:"CPU & temperature"){
   Chart{ForEach(plotted){point in let s=point.sample;if let cpu=s.cpu{if plotted.count==1{PointMark(x:.value("Time",Date(timeIntervalSince1970:s.time)),y:.value("CPU %",cpu)).foregroundStyle(purple)};LineMark(x:.value("Time",Date(timeIntervalSince1970:s.time)),y:.value("CPU %",cpu),series:.value("Series","CPU %-\(point.segment)")).foregroundStyle(purple)};if let temp=s.temperature{if plotted.count==1{PointMark(x:.value("Time",Date(timeIntervalSince1970:s.time)),y:.value("°C",temp)).foregroundStyle(cyan)};LineMark(x:.value("Time",Date(timeIntervalSince1970:s.time)),y:.value("°C",temp),series:.value("Series","CPU °C-\(point.segment)")).foregroundStyle(cyan)}}}.chartLegend(.hidden).frame(height:210)
   Note(text:"Purple: CPU percent. Cyan: highest available CPU probe in °C. These units are distinct; the shared chart scale is a visual comparison, not a safe temperature range.")
  }
  ReleasePanel(title:"Memory, swap & battery"){
   Chart{ForEach(plotted){point in let s=point.sample;if let used=s.memoryUsed,let total=s.memoryTotal,total>0{if plotted.count==1{PointMark(x:.value("Time",Date(timeIntervalSince1970:s.time)),y:.value("Percent",used/total*100)).foregroundStyle(purple)};LineMark(x:.value("Time",Date(timeIntervalSince1970:s.time)),y:.value("Percent",used/total*100),series:.value("Series","Estimated memory %-\(point.segment)")).foregroundStyle(purple)};if let b=s.battery{if plotted.count==1{PointMark(x:.value("Time",Date(timeIntervalSince1970:s.time)),y:.value("Percent",b)).foregroundStyle(cyan)};LineMark(x:.value("Time",Date(timeIntervalSince1970:s.time)),y:.value("Percent",b),series:.value("Series","Battery %-\(point.segment)")).foregroundStyle(cyan)}}}.chartLegend(.hidden).chartYScale(domain:0...100).frame(height:190)
   Note(text:"Purple: estimated RAM use. Cyan: battery percentage. Unavailable values remain gaps. Swap, storage and traffic are available in the CSV; existing swap alone does not establish pressure.")
  }
  if model.samples.isEmpty{Note(text:"No saved samples in this period yet. Enable history and use the app for a few minutes. Background collection requires the explicit menu bar/background setting or an active AI-sharing session.")}
 }.onAppear{model.load(hours:hours)}.onChange(of:hours){model.load(hours:hours)}
 }
}
struct AlertsView:View {
 @EnvironmentObject var model:AlertModel;@EnvironmentObject var preferences:AppPreferences
 var body:some View{VStack(alignment:.leading,spacing:18){ReleasePanel(title:"Alerts you control"){
  Toggle("Enable in-app alerts",isOn:$preferences.alerts).toggleStyle(.switch).tint(purple)
  threshold("Highest CPU probe",value:$preferences.thresholds.temperature,range:60...110,unit:"°C")
  threshold("Battery at or below",value:$preferences.thresholds.battery,range:5...50,unit:"%")
  threshold("Free storage at or below",value:$preferences.thresholds.freeGiB,range:1...100,unit:"GiB")
  threshold("Overall CPU at or above",value:$preferences.thresholds.cpu,range:50...100,unit:"%")
  Toggle("Send macOS notifications",isOn:$preferences.systemNotifications).toggleStyle(.switch).tint(cyan).onChange(of:preferences.systemNotifications){if preferences.systemNotifications{model.requestPermission()}}
  Note(text:model.notificationStatus)
  Note(text:"Rules require three consecutive valid samples and have a ten-minute cooldown per rule. Missing/stale data cannot trigger a measurement rule. Thermal pressure is also observed. Thresholds are your notification preferences, not hardware safety limits. Alerts run only while sampling runs; closing/quitting behaviour is controlled in Settings.")
 };ReleasePanel(title:"This session"){
  if model.entries.isEmpty{Note(text:"No alerts triggered in this session. This is not a clean bill of health.")}
  ForEach(model.entries){entry in VStack(alignment:.leading,spacing:5){Text(entry.title).font(.headline);Note(text:entry.date.formatted()+" · "+entry.detail);Divider()}}
 }}}
 func threshold(_ name:String,value:Binding<Double>,range:ClosedRange<Double>,unit:String)->some View{VStack(alignment:.leading,spacing:5){Row(name:name,value:number(value.wrappedValue,unit));Slider(value:value,in:range,step:1).tint(purple)}}
}
struct UpdatesView:View {
 @EnvironmentObject var model:UpdateModel;@EnvironmentObject var preferences:AppPreferences
 var body:some View{ReleasePanel(title:"Keep your app current"){
  Metric(value:model.version,unit:"installed development build",color:purple)
  Text(model.message).font(.headline)
  HStack{Button(model.checking ? "Checking…":"Check for updates…"){model.check()}.disabled(model.checking);if model.available{Button("Download installer…"){model.download()}};Link("Project downloads",destination:URL(string:"https://kulmedia.com/kamals-mac-app/")!)}
  Toggle("Check at most once a day while the app is running",isOn:$preferences.automaticUpdates).toggleStyle(.switch).tint(purple)
  Note(text:"Checks contact kulmedia.com for a small release file; the site receives your IP/request metadata. No measurements or inventories are uploaded. Checks are off by default. You choose whether to download and install; the app does not silently replace itself or change system settings.")
  if let r=model.release{Text("Release \(r.version)").font(.headline);Text(r.notes).font(.callout).textSelection(.enabled);Row(name:"Installer size",value:bytes(Double(r.bytes)));Row(name:"Signing",value:r.signed ? "Publisher reports signed":"Unsigned development installer");DisclosureGroup("Published SHA-256"){Text(r.sha256).font(.system(size:10,design:.monospaced)).textSelection(.enabled)}}
  Note(text:"This updater checks versions and opens the approved download URL. The manifest checksum is published for verification; this is not a cryptographic in-app installer or Sparkle auto-updater. Signed/notarised installation is pending a developer identity. First install this updater-enabled build manually.")
 }}
}
struct PreferencesView:View {
 @EnvironmentObject var preferences:AppPreferences
 var body:some View{VStack(alignment:.leading,spacing:18){ReleasePanel(title:"Lightweight by choice"){
  Toggle("Show menu bar monitor",isOn:$preferences.menuBar).toggleStyle(.switch).tint(purple)
  Toggle("Continue sampling when the window is closed/inactive",isOn:$preferences.background).toggleStyle(.switch).tint(cyan).disabled(!preferences.menuBar)
  Toggle("Save one local metric sample per minute",isOn:$preferences.saveHistory).toggleStyle(.switch).tint(purple)
  Note(text:"Menu bar and background mode are opt-in. The same five-second sampler supplies every screen, history, alerts and AI sharing; no duplicate collector is started. Quit always stops monitoring. With background mode off, inactive sampling pauses unless you explicitly enable AI sharing.")
 };ReleasePanel(title:"Local preferences & privacy"){
  Note(text:"Your category/name choices, alert thresholds and app preferences are stored locally. MCP sharing itself always starts off. History stores only numeric system metrics and dates; AI conversations, process names, file inventories, network names and test-download payloads are not recorded. History is not automatically exposed through MCP; its History choice still shares only the limited recent session graphs.")
  Text("Code by Kulmedia").font(.headline).foregroundStyle(cyan)
 }}}
}
