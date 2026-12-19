package com.example.metro_go

import android.nfc.NfcAdapter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "metro_go/nfc"
    private var nfcAdapter: NfcAdapter? = null
    private var nfcChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        nfcAdapter = NfcAdapter.getDefaultAdapter(this)
        nfcChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)

        nfcChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> {
                    val adapter = nfcAdapter
                    result.success(adapter != null && adapter.isEnabled)
                }
                "startScan" -> {
                    val adapter = nfcAdapter
                    if (adapter == null || !adapter.isEnabled) {
                        result.success(false)
                    } else {
                        val flags = NfcAdapter.FLAG_READER_NFC_A or
                            NfcAdapter.FLAG_READER_NFC_B or
                            NfcAdapter.FLAG_READER_NFC_F or
                            NfcAdapter.FLAG_READER_NFC_V
                        adapter.enableReaderMode(
                            this,
                            { tag ->
                                val idBytes = tag.id
                                if (idBytes != null) {
                                    val uid = idBytes.joinToString(":") {
                                        "%02X".format(it.toInt() and 0xFF)
                                    }
                                    runOnUiThread {
                                        nfcChannel?.invokeMethod("onTagDiscovered", uid)
                                    }
                                }
                            },
                            flags,
                            null
                        )
                        result.success(true)
                    }
                }
                "stopScan" -> {
                    nfcAdapter?.disableReaderMode(this)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onPause() {
        super.onPause()
        nfcAdapter?.disableReaderMode(this)
    }
}