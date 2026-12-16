import SwiftUI
import AppKit
import Combine

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
 var window:NSWindow!
 let monitor=Monitor();var statusItem:NSStatusItem?;var subscriptions:Set<AnyCancellable>=[]
 func applicationDidFinishLaunching(_ notification:Notification){
 let menu=NSMenu();let item=NSMenuItem();let appMenu=NSMenu();appMenu.addItem(withTitle:"About Kamal’s Mac App",action:#selector(showAbout),keyEquivalent:"");appMenu.addItem(withTitle:"Check for Updates…",action:#selector(showUpdates),keyEquivalent:"");appMenu.addItem(.separator());appMenu.addItem(withTitle:"Quit Kamal’s Mac App",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q");item.submenu=appMenu;menu.addItem(item);NSApp.mainMenu=menu
 window=NSWindow(contentRect:NSRect(x:0,y:0,width:1380,height:950),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false);window.title="Kamal’s Mac App";window.contentView=NSHostingView(rootView:Dashboard(monitor:monitor));window.delegate=self;window.isReleasedWhenClosed=false;window.minSize=NSSize(width:1160,height:760);window.setContentSize(NSSize(width:1380,height:950));window.center();window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
 monitor.preferences.objectWillChange.sink{[weak self] _ in Task{@MainActor in self?.configureMenuBar()}}.store(in:&subscriptions)
 monitor.$reading.sink{[weak self] reading in self?.refreshStatus(reading)}.store(in:&subscriptions)
 configureMenuBar()
 }
 @objc func showAbout(){NSApp.orderFrontStandardAboutPanel(options:[.applicationName:"Kamal’s Mac App",.applicationVersion:"0.5",.credits:NSAttributedString(string:"Code by Kulmedia\nOpen source · MIT License\nIntel Macs first")])}
 @objc func showWindow(){window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)}
 @objc func showUpdates(){showWindow();NotificationCenter.default.post(name:Notification.Name("KamalNavigate"),object:"Updates");monitor.updates.check()}
 @objc func togglePause(){monitor.paused.toggle();monitor.ai.update(monitor);monitor.alerts.reset();configureMenuBar()}
 func configureMenuBar(){
  guard monitor.preferences.menuBar else{if let statusItem{NSStatusBar.system.removeStatusItem(statusItem);self.statusItem=nil};return}
  if statusItem==nil{statusItem=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)}
  let menu=NSMenu();let show=menu.addItem(withTitle:"Show Kamal’s Mac App",action:#selector(showWindow),keyEquivalent:"");show.target=self
  let pause=menu.addItem(withTitle:monitor.paused ? "Resume sampling":"Pause sampling",action:#selector(togglePause),keyEquivalent:"");pause.target=self
  let update=menu.addItem(withTitle:"Check for Updates…",action:#selector(showUpdates),keyEquivalent:"");update.target=self
  menu.addItem(.separator());menu.addItem(withTitle:"Quit",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"");statusItem?.menu=menu;refreshStatus(monitor.reading)
 }
 func refreshStatus(_ r:Reading){guard let button=statusItem?.button else{return};button.title="CPU \(number(r.cpu,"%")) · RAM \(number(r.memory.map{$0/r.totalMemory*100},"%"))";button.font = .monospacedDigitSystemFont(ofSize:11,weight:.medium);button.toolTip="Kamal’s Mac App · \(monitor.paused ? "Paused":r.date.formatted())\n"+(monitor.preferences.keepMonitoring ? "Background sampling enabled":"Inactive sampling pauses unless AI sharing is on")}
 func windowShouldClose(_ sender:NSWindow)->Bool{if monitor.preferences.keepMonitoring{sender.orderOut(nil);return false};return true}
 func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool{showWindow();return true}
 func applicationWillTerminate(_ notification:Notification){MCPExport.revoke()}
 func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{!monitor.preferences.keepMonitoring}
}
if CommandLine.arguments.contains("--mcp") {
 MCPServer.run()
} else if CommandLine.arguments.contains("--probe") {
 let semaphore=DispatchSemaphore(value:0)
 Task.detached {let collector=Collector();_ = await collector.collect();try? await Task.sleep(nanoseconds:1_000_000_000);_ = await collector.collect();try? await Task.sleep(nanoseconds:1_000_000_000);_ = await collector.collect();try? await Task.sleep(nanoseconds:1_000_000_000);var reading=await collector.collect();reading.processes=Array(reading.processes.prefix(20));let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys];if let data=try? encoder.encode(reading){FileHandle.standardOutput.write(data)};semaphore.signal()}
 semaphore.wait()
} else {
 MainActor.assumeIsolated {let app=NSApplication.shared;let delegate=AppDelegate();app.delegate=delegate;app.setActivationPolicy(.regular);app.run()}
}
