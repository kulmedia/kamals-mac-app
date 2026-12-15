import SwiftUI
struct DashboardControls:View {
 @Binding var mode:String;@Binding var paused:Bool
 var showLayouts:Bool;var refreshing:Bool;var refresh:()->Void
 var body:some View {HStack(spacing:10){
 if showLayouts {HStack(spacing:3){choice("Dashboard","square.grid.2x2.fill");choice("Cockpit","gauge.with.dots.needle.50percent")}.padding(4).background(.black.opacity(0.24),in:RoundedRectangle(cornerRadius:13,style:.continuous)).overlay(RoundedRectangle(cornerRadius:13,style:.continuous).stroke(purple.opacity(0.30),lineWidth:1));Rectangle().fill(purple.opacity(0.22)).frame(width:1,height:24)}
 Button{paused.toggle()}label:{Label(paused ? "Resume":"Pause",systemImage:paused ? "play.fill":"pause.fill").font(.system(size:12,weight:.semibold)).foregroundStyle(cyan).padding(.horizontal,11).frame(height:33).background(cyan.opacity(0.08),in:RoundedRectangle(cornerRadius:10,style:.continuous)).overlay(RoundedRectangle(cornerRadius:10,style:.continuous).stroke(cyan.opacity(paused ? 0.7:0.25),lineWidth:1))}.buttonStyle(.plain).help(paused ? "Resume active sampling":"Pause sampling")
 Button(action:refresh){Image(systemName:"arrow.clockwise").font(.system(size:13,weight:.semibold)).foregroundStyle(cyan).frame(width:33,height:33).background(cyan.opacity(0.08),in:Circle()).overlay(Circle().stroke(cyan.opacity(0.30),lineWidth:1))}.buttonStyle(.plain).disabled(refreshing).opacity(refreshing ? 0.45:1).accessibilityLabel("Refresh live readings").help("Refresh live readings")
 }.padding(6).background(Color(red:0.065,green:0.075,blue:0.11),in:RoundedRectangle(cornerRadius:18,style:.continuous)).overlay(RoundedRectangle(cornerRadius:18,style:.continuous).stroke(LinearGradient(colors:[purple.opacity(0.45),cyan.opacity(0.18)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1)).shadow(color:purple.opacity(0.10),radius:5,y:2).fixedSize().accessibilityElement(children:.contain).accessibilityLabel("Dashboard controls")}
 func choice(_ label:String,_ symbol:String)->some View {let selected=mode==label;return Button{mode=label}label:{Label(label,systemImage:symbol).font(.system(size:12,weight:selected ? .bold:.medium)).foregroundStyle(selected ? purple:muted).padding(.horizontal,10).frame(height:30).background(selected ? purple.opacity(0.18):.clear,in:RoundedRectangle(cornerRadius:10,style:.continuous)).overlay(RoundedRectangle(cornerRadius:10,style:.continuous).stroke(selected ? purple.opacity(0.50):.clear,lineWidth:1))}.buttonStyle(.plain).accessibilityLabel(label+" layout").accessibilityValue(selected ? "Selected":"Not selected").accessibilityAddTraits(selected ? [.isSelected]:[])}
}

struct NeonButtonStyle:ButtonStyle {
 @Environment(\.isEnabled) private var enabled
 var color:Color=cyan
 func makeBody(configuration:Configuration)->some View{configuration.label.font(.system(size:12,weight:.semibold)).foregroundStyle(color).padding(.horizontal,13).padding(.vertical,9).background(color.opacity(configuration.isPressed ? 0.20:0.08),in:RoundedRectangle(cornerRadius:11,style:.continuous)).overlay(RoundedRectangle(cornerRadius:11,style:.continuous).stroke(color.opacity(configuration.isPressed ? 0.75:0.38),lineWidth:1)).shadow(color:color.opacity(0.08),radius:4,y:1).opacity(enabled ? 1:0.4)}
}
