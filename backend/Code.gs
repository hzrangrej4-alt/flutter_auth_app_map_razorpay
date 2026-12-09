/**
 * HiddenBite Full Food Delivery Backend (Swiggy / Zomato style)
 * Backed by Google Sheets + Google Apps Script Web App.
 *
 * Sheets managed:
 *   1. Users       : email, name, phone, passwordHash, salt, verified, otp fields, createdAt, lat, lng, favorites
 *   2. Restaurants : id, name, cuisines, area, distanceKm, deliveryTimeMinutes, rating,
 *                    ratingCount, avgCostForTwo, deliveryFee, hasOffer, offerText, isPureVeg, menu, imageUrl
 *   3. Orders      : orderId, userEmail, restaurantName, items, total, address,
 *                    paymentMethod, status, pickupCode, createdAt, paymentStatus, razorpayPaymentId, lat, lng,
 *                    orderNotes, riderNotes
 *   4. Reviews     : restaurantId, studentName, rating, comment, createdAt
 *   5. Coupons     : code, discountPercent, maxDiscount, minOrder, description
 *   6. Payments    : razorpayOrderId, userEmail, restaurantId, restaurantName, items,
 *                    amountPaise, status, razorpayPaymentId, orderId, createdAt
 *
 * Endpoints:
 *   GET  ?action=restaurants
 *   GET  ?action=userOrders&email=...
 *   GET  ?action=reviews&restaurantId=...
 *   GET  ?action=coupons
 *   GET  ?action=favorites&email=...
 *   GET  ?action=userLocation&email=...
 *   POST {action:'register', name, email, phone, password}
 *   POST {action:'verifyOtp', email, code}
 *   POST {action:'resendOtp', email}
 *   POST {action:'login', email, password}
 *   POST {action:'forgotPassword', email}
 *   POST {action:'resetPassword', email, code, newPassword}
 *   POST {action:'updateProfile', email, name, phone}
 *   POST {action:'sendEmailUpdateOtp', oldEmail, newEmail}
 *   POST {action:'updateEmail', oldEmail, newEmail, code}
 *   POST {action:'createPaymentOrder', userEmail, restaurantId, lines:[{id,qty}], coupon}
 *   POST {action:'createOrder', userEmail, restaurantName, items, total, address, lat, lng, paymentMethod,
 *         pickupCode, razorpayOrderId, razorpayPaymentId, razorpaySignature, orderNotes, riderNotes}
 *   POST {action:'addReview', restaurantId, studentName, rating, comment}
 *   POST {action:'cancelOrder', userEmail, orderId}
 *   POST {action:'requestPasswordOtp', userEmail}
 *   POST {action:'changePassword', userEmail, code, newPassword}
 *   POST {action:'addFavorite', userEmail, restaurantId}
 *   POST {action:'removeFavorite', userEmail, restaurantId}
 *   POST {action:'updateLocation', userEmail, lat, lng}
 */

const USERS = 'Users';
const RESTAURANTS = 'Restaurants';
const ORDERS = 'Orders';
const REVIEWS = 'Reviews';
const COUPONS = 'Coupons';
const PAYMENTS = 'Payments';

const OTP_TTL_MS = 10 * 60 * 1000;
const RESEND_COOLDOWN_MS = 60 * 1000;
const MAX_ATTEMPTS = 5;

const USER_HEADERS = [
  'email', 'name', 'phone', 'passwordHash', 'salt', 'verified',
  'otpHash', 'otpExpiry', 'otpSentAt', 'otpAttempts', 'createdAt',
  'lat', 'lng', 'favorites',
];

const RESTAURANT_HEADERS = [
  'id', 'name', 'cuisines', 'area', 'distanceKm', 'deliveryTimeMinutes',
  'rating', 'ratingCount', 'avgCostForTwo', 'deliveryFee', 'hasOffer',
  'offerText', 'isPureVeg', 'menu', 'imageUrl',
];

const ORDER_HEADERS = [
  'orderId', 'userEmail', 'restaurantName', 'items', 'total', 'address',
  'paymentMethod', 'status', 'pickupCode', 'createdAt',
  'paymentStatus', 'razorpayPaymentId', 'lat', 'lng',
  'orderNotes', 'riderNotes',
];

