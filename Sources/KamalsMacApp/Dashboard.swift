import SwiftUI
import AppKit
struct Dashboard:View {
 @ObservedObject var monitor:Monitor;@StateObject var zoom=CardZoom();@StateObject var storage=StorageModel();@StateObject var network=NetworkModel();@StateObject var devices=DeviceModel()
 @StateObject var inventory=InventoryModel();@StateObject var stress=StressModel()
 @State var selection="Overview";@State var mode="Cockpit"
 let symbols=["History":"chart.xyaxis.line","Alerts":"bell.badge","Settings":"slider.horizontal.3","Updates":"arrow.down.circle","Maintenance":"wrench.and.screwdriver","Overview":"square.grid.2x2","Activity":"waveform.path.ecg","Memory":"memorychip","Sensors":"thermometer.medium","Storage":"internaldrive","Network":"wifi","Devices":"externaldrive.connected.to.line.below","Health":"heart.text.square","Diagnostics":"doc.text.magnifyingglass","About":"info.circle","Programs":"square.stack.3d.up","Printers":"printer","Antivirus":"shield.lefthalf.filled","CPU check":"gauge.with.dots.needle.100percent"]
 var body:some View {
 NavigationSplitView {
 VStack(alignment:.leading,spacing:16){HStack(spacing:10){MarkIcon();Text("Kamal’s\nMac App").font(.system(size:19,weight:.semibold))}.padding(.horizontal,16).padding(.top,20)
 List(selection:$selection){Section("MONITOR"){ForEach(["Overview","Activity","Memory","Sensors","History","Alerts"],id:\.self){item in nav(item)}};Section("MAC CARE"){ForEach(["Storage","Network","Devices","Programs","Printers","Antivirus","Health","Maintenance","CPU check"],id:\.self){item in nav(item)}};Section("PROJECT"){ForEach(["AI connection","Diagnostics","Settings","Updates","About"],id:\.self){nav($0)}}}.listStyle(.sidebar)
 VStack(alignment:.leading,spacing:7){Label("Read-only monitoring",systemImage:"lock.shield").foregroundStyle(cyan);Text(monitor.reading.model);Text("Code by Kulmedia · 0.5")}.font(.caption).foregroundStyle(muted).padding(18)
 }.navigationSplitViewColumnWidth(min:200,ideal:225,max:265)
 } detail: {
 ScrollView {VStack(alignment:.leading,spacing:20){header
 HStack(spacing:8){Circle().fill(monitor.paused ? .orange:cyan).frame(width:5,height:5);Text(monitor.hasSample ? monitor.reading.date.formatted(date:.omitted,time:.standard):"Waiting for first reading");Text(monitor.paused ? "Paused":"Local readings · no simulated values").foregroundStyle(muted);Spacer()}.font(.caption)
 page
 Text("5-second sampling while active, AI sharing or optional background mode is enabled · processes every third sample · capped history · unavailable sensors stay unavailable").font(.system(size:10)).foregroundStyle(muted)
 }.padding(26).frame(maxWidth:1500,alignment:.leading)}.background(Color(red:0.035,green:0.045,blue:0.065))
 }
 .frame(minWidth:1160,minHeight:760).buttonStyle(NeonButtonStyle()).preferredColorScheme(.dark).tint(purple).accessibilityHidden(zoom.selected != nil)
 .overlay{if let selected=zoom.selected{expanded(selected)}}
 .environmentObject(monitor).environmentObject(zoom).environmentObject(storage).environmentObject(network).environmentObject(devices).environmentObject(inventory).environmentObject(stress)
 .environmentObject(monitor.preferences).environmentObject(monitor.localHistory).environmentObject(monitor.alerts).environmentObject(monitor.updates)
 .onAppear{monitor.start();storage.refresh()}
 .onReceive(NotificationCenter.default.publisher(for:NSApplication.willTerminateNotification)){_ in network.stopAll()}
 .onChange(of:monitor.paused){monitor.ai.update(monitor);monitor.alerts.reset()}
 .onReceive(NotificationCenter.default.publisher(for:Notification.Name("KamalNavigate"))){notification in if let page=notification.object as? String{selection=page}}
 .onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)){_ in monitor.refresh()}
 .onChange(of:selection){ zoom.close();if selection=="Storage"{storage.refresh()}}
 }
 func nav(_ item:String)->some View{Label(item,systemImage:item=="AI connection" ? "point.3.connected.trianglepath.dotted" : symbols[item] ?? "circle").padding(.vertical,5).tag(item)}
 var header:some View{HStack(alignment:.center,spacing:16){VStack(alignment:.leading,spacing:5){Text(selection=="Overview" ? (mode=="Cockpit" ? "Mac cockpit.":"Your Mac, at a glance."):selection=="Network" ? "Wi-Fi & internet.":selection=="Devices" ? "Drives & devices.":selection+".").font(.system(size:30,weight:.bold)).fixedSize(horizontal:false,vertical:true);Text(subtitle).font(.callout).foregroundStyle(muted)}.frame(maxWidth:.infinity,alignment:.leading);DashboardControls(mode:$mode,paused:$monitor.paused,showLayouts:selection=="Overview",refreshing:monitor.busy){monitor.refresh()}}}
 var subtitle:String{switch selection{case "Memory":return "RAM, swap and the processes using them.";case "Storage":return "Volume capacity, folders and the files taking space.";case "Network":return "Link speed, current traffic and optional Wi-Fi speed tests.";case "Devices":return "Mounted volumes and connected USB devices.";case "Sensors":return "Sources, raw channels and session statistics.";case "Diagnostics":return "Preview a redacted report before saving it.";case "History":return "Bounded local history, comparisons and CSV export.";case "Alerts":return "Your thresholds, with missing data kept unavailable.";case "Maintenance":return "Review first. File changes require a separate confirmation.";case "Settings":return "Local preferences and optional background monitoring.";case "Updates":return "Check, review and choose when to install.";case "About":return "Open source. Intel first. Code by Kulmedia.";default:return "Observe first. No system changes."}}
 @ViewBuilder var page:some View{switch selection{
 case "History":LocalHistoryView()
 case "Alerts":AlertsView()
 case "Settings":PreferencesView()
 case "Updates":UpdatesView()
 case "Maintenance":MaintenanceView()
 case "AI connection":AIConnectionView().environmentObject(monitor.ai)
 case "Overview":if mode=="Cockpit"{cockpit}else{rows([.cpu,.temp,.fans]);rows([.battery,.memory,.volume]);rows([.wifi,.traffic,.gpu])}
 case "Programs":card(.programs)
 case "Printers":card(.printers)
 case "Antivirus":card(.antivirus)
 case "CPU check":card(.stress)
 case "Activity":rows([.processCPU,.processMemory,.memory]);card(.processList)
 case "Memory":rows([.memory,.swap,.processMemory]);rows([.memoryBreakdown,.advisor]);card(.processList)
 case "Sensors":rows([.temp,.fans,.sensorSummary]);card(.sensorStats);card(.inventory)
 case "Storage":rows([.volume,.drives]);card(.folders);card(.largeFiles)
 case "Network":rows([.wifi,.signal,.traffic]);card(.speed)
 case "Devices":rows([.drives,.usb]);card(.platform)
 case "Health":rows([.battery,.volume]);rows([.advisor,.cache]);card(.routines)
 case "Diagnostics":card(.diagnostics)
 default:card(.about);rows([.platform,.privacy])
 }}
 func rows(_ ids:[CardID])->some View{EqualHeightRow(spacing:16){ForEach(ids){card($0)}}}
 func card(_ id:CardID)->some View{DashboardCard(id:id)}
 var cockpit:some View{VStack(spacing:18){EqualHeightRow(spacing:12){dial(.cpu,value:monitor.reading.cpu,maximum:100,label:"CPU load",unit:"%",color:purple);dial(.temp,value:hottestCPU(monitor.reading),maximum:125,label:"Highest CPU probe",unit:"°C",color:.orange);dial(.memory,value:monitor.reading.memory.map{$0/monitor.reading.totalMemory*100},maximum:100,label:"RAM in use",unit:"%",color:cyan)}.padding(20).background(panel,in:RoundedRectangle(cornerRadius:30,style:.continuous)).overlay(RoundedRectangle(cornerRadius:30,style:.continuous).stroke(.white.opacity(0.07)))
 rows([.fans,.battery,.wifi]);rows([.cpu,.volume]);card(.advisor)}}
 func dial(_ id:CardID,value:Double?,maximum:Double,label:String,unit:String,color:Color)->some View{Button{zoom.selected=id}label:{CockpitDial(value:value,maximum:maximum,label:label,unit:unit,color:color)}.buttonStyle(.plain).help("Expand \(id.title)")}
 func expanded(_ id:CardID)->some View{GeometryReader{g in ZStack{Color.black.opacity(0.72).contentShape(Rectangle()).onTapGesture{zoom.close()}
 VStack(alignment:.leading,spacing:18){HStack{VStack(alignment:.leading,spacing:4){Text(id.title).font(.title.bold());Text("Live detail · same source as the dashboard").font(.caption).foregroundStyle(muted)};Spacer();Button{zoom.close()}label:{Label("Close",systemImage:"xmark")}.buttonStyle(NeonButtonStyle()).keyboardShortcut(.cancelAction)}
 ScrollView{VStack(alignment:.leading,spacing:20){CardContents(id:id)}.environment(\.expandedCard,true).frame(maxWidth:.infinity,alignment:.leading).padding(2)}
 }.padding(26).frame(width:max(600,g.size.width-100),height:max(550,g.size.height-100)).background(LinearGradient(colors:[Color(red:0.105,green:0.12,blue:0.165),panel],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:30,style:.continuous)).overlay(RoundedRectangle(cornerRadius:30,style:.continuous).stroke(purple.opacity(0.35))).shadow(color:.black.opacity(0.5),radius:20,y:10)
 }.frame(width:g.size.width,height:g.size.height).buttonStyle(NeonButtonStyle())}}
}
