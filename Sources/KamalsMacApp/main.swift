import SwiftUI
import Charts
import AppKit

let purple = Color(red:0.66, green:0.49, blue:1)
let cyan = Color(red:0.26, green:0.85, blue:0.91)
let muted = Color(red:0.55, green:0.59, blue:0.67)
let panel = Color(red:0.105, green:0.119, blue:0.15)
struct MarkIcon: View {
 var body: some View { ZStack { RoundedRectangle(cornerRadius:13).fill(LinearGradient(colors:[purple,Color(red:0.24,green:0.2,blue:0.49)],startPoint:.topLeading,endPoint:.bottomTrailing)); Path { p in p.move(to:CGPoint(x:10,y:31)); p.addLine(to:CGPoint(x:17,y:16)); p.addLine(to:CGPoint(x:24,y:29)); p.addLine(to:CGPoint(x:31,y:13)); p.addLine(to:CGPoint(x:38,y:27)) }.stroke(cyan,style:StrokeStyle(lineWidth:3,lineCap:.round,lineJoin:.round)) }.frame(width:48,height:48) }
}
struct Card<Content: View>: View {
 let title: String; var caption: String = "LIVE"; @ViewBuilder let content: Content
 var body: some View { VStack(alignment:.leading,spacing:13) { HStack { Text(title).font(.system(size:14,weight:.semibold)); Spacer(); Text(caption).font(.system(size:9,weight:.bold)).tracking(1).foregroundStyle(muted) }; content }.padding(18).frame(maxWidth:.infinity,alignment:.topLeading).background(Color(nsColor:.controlBackgroundColor),in:RoundedRectangle(cornerRadius:16)).overlay(RoundedRectangle(cornerRadius:16).stroke(.white.opacity(0.055))) }
}
struct Metric: View {
 var value: String; var unit: String; var color: Color = .primary
 var body: some View { HStack(alignment:.firstTextBaseline,spacing:5) { Text(value).font(.system(size:33,weight:.medium,design:.rounded)).foregroundStyle(color); Text(unit).font(.system(size:12)).foregroundStyle(muted) } }
}
struct Row: View { let name: String; let value: String; var color: Color = .primary
 var body: some View { HStack { Text(name).foregroundStyle(muted); Spacer(); Text(value).foregroundStyle(color).monospacedDigit() }.font(.system(size:12)) } }