const PAYMENT_HEADERS = [
  'razorpayOrderId', 'userEmail', 'restaurantId', 'restaurantName', 'items',
  'amountPaise', 'status', 'razorpayPaymentId', 'orderId', 'createdAt',
];

const REVIEW_HEADERS = [
  'restaurantId', 'studentName', 'rating', 'comment', 'createdAt',
];

const COUPON_HEADERS = [
  'code', 'discountPercent', 'maxDiscount', 'minOrder', 'description',
];

/* ---------------------------------------------------------------- setup */

function setup() {
  const ss = SpreadsheetApp.getActive();

  let users = ss.getSheetByName(USERS);
  if (!users) users = ss.insertSheet(USERS);
  if (users.getLastRow() < 1) {
    users.getRange(1, 1, 1, USER_HEADERS.length).setValues([USER_HEADERS]).setFontWeight('bold');
    users.setFrozenRows(1);
  }
  users.getRange(1, 1, users.getMaxRows(), USER_HEADERS.length).setNumberFormat('@');
  ensureHeaders_(users, USER_HEADERS);

  let rest = ss.getSheetByName(RESTAURANTS);
  if (!rest) rest = ss.insertSheet(RESTAURANTS);
  if (rest.getLastRow() < 1) {
    rest.getRange(1, 1, 1, RESTAURANT_HEADERS.length).setValues([RESTAURANT_HEADERS]).setFontWeight('bold');
    rest.setFrozenRows(1);
  }
  ensureHeaders_(rest, RESTAURANT_HEADERS);

  let orders = ss.getSheetByName(ORDERS);
  if (!orders) orders = ss.insertSheet(ORDERS);
  if (orders.getLastRow() < 1) {
    orders.getRange(1, 1, 1, ORDER_HEADERS.length).setValues([ORDER_HEADERS]).setFontWeight('bold');
    orders.setFrozenRows(1);
  }
  ensureHeaders_(orders, ORDER_HEADERS);

  let pay = ss.getSheetByName(PAYMENTS);
  if (!pay) pay = ss.insertSheet(PAYMENTS);
  if (pay.getLastRow() < 1) {
    pay.getRange(1, 1, 1, PAYMENT_HEADERS.length).setValues([PAYMENT_HEADERS]).setFontWeight('bold');
    pay.setFrozenRows(1);
  }
  ensureHeaders_(pay, PAYMENT_HEADERS);

  let rev = ss.getSheetByName(REVIEWS);
  if (!rev) rev = ss.insertSheet(REVIEWS);
  if (rev.getLastRow() < 1) {
    rev.getRange(1, 1, 1, REVIEW_HEADERS.length).setValues([REVIEW_HEADERS]).setFontWeight('bold');
    rev.setFrozenRows(1);
  }
  ensureHeaders_(rev, REVIEW_HEADERS);

  let coup = ss.getSheetByName(COUPONS);
  if (!coup) coup = ss.insertSheet(COUPONS);
  if (coup.getLastRow() < 1) {
    coup.getRange(1, 1, 1, COUPON_HEADERS.length).setValues([COUPON_HEADERS]).setFontWeight('bold');
    coup.setFrozenRows(1);
  }
  ensureHeaders_(coup, COUPON_HEADERS);

  const sheet1 = ss.getSheetByName('Sheet1');
  if (sheet1 && ss.getSheets().length > 1 && sheet1.getLastRow() === 0) ss.deleteSheet(sheet1);
}

/* ------------------------------------------------------------ Web App Router */

function doGet(e) {
  try {
    const p = (e && e.parameter) || {};
    switch (p.action) {
      case 'restaurants':
      case 'stalls':
        return json_({ ok: true, restaurants: getRestaurants_() });
      case 'userOrders':
        return json_({ ok: true, orders: getUserOrders_(p.email) });
      case 'reviews':
        return json_({ ok: true, reviews: getReviews_(p.restaurantId) });
      case 'coupons':
        return json_({ ok: true, coupons: getCoupons_() });
      case 'favorites':
        return json_({ ok: true, favorites: getFavorites_(p.email) });
      case 'userLocation':
        return json_({ ok: true, location: getUserLocation_(p.email) });
      default:
        return json_({ ok: true, message: 'HiddenBite Delivery API is operational.' });
    }
  } catch (err) {
    return json_({ ok: false, error: String(err) });
  }
}

