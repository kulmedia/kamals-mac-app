import Foundation
import SwiftUI

enum LocalPreferences {static let defaults = UserDefaults()}

@MainActor final class AppPreferences:ObservableObject {
 private let defaults:UserDefaults
 @Published var saveHistory:Bool {didSet{defaults.set(saveHistory,forKey:"history.enabled")}}
 @Published var menuBar:Bool {didSet{defaults.set(menuBar,forKey:"menubar.enabled")}}
 @Published var background:Bool {didSet{defaults.set(background,forKey:"monitor.background")}}
 @Published var alerts:Bool {didSet{defaults.set(alerts,forKey:"alerts.enabled")}}
 @Published var systemNotifications:Bool {didSet{defaults.set(systemNotifications,forKey:"alerts.notifications")}}
 @Published var automaticUpdates:Bool {didSet{defaults.set(automaticUpdates,forKey:"updates.automatic")}}
 @Published var thresholds:AlertPreferences {didSet{if let data=try? JSONEncoder().encode(thresholds){defaults.set(data,forKey:"alerts.thresholds")}}}
 init(defaults:UserDefaults = LocalPreferences.defaults){
  self.defaults=defaults
  saveHistory=defaults.object(forKey:"history.enabled") as? Bool ?? true
  menuBar=defaults.bool(forKey:"menubar.enabled");background=defaults.bool(forKey:"monitor.background");alerts=defaults.bool(forKey:"alerts.enabled");systemNotifications=defaults.bool(forKey:"alerts.notifications");automaticUpdates=defaults.bool(forKey:"updates.automatic")
  thresholds=defaults.data(forKey:"alerts.thresholds").flatMap{try? JSONDecoder().decode(AlertPreferences.self,from:$0)} ?? AlertPreferences()
 }
 var keepMonitoring:Bool {menuBar && background}
}
struct SavedAIChoices:Codable {var categories:[String];var processNames:Bool}
