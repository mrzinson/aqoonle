# Aqoonle Pay Gateway (Android)

Dedicated lightweight Android SMS-to-Webhook gateway for Aqoonle's Auto-Pay backend (`/v1/billing/sms-webhook` and `/v1/billing/sms-heartbeat`).

## Why it replaces MacroDroid
- **100% free forever** (no 7-day trial).
- **Resilient DoH DNS (`1.1.1.1` + `8.8.8.8`):** Resolves `aqoonle.onrender.com` over HTTPS even when carrier 4G DNS drops (`UnknownHostException`).
- **Persistent SQLite + WorkManager Retry Queue:** Saves matching incoming SMS on-device and retries automatically until `HTTP 200 OK`.
- **Privacy filter:** Only forwards mobile-money receipts (`ZAAD`, `TELESOM`, `EDAHAB`, `SOMTEL`, `EVC`, `HORMUUD`, `WAAFI`) when Mobile-Money Filter is enabled, keeping OTPs and personal messages private on the device.
- **HMAC-SHA256 Signed Requests:** Signs `rawBody + X-Timestamp` with `SMS_WEBHOOK_SECRET` configured on-device (`SharedPreferences`, never hardcoded in source).

## Build APK locally
```powershell
cd sms-gateway
.\gradlew.bat testDebugUnitTest assembleRelease --no-daemon
```
Output APK: `sms-gateway/app/build/outputs/apk/release/app-release.apk`