function doPost(e) {
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(20000);
    const d = JSON.parse(e.postData.contents);
    switch (d.action) {
      case 'register':           return json_(register_(d));
      case 'verifyOtp':          return json_(verifyOtp_(d));
      case 'resendOtp':          return json_(resendOtp_(d));
      case 'login':              return json_(login_(d));
      case 'forgotPassword':     return json_(forgotPassword_(d));
      case 'resetPassword':      return json_(resetPassword_(d));
      case 'updateProfile':      return json_(updateProfile_(d));
      case 'sendEmailUpdateOtp': return json_(sendEmailUpdateOtp_(d));
      case 'updateEmail':        return json_(updateEmail_(d));
      case 'createPaymentOrder': return json_(createPaymentOrder_(d));
      case 'createOrder':        return json_(createOrder_(d));
      case 'addReview':          return json_(addReview_(d));
      case 'cancelOrder':        return json_(cancelOrder_(d));
      case 'requestPasswordOtp': return json_(requestPasswordOtp_(d));
      case 'changePassword':     return json_(changePassword_(d));
      case 'addFavorite':        return json_(addFavorite_(d));
      case 'removeFavorite':     return json_(removeFavorite_(d));
      case 'updateLocation':     return json_(updateLocation_(d));
      default:                   return json_({ ok: false, error: 'Unknown action' });
    }
  } catch (err) {
    return json_({ ok: false, error: 'Server error: ' + err });
  } finally {
    try { lock.releaseLock(); } catch (x) {}
  }
}

/* ------------------------------------------------------------ Core Handlers */

/* ------------------------------------------------------------ Razorpay payments */

function prop_(k) { return PropertiesService.getScriptProperties().getProperty(k) || ''; }

function priceCart_(restaurantId, lines, coupon) {
  const r = getRestaurants_().filter(function (x) { return String(x.id) === String(restaurantId); })[0];
  if (!r) return fail_('Restaurant not found.');
  if (!Array.isArray(lines) || lines.length === 0) return fail_('Cart is empty.');

  const menu = {};
  String(r.menu).split(';').forEach(function (part) {
    const f = part.split('|');
    if (f.length >= 3 && f[1].trim()) menu[f[0].trim()] = { name: f[1].trim(), price: Number(f[2]) };
  });

  let itemTotal = 0;
  const items = [];
  for (let i = 0; i < lines.length; i++) {
    const m = menu[String(lines[i].id)];
    const qty = Math.floor(Number(lines[i].qty));
    if (!m || !isFinite(m.price) || !(qty >= 1 && qty <= 50)) return fail_('Invalid item in cart.');
    itemTotal += m.price * qty;
    items.push({ name: m.name, price: m.price, quantity: qty });
  }

  const feeCell = r.deliveryFee;
  const fee = itemTotal > 199 ? 0 : (feeCell === '' || feeCell == null ? 25 : Number(feeCell));
  const tax = itemTotal * 0.05;

  const code = String(coupon || '').trim().toUpperCase();
  let discount = 0;
  if (code === 'WELCOME50') discount = Math.min(itemTotal * 0.5, 100);
  else if (code === 'NEW20') discount = Math.min(itemTotal * 0.2, 80);
  else if (code === 'TASTY10') discount = Math.min(itemTotal * 0.1, 50);

  const total = Math.max(0, itemTotal + fee + tax - discount);
  const amountPaise = Math.round(total * 100);
  if (amountPaise < 100) return fail_('Order amount is too small to pay online.');

  return { ok: true, restaurantName: String(r.name), items: items, amountPaise: amountPaise };
}

