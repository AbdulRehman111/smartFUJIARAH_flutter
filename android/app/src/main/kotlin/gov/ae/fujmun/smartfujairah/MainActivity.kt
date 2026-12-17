package gov.ae.fujmun.smartfujairah

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import gov.ae.fujmun.smartfujairah.payment.NGeniusPaymentPlugin

private var appIntegrityBridge:
    AppIntegrityBridge? = null
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(NGeniusPaymentPlugin())

        appIntegrityBridge = AppIntegrityBridge(
        applicationContext,
        flutterEngine.dartExecutor.binaryMessenger
    )
    }
}
