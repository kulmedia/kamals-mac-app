import Foundation
import Combine
import IOKit
struct MountedDrive:Identifiable {var id:String;var name:String;var format:String;var total:Double?;var free:Double?;var internalDrive:Bool?;var removable:Bool?;var readOnly:Bool?}
struct USBDevice:Identifiable {var id:String;var name:String;var vendor:String}
struct DeviceSnapshot {var date=Date();var drives:[MountedDrive]=[];var usb:[USBDevice]=[];var usbAvailable=false}
enum DeviceReader {
 static func read()->DeviceSnapshot {
 var result=DeviceSnapshot();let keys:[URLResourceKey]=[.volumeNameKey,.volumeLocalizedFormatDescriptionKey,.volumeTotalCapacityKey,.volumeAvailableCapacityKey,.volumeIsInternalKey,.volumeIsRemovableKey,.volumeIsReadOnlyKey]
 for url in FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys:keys,options:[.skipHiddenVolumes]) ?? [] {
 guard let v=try? url.resourceValues(forKeys:Set(keys)) else{continue}
 result.drives.append(MountedDrive(id:url.path,name:v.volumeName ?? url.lastPathComponent,format:v.volumeLocalizedFormatDescription ?? "Unknown format",total:v.volumeTotalCapacity.map(Double.init),free:v.volumeAvailableCapacity.map(Double.init),internalDrive:v.volumeIsInternal,removable:v.volumeIsRemovable,readOnly:v.volumeIsReadOnly))
 }
 var iterator:io_iterator_t=0
 if IOServiceGetMatchingServices(kIOMainPortDefault,IOServiceMatching("IOUSBHostDevice"),&iterator)==KERN_SUCCESS {
 result.usbAvailable=true;defer{IOObjectRelease(iterator)}
 while true {let service=IOIteratorNext(iterator);if service==0{break};defer{IOObjectRelease(service)}
 func property(_ name:String)->String? {IORegistryEntryCreateCFProperty(service,name as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() as? String}
 var id:UInt64=0;IORegistryEntryGetRegistryEntryID(service,&id)
 result.usb.append(USBDevice(id:String(id),name:property("USB Product Name") ?? "USB device",vendor:property("USB Vendor Name") ?? "Unknown vendor"))
 }
 }
 return result
 }
}
@MainActor final class DeviceModel:ObservableObject {
 @Published var snapshot=DeviceSnapshot();@Published var refreshing=false
 func refresh(){guard !refreshing else{return};refreshing=true;Task{snapshot=await Task.detached(priority:.utility){DeviceReader.read()}.value;refreshing=false}}
}