function createPaymentOrder_(d) {
  const keyId = prop_('RAZORPAY_KEY_ID');
  const secret = prop_('RAZORPAY_KEY_SECRET');
  if (!keyId || !secret) return fail_('Online payments are not configured on the server yet.');

  const email = clean_(d.userEmail);
  if (!email) return fail_('Sign in to pay online.');

  const quote = priceCart_(d.restaurantId, d.lines, d.coupon);
  if (!quote.ok) return quote;

  const res = UrlFetchApp.fetch('https://api.razorpay.com/v1/orders', {
    method: 'post',
    contentType: 'application/json',
    muteHttpExceptions: true,
    headers: { Authorization: 'Basic ' + Utilities.base64Encode(keyId + ':' + secret) },
    payload: JSON.stringify({
      amount: quote.amountPaise,
      currency: 'INR',
      receipt: 'hb_' + Date.now(),
      notes: { email: email, restaurant: quote.restaurantName },
    }),
  });
  const body = JSON.parse(res.getContentText());
  if (res.getResponseCode() >= 300 || !body.id) {
    return fail_((body.error && body.error.description) || 'Could not create the payment order.');
  }

  sheet_(PAYMENTS).appendRow([
    body.id, email, String(d.restaurantId), quote.restaurantName, JSON.stringify(quote.items),
    quote.amountPaise, 'created', '', '', new Date().toISOString(),
  ]);

  return { ok: true, keyId: keyId, razorpayOrderId: body.id, amountPaise: quote.amountPaise, currency: 'INR' };
}

function findPayment_(razorpayOrderId) {
  const sh = sheet_(PAYMENTS);
  if (!sh || sh.getLastRow() < 2) return null;
  const data = sh.getDataRange().getValues();
  for (let i = 1; i < data.length; i++) {
    if (String(data[i][0]) === String(razorpayOrderId)) {
      const rec = {};
      PAYMENT_HEADERS.forEach(function (h, c) { rec[h] = data[i][c]; });
      return { row: i + 1, rec: rec };
    }
  }
  return null;
}

function verifySignature_(orderId, paymentId, signature, secret) {
  if (!orderId || !paymentId || !signature) return false;
  const bytes = Utilities.computeHmacSha256Signature(orderId + '|' + paymentId, secret);
  const hex = bytes.map(function (b) { return ('0' + (b & 0xff).toString(16)).slice(-2); }).join('');
  return hex === String(signature).trim().toLowerCase();
}

function createOrder_(d) {
  const userEmail = clean_(d.userEmail);
  const address = String(d.address || 'Address').trim();
  const lat = d.lat === null || d.lat === undefined || d.lat === '' ? '' : Number(d.lat);
  const lng = d.lng === null || d.lng === undefined || d.lng === '' ? '' : Number(d.lng);
  const pickupCode = String(d.pickupCode || ('#DLV-' + Math.floor(100 + Math.random() * 900)));
  const orderId = 'ORD_' + Date.now();
  const createdAt = new Date().toISOString();

  let restaurantName, itemsJson, total, paymentMethod, paymentStatus, paymentId = '';
  let payRow = 0;

  if (String(d.paymentMethod) === 'Razorpay') {
    const secret = prop_('RAZORPAY_KEY_SECRET');
    if (!secret) return fail_('Online payments are not configured on the server yet.');

    const found = findPayment_(d.razorpayOrderId);
    if (!found) return fail_('Unknown payment order.');
    const rec = found.rec;
    if (clean_(rec.userEmail) !== userEmail) return fail_('This payment belongs to another account.');

    const incomingPaymentId = String(d.razorpayPaymentId || '');
    if (!verifySignature_(String(rec.razorpayOrderId), incomingPaymentId, d.razorpaySignature, secret)) {
      return fail_('Payment verification failed.');
    }

    if (rec.status === 'paid') {
      if (String(rec.razorpayPaymentId) === incomingPaymentId) {
        return { ok: true, orderId: String(rec.orderId), pickupCode: pickupCode, message: 'Order already placed.' };
      }
      return fail_('This payment was already used.');
    }

    restaurantName = String(rec.restaurantName);
    itemsJson = String(rec.items);
    total = Number(rec.amountPaise) / 100;
    paymentMethod = 'Razorpay';
    paymentStatus = 'Paid';
    paymentId = incomingPaymentId;
    payRow = found.row;
  } else {
    restaurantName = String(d.restaurantName || '').trim();
    itemsJson = typeof d.items === 'string' ? d.items : JSON.stringify(d.items || []);
    total = Number(d.total || 0);
    paymentMethod = 'COD';
    paymentStatus = 'Pending (cash on delivery)';
  }

  sheet_(ORDERS).appendRow([
    orderId, userEmail, restaurantName, itemsJson, total, address,
    paymentMethod, 'Order Confirmed', pickupCode, createdAt,
    paymentStatus, paymentId, lat, lng,
    String(d.orderNotes || ''), String(d.riderNotes || ''),
  ]);

  if (payRow) sheet_(PAYMENTS).getRange(payRow, 7, 1, 3).setValues([['paid', paymentId, orderId]]);

  return {
    ok: true,
    orderId: orderId,
    pickupCode: pickupCode,
    message: 'Order placed successfully!',
  };
}

