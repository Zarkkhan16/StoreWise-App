# StoreWise App Project Brief

## Overview
StoreWise is a mobile application designed to help users manage their stored items and track expiration dates efficiently. The app focuses on providing an intuitive interface for capturing, storing, and managing product information with a particular emphasis on expiration date recognition. The product is offered in two tiers from a single codebase: Free (offline + local/Cloud backups) and Plus (adds advanced features like detailed location specs).

## Core Requirements

### 1. Item Management
- Add, edit, and delete stored items
- Capture and store item images
- Track item quantities and units
- Manage item categories
- Support multiple languages (currently German and English)

### 2. Date Recognition System
- Camera-based expiration date capture
- Support for multiple date formats:
  - German format (dd.MM.yyyy)
  - English format (yyyy.MM.dd)
  - Year-month formats (MM.YYYY, YYYY.MM)
  - Hyphenated dates (MM-YYYY)
  - Prefixed dates (EXP. MM.YYYY)
- Intelligent image processing:
  - Background detection
  - Dot matrix handling
  - Dynamic thresholding
- Manual date entry via calendar
- Date validation (2 years past to 15 years future)

### 3. AI/ML Integration (Planned)
- Enhanced date recognition using AI/ML
- Support for various date formats and styles
- Improved accuracy for challenging scenarios (dot-matrix, low contrast)

### 4. User Experience
- Intuitive camera interface with visual guides
- Real-time feedback during processing
- Error handling and user notifications (top‑center overlay)
- Local notifications for expiration reminders (3/2/1/0 days)
- Consistent date formatting based on locale
- Debug image storage for troubleshooting

### 5. Sync & Backup
- iOS: CloudKit private database, custom zone `UserData`
- Pull → optional Bootstrap → Push order
- System seeds do not auto-push; bootstrap only from devices with user data
- Silent push subscription triggers debounced pull
- Android: Google Drive `appDataFolder` sync (Google Sign‑In + Drive API via platform channel; no push notifications)

## Success Criteria
1. Accurate date recognition across different formats
2. Seamless integration of camera and manual input
3. Responsive and user-friendly interface
4. Reliable data storage and management
5. Support for multiple languages and locales

## Current Status
- Basic app functionality implemented
- Advanced date recognition working:
  - Multiple format support
  - Prefix handling
  - Image preprocessing
- Planning AI/ML enhancement phase 