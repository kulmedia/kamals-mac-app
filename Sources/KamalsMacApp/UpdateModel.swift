import Foundation
import SwiftUI
import AppKit

@MainActor final class UpdateModel:ObservableObject {
 @Published var release:AppRelease?;@Published var checking=false;@Published var message="Check for a newer development release.";@Published var available=false
 let currentBuild=(Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String).flatMap(Int.init) ?? 5
 var version:String {Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.5"}
 var architecture:String {
 #if arch(arm64)
 return "arm64"
 #else
 return "x86_64"
 #endif
 }
 func check(automatic:Bool=false){guard !checking else{return};if automatic,Date().timeIntervalSince(LocalPreferences.defaults.object(forKey:"updates.lastCheck") as? Date ?? .distantPast)<86400{return}
 checking=true;LocalPreferences.defaults.set(Date(),forKey:"updates.lastCheck");message="Checking Kulmedia for release information…"
 Task{do{let r=try await UpdateCheck.fetch();available=try r.validate(currentBuild:currentBuild,architecture:architecture,osMajor:ProcessInfo.processInfo.operatingSystemVersion.majorVersion);release=r;LocalPreferences.defaults.set(Date(),forKey:"updates.lastCheck");message=available ? "Version \(r.version) is available.":r.build>currentBuild ? "A newer release is not compatible with this Mac/macOS.":"You have the latest compatible published release."}catch{release=nil;available=false;message=error.localizedDescription};checking=false}}
 func download(){guard available,let release,(try? release.validate(currentBuild:currentBuild,architecture:architecture,osMajor:ProcessInfo.processInfo.operatingSystemVersion.majorVersion))==true else{return};NSWorkspace.shared.open(release.downloadURL)}
}