function testRazorpay() {
  const keyId = prop_('RAZORPAY_KEY_ID');
  const secret = prop_('RAZORPAY_KEY_SECRET');
  if (!keyId || !secret) throw new Error('Add RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET in Project Settings > Script properties first.');
  const res = UrlFetchApp.fetch('https://api.razorpay.com/v1/orders?count=1', {
    headers: { Authorization: 'Basic ' + Utilities.base64Encode(keyId + ':' + secret) },
    muteHttpExceptions: true,
  });
  Logger.log('Razorpay responded with HTTP ' + res.getResponseCode() + ' (200 means your keys work)');
}

function getUserOrders_(email) {
  const target = clean_(email);
  const sh = sheet_(ORDERS);
  if (!sh || sh.getLastRow() < 2) return [];
  const data = sh.getDataRange().getValues();
  const head = data[0];
  const out = [];
  for (let i = 1; i < data.length; i++) {
    const obj = {};
    head.forEach(function (h, c) { obj[h] = data[i][c]; });
    if (target && clean_(obj.userEmail) !== target) continue;
    out.unshift(obj);
  }
  return out;
}

function addReview_(d) {
  const restaurantId = String(d.restaurantId || '').trim();
  const studentName = String(d.studentName || 'Customer').trim();
  const rating = Number(d.rating || 5);
  const comment = String(d.comment || '').trim();
  if (!restaurantId || !comment) return fail_('Missing review data');

  sheet_(REVIEWS).appendRow([
    restaurantId, studentName, rating, comment, 'Just now',
  ]);
  return { ok: true, message: 'Review added successfully' };
}

function getReviews_(restaurantId) {
  const sh = sheet_(REVIEWS);
  if (!sh || sh.getLastRow() < 2) return [];
  const data = sh.getDataRange().getValues();
  const head = data[0];
  const out = [];
  for (let i = 1; i < data.length; i++) {
    const obj = {};
    head.forEach(function (h, c) { obj[h] = data[i][c]; });
    if (restaurantId && String(obj.restaurantId) !== String(restaurantId)) continue;
    out.unshift(obj);
  }
  return out;
}

function getCoupons_() {
  const sh = sheet_(COUPONS);
  if (!sh || sh.getLastRow() < 2) return [];
  const data = sh.getDataRange().getValues();
  const head = data[0];
  const out = [];
  for (let i = 1; i < data.length; i++) {
    const obj = {};
    head.forEach(function (h, c) { obj[h] = data[i][c]; });
    out.push(obj);
  }
  return out;
}

function getRestaurants_() {
  const sh = sheet_(RESTAURANTS);
  if (!sh || sh.getLastRow() < 2) return [];
  const data = sh.getDataRange().getValues();
  const head = data[0];
  const out = [];
  for (let i = 1; i < data.length; i++) {
    const obj = {};
    head.forEach(function (h, c) { obj[h] = data[i][c]; });
    if (!obj.id || !obj.name) continue;
    out.push(obj);
  }
  return out;
}

/* ------------------------------------------------------------ Auth & Password Reset */

function forgotPassword_(d) {
  const email = clean_(d.email);
  const user = findUser_(email);
  if (!user) return fail_('No account found with this email.');

  sendOtp_(email, user.rec.name, user.row, user.rec.salt, 'Reset Password');
  return { ok: true, message: 'Password reset code sent to ' + email };
}

function resetPassword_(d) {
  const email = clean_(d.email);
  const code = String(d.code || '').trim();
  const newPassword = String(d.newPassword || '');

  if (newPassword.length < 6) return fail_('New password must be at least 6 characters');

  const user = findUser_(email);
  if (!user) return fail_('Account not found');
  const u = user.rec;

  if (!u.otpHash) return fail_('No active reset code found. Request a new one.');
  if (Date.now() > Number(u.otpExpiry)) return fail_('Reset code has expired. Request a new one.');

  if (sha256_(code + u.salt) !== u.otpHash) {
    return fail_('Invalid verification code.');
  }

  const newSalt = Utilities.getUuid();
  const newHash = sha256_(newPassword + newSalt);

  updateUser_(user.row, {
    passwordHash: newHash,
    salt: newSalt,
    otpHash: '',
    otpExpiry: '',
    otpSentAt: '',
    otpAttempts: '0',
    verified: 'true',
  });

  return { ok: true, message: 'Password has been reset successfully. Please log in.' };
}

