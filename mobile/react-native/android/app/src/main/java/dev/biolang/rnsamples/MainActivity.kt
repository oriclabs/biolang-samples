package dev.biolang.rnsamples

import android.os.Bundle
import com.facebook.react.ReactActivity
import com.facebook.react.ReactActivityDelegate
import com.facebook.react.defaults.DefaultReactActivityDelegate
import java.io.File

class MainActivity : ReactActivity() {

  /** The name of the main component registered from JavaScript (app.json). */
  override fun getMainComponentName(): String = "BioLangSamples"

  override fun createReactActivityDelegate(): ReactActivityDelegate =
      object : DefaultReactActivityDelegate(this, mainComponentName) {
        // App.tsx's props (LaunchProps in src/runner.ts): where files can go, the
        // ABI, and whether the app was started to run everything by itself:
        // adb shell am start -n dev.biolang.rnsamples/.MainActivity --ez autorun true
        override fun getLaunchOptions(): Bundle =
            Bundle().apply {
              putString("cacheDir", cacheDir.path)
              // A folder adb can read; the cache folder is the app's alone.
              putString("resultsDir", (getExternalFilesDir(null) ?: cacheDir).path)
              // The folder the app's libraries were installed in is named for it.
              putString("abi", File(applicationInfo.nativeLibraryDir).name)
              putBoolean("autorun", intent?.getBooleanExtra("autorun", false) ?: false)
            }
      }
}
