import SwiftUI
import AppKit
import CryptoKit
@MainActor final class StressModel:ObservableObject {
 @Published var running=false;@Published var elapsed=0;@Published var report:CPUCheckReport?;@Published var status="Not run"
 private var worker:Task<Int,Never>?;private var controller:Task<Void,Never>?
 func start(_ monitor:Monitor){guard !running else{return};let r=monitor.reading;if let reason=StressSafety.blockReason(r,starting:true){status=reason;return}
 let start=Date();var samples=[CPUCheckSample(r)];running=true;elapsed=0;status="Running one CPU worker";report=nil
 let worker=Task.detached(priority:.utility){var input=Data(repeating:0xA5,count:65536);let begin=ProcessInfo.processInfo.systemUptime;var rounds=0;while ProcessInfo.processInfo.systemUptime-begin<10 && !Task.isCancelled {let digest=SHA256.hash(data:input);input[0]=digest.withUnsafeBytes{$0[0]};rounds+=1};return rounds};self.worker=worker
 controller=Task {var outcome="Completed ten-second CPU check";for i in 1...10 {do{try await Task.sleep(nanoseconds:1_000_000_000)}catch{outcome="Stopped by user";break};elapsed=i;let current=monitor.reading;if samples.last?.date != current.date{samples.append(CPUCheckSample(current))};if let reason=StressSafety.blockReason(current,starting:false){outcome=reason;break};if !NSApp.isActive{outcome="Stopped because the app became inactive";break}}
 worker.cancel();let rounds=await worker.value;report=CPUCheckReport(started:start,finished:Date(),outcome:outcome,iterations:rounds,samples:samples);running=false;status=outcome;self.worker=nil;controller=nil}
 }
 func stop(){worker?.cancel();controller?.cancel()}
}
