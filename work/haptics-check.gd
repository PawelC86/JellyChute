extends SceneTree
const HAPTICS = preload("res://handheld_haptics.gd")
class Effect extends RefCounted:
 var duration: int
 var amplitude: int
class Constants extends RefCounted:
 var SDK_INT: int = 36
 var MODEL: String = "test-device"
 var USAGE_GAME: int = 14
 var CONTENT_TYPE_SONIFICATION: int = 4
 var DEFAULT_AMPLITUDE: int = -1
 func createOneShot(duration: int, amplitude: int) -> Object:
  var effect=Effect.new()
  effect.duration=duration
  effect.amplitude=amplitude
  return effect
 func get_java_class_name() -> String: return "test.Builder"
 func Builder() -> Object: return self
 func setUsage(value: int) -> Object:
  assert(value==14)
  return self
 func setContentType(value: int) -> Object:
  assert(value==4)
  return self
 func build() -> Object: return self
class Bridge extends RefCounted:
 var constants=Constants.new()
 func wrap(_name: String) -> Object: return constants
 func get_exception() -> Object: return null
class Context extends RefCounted:
 var motor: bool = true
 var amplitude: bool = true
 var requests: Array = []
 var services: Array[String] = []
 func getSystemService(name: String) -> Object:
  services.append(name)
  return self
 func getDefaultVibrator() -> Object: return self
 func hasVibrator() -> bool: return motor
 func hasAmplitudeControl() -> bool: return amplitude
 func checkCallingOrSelfPermission(_name: String) -> int: return 0
 func vibrate(effect: Variant, _attributes: Object) -> void: requests.append(effect)
class Runtime extends RefCounted:
 var context=Context.new()
 func getApplicationContext() -> Object: return context
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var runtime=Runtime.new()
 var bridge=Bridge.new()
 HAPTICS._play_android(runtime,bridge,180,true)
 assert(runtime.context.services==["vibrator_manager"])
 assert(runtime.context.requests[-1].duration==90 and runtime.context.requests[-1].amplitude==191)
 HAPTICS._play_android(runtime,bridge,55,false,1.0)
 assert(runtime.context.requests[-1].duration==55 and runtime.context.requests[-1].amplitude==255)
 runtime.context.amplitude=false
 bridge.constants.SDK_INT=28
 HAPTICS._play_android(runtime,bridge,220,false)
 assert(runtime.context.services[-1]=="vibrator")
 assert(runtime.context.requests[-1].duration==220 and runtime.context.requests[-1].amplitude==-1)
 bridge.constants.SDK_INT=24
 HAPTICS._play_android(runtime,bridge,120,false)
 assert(runtime.context.requests[-1]==120)
 runtime.context.motor=false
 HAPTICS._play_android(runtime,bridge,120,false)
 assert(runtime.context.requests.size()==4)
 runtime.context.motor=true
 bridge.constants.SDK_INT=36
 runtime.context.amplitude=true
 HAPTICS._play_android(runtime,bridge,30,false,0.25)
 assert(runtime.context.requests[-1].duration==30 and runtime.context.requests[-1].amplitude==64)
 HAPTICS._play_android(runtime,bridge,100,false,-1.0)
 assert(runtime.context.requests[-1].amplitude==-1)
 HAPTICS.play(100,1.0)
 print("PASS: Android 7, 9 and 16; manager/legacy service; GAME attributes; default amplitude; no motor; desktop")
 quit()
