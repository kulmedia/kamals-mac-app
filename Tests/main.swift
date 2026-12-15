import Foundation
import MacHealthCore
func check(_ condition:Bool,_ message:String){if !condition{fatalError(message)}}
check(delta32(3,UInt64(UInt32.max)-1)==5,"CPU tick wrap")
check(processPercent(2_000_000_000,1_000_000_000,2)==50,"CPU ns to percent")
check(processPercent(1,2,1)==nil,"Reset CPU counter")
check(processPercent(2,1,0)==nil,"Zero elapsed time")
check(finite(.nan)==nil,"Missing sensor value")
check(finite(0)==0,"Stopped fan is valid")
func decode(_ type:String,_ bytes:[UInt8])->Double {bytes.withUnsafeBufferPointer{mm_decode(type,$0.baseAddress,UInt32(bytes.count))}}
check(decode("sp78",[0x5e,0x80])==94.5,"Temperature decode")
check(decode("sp78",[0xff,0x80]) == -0.5,"Signed temperature")
check(decode("fpe2",[0x47,0xe0])==4600,"Fan RPM decode")
check(decode("ui16",[0x01,0x00])==256,"Integer decode")
check(decode("nope",[0,0]).isNaN,"Unknown encoding unavailable")
check(decode("sp78",[0]).isNaN,"Invalid length unavailable")
print("12 monitoring checks passed")
