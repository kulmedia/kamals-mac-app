import SwiftUI
final class CardZoom:ObservableObject { @Published var selected:CardID?;func close(){selected=nil} }
struct EqualHeightRow:Layout {
 var spacing:CGFloat=16
 func sizeThatFits(proposal:ProposedViewSize,subviews:Subviews,cache:inout ())->CGSize {
 guard !subviews.isEmpty else{return .zero};let width=proposal.width ?? 1000;let cell=max(1,(width-spacing*CGFloat(subviews.count-1))/CGFloat(subviews.count));let h=subviews.map{$0.sizeThatFits(ProposedViewSize(width:cell,height:nil)).height}.max() ?? 0;return CGSize(width:width,height:h)
 }
 func placeSubviews(in bounds:CGRect,proposal:ProposedViewSize,subviews:Subviews,cache:inout ()) {guard !subviews.isEmpty else{return};let width=max(1,(bounds.width-spacing*CGFloat(subviews.count-1))/CGFloat(subviews.count));for (i,s) in subviews.enumerated(){s.place(at:CGPoint(x:bounds.minX+CGFloat(i)*(width+spacing),y:bounds.minY),proposal:ProposedViewSize(width:width,height:bounds.height))}}
}
struct ArcMeter:View {
 var value:Double?;var maximum:Double;var color:Color;var symbol:String;var size:CGFloat=52
 var body:some View {ZStack{Circle().trim(from:0,to:0.75).stroke(.white.opacity(0.07),style:StrokeStyle(lineWidth:max(4,size*0.075),lineCap:.round));if let value,maximum>0 {Circle().trim(from:0,to:0.75*min(max(value/maximum,0),1)).stroke(color,style:StrokeStyle(lineWidth:max(4,size*0.075),lineCap:.round))};Image(systemName:symbol).font(.system(size:size*0.34,weight:.medium)).foregroundStyle(value == nil ? .secondary:color).rotationEffect(.degrees(-135))}.rotationEffect(.degrees(135)).frame(width:size,height:size).accessibilityLabel(value.map{"\($0) of \(maximum)"} ?? "Unavailable")}
}
struct CapacityBar:View {
 var value:Double?;var maximum:Double;var color:Color
 var body:some View {GeometryReader{g in ZStack(alignment:.leading){RoundedRectangle(cornerRadius:8).fill(.black.opacity(0.3));if let value,maximum>0 {RoundedRectangle(cornerRadius:6).fill(LinearGradient(colors:[color.opacity(0.5),color],startPoint:.leading,endPoint:.trailing)).padding(2).frame(width:max(4,g.size.width*min(max(value/maximum,0),1)))}}.overlay(RoundedRectangle(cornerRadius:8).stroke(.white.opacity(0.07),lineWidth:1))}.frame(height:15).accessibilityLabel("Capacity meter")}
}
struct ExpandedCardKey:EnvironmentKey {static let defaultValue=false}
extension EnvironmentValues {var expandedCard:Bool {get{self[ExpandedCardKey.self]}set{self[ExpandedCardKey.self]=newValue}}}
struct Instrument:View {
 @Environment(\.expandedCard) var expanded
 var value:Double?;var maximum:Double;var color:Color;var symbol:String;var display:String;var unit:String
 var body:some View {HStack(spacing:14){ArcMeter(value:value,maximum:maximum,color:color,symbol:symbol,size:expanded ? 116:52);Metric(value:display,unit:unit,color:color,size:expanded ? 76:46)}.frame(maxWidth:.infinity,alignment:.leading).padding(expanded ? 24:12).background(.black.opacity(0.17),in:RoundedRectangle(cornerRadius:12,style:.continuous)).overlay(RoundedRectangle(cornerRadius:12,style:.continuous).stroke(.white.opacity(0.04)))}
}
struct CockpitDial:View {
 var value:Double?;var maximum:Double;var label:String;var unit:String;var color:Color
 var body:some View {VStack(spacing:12){ZStack {
 Circle().fill(RadialGradient(colors:[Color(red:0.10,green:0.12,blue:0.16),.black.opacity(0.7)],center:.center,startRadius:0,endRadius:150))
 ForEach(0..<31){i in Rectangle().fill(i%5==0 ? .white.opacity(0.75):.white.opacity(0.22)).frame(width:i%5==0 ? 2:1,height:i%5==0 ? 15:7).offset(y:-105).rotationEffect(.degrees(-135+Double(i)*9))}
 Circle().trim(from:0,to:0.75).stroke(.white.opacity(0.05),lineWidth:8).rotationEffect(.degrees(135)).padding(26)
 if let value {Circle().trim(from:0,to:0.75*min(max(value/maximum,0),1)).stroke(color,style:StrokeStyle(lineWidth:7,lineCap:.round)).rotationEffect(.degrees(135)).padding(26)}
 VStack(spacing:2){Text(value.map{String(format:"%.0f",$0)} ?? "—").font(.system(size:58,weight:.bold,design:.rounded)).monospacedDigit().foregroundStyle(color);Text(unit).font(.caption).foregroundStyle(.secondary)}
 VStack{Spacer();HStack{Text("0");Spacer();Text(String(format:"%.0f",maximum))}.font(.system(size:10,design:.monospaced)).foregroundStyle(.secondary).padding(.horizontal,35).padding(.bottom,25)}
 }.frame(width:226,height:226).overlay(Circle().stroke(.white.opacity(0.07),lineWidth:1)).shadow(color:.black.opacity(0.3),radius:10,y:6)
 Text(label.uppercased()).font(.system(size:11,weight:.semibold,design:.monospaced)).tracking(2).foregroundStyle(.secondary)
 }.frame(maxWidth:.infinity)}
}

struct WiFiTraffic:View {
 var down:Double?;var up:Double?
 var body:some View{HStack(spacing:14){rate(down,label:"DOWNLOAD",symbol:"arrow.down",color:cyan);rate(up,label:"UPLOAD",symbol:"arrow.up",color:purple)}}
 func rate(_ value:Double?,label:String,symbol:String,color:Color)->some View{VStack(alignment:.leading,spacing:5){Label(label,systemImage:symbol).font(.system(size:9,weight:.semibold)).tracking(0.5).foregroundStyle(color);Text(value.map{String(format:"%.2f",$0*8/1_000_000)} ?? "—").font(.system(size:25,weight:.bold,design:.rounded)).monospacedDigit().foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.6);Text("Mbps · current Wi-Fi traffic").font(.system(size:9)).foregroundStyle(muted)}.frame(maxWidth:.infinity,alignment:.leading).padding(10).background(.black.opacity(0.15),in:RoundedRectangle(cornerRadius:10,style:.continuous))}
}
