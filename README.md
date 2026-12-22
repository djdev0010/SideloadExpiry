# Sideload Expiry

Shows when the sideloaded apps on your iPhone or iPad expire.

Requires Xcode, and a device that is paired with this Mac with Developer Mode on.

    ./build.sh
    open "build/Sideload Expiry.app"

- Right-click an app to hide it.
- Notifications are scheduled from the last scan; reopen the app after refreshing or reinstalling
  apps so the dates update.
- Games that run inside LiveContainer are not installed apps, so they share LiveContainer's date.
- An app shows "Unknown" when no provisioning profile on the device is named after it.
