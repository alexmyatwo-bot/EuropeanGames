#!/bin/bash
set -e
D=android
W=$D/app/src/main/assets
mkdir -p "$W" "$D/app/src/main/java/com/sharqaat/games" "$D/app/src/main/res/xml"
cp index.html products.json "$W/"
cat > "$D/settings.gradle" <<'EOF'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositories { google(); mavenCentral() } }
rootProject.name = "SharqaatGames"
include ':app'
EOF
cat > "$D/build.gradle" <<'EOF'
plugins { id 'com.android.application' version '8.5.2' apply false }
EOF
echo 'android.useAndroidX=true' > "$D/gradle.properties"
cat > "$D/app/build.gradle" <<'EOF'
plugins { id 'com.android.application' }
android {
    namespace 'com.sharqaat.games'
    compileSdk 34
    defaultConfig { applicationId 'com.sharqaat.games'; minSdk 21; targetSdk 34; versionCode 1; versionName '1.0' }
    compileOptions { sourceCompatibility JavaVersion.VERSION_17; targetCompatibility JavaVersion.VERSION_17 }
}
dependencies { implementation 'androidx.webkit:webkit:1.11.0'; implementation 'androidx.core:core:1.13.1' }
EOF
cat > "$D/app/src/main/AndroidManifest.xml" <<'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <application android:label="الشرقاط للألعاب الاوربيه" android:theme="@android:style/Theme.DeviceDefault.NoActionBar" android:usesCleartextTraffic="false">
        <activity android:name=".MainActivity" android:exported="true" android:configChanges="orientation|screenSize|keyboardHidden">
            <intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
        </activity>
        <provider android:name="androidx.core.content.FileProvider" android:authorities="com.sharqaat.games.files" android:exported="false" android:grantUriPermissions="true">
            <meta-data android:name="android.support.FILE_PROVIDER_PATHS" android:resource="@xml/file_paths"/>
        </provider>
    </application>
</manifest>
EOF
cat > "$D/app/src/main/res/xml/file_paths.xml" <<'EOF'
<paths><cache-path name="shared_images" path="shared/"/></paths>
EOF
cat > "$D/app/src/main/java/com/sharqaat/games/MainActivity.java" <<'EOF'
package com.sharqaat.games;
import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.*;
import androidx.core.content.FileProvider;
import androidx.webkit.WebViewAssetLoader;
import java.io.*;
import android.util.Base64;

public class MainActivity extends Activity {
    WebView web;
    class Bridge {
        @JavascriptInterface public void share(String text, String dataUrl, String number) {
            runOnUiThread(() -> {
                try {
                    String raw = dataUrl.substring(dataUrl.indexOf(",") + 1);
                    byte[] bytes = Base64.decode(raw, Base64.DEFAULT);
                    File dir = new File(getCacheDir(), "shared"); dir.mkdirs();
                    File file = new File(dir, "game-image.jpg");
                    try (FileOutputStream out = new FileOutputStream(file)) { out.write(bytes); }
                    Uri uri = FileProvider.getUriForFile(MainActivity.this, "com.sharqaat.games.files", file);
                    Intent send = new Intent(Intent.ACTION_SEND);
                    send.setType("image/jpeg");
                    send.putExtra(Intent.EXTRA_STREAM, uri);
                    send.putExtra(Intent.EXTRA_TEXT, text + "\nيرجى إرسال الطلب إلى: " + number);
                    send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                    startActivity(Intent.createChooser(send, "إرسال صورة اللعبة عبر واتساب"));
                } catch (Exception ex) {
                    Intent view = new Intent(Intent.ACTION_VIEW, Uri.parse("https://wa.me/" + number + "?text=" + Uri.encode(text)));
                    startActivity(view);
                }
            });
        }
    }
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        web = new WebView(this);
        web.getSettings().setJavaScriptEnabled(true);
        web.getSettings().setDomStorageEnabled(true);
        WebViewAssetLoader loader = new WebViewAssetLoader.Builder()
            .addPathHandler("/assets/", new WebViewAssetLoader.AssetsPathHandler(this)).build();
        web.setWebViewClient(new WebViewClient() {
            @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) {
                return loader.shouldInterceptRequest(r.getUrl());
            }
        });
        web.addJavascriptInterface(new Bridge(), "Android");
        setContentView(web);
        web.loadUrl("https://appassets.androidplatform.net/assets/index.html");
    }
}
EOF
