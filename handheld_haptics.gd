extends RefCounted
## Game vibration uses MEDIA/GAME attributes, not the phone's touch-feedback switch.
## Native Android settings (media vibration, global vibration, DND) remain respected.
static var diagnostics_logged: bool = false

static func stop() -> void:
 Input.vibrate_handheld(0)
 if OS.get_name() != "Android": return
 var runtime: Object = Engine.get_singleton("AndroidRuntime")
 var bridge: Object = Engine.get_singleton("JavaClassWrapper")
 if runtime == null or bridge == null: return
 var context: Object = runtime.getApplicationContext()
 var vibrator: Object = context.getSystemService("vibrator")
 if bridge.get_exception() != null: return
 if vibrator != null: vibrator.cancel()
 bridge.get_exception()

static func play(duration_ms: int, strength: float = 0.75) -> void:
 if OS.get_name() != "Android":
  Input.vibrate_handheld(duration_ms,strength)
  return
 var runtime: Object = Engine.get_singleton("AndroidRuntime")
 var bridge: Object = Engine.get_singleton("JavaClassWrapper")
 if runtime == null or bridge == null:
  push_warning("JellyChute haptics: native bridge unavailable; using generic vibration")
  Input.vibrate_handheld(duration_ms,-1.0)
  return
 _play_android(runtime,bridge,duration_ms,false,strength)

static func _play_android(runtime: Object, bridge: Object, duration_ms: int, preview: bool, strength: float = 0.75) -> void:
 var context: Object = runtime.getApplicationContext()
 var version: Object = bridge.wrap("android.os.Build$VERSION")
 var sdk: int = int(version.SDK_INT)
 var vibrator: Object
 if sdk >= 31:
  var manager: Object = context.getSystemService("vibrator_manager")
  if manager != null:
   vibrator = manager.getDefaultVibrator()
 if vibrator == null:
  vibrator = context.getSystemService("vibrator")
 var exception: Object = bridge.get_exception()
 if exception != null:
  _native_error(exception,duration_ms)
  return
 if vibrator == null or not vibrator.hasVibrator():
  if not diagnostics_logged:
   diagnostics_logged = true
   print("JellyChute haptics: no vibration motor; effects disabled")
  return
 var permission: int = context.checkCallingOrSelfPermission("android.permission.VIBRATE")
 if permission != 0:
  push_warning("JellyChute haptics: VIBRATE permission missing from installed APK")
  return
 var duration: int = 90 if preview else clampi(duration_ms,20,300)
 if not diagnostics_logged:
  diagnostics_logged = true
  var model: Object = bridge.wrap("android.os.Build")
  print("JellyChute haptics: device=%s sdk=%d motor=true permission=granted usage=MEDIA/GAME" % [model.MODEL,sdk])
 var audio_class: Object = bridge.wrap("android.media.AudioAttributes")
 var builder_class: Object = bridge.wrap("android.media.AudioAttributes$Builder")
 var constructor: String = str(builder_class.get_java_class_name()).get_slice(".",str(builder_class.get_java_class_name()).get_slice_count(".")-1)
 var builder: Object = builder_class.call(constructor)
 var attributes: Object = builder.setUsage(audio_class.USAGE_GAME).setContentType(audio_class.CONTENT_TYPE_SONIFICATION).build()
 exception = bridge.get_exception()
 if exception != null:
  _native_error(exception,duration)
  return
 if sdk >= 26:
  var effects: Object = bridge.wrap("android.os.VibrationEffect")
  # Phones without amplitude control use their own supported default strength.
  var amplitude: int = clampi(roundi(strength*255.0),1,255) if strength >= 0.0 and vibrator.hasAmplitudeControl() else int(effects.DEFAULT_AMPLITUDE)
  var effect: Object = effects.createOneShot(duration,amplitude)
  exception = bridge.get_exception()
  if exception != null:
   _native_error(exception,duration)
   return
  vibrator.vibrate(effect,attributes)
 else:
  # Android 7 devices do not expose VibrationEffect or amplitude control.
  vibrator.vibrate(duration,attributes)
 exception = bridge.get_exception()
 if exception != null:
  _native_error(exception,duration)


static func _native_error(exception: Object, duration_ms: int) -> void:
 push_warning("JellyChute haptics: native API failed: %s; using generic vibration" % exception.toString())
 Input.vibrate_handheld(duration_ms,-1.0)
