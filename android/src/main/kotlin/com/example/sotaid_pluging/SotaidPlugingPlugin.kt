package com.example.sotaid_pluging

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.nfc.NfcAdapter
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import androidx.annotation.NonNull

class SotaidPlugingPlugin: FlutterPlugin, MethodCallHandler, io.flutter.embedding.engine.plugins.activity.ActivityAware {
  private lateinit var channel : MethodChannel
  private lateinit var context: Context
  private lateinit var flutterPluginBinding: FlutterPlugin.FlutterPluginBinding
  private var activity: android.app.Activity? = null
  private var pendingNfcResult: MethodChannel.Result? = null

  override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    this.flutterPluginBinding = flutterPluginBinding
    channel = MethodChannel(flutterPluginBinding.binaryMessenger, "sotaid_pluging")
    channel.setMethodCallHandler(this)
    context = flutterPluginBinding.applicationContext
  }

  override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: Result) {
    when (call.method) {
      "getPlatformVersion" -> {
        result.success("Android ${android.os.Build.VERSION.RELEASE}")
      }
      "checkCameraPermission" -> {
        result.success(checkCameraPermission())
      }
      "requestCameraPermission" -> {
        result.success(requestCameraPermission())
      }
      "checkStoragePermission" -> {
        result.success(checkStoragePermission())
      }
      "requestStoragePermission" -> {
        result.success(requestStoragePermission())
      }
      "isNfcAvailable" -> {
        result.success(isNfcAvailable())
      }
      "isNfcEnabled" -> {
        result.success(isNfcEnabled())
      }
      "readNfcDocument" -> {
        val documentType = call.argument<String>("document_type") ?: ""
        readNfcDocument(documentType, result)
      }
      else -> {
        result.notImplemented()
      }
    }
  }

  private fun checkCameraPermission(): Boolean {
    return ContextCompat.checkSelfPermission(
      context,
      Manifest.permission.CAMERA
    ) == PackageManager.PERMISSION_GRANTED
  }

  private fun checkStoragePermission(): Boolean {
    return ContextCompat.checkSelfPermission(
      context,
      Manifest.permission.READ_EXTERNAL_STORAGE
    ) == PackageManager.PERMISSION_GRANTED
  }

  private fun requestCameraPermission(): Boolean {
    // For now, return true as a placeholder
    // In a real implementation, you would need to handle the permission request
    // through the Flutter activity, which requires more complex setup
    return true
  }

  private fun requestStoragePermission(): Boolean {
    // For now, return true as a placeholder
    // In a real implementation, you would need to handle the permission request
    // through the Flutter activity, which requires more complex setup
    return true
  }

  private fun isNfcAvailable(): Boolean {
    return try {
      val nfcAdapter = NfcAdapter.getDefaultAdapter(context)
      val available = nfcAdapter != null
      println("🔍 NFC Available check: adapter=$nfcAdapter, result=$available")
      available
    } catch (e: Exception) {
      println("❌ Error checking NFC availability: ${e.message}")
      false
    }
  }

  private fun isNfcEnabled(): Boolean {
    return try {
      val nfcAdapter = NfcAdapter.getDefaultAdapter(context)
      val enabled = nfcAdapter != null && nfcAdapter.isEnabled
      println("🔓 NFC Enabled check: adapter=$nfcAdapter, isEnabled=${nfcAdapter?.isEnabled}, result=$enabled")
      enabled
    } catch (e: Exception) {
      println("❌ Error checking NFC enabled status: ${e.message}")
      false
    }
  }

  private fun readNfcDocument(documentType: String, result: Result) {
    try {
      println("🔍 Reading NFC document with type: $documentType")
      
      // Store the pending result to handle it when the activity returns
      pendingNfcResult = result
      
      // Get the current activity
      val currentActivity = activity
      if (currentActivity == null) {
        println("❌ No activity available for NFC reading")
        result.error("NO_ACTIVITY", "No activity available for NFC reading", null)
        return
      }
      
      // Launch the NFC reader activity
      val intent = android.content.Intent(currentActivity, Class.forName("com.sotaid.nfc_reader.NfcReaderActivity"))
      intent.putExtra("document_type", documentType)
      
      // Use startActivityForResult to get the result back
      currentActivity.startActivityForResult(intent, 123)
      
      println("✅ NFC reader activity launched with request code 123")
      
      // Don't call result.success() here - we'll handle it in the activity result listener
      
    } catch (e: Exception) {
      println("❌ Error reading NFC document: ${e.message}")
      result.error("NFC_READ_ERROR", "Failed to read NFC document", e.message)
    }
  }

  override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
  }

  // ---- ActivityAware ----
  override fun onAttachedToActivity(binding: io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding) {
    activity = binding.activity
    binding.addActivityResultListener { requestCode, resultCode, data ->
      if (requestCode == 123 && resultCode == android.app.Activity.RESULT_OK) {
        println("✅ NFC activity returned result")
        // Handle the NFC result here
        val documentJson = data?.getStringExtra("document")
        if (documentJson != null) {
          println("✅ NFC document read successfully: $documentJson")
          pendingNfcResult?.success(documentJson)
        } else {
          println("❌ NFC activity returned null result")
          pendingNfcResult?.success(null)
        }
        pendingNfcResult = null
        true
      } else {
        println("❌ NFC activity returned with result code: $resultCode")
        pendingNfcResult?.error("NFC_ACTIVITY_ERROR", "NFC activity failed", "Result code: $resultCode")
        pendingNfcResult = null
        false
      }
    }
  }

  override fun onDetachedFromActivityForConfigChanges() {
    activity = null
  }

  override fun onReattachedToActivityForConfigChanges(binding: io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding) {
    activity = binding.activity
  }

  override fun onDetachedFromActivity() {
    activity = null
  }
} 