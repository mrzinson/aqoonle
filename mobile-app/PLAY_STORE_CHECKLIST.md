# Aqoonle — Google Play Console Checklist & Copy-Paste Guide

## 1. Required URLs (Live once pushed to Render)
- **Privacy Policy URL:** `https://aqoonle.onrender.com/privacy`
- **Account Deletion URL:** `https://aqoonle.onrender.com/delete-account`

---

## 2. Store Listing Details
- **App Name:** `Aqoonle`
- **Default Language:** `English (United States)` (or `Somali` if supported)
- **Category:** `Education`
- **Short Description (max 80 chars):**
  `AI study tutor, curriculum textbooks & past national exams for Somali students.`
- **Full Description:**
  ```
  Aqoonle is the complete AI-powered study companion designed specifically for Somali students across Grades 1–8 and Form 1–4 (Somaliland and Somalia Federal curriculums).

  Key Features:
  • AI Study Chat (Af-Soomaali, English & Arabic): Ask any question or attach up to 5 photos of homework or exam problems for clear, step-by-step explanations.
  • Official Curriculum Textbooks: Read your grade's textbooks inside the app, search pages, download for offline study, and use "Ask Aqoonle" with TikTok-style visual crop right on any page.
  • Past National Exams: Practice real past national exams by year and subject, and generate custom timed AI practice exams from your curriculum.
  • Offline Ready: Save textbooks locally so you can study anytime without internet.
  ```

---

## 3. Graphic Assets Needed
- **App Icon:** `512 × 512 px` PNG (32-bit, no alpha)
- **Feature Graphic:** `1024 × 500 px` PNG/JPG
- **Phone Screenshots:** 4 to 6 screenshots (`1080 × 1920` or `1080 × 2400` px):
  1. AI Study Chat solving a Somali/English/Math question
  2. Book Library grid
  3. Book Reader with Ask Aqoonle Liquid Glass & Visual Crop
  4. Past Exams / AI Exam Generator
  5. Usage & Plans screen

---

## 4. Data Safety Form Answers
- **Does your app collect or share any of the required user data types?** `Yes`
- **Is all of the user data collected by your app encrypted in transit?** `Yes`
- **Do you provide a way for users to request that their data is deleted?** `Yes` (`https://aqoonle.onrender.com/delete-account`)
- **Data Types Collected (Collected = Yes, Shared = No, Required/Optional, Account management & App functionality):**
  - **Personal info:** Name, Email address, Phone number
  - **Messages:** Other in-app messages (AI study chat prompts)
  - **Photos and videos:** Photos (user-attached homework/exam images)
  - **App activity:** In-app search history / exam attempts

---

## 5. Important Post-Upload Step (Google Sign-In!)
After uploading your first `.aab` to Play Console:
1. Go to **Play Console → Setup → App integrity → App signing**.
2. Copy the **SHA-1 certificate fingerprint** under *App signing key certificate*.
3. Add that SHA-1 to **Google Cloud Console → Credentials / Clients → Aqoonle Android** so "Continue with Google" works for Play Store downloads.
