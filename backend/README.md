# HiddenBite Google Sheet Backend Setup & Guide

HiddenBite uses **Google Sheets + Google Apps Script Web App** as its full serverless backend.

---

## 📊 Google Sheet Structure (5 Tabs)

When you run `setup()` in Apps Script, it creates and configures these 5 sheets automatically:

| Tab Name | Purpose | Key Columns |
|---|---|---|
| **`Users`** | Student Authentication & OTP | `email`, `name`, `phone`, `passwordHash`, `salt`, `verified`, `otpHash`, `otpExpiry`, `createdAt` |
| **`Restaurants`** | Food outlets, menus, cuisines, fees | `id`, `name`, `cuisines`, `area`, `distanceKm`, `deliveryTimeMinutes`, `rating`, `deliveryFee`, `offerText`, `menu` |
| **`Orders`** | Real-time placed deliveries & receipts | `orderId`, `userEmail`, `restaurantName`, `items`, `total`, `address`, `paymentMethod`, `status`, `pickupCode`, `createdAt` |
| **`Reviews`** | Customer reviews & ratings | `restaurantId`, `studentName`, `rating`, `comment`, `createdAt` |
| **`Coupons`** | Promotional discount vouchers | `code`, `discountPercent`, `maxDiscount`, `minOrder`, `description` |

---

## 🚀 How to Deploy / Update Your Backend (3 Simple Steps)

### Step 1: Paste the Code in Apps Script
1. Open your Google Sheet.
2. In the top menu, go to **Extensions** ➜ **Apps Script**.
3. Replace the entire contents of `Code.gs` with the updated code from [`backend/Code.gs`](file:///c:/Users/hzran/Downloads/flutter_auth_app/backend/Code.gs).
4. Save the file (`Ctrl + S`).

### Step 2: Run `setup()` Once
1. At the top of Apps Script, select **`setup`** from the function dropdown.
2. Click **Run**.
3. Review and grant permissions if prompted (Standard Google Sheet & MailApp permissions).
4. Look at your Google Sheet — all 5 tabs (`Users`, `Restaurants`, `Orders`, `Reviews`, `Coupons`) will now be created with formatted headers and delivery data!

### Step 3: Deploy as Web App
1. Click **Deploy** (top right) ➜ **Manage deployments** ➜ click the **Pencil icon (Edit)**.
2. Under **Version**, choose **New version**.
3. Under **Execute as**, select: **Me**.
4. Under **Who has access**, select: **Anyone** *(essential so Flutter can talk to it without Google login redirects)*.
5. Click **Deploy**.
6. Copy the **Web App URL** (ending with `/exec`) and ensure it is pasted into [`lib/config.dart`](file:///c:/Users/hzran/Downloads/flutter_auth_app/lib/config.dart).

---

## 📡 Available Backend API Actions

### **GET Requests (`?action=...`)**
- `?action=restaurants`: Fetches live restaurants and formatted menus from the sheet.
- `?action=userOrders&email=...`: Fetches order history for the logged-in student.
- `?action=reviews&restaurantId=...`: Loads customer feedback.
- `?action=coupons`: Returns active promo codes (`SWIGGY50`, `ZOMATO50`, etc.).

### **POST Requests (`{action: ...}`)**
- `action: 'register'`: Generates SHA-256 salted hash and emails a 6-digit OTP code using Google MailApp.
- `action: 'verifyOtp'`: Verifies OTP and activates the student account.
- `action: 'login'`: Authenticates credentials with salted password hashing.
- `action: 'createOrder'`: Saves placed deliveries directly into the `Orders` sheet with customer address and delivery token.
- `action: 'addReview'`: Appends new user reviews into the `Reviews` sheet.

---

## 💳 Razorpay payments (added)

New tab: **`Payments`** (audit trail: `razorpayOrderId`, `userEmail`, `restaurantId`, `items`, `amountPaise`, `status`, `razorpayPaymentId`, `orderId`).
`Orders` gained 4 columns at the end: `paymentStatus`, `razorpayPaymentId`, `lat`, `lng` (run `setup()` again to add them; existing rows are kept).

1. Apps Script ➜ **Project Settings** ➜ **Script properties** ➜ add `RAZORPAY_KEY_ID` and `RAZORPAY_KEY_SECRET` (use `rzp_test_...` keys first).
2. Run `setup()`, then run `testRazorpay()` once and accept the "connect to external service" permission. The log should say HTTP 200.
3. **Deploy ➜ Manage deployments ➜ Edit ➜ New version** (a new version is required after every code change or permission change).

New POST actions: `createPaymentOrder` (server prices the cart and creates the Razorpay order) and `createOrder` with `paymentMethod: 'Razorpay'` (server verifies the HMAC signature before saving the order).
The key **secret** never leaves Apps Script; the app only receives the public key id.