function updateProfile_(d) {
  const email = clean_(d.email);
  const name = String(d.name || '').trim();
  const phone = String(d.phone || '').trim();

  const user = findUser_(email);
  if (!user) return fail_('Account not found.');

  const updateFields = {};
  if (name.length > 0) updateFields.name = name;
  updateFields.phone = phone;

  updateUser_(user.row, updateFields);
  return { ok: true, message: 'Profile updated successfully' };
}

function sendEmailUpdateOtp_(d) {
  const oldEmail = clean_(d.oldEmail);
  const newEmail = clean_(d.newEmail);

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(newEmail)) return fail_('Enter a valid new email address');
  if (oldEmail === newEmail) return fail_('New email must be different from current email');

  if (findUser_(newEmail)) return fail_('An account with this new email already exists.');

  const user = findUser_(oldEmail);
  if (!user) return fail_('Current account not found.');

  sendOtp_(newEmail, user.rec.name, user.row, user.rec.salt, 'Verify New Email');
  return { ok: true, message: 'Verification code sent to ' + newEmail };
}

function updateEmail_(d) {
  const oldEmail = clean_(d.oldEmail);
  const newEmail = clean_(d.newEmail);
  const code = String(d.code || '').trim();

  const user = findUser_(oldEmail);
  if (!user) return fail_('Account not found');
  const u = user.rec;

  if (sha256_(code + u.salt) !== u.otpHash) {
    return fail_('Invalid verification code.');
  }

  updateUser_(user.row, {
    email: newEmail,
    otpHash: '',
    otpExpiry: '',
    otpSentAt: '',
    otpAttempts: '0',
  });

  return { ok: true, newEmail: newEmail, message: 'Email address updated successfully!' };
}

function register_(d) {
  const email = clean_(d.email);
  const name = String(d.name || '').trim();
  const phone = String(d.phone || '').trim();
  const password = String(d.password || '');

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) return fail_('Enter a valid email address');
  if (name.length < 2) return fail_('Enter your full name');
  if (password.length < 6) return fail_('Password must be at least 6 characters');

  const existing = findUser_(email);
  if (existing && existing.rec.verified === 'true') {
    return fail_('An account with this email already exists. Please log in.');
  }

  const salt = Utilities.getUuid();
  const passwordHash = sha256_(password + salt);

  let row;
  if (existing) {
    row = existing.row;
    updateUser_(row, { name: name, phone: phone, passwordHash: passwordHash, salt: salt });
  } else {
    sheet_(USERS).appendRow([
      email, name, phone, passwordHash, salt, 'false', '', '', '', '0', new Date().toISOString(),
      '', '', '',
    ]);
    row = sheet_(USERS).getLastRow();
  }

  const salted = findUser_(email).rec;
  sendOtp_(email, name, row, salted.salt, 'Verify Account');
  return { ok: true, message: 'Verification code sent to ' + email };
}

function verifyOtp_(d) {
  const email = clean_(d.email);
  const code = String(d.code || '').trim();
  const user = findUser_(email);
  if (!user) return fail_('Account not found');
  const u = user.rec;

  if (u.verified === 'true') return { ok: true, name: u.name, message: 'Already verified' };
  if (!u.otpHash) return fail_('No active code. Please request a new one.');
  if (Number(u.otpAttempts) >= MAX_ATTEMPTS) return fail_('Too many wrong attempts. Request a new code.');
  if (Date.now() > Number(u.otpExpiry)) return fail_('This code has expired. Request a new one.');

  if (sha256_(code + u.salt) !== u.otpHash) {
    updateUser_(user.row, { otpAttempts: String(Number(u.otpAttempts) + 1) });
    return fail_('Incorrect code. Please try again.');
  }

  updateUser_(user.row, {
    verified: 'true', otpHash: '', otpExpiry: '', otpSentAt: '', otpAttempts: '0',
  });
  return { ok: true, name: u.name, message: 'Email verified' };
}

