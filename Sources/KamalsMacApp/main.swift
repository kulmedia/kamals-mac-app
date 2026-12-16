import SwiftUI
import AppKit

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
 var window:NSWindow!
 func applicationDidFinishLaunching(_ notification:Notification){
 let menu=NSMenu();let item=NSMenuItem();let appMenu=NSMenu();appMenu.addItem(withTitle:"About Kamal’s Mac App",action:#selector(showAbout),keyEquivalent:"");appMenu.addItem(.separator());appMenu.addItem(withTitle:"Quit Kamal’s Mac App",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q");item.submenu=appMenu;menu.addItem(item);NSApp.mainMenu=menu
 window=NSWindow(contentRect:NSRect(x:0,y:0,width:1380,height:950),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false);window.title="Kamal’s Mac App";window.contentView=NSHostingView(rootView:Dashboard());window.minSize=NSSize(width:1160,height:760);window.setContentSize(NSSize(width:1380,height:950));window.center();window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
 }
 @objc func showAbout(){NSApp.orderFrontStandardAboutPanel(options:[.applicationName:"Kamal’s Mac App",.applicationVersion:"0.4",.credits:NSAttributedString(string:"Code by Kulmedia\nOpen source · MIT License\nIntel Macs first")])}
 func applicationWillTerminate(_ notification:Notification){MCPExport.revoke()}
 func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{true}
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
