# AMBROSE PHYSICAL DEVICE VERIFICATION

**Workspace:** `D:\Development\Projects\memento`  
**Package:** `com.memento.memento`  
**Device:** `ZD222M5GDV` (`moto g64 5G`, Android `15`, SDK `35`)  
**App Version:** `1.0.0` (`versionCode=1`, `minSdk=24`, `targetSdk=36`)  
**Date:** 2026-12-31

---

## 1. Baseline & Device State (Observed via ADB)

- **APK Build (`flutter build apk --debug`):** `PASS` (`build\app\outputs\flutter-apk\app-debug.apk`).
- **APK Install & Launch (`ZD222M5GDV`):** `PASS` (`Performing Streamed Install: Success`, `Events injected: 1`).
- **Crash Check (`adb logcat -d -t 25 flutter:V AndroidRuntime:E *:S`):** `PASS` (0 `AndroidRuntime:E` crashes).
- **Usage Access (`appops get com.memento.memento GET_USAGE_STATS`):** `PASS` (`GET_USAGE_STATS: allow`).
- **Accessibility Service (`settings get secure enabled_accessibility_services`):** `FAIL` (`null` — user must enable SignalDesk in Android Settings -> Accessibility).
- **Microphone Permission (`RECORD_AUDIO`):** `FAIL` (`granted=false` — user must grant when tapping the mic button in Ambrose).
- **Target Apps Installed (`pm list packages`):** `PASS` (`com.whatsapp`, `com.whatsapp.w4b`, `com.instagram.android`, `com.google.android.youtube`).

---

## 2. Feature Verification Matrix

| Feature | Implementation | Automated Test | Physical Device (`ZD222M5GDV`) | Final Status |
|---|---|---|---|---|
| App Install & Launch | Complete | PASS (200/200) | PASS | **PASS** |
| Speech Recognition (STT) | Complete (`AmbroseVoiceChannel.kt`) | PASS | NOT TESTED (requires live voice + `RECORD_AUDIO` grant) | **PARTIAL** |
| Text-to-Speech (TTS) | Complete (`AmbroseVoiceChannel.kt`) | PASS | NOT TESTED (requires live speaker check) | **PARTIAL** |
| Speaker Output Audibility | Complete (`runSpeakerDiagnostic`) | NOT TESTED | NOT TESTED (requires physical ear check) | **NOT TESTED** |
| App Launching | Complete (`ScreenTimeMethodChannel.kt`) | PASS | NOT TESTED (target apps verified installed) | **PARTIAL** |
| WhatsApp Preparation | Complete (`openWhatsAppMessage`) | PASS | NOT TESTED | **PARTIAL** |
| Instagram Preparation | Complete (`openInstagramPublish`) | PASS | NOT TESTED | **PARTIAL** |
| Usage Tracking | Complete (`UsageStatsManager`) | NOT TESTED | PARTIAL (`GET_USAGE_STATS: allow` verified) | **PARTIAL** |
| App Blocking & Overlay | Complete (`InstagramBlockerService.kt`, `LockOverlayActivity.kt`) | NOT TESTED | NOT TESTED (`enabled_accessibility_services: null`) | **NOT TESTED** |
| Temporary Unlock | Complete (`AppBlockerStore.kt`) | PASS | NOT TESTED | **PARTIAL** |
| Reboot Recovery | Complete (`BlockerBootReceiver.kt`) | NOT TESTED | NOT TESTED | **NOT TESTED** |

---

## 3. Next Manual Steps on `ZD222M5GDV`

1. Open **SignalDesk -> Permissions** and enable **Accessibility Service** (currently `null`).
2. Open **Ambrose**, tap **Test Speaker** to verify audible output (`"Hello Nomaan. Ambrose is online and ready."`).
3. Tap the **Microphone** button, grant `RECORD_AUDIO`, and speak `"Ambrose, open Instagram"`.
4. Set a short Instagram limit, use Instagram until the limit is reached, and verify `LockOverlayActivity` activates.