function resendOtp_(d) {
  const email = clean_(d.email);
  const user = findUser_(email);
  if (!user) return fail_('Account not found');
  const u = user.rec;
  if (u.verified === 'true') return fail_('This email is already verified. Please log in.');

  const wait = RESEND_COOLDOWN_MS - (Date.now() - Number(u.otpSentAt || 0));
  if (wait > 0) return fail_('Please wait ' + Math.ceil(wait / 1000) + 's before requesting another code.');

  sendOtp_(email, u.name, user.row, u.salt, 'Verify Account');
  return { ok: true, message: 'A new code was sent to ' + email };
}

function login_(d) {
  const email = clean_(d.email);
  const password = String(d.password || '');
  const user = findUser_(email);
  if (!user || sha256_(password + user.rec.salt) !== user.rec.passwordHash) {
    return fail_('Invalid email or password');
  }
  const u = user.rec;

  if (u.verified !== 'true') {
    const waited = Date.now() - Number(u.otpSentAt || 0);
    if (waited > RESEND_COOLDOWN_MS) sendOtp_(email, u.name, user.row, u.salt, 'Verify Account');
    return {
      ok: false, needsVerification: true,
      error: 'Please verify your email first. We sent you a code.',
    };
  }
  return { ok: true, name: u.name, email: email, phone: u.phone };
}

/* ------------------------------------------------------------ Custom handlers */

function cancelOrder_(d) {
  const orderId = String(d.orderId || '').trim();
  const email = clean_(d.userEmail);
  const sh = sheet_(ORDERS);
  if (!sh || sh.getLastRow() < 2) return fail_('Order not found.');
  const data = sh.getDataRange().getValues();
  const head = data[0];
  for (let i = 1; i < data.length; i++) {
    if (String(data[i][0]) === orderId && clean_(data[i][1]) === email) {
      const statusIdx = head.indexOf('status');
      sh.getRange(i + 1, statusIdx + 1).setValue('Cancelled');
      return { ok: true, message: 'Order cancelled.' };
    }
  }
  return fail_('Order not found.');
}

function requestPasswordOtp_(d) {
  const email = clean_(d.userEmail);
  const user = findUser_(email);
  if (!user) return fail_('Account not found.');
  sendOtp_(email, user.rec.name, user.row, user.rec.salt, 'Change Password');
  return { ok: true, message: 'Verification code sent.' };
}

function changePassword_(d) {
  const email = clean_(d.userEmail);
  const code = String(d.code || '').trim();
  const newPassword = String(d.newPassword || '');
  if (newPassword.length < 6) return fail_('Password must be at least 6 characters.');
  const user = findUser_(email);
  if (!user) return fail_('Account not found.');
  const u = user.rec;
  if (!u.otpHash) return fail_('No active code. Request a new one.');
  if (Date.now() > Number(u.otpExpiry)) return fail_('Code expired.');
  if (sha256_(code + u.salt) !== u.otpHash) return fail_('Invalid code.');
  const newSalt = Utilities.getUuid();
  const newHash = sha256_(newPassword + newSalt);
  updateUser_(user.row, { passwordHash: newHash, salt: newSalt, otpHash: '', otpExpiry: '', otpSentAt: '', otpAttempts: '0' });
  return { ok: true, message: 'Password updated.' };
}

function getFavorites_(email) {
  const user = findUser_(clean_(email));
  if (!user) return [];
  const favs = user.rec.favorites || '';
  return favs ? favs.split(',').map(function (id) { return { restaurantId: id.trim() }; }) : [];
}

function addFavorite_(d) {
  const email = clean_(d.userEmail);
  const restaurantId = String(d.restaurantId || '').trim();
  if (!email || !restaurantId) return fail_('Missing email or restaurantId');
  const user = findUser_(email);
  if (!user) return fail_('Account not found.');
  const current = (user.rec.favorites || '').split(',').map(function (s) { return s.trim(); }).filter(function (s) { return s; });
  if (current.includes(restaurantId)) {
    return { ok: true, message: 'Already in favorites' };
  }
  current.push(restaurantId);
  updateUser_(user.row, { favorites: current.join(',') });
  return { ok: true, message: 'Added to favorites' };
}

