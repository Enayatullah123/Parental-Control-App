# 📘 Parental Control App — Master Development Plan (Flutter + Android)

> **Purpose:** This document guides future development, tracks progress, and defines the full scope.
> **Platform:** Flutter (Android only).
> **Users:** Parent & Child (same app, different flows).
> **Already Done:** Call & SMS logging.

---

# ✅ Phase 1 — Project Setup & Architecture

## 1.1 Project Structure

* [ ] Implement clean folder architecture (models, controllers, services, views, bindings)
* [ ] Set up GetX for routing, DI, bindings
* [ ] Base navigation setup (role-based)

## 1.2 Base Models

* [ ] UserModel
* [ ] ParentModel (children list, permissions)
* [ ] ChildModel (parentId, consent)
* [ ] AppSettingsModel (usage, limits, restrictions)
* [ ] Log models (CallLog + SmsLog **already implemented**)

---

# ✅ Phase 2 — Authentication & Role Setup

## 2.1 Auth Flow

* [ ] Login / Signup
* [ ] Role selection (Parent / Child)
* [ ] Save role in Firestore
* [ ] Sync FCM tokens for notifications

## 2.2 Parent–Child Linking

* [ ] Parent generates invite code
* [ ] Child enters code to link
* [ ] Save parentId in child profile
* [ ] Append childId to parent profile
* [ ] Store child device consent

---

# ✅ Phase 3 — Permissions & Device Setup (Child)

## 3.1 Permission Handling

* [ ] Notification access
* [ ] Accessibility service enable
* [ ] Usage access permission
* [ ] Overlay permission
* [ ] Device Admin access

## 3.2 Background Services

* [ ] Foreground tracking service
* [ ] WorkManager / background sync
* [ ] Disable battery optimization screen

---

# ✅ Phase 4 — App Usage Tracking

## 4.1 Native Integration

* [ ] UsageStatsManager integration
* [ ] MethodChannel events for app open/close
* [ ] Screen-time counters

## 4.2 Flutter Integration

* [ ] AppUsageService
* [ ] Sync usage logs to Firestore (`/users/{child}/appUsage/`)
* [ ] Parent graphs (daily/weekly usage)

---

# ✅ Phase 5 — Installed Apps Monitoring

## 5.1 Child Device

* [ ] Fetch installed apps list
* [ ] Detect install/uninstall
* [ ] Sync to Firestore

## 5.2 Parent UI

* [ ] View installed apps
* [ ] Mark apps as Allowed / Blocked
* [ ] Sync block list to child

---

# ✅ Phase 6 — App Blocking

## 6.1 Enforcement

* [ ] Child listens for block list
* [ ] Monitor foreground apps via native code
* [ ] If blocked → display overlay

## 6.2 Parent Controls

* [ ] Block/unblock apps
* [ ] Temporary or permanent block options

---

# ✅ Phase 7 — Screen Time Limits

## 7.1 Parent

* [ ] Daily device screen time limit
* [ ] Per-app screen time limits
* [ ] Weekend rules

## 7.2 Child Enforcement

* [ ] Track usage in background
* [ ] Lock app when limit reached
* [ ] Notify parent

---

# ✅ Phase 8 — Location Tracking & Geofencing

## 8.1 Child

* [ ] Background location updates
* [ ] Save location history
* [ ] Geofence entry/exit detection

## 8.2 Parent UI

* [ ] Real-time map
* [ ] Location history
* [ ] Geofence creation & alerts

---

# ✅ Phase 9 — Emergency SOS Feature

## 9.1 Child

* [ ] SOS button
* [ ] Sends location + timestamp

## 9.2 Parent

* [ ] SOS notification
* [ ] Child SOS history screen

---

# ✅ Phase 10 — Screen Mirroring (Optional Advanced)

## 10.1 Child

* [ ] Start/stop screen share
* [ ] Capture screen frames (MediaProjection)
* [ ] Upload frames or stream

## 10.2 Parent

* [ ] Real-time viewer
* [ ] Auto-refresh frames or WebRTC player

---

# ✅ Phase 11 — Remote Commands

## 11.1 Parent → Child Commands

* [ ] Lock device
* [ ] Unlock device
* [ ] Restart service
* [ ] Force logout
* [ ] Clear screen-time limits

## 11.2 Child Side

* [ ] Handle FCM messages
* [ ] Execute native admin commands
* [ ] Report status

---

# ✅ Phase 12 — Parent Dashboard & Analytics

## Metrics

* [ ] Daily screen time
* [ ] Most used apps
* [ ] Frequently contacted numbers (calls & SMS logs)
* [ ] Child online/offline indicator
* [ ] Last synced timestamp

---

# ✅ Phase 13 — Notifications & Alerts

## Alerts to Parent

* [ ] App installed/uninstalled
* [ ] Blocked app attempted
* [ ] Screen time limit reached
* [ ] Geofence alerts
* [ ] SOS alerts
* [ ] Child device offline(alert)

## Alerts to Child

* [ ] Limit reminders
* [ ] Service running indicators

---

# ✅ Phase 14 — Data Sync & Reliability

## 14.1 Local Storage (Hive)

* [ ] Store unsynced logs
* [ ] Retry queue system
* [ ] Offline-first handling

## 14.2 Heartbeat System

* [ ] Child sends `lastSeen` every X minutes
* [ ] Parent shows online/offline status

---

# ✅ Phase 15 — UI/UX Implementation

## Parent App

* [ ] Dashboard
* [ ] Child list screen
* [ ] Child details (tabs for logs, usage, location, apps)

## Child App

* [ ] Minimal UI
* [ ] Permission status page
* [ ] Monitoring active screen
* [ ] SOS button

---

# ✅ Phase 16 — Finalization & Release

* [ ] Play Store compliance checks
* [ ] Privacy policy page
* [ ] Terms & Conditions
* [ ] Optimize battery + background tasks
* [ ] Test across API 26–34

---

# 📌 Summary of Remaining Features

### Parent Side

* App usage tracking
* Installed apps monitoring
* App blocking
* Screen limits
* Location + geofence
* SOS system
* Screen mirroring
* Remote commands
* Dashboard
* Alerts & notifications

### Child Side

* Background tracking
* Usage detection
* Install/uninstall detection
* Screen blocking
* Device lock support
* Location
* Screen sharing
* Foreground service
* Heartbeat system

---

This file serves as the **master reference** for tracking the entire development lifecycle of the parental control system.
