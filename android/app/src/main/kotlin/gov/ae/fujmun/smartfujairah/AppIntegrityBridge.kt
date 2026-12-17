package gov.ae.fujmun.smartfujairah

import android.content.Context

import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.StandardIntegrityManager
import com.google.android.play.core.integrity.StandardIntegrityManager.PrepareIntegrityTokenRequest
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityTokenRequest

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class AppIntegrityBridge(
    context: Context,
    messenger: BinaryMessenger
) {
    private val channel = MethodChannel(
        messenger,
        "smartfujairah/app_integrity"
    )

    private val manager =
        IntegrityManagerFactory.createStandard(
            context.applicationContext
        )

    private var provider:
        StandardIntegrityManager.StandardIntegrityTokenProvider? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "prepareAndroid" -> {
                    val projectNumber =
                        call.argument<Number>(
                            "cloudProjectNumber"
                        )?.toLong()

                    if (projectNumber == null ||
                        projectNumber <= 0L
                    ) {
                        result.error(
                            "INVALID_ARGUMENT",
                            "A valid Cloud project number is required.",
                            null
                        )
                    } else {
                        prepare(projectNumber, result)
                    }
                }

                "androidToken" -> {
                    val requestHash =
                        call.argument<String>(
                            "requestHash"
                        )

                    if (requestHash.isNullOrBlank() ||
                        requestHash.length > 500
                    ) {
                        result.error(
                            "INVALID_ARGUMENT",
                            "A valid request hash is required.",
                            null
                        )
                    } else {
                        requestToken(
                            requestHash,
                            result
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun prepare(
        projectNumber: Long,
        result: MethodChannel.Result
    ) {
        val request =
            PrepareIntegrityTokenRequest.builder()
                .setCloudProjectNumber(
                    projectNumber
                )
                .build()

        manager.prepareIntegrityToken(request)
            .addOnSuccessListener { tokenProvider ->
                provider = tokenProvider
                result.success(null)
            }
            .addOnFailureListener {
                provider = null

                result.error(
                    "INTEGRITY_PREPARE_FAILED",
                    "Unable to prepare Play Integrity.",
                    null
                )
            }
    }

    private fun requestToken(
        requestHash: String,
        result: MethodChannel.Result
    ) {
        val currentProvider = provider

        if (currentProvider == null) {
            result.error(
                "INTEGRITY_NOT_PREPARED",
                "Prepare Play Integrity first.",
                null
            )
            return
        }

        val request =
            StandardIntegrityTokenRequest.builder()
                .setRequestHash(requestHash)
                .build()

        currentProvider.request(request)
           .addOnSuccessListener { token ->
    val integrityToken = token.token()

    android.util.Log.i(
        "PLAY_INTEGRITY",
        "Integrity token generated successfully"
    )

    result.success(integrityToken)
}
            .addOnFailureListener {
                // Prepare again before a subsequent retry.
                provider = null

                result.error(
                    "INTEGRITY_REQUEST_FAILED",
                    "Unable to obtain integrity proof.",
                    null
                )
            }
    }
}
