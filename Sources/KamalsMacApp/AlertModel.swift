import SwiftUI
import UserNotifications

@MainActor final class AlertModel:ObservableObject {
 @Published var entries:[HealthAlert]=[];@Published var notificationStatus="System notifications are optional."
 private var evaluator=AlertEvaluator()
 func reset(){evaluator.reset()}
 func receive(_ reading:Reading,preferences:AppPreferences){guard preferences.alerts else{evaluator.reset();return}
  let alerts=evaluator.assess(reading,preferences:preferences.thresholds)
  entries.insert(contentsOf:alerts,at:0);if entries.count>100{entries=Array(entries.prefix(100))}
  guard preferences.systemNotifications else{return}
  for alert in alerts {let content=UNMutableNotificationContent();content.title=alert.title;content.body=alert.detail;UNUserNotificationCenter.current().add(UNNotificationRequest(identifier:alert.id.uuidString,content:content,trigger:nil))}
 }
 func requestPermission(){UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound]){granted,error in Task{@MainActor in self.notificationStatus=granted ? "System notifications allowed.":error?.localizedDescription ?? "System notifications not allowed. In-app alerts still work."}}}
}
