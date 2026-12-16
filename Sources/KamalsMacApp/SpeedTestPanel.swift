import SwiftUI

struct SpeedTestPanel:View {
 @EnvironmentObject var monitor:Monitor
 @EnvironmentObject var network:NetworkModel
 @State private var confirmTest=false
 var body:some View {
  VStack(alignment:.leading,spacing:18){
   HStack{Label("Internet speed over Wi-Fi",systemImage:"speedometer").font(.title2.bold());Spacer();if network.qualityRunning{ProgressView().controlSize(.small)}}
   EqualHeightRow(spacing:14){
    metric("Download",value:network.qualityResult?.downloadMbps,unit:"Mbps",symbol:"arrow.down",color:cyan)
    metric("Upload",value:network.qualityResult?.uploadMbps,unit:"Mbps",symbol:"arrow.up",color:purple)
   }
   EqualHeightRow(spacing:14){
    metric("Idle latency",value:network.qualityResult?.idleLatencyMS,unit:"ms",symbol:"timer",color:cyan)
    metric("Responsiveness",value:network.qualityResult?.responsivenessRPM,unit:"round-trips/min",symbol:"waveform.path",color:purple)
   }
   if let result=network.qualityResult {Row(name:result.partial ? "Partial result":"Measured",value:result.date.formatted());Row(name:"Wi-Fi interface",value:result.interface)}
   Note(text:"Uses macOS’s built-in networkQuality tester on Wi-Fi. It uploads and downloads generated test traffic to the service selected by macOS. The service sees your IP and request metadata. It may use substantial data and briefly affect calls or other activity; it is not a 5 MB test.")
   HStack(spacing:12){
    Button(network.qualityRunning ? "Testing Wi-Fi…":"Run Wi-Fi speed test"){confirmTest=true}.disabled(network.qualityRunning || network.running || monitor.reading.wifi.powered != true || !WiFiSpeedParser.validInterface(monitor.reading.wifi.name))
    if network.qualityRunning{Button("Stop test"){network.cancelQuality()}}
   }
   if let error=network.qualityError{Text(error).font(.callout).foregroundStyle(.orange)}
   Note(text:"45-second limit. Only available values appear; a short or interrupted run may not produce results. Idle latency is not an ICMP ping. Responsiveness measures transactions under load; it is separate from Mbps and fan RPM. Link speed and normal traffic remain separate readings.")
   Label("No test-download files to clean up",systemImage:"trash").font(.callout.weight(.semibold)).foregroundStyle(cyan)
   Note(text:"The app streams payloads without saving downloaded test files. Only these small result figures remain in memory until you quit; there is no payload file to move to macOS Trash. MCP cannot start a test and does not receive these results.")
   Divider().padding(.vertical,4)
   Text("Smaller download estimate").font(.headline)
   HStack{Metric(value:number(network.result?.mbps,digits:1),unit:"Mbps",color:cyan);Spacer();Button(network.running ? "Downloading…":"Run 5 MB estimate"){network.start()}.disabled(network.running || network.qualityRunning);if network.running{Button("Stop"){network.cancel()}}}
   if let result=network.result {Row(name:"Measured / duration",value:result.date.formatted()+" / "+number(result.seconds,"s",digits:2))}
   if let error=network.error{Text(error).font(.caption).foregroundStyle(.orange)}
   Note(text:"This smaller option uses the default network route, which may be Ethernet or VPN. It contacts speed.cloudflare.com and downloads 5 MB in memory. Cloudflare receives your IP and request metadata. No upload test or app telemetry is sent. It includes connection overhead and may understate fast links. Neither option runs automatically or guarantees ISP speeds.")
  }
  .confirmationDialog("Run a Wi-Fi speed test?",isPresented:$confirmTest,titleVisibility:.visible){Button("Start upload and download test"){network.startQuality(interface:monitor.reading.wifi.name)};Button("Cancel",role:.cancel){}}message:{Text("This generated traffic can consume substantial data and occupy your Wi-Fi connection for up to 45 seconds. Avoid metered connections and important calls. Payload files are not saved by the app.")}
 }
 func metric(_ label:String,value:Double?,unit:String,symbol:String,color:Color)->some View {
  VStack(alignment:.leading,spacing:12){Label(label,systemImage:symbol).font(.headline).foregroundStyle(color);Metric(value:value.map{number($0,digits:1)} ?? "—",unit:unit,color:color,size:48);Text(value == nil ? (network.qualityRunning ? "Waiting for a measured result…":"Not measured"):"Measured by macOS").font(.caption).foregroundStyle(muted)}.padding(18).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading).background(.black.opacity(0.18),in:RoundedRectangle(cornerRadius:20)).overlay(RoundedRectangle(cornerRadius:20).stroke(color.opacity(0.22)))
 }
}
