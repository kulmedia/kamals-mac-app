import SwiftUI
import Charts
let purple=Color(red:0.73,green:0.53,blue:1)
let cyan=Color(red:0.27,green:0.92,blue:1)
let muted=Color(red:0.64,green:0.69,blue:0.77)
let panel=Color(red:0.075,green:0.09,blue:0.13)
func number(_ value:Double?,_ unit:String="",digits:Int=0)->String{guard let value,value.isFinite else{return "Unavailable"};return String(format:"%.*f",digits,value)+(unit.isEmpty ? "":" "+unit)}
func bytes(_ value:Double?)->String{guard let value,value.isFinite,value>=0,value<Double(Int64.max) else{return "Unavailable"};return ByteCountFormatter.string(fromByteCount:Int64(value),countStyle:.binary)}
struct MarkIcon:View {var body:some View{ZStack{RoundedRectangle(cornerRadius:13,style:.continuous).fill(LinearGradient(colors:[purple,.indigo.opacity(0.5)],startPoint:.topLeading,endPoint:.bottomTrailing));Path{p in p.move(to:CGPoint(x:9,y:33));p.addLines([CGPoint(x:17,y:15),CGPoint(x:25,y:29),CGPoint(x:33,y:11),CGPoint(x:39,y:26)])}.stroke(cyan,style:StrokeStyle(lineWidth:3,lineCap:.round,lineJoin:.round))}.frame(width:48,height:48)}}
struct Metric:View {var value:String;var unit:String;var color:Color = .primary;var size:CGFloat=46
 var body:some View{HStack(alignment:.firstTextBaseline,spacing:5){Text(value).font(.system(size:size,weight:.bold,design:.rounded)).monospacedDigit().foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.48);Text(unit).font(.caption).foregroundStyle(muted).fixedSize()}.accessibilityElement(children:.combine)}
}
struct Row:View {let name:String;let value:String;var color:Color = .primary
 var body:some View{HStack(alignment:.firstTextBaseline){Text(name).foregroundStyle(muted);Spacer(minLength:8);Text(value).fontWeight(.semibold).foregroundStyle(color).multilineTextAlignment(.trailing).monospacedDigit()}.font(.system(size:12))}
}
struct Note:View {var text:String;var body:some View{Text(text).font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)}}
struct GraphSample:Identifiable {var id:Date;var value:Double;var segment:Int}
struct LiveGraph:View {let data:[Point];var color:Color=purple;var ceiling:Double=100
 var samples:[GraphSample]{var segment=0;var previous:Date?;return data.map{p in if let previous,p.id.timeIntervalSince(previous)>15{segment+=1};previous=p.id;return GraphSample(id:p.id,value:p.value,segment:segment)}}
 var body:some View{if data.count>1{Chart(samples){p in LineMark(x:.value("Time",p.id),y:.value("Value",p.value),series:.value("Segment",p.segment)).foregroundStyle(color).lineStyle(StrokeStyle(lineWidth:2.3))}.chartYScale(domain:0...max(ceiling,data.map(\.value).max() ?? ceiling)).chartXAxis{AxisMarks(values:.automatic(desiredCount:3))}.frame(height:88).accessibilityLabel("Real samples since launch; gaps separate inactive periods")}else{Text("Collecting history…").font(.caption).foregroundStyle(muted).frame(height:88)}}
}
enum CardID:String,CaseIterable,Identifiable {
 case programs,antivirus,printers,stress,cpu,temp,fans,battery,memory,traffic,gpu,processCPU,processMemory,processList,memoryBreakdown,swap,advisor,sensorSummary,inventory,sensorStats,volume,folders,largeFiles,wifi,signal,speed,drives,usb,cache,routines,diagnostics,about,platform,privacy
 var id:String{rawValue}
 var title:String{switch self{case .programs:return "Installed programs";case .antivirus:return "Antivirus inventory";case .printers:return "Installed printer queues";case .stress:return "Guarded CPU check";case .cpu:return "CPU & throttling";case .temp:return "Temperatures";case .fans:return "Cooling · both fans";case .battery:return "Battery & charger";case .memory:return "Memory";case .traffic:return "Network traffic";case .gpu:return "GPU activity";case .processCPU:return "Largest process CPU";case .processMemory:return "Largest resident process";case .processList:return "Per-process activity";case .memoryBreakdown:return "Memory breakdown";case .swap:return "Swap & compression";case .advisor:return "Memory advisor";case .sensorSummary:return "Sensor coverage";case .inventory:return "Raw channel inventory";case .sensorStats:return "Session min / max / average";case .volume:return "Storage volume";case .folders:return "Space by folder";case .largeFiles:return "Largest files";case .wifi:return "Wi-Fi link";case .signal:return "Wi-Fi signal";case .speed:return "Internet download estimate";case .drives:return "Mounted drives";case .usb:return "Connected USB devices";case .cache:return "User cache review";case .routines:return "Healthy Mac routines";case .diagnostics:return "Diagnostic export";case .about:return "Code by Kulmedia";case .platform:return "Intel first";case .privacy:return "Local by design"}}
 var caption:String{switch self{case .programs,.antivirus,.printers,.stress,.folders,.largeFiles,.inventory,.cache,.drives,.usb:return "ON DEMAND";case .advisor,.routines:return "GUIDANCE";case .about,.platform,.privacy:return "PROJECT";case .gpu:return "UNAVAILABLE";case .diagnostics:return "REDACTED";case .speed:return "OPTIONAL TEST";case .sensorStats:return "SINCE LAUNCH";default:return "LIVE"}}
}
struct DashboardCard:View {
 let id:CardID;@EnvironmentObject var zoom:CardZoom
 var body:some View{VStack(alignment:.leading,spacing:15){HStack{Text(id.title).font(.system(size:16,weight:.semibold));Spacer();Text(id.caption).font(.system(size:8,weight:.bold)).tracking(0.8).foregroundStyle(muted);Button{zoom.selected=id}label:{Image(systemName:"arrow.up.left.and.arrow.down.right").font(.system(size:10))}.buttonStyle(.borderless).accessibilityLabel("Expand \(id.title)").help("Expand \(id.title)")};CardContents(id:id);Spacer(minLength:0)}.padding(18).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading).background(LinearGradient(colors:[Color(red:0.105,green:0.12,blue:0.165),panel],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:24,style:.continuous)).overlay(RoundedRectangle(cornerRadius:24,style:.continuous).stroke(.white.opacity(0.09),lineWidth:1)).shadow(color:.black.opacity(0.22),radius:8,y:5).contentShape(RoundedRectangle(cornerRadius:24)).onTapGesture{zoom.selected=id}.accessibilityAction(named:"Expand card"){zoom.selected=id}}
}
struct MeterRow:View {var name:String;var value:Double?;var maximum:Double;var display:String;var color:Color=purple
 var body:some View{VStack(spacing:6){Row(name:name,value:display,color:color);CapacityBar(value:value,maximum:maximum,color:color)}}
}
