# Making a release build

## The server address

A release build is made for one server. The address is `https://`, then the host, and nothing after it:

```bash
flutter build appbundle --release --dart-define=API_BASE_URL=https://shop.example.com
flutter build ipa --release --dart-define=API_BASE_URL=https://shop.example.com
```

- Without the address, or with `http://`, the app sends nothing and says *"This copy of the app has no shop address."*
  Open every release build once before giving it to anyone.
- The address is public, like everything in the app. Never put a key in `--dart-define`.
- A debug build needs no address: it finds the backend on your PC. For a real phone on the same Wi-Fi:
  `flutter run --dart-define=API_BASE_URL=http://<your PC>:8000`.
- Every request ends after 30 seconds, with words the customer understands.

## Permissions on Android

Our own manifest asks only for `INTERNET`; a test keeps it so. Razorpay's libraries add these, read from
`com.razorpay:standard-core` 1.7.19 and `com.razorpay:core` 1.0.19 on 24 December 2026:

| Permission | From | Does Android ask the customer? |
|---|---|---|
| `INTERNET` | the app | no |
| `ACCESS_NETWORK_STATE` | Razorpay | no |
| `NFC` | Razorpay, not required on the phone | no |
| `READ_BASIC_PHONE_STATE` | Razorpay | no |

None gives access to contacts, messages, location, camera or files. Razorpay does not fix its version, so a later build
can add more. After the first release build, compare with
`build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml`, which also lists what
Google's libraries add. Those could not be read here.

## Before the first upload

1. Signing: the Android release build still uses the debug key, which the Play store refuses. Make your own key, keep it
   out of git and keep a copy: without it the app can never be updated.
2. The name under the icon is still `jagagery_mobile`, and the icon is Flutter's.
3. On a real Android phone, with Razorpay test keys on the server:
   - order and pay with a UPI app, and come back to a confirmed order;
   - close the UPI app without paying, then pay again for the same order;
   - turn on flight mode while placing an order, and read what the app says.
4. The same on an iPhone, if you have one.