function removeFavorite_(d) {
  const email = clean_(d.userEmail);
  const restaurantId = String(d.restaurantId || '').trim();
  if (!email || !restaurantId) return fail_('Missing email or restaurantId');
  const user = findUser_(email);
  if (!user) return fail_('Account not found.');
  const current = (user.rec.favorites || '').split(',').map(function (s) { return s.trim(); }).filter(function (s) { return s; });
  const updated = current.filter(function (id) { return id !== restaurantId; });
  updateUser_(user.row, { favorites: updated.join(',') });
  return { ok: true, message: 'Removed from favorites' };
}

function getUserLocation_(email) {
  const user = findUser_(clean_(email));
  if (!user) return { lat: '', lng: '' };
  return { lat: user.rec.lat || '', lng: user.rec.lng || '' };
}

function updateLocation_(d) {
  const email = clean_(d.userEmail);
  const lat = d.lat === null || d.lat === undefined || d.lat === '' ? '' : Number(d.lat);
  const lng = d.lng === null || d.lng === undefined || d.lng === '' ? '' : Number(d.lng);
  if (!email) return fail_('Missing email');
  const user = findUser_(email);
  if (!user) return fail_('Account not found.');
  updateUser_(user.row, { lat: lat, lng: lng });
  return { ok: true, message: 'Location updated' };
}

/* ------------------------------------------------------------ Helpers */

function sendOtp_(email, name, row, salt, purpose) {
  const n = parseInt(sha256_(Utilities.getUuid()).slice(0, 8), 16);
  const otp = String(100000 + (n % 900000));
  updateUser_(row, {
    otpHash: sha256_(otp + salt),
    otpExpiry: String(Date.now() + OTP_TTL_MS),
    otpSentAt: String(Date.now()),
    otpAttempts: '0',
  });
  MailApp.sendEmail({
    to: email,
    name: 'HiddenBite Delivery',
    subject: 'HiddenBite ' + (purpose || 'Verification Code'),
    htmlBody:
      '<div style="font-family:Arial,sans-serif;max-width:420px;padding:16px;border:1px solid #eee;border-radius:12px">' +
      '<h2 style="color:#FC8019;margin-bottom:4px">HiddenBite</h2>' +
      '<p>Hi ' + escapeHtml_(name) + ',</p>' +
      '<p>Here is your verification code for <b>' + (purpose || 'account verification') + '</b>:</p>' +
      '<p style="font-size:32px;letter-spacing:8px;font-weight:bold;margin:16px 0;color:#FC8019">' + otp + '</p>' +
      '<p style="color:#777">This code expires in 10 minutes. If you did not request this, you can safely ignore this email.</p>' +
      '</div>',
  });
}

function sheet_(name) { return SpreadsheetApp.getActive().getSheetByName(name); }

function ensureHeaders_(sh, headers) {
  const cur = sh.getLastRow() >= 1 ? sh.getRange(1, 1, 1, headers.length).getValues()[0] : [];
  const same = headers.every(function (h, i) { return cur[i] === h; });
  if (!same) sh.getRange(1, 1, 1, headers.length).setValues([headers]).setFontWeight('bold');
  sh.setFrozenRows(1);
}

function findUser_(email) {
  const data = sheet_(USERS).getDataRange().getValues();
  for (let i = 1; i < data.length; i++) {
    if (String(data[i][0]).toLowerCase() === email) {
      const rec = {};
      USER_HEADERS.forEach(function (h, c) { rec[h] = String(data[i][c]); });
      return { row: i + 1, rec: rec };
    }
  }
  return null;
}

function updateUser_(row, fields) {
  const sh = sheet_(USERS);
  Object.keys(fields).forEach(function (k) {
    sh.getRange(row, USER_HEADERS.indexOf(k) + 1).setValue(fields[k]);
  });
}

function sha256_(s) {
  return Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, s, Utilities.Charset.UTF_8)
    .map(function (b) { return ('0' + (b & 0xff).toString(16)).slice(-2); })
    .join('');
}

function clean_(email) { return String(email || '').trim().toLowerCase(); }
function fail_(msg) { return { ok: false, error: msg }; }
function json_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}
function escapeHtml_(s) {
  return String(s).replace(/[&<>"']/g, function (c) {
    return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
  });
}