@MainActor final class Monitor: ObservableObject {
 @Published var reading=Reading(); @Published var history:[Point]=[]; @Published var temperatures:[Point]=[]
 @Published var inventory:[SensorReading]=[]; @Published var inventoryDate:Date?; @Published var discovering=false
 @Published var cacheReport:CacheReport?; @Published var scanning=false; @Published var paused=false; @Published var busy=false
 private let collector=Collector();private var timer:Timer?
 func start() { guard timer==nil else{return};refresh();timer=Timer.scheduledTimer(withTimeInterval:5,repeats:true) { [weak self] _ in Task { @MainActor in guard let self,!self.paused,NSApp.isActive else{return};self.refresh() } };timer?.tolerance=1 }
 func refresh() {guard !busy else{return};busy=true;Task {let value=await collector.collect();reading=value
 if let cpu=value.cpu {history.append(Point(id:value.date,value:cpu))};if history.count>720 {history.removeFirst(history.count-720)}
 if let temp=hottestCPU(value) {temperatures.append(Point(id:value.date,value:temp))};if temperatures.count>720 {temperatures.removeFirst(temperatures.count-720)};busy=false }
 }
 func scanCaches() {guard !scanning else{return};scanning=true;Task {cacheReport=await Task.detached(priority:.utility){CacheScanner.scan()}.value;scanning=false}}
 func discover() {guard !discovering else{return};discovering=true;Task{inventory=await collector.inventory();inventoryDate=Date();discovering=false}}
}
func number(_ value:Double?,_ unit:String="",digits:Int=0)->String {guard let value else{return "Unavailable"};return String(format:"%.*f",digits,value)+(unit.isEmpty ? "":" "+unit)}
func bytes(_ value:Double?)->String {guard let value else{return "Unavailable"};return ByteCountFormatter.string(fromByteCount:Int64(value),countStyle:.binary)}
struct LiveGraph: View {
 let data:[Point];var color:Color=purple;var ceiling:Double=100
 var body:some View {if data.count>1 {Chart(data){p in LineMark(x:.value("Time",p.id),y:.value("Value",p.value)).foregroundStyle(color).lineStyle(StrokeStyle(lineWidth:1.8))}.chartYScale(domain:0...ceiling).chartXAxis {AxisMarks(values:.automatic(desiredCount:3))}.frame(height:85).accessibilityLabel("Live history since launch")}else{Text("Collecting history…").font(.caption).foregroundStyle(.secondary).frame(height:85)}}
}
struct Dashboard: View {
 @StateObject private var monitor=Monitor();@State private var selection="Overview"
 var r:Reading {monitor.reading}
 var body:some View {
 NavigationSplitView {
 VStack(alignment:.leading){HStack {MarkIcon();Text("Kamal’s Mac App").font(.title2.weight(.semibold))}.padding()
 List(selection:$selection){ForEach(["Overview","Sensors","Activity","Health","About"],id:\.self){Text($0).tag($0)}}.listStyle(.sidebar)
 Text(r.model).font(.caption).foregroundStyle(.secondary).padding(.horizontal)
 Label("Read-only · Intel first",systemImage:"lock.shield").font(.caption).foregroundStyle(cyan).padding()
 }.navigationSplitViewColumnWidth(min:190,ideal:218)
 } detail: {
 ScrollView {VStack(alignment:.leading,spacing:18){
 HStack {VStack(alignment:.leading,spacing:5){Text(selection=="Overview" ? "Your Mac, at a glance.":selection).font(.largeTitle.weight(.semibold));Text("Local readings · no system changes").foregroundStyle(.secondary)};Spacer()
 if selection != "About" {Button(monitor.paused ? "Resume":"Pause"){monitor.paused.toggle()};Button{monitor.refresh()}label:{Image(systemName:"arrow.clockwise")}.disabled(monitor.busy).help("Refresh readings")}}
 if selection != "About" {Text(monitor.paused ? "Paused · showing last readings":"5-second readings while active · processes every 15 seconds · pauses when inactive").font(.caption).foregroundStyle(.secondary)
 HStack {Circle().fill(monitor.paused ? .orange:cyan).frame(width:6,height:6);Text(r.date,style:.time);Text("Last sample · — means unavailable, never simulated").foregroundStyle(.secondary)}.font(.caption)}
 switch selection {case "Sensors":sensorPage;case "Activity":activity;case "Health":health;case "About":about;default:overview}
 }.padding(24).frame(maxWidth:1400,alignment:.leading)}
 .background(Color(nsColor:.windowBackgroundColor))
 }.frame(minWidth:1050,minHeight:740).onAppear{monitor.start()}
 }
 var overview:some View {VStack(spacing:16){
 HStack(alignment:.top,spacing:16){
 Card(title:"CPU & throttling"){Metric(value:number(r.cpu),unit:"% load");Row(name:"macOS speed limit",value:number(r.cpuLimit,"%"),color:(r.cpuLimit ?? 100)<100 ? .orange:.primary);Row(name:"Thermal pressure",value:r.thermal);LiveGraph(data:monitor.history);Text("A speed limit is not proof of a thermal cause.").font(.caption).foregroundStyle(.secondary)}
 Card(title:"Temperatures"){Metric(value:number(hottestCPU(r)),unit:"°C · highest CPU probe",color:.orange);sensor("CPU proximity","TC0P");sensor("GPU proximity","TG0P");sensor("GPU probe · TGDD","TGDD");sensor("Battery probe","TB0T");Text("Highest of the valid TC probes sampled, not proximity alone.").font(.caption).foregroundStyle(.secondary);LiveGraph(data:monitor.temperatures,color:.orange,ceiling:125)}
 Card(title:"Cooling · both fans"){sensor("Fan 0 · reported RPM","F0Ac");sensor("Fan 1 · reported RPM","F1Ac");sensor("Fan 0 · maximum","F0Mx");sensor("Fan 1 · maximum","F1Mx");Label("System managed",systemImage:"fanblades").foregroundStyle(cyan);Text("Fan numbering follows firmware. Physical left/right mapping awaits verification.").font(.caption).foregroundStyle(.secondary)}
 }
 HStack(alignment:.top,spacing:16){battery;Card(title:"Memory"){Metric(value:bytes(r.memory),unit:"");Row(name:"Physical total",value:bytes(r.totalMemory));Row(name:"Compressed",value:bytes(r.compressed));Text("Used = active + wired + compressor. Not an Activity Monitor memory pressure reading.").font(.caption).foregroundStyle(.secondary)};Card(title:"Storage & network"){Row(name:"Home volume free",value:bytes(r.storageFree));Row(name:"Volume capacity",value:bytes(r.storageTotal));Row(name:"Network down",value:r.networkDown.map{bytes($0)+"/s"} ?? "Unavailable");Row(name:"Network up",value:r.networkUp.map{bytes($0)+"/s"} ?? "Unavailable");Text("Network: active en* interfaces only; excludes VPN/loopback. Disk throughput: unavailable.").font(.caption).foregroundStyle(.secondary)}}
 Card(title:"GPU",caption:"UNAVAILABLE"){Text("GPU utilisation and power are not yet connected. No inferred or simulated values.").foregroundStyle(.secondary)}
 activity
 }}
 var battery:some View {Card(title:"Battery & charger"){Metric(value:number(r.battery),unit:"%");Row(name:"State",value:r.batteryState);Row(name:"Condition (macOS)",value:r.batteryHealth);Row(name:"Cycle count",value:number(r.cycles));Row(name:"Adapter reported",value:number(r.adapterWatts,"W"),color:cyan);Row(name:"Battery power",value:number(r.batteryWatts,"W",digits:1));Text("Adapter watts are macOS-reported capability, not measured draw or a verified USB-C contract. Battery power: positive charging, negative discharging. The 87 W label is historical context only.").font(.caption).foregroundStyle(.secondary)}}
 var activity:some View {Card(title:"Per-process activity",caption:"15-SECOND SAMPLES"){Text(r.processStatus).font(.caption).foregroundStyle(.secondary)
 if let date=r.processDate {Text("Sampled \(date.formatted(date:.omitted,time:.standard))").font(.caption).foregroundStyle(.secondary)}
 HStack{Text("Process / PID");Spacer();Text("CPU %       Memory")}.font(.caption).foregroundStyle(.secondary)
 ForEach(processRows){p in HStack{Text(p.name).lineLimit(1);Text("\(p.id)").foregroundStyle(.secondary);Spacer();Text(number(p.cpu,digits:1)).monospacedDigit().frame(width:85,alignment:.trailing);Text(bytes(Double(p.memory))).frame(width:90,alignment:.trailing)}.font(.callout)}
 ForEach(["Bitdefender","Contacts sync"],id:\.self){name in if !r.processes.contains(where:{matches($0.name,name)}) {Row(name:name,value:"Not observed / inaccessible")}}
 Text("Names identify processes, not the cause of their work. Scan type and sync cause are unknown. No quit or disable controls.").font(.caption).foregroundStyle(.secondary)
 }}
 func matches(_ value:String,_ target:String)->Bool {let s=value.lowercased();return target=="Bitdefender" ? s.contains("bitdefender") || s.contains("bdldaemon"):s.contains("contact") || s.contains("addressbook")}
 var processRows:[ProcessReading] {let watched=r.processes.filter{matches($0.name,"Bitdefender") || matches($0.name,"Contacts sync")};let ids=Set(watched.map(\.id));return Array(watched.prefix(12))+Array(r.processes.filter{!ids.contains($0.id)}.prefix(10))}
 func sensor(_ name:String,_ key:String)->some View {let s=r.sensors.first{$0.id==key};return Row(name:name,value:number(s?.value,s?.unit ?? ""))}
 var sensorPage:some View {VStack(alignment:.leading,spacing:16){Text("Intel AppleSMC · read-only access: \(r.smcAvailable ? "connected":"unavailable or denied")").foregroundStyle(.secondary)
 Button(monitor.discovering ? "Discovering…":"Discover temperature & fan channels"){monitor.discover()}.disabled(monitor.discovering)
 Text("Discovery runs on demand. Raw keys are shown without guessing component names. Unsupported encodings are unavailable; this is not a complete map of every hardware sensor.").font(.callout).foregroundStyle(.secondary)
 if let date=monitor.inventoryDate {Text("Inventory snapshot: \(date.formatted())").font(.caption)}
 if monitor.inventory.isEmpty {Text("No inventory yet, or no readable channels found.").foregroundStyle(.secondary)}
 ForEach(monitor.inventory){s in Row(name:s.id,value:number(s.value,s.unit,digits:1))}
 }}
 var health:some View {VStack(alignment:.leading,spacing:16){battery
 Card(title:"Storage review",caption:"READ-ONLY"){Row(name:"Available on home volume",value:bytes(r.storageFree));Text("Space review and explicit file selection will come before cache cleanup. No folders are scanned or deleted in the background.")}
 Card(title:"Cache review",caption:"ON DEMAND · NO DELETION") {
 Text("Scan your user cache folder with a 10,000-entry / 3-second limit. Results are estimates; protected locations and symlinks are skipped.").font(.callout)
 Button(monitor.scanning ? "Scanning…":"Review user cache sizes"){monitor.scanCaches()}.disabled(monitor.scanning)
 if let report=monitor.cacheReport {Text(report.summary).font(.caption).foregroundStyle(.secondary);ForEach(report.items){item in Row(name:item.id,value:bytes(Double(item.bytes)))};Text("No cache clear action is enabled yet. Exact paths, app ownership and a final removal review are required before adding deletion.").font(.caption).foregroundStyle(.secondary)}
 }
 Card(title:"Healthy Mac routines",caption:"GUIDANCE"){ForEach(["Review sustained heat alongside CPU limits, charger capability and active processes.","Review battery condition and cycle count; avoid treating cache clearing as battery maintenance.","Review free storage, backup status and unneeded files before choosing removal.","Use Disk Utility First Aid for a specific disk problem after backing up; no automatic repair.","Cache clearing, app leftovers and index rebuilding are planned, user-reviewed tools. No automatic cleaning or settings changes."],id:\.self){Text($0).font(.callout)}}
 Card(title:"OnyX feature review",caption:"RESEARCH"){Text("Installed OnyX 4.8.5 reviewed through its bundled help. Candidates: cache size review, volume information, file checksums and diagnostic logs. Spotlight, Launch Services and Mail rebuilding belong in an advanced, explicit repair flow. Settings tweaks, snapshot deletion and blanket cache clearing are excluded from automatic routines.").font(.callout)}
 }}
 var about:some View {VStack(alignment:.leading,spacing:20){MarkIcon();Text("Kamal’s Mac App").font(.largeTitle.bold());Text("Code by Kulmedia").font(.title2).foregroundStyle(purple);Text("An open-source, local-first Mac health dashboard. Intel Macs first; Apple silicon support planned through a separate sensor provider.");Text("Version 0.2 · MIT License").foregroundStyle(.secondary);Text("Native SwiftUI + Swift Charts. No analytics, cloud service, privileged helper, login item or background daemon. Live readings are best-effort and clearly marked when unavailable.").font(.callout);Text("Uses macOS Mach, libproc, power-source APIs and an experimental read-only Intel AppleSMC provider. Initial temperature, fan and power reads verified on MacBookPro15,1; wider validation is ongoing.").font(.callout).foregroundStyle(.secondary)}}
}
@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
 var window:NSWindow!
 func applicationDidFinishLaunching(_ notification:Notification){
 let menu=NSMenu();let item=NSMenuItem();let appMenu=NSMenu();appMenu.addItem(withTitle:"About Kamal’s Mac App",action:#selector(showAbout),keyEquivalent:"");appMenu.addItem(.separator());appMenu.addItem(withTitle:"Quit Kamal’s Mac App",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q");item.submenu=appMenu;menu.addItem(item);NSApp.mainMenu=menu
 window=NSWindow(contentRect:NSRect(x:0,y:0,width:1320,height:920),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false);window.title="Kamal’s Mac App";window.contentView=NSHostingView(rootView:Dashboard());window.center();window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
 }
 @objc func showAbout(){NSApp.orderFrontStandardAboutPanel(options:[.applicationName:"Kamal’s Mac App",.applicationVersion:"0.2",.credits:NSAttributedString(string:"Code by Kulmedia\nOpen source · MIT License\nIntel Macs first")])}
 func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{true}
}
if CommandLine.arguments.contains("--probe") {
 let semaphore=DispatchSemaphore(value:0)
 Task.detached {let collector=Collector();_ = await collector.collect();try? await Task.sleep(nanoseconds:1_000_000_000);_ = await collector.collect();try? await Task.sleep(nanoseconds:1_000_000_000);_ = await collector.collect();try? await Task.sleep(nanoseconds:1_000_000_000);var reading=await collector.collect();reading.processes=Array(reading.processes.prefix(20));let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys];if let data=try? encoder.encode(reading){FileHandle.standardOutput.write(data)};semaphore.signal()}
 semaphore.wait()
} else {
 MainActor.assumeIsolated {let app=NSApplication.shared;let delegate=AppDelegate();app.delegate=delegate;app.setActivationPolicy(.regular);app.run()}
}
