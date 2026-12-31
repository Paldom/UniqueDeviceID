package hu.dpal.phonegap.plugins;

import org.apache.cordova.CallbackContext;
import org.apache.cordova.CordovaPlugin;
import org.json.JSONArray;

import android.content.Context;
import android.content.SharedPreferences;
import android.provider.Settings;

import java.util.UUID;

public class UniqueDeviceID extends CordovaPlugin {

    @Override
    public boolean execute(String action, JSONArray args, CallbackContext callbackContext) {
        if (!"get".equals(action)) {
            return false;
        }
        callbackContext.success(getUuid());
        return true;
    }

    private String getUuid() {
        Context context = cordova.getActivity().getApplicationContext();
        String androidId = Settings.Secure.getString(context.getContentResolver(), Settings.Secure.ANDROID_ID);

        // All zeros and 9774d56d682e549c are known bad values shared by many devices.
        if (androidId != null && !androidId.matches("0*|9774d56d682e549c")) {
            // Same layout 1.x produced when it had no IMEI or SIM serial, so those IDs stay valid.
            return String.format("%32s", androidId).replace(' ', '0')
                    .replaceAll("(\\w{8})(\\w{4})(\\w{4})(\\w{4})(\\w{12})", "$1-$2-$3-$4-$5");
        }

        // No usable ANDROID_ID: use a random ID, stored with the app's data.
        SharedPreferences prefs = context.getSharedPreferences("UniqueDeviceID", Context.MODE_PRIVATE);
        String uuid = prefs.getString("uuid", null);
        if (uuid == null) {
            uuid = UUID.randomUUID().toString();
            if (!prefs.edit().putString("uuid", uuid).commit()) {
                prefs.edit().remove("uuid").apply(); // the failed value is still in memory
                throw new IllegalStateException("Could not store the ID");
            }
        }
        return uuid;
    }
}
