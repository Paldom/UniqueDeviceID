# UniqueDeviceID

A Cordova plugin that returns a unique device ID (UUID) on Android and iOS. The ID normally survives reinstalling the app, and the plugin needs no permissions.

**On iOS, this ID can move to a new iPhone with a backup, so two phones may share it. Don't use it to count devices or enforce device limits.**

## Installation

```
cordova plugin add cordova-plugin-uniquedeviceid
```

Version 2.0.0 is tested with Cordova 13, cordova-android 15.1 and cordova-ios 8.2.

**Upgrading from 1.x?** On Android 9 and older, the ID changes once. Read [Upgrading from 1.x](#upgrading-from-1x) first.

## Usage

Wait for `deviceready`, then call `get`:

```js
document.addEventListener('deviceready', function () {
    window.plugins.uniqueDeviceID.get(
        function (uuid) { console.log(uuid); },
        function (error) { console.error(error); }
    );
});
```

On iOS, the error callback runs when the Keychain can't be read, for example when the app starts in the background before the phone is first unlocked. The stored ID is safe, so try again later.

## Where the ID comes from

- **Android:** the system's [`ANDROID_ID`](https://developer.android.com/reference/android/provider/Settings.Secure#ANDROID_ID), padded to the UUID format, for example `00000000-0000-0000-8d44-3929e0e5b39a`. If a device has no usable `ANDROID_ID`, the plugin creates a random UUID and stores it with the app's data.
- **iOS:** a random UUID, created on the first call and stored in the Keychain. A copy in `NSUserDefaults` keeps the ID when a backup is restored to a new iPhone.

## When the ID changes

| Event | Android | iOS |
|---|---|---|
| App update | Same | Same |
| Uninstall and reinstall | Same, if the signing key is unchanged (exceptions below) | Same in practice, but Apple does not guarantee it |
| Factory reset | Changes | Changes, unless a backup is restored |
| New phone, restored from a backup | Changes (exception below) | Same, so both phones share the ID |
| Different signing key, for example debug and release builds | Changes on Android 8 and later | Not applicable |
| App moved to another Apple developer team | Not applicable | Same, if the updated app calls `get` before it is deleted |
| New bundle ID | Not applicable | Changes |
| Another user profile on the device | Different | Not applicable |

Android exceptions:

- An app installed before the device was updated to Android 8 gets a new ID when it is reinstalled.
- A random ID is lost when the app is uninstalled or its data is cleared, unless Android's backup restores it. That backup can also copy it to a second phone.

## Upgrading from 1.x

The JavaScript API is unchanged. Windows Phone 8 is no longer supported.

**Android 10 and later:** `get()` works again. 1.x failed there in apps that target Android 10 or later.

**Android 9 and older:** 1.x built the ID from `ANDROID_ID`, the IMEI and the SIM serial number. 2.0.0 uses only `ANDROID_ID`, so the ID changes once on almost every phone in this group. The plugin no longer asks for the phone permission. If your app needs `READ_PHONE_STATE` for something else, declare it yourself.

**iOS:** existing IDs are kept. If the Keychain can't be read, `get()` now calls the error callback. 1.x called the success callback with an empty value.

### Matching old and new Android IDs on a server

1. Only use new IDs that start with `00000000-0000-0000-`. Others are random and have no old counterpart.
2. Remove the dashes and leading zeros from both IDs.
3. If the new value has at least 12 characters and the old value starts with it, treat them as the same device.

```js
function isSameDevice(oldId, newId) {
    var bare = function (id) { return id.toLowerCase().replace(/-/g, '').replace(/^0+/, ''); };
    return newId.indexOf('00000000-0000-0000-') === 0 &&
        bare(newId).length >= 12 &&
        bare(oldId).indexOf(bare(newId)) === 0;
}
```

One phone can have several old IDs, for example from before and after a SIM card was added. After a match, replace the old ID, because it usually contains the phone's full IMEI. Don't use a match to log someone in or to merge accounts.

### Apps that use the ID offline

If the ID is a licence key or protects local data, save it before you upgrade. Ship one release that is still on 1.3.2 and stores the current ID in your app's own storage. Then move to 2.0.0 and keep accepting the stored ID. Users who never open that release lose the old ID, and it can't be recovered on the phone, so give them another way back in.

## Privacy and security

- **The ID is not proof of identity.** An app or a user can send any value to your server. To check that a request comes from a genuine app and device, use [Play Integrity](https://developer.android.com/google/play/integrity/overview) or [App Attest](https://developer.apple.com/documentation/devicecheck).
- **Google Play:** if you send the ID to a server, declare "Device or other IDs" in the Data safety form. Don't link it to the advertising ID.
- **App Store:** if you store the ID on a server, declare "Device ID" in the [app privacy details](https://developer.apple.com/app-store/app-privacy-details/). Using it to track people across other companies' apps or websites requires their permission through App Tracking Transparency. The plugin includes a privacy manifest for its use of `NSUserDefaults`. If App Store Connect still reports a missing reason, add `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1` to the [`privacy-manifest` element](https://cordova.apache.org/announcements/2024/04/03/cordova-ios-7.1.0.html) in your app's `config.xml`.

## License

MIT
