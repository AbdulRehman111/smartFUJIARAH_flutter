package gov.ae.fujmun.smartfujairah.payment

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import org.json.JSONObject
import payment.sdk.android.cardpayment.CardPaymentData
import payment.sdk.android.payments.PaymentsRequest
import java.io.OutputStreamWriter
import java.net.URL
import javax.net.ssl.HttpsURLConnection
import gov.ae.fujmun.smartfujairah.BuildConfig

class NGeniusPaymentPlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler,
    ActivityAware,
    PluginRegistry.ActivityResultListener {

    companion object {
        private const val TAG = "NGenius"
        private const val PAYMENT_REQUEST_CODE = 100
    }

    private var channel: MethodChannel? = null
    private var activity: Activity? = null
    private var context: Context? = null
    private var pendingResult: MethodChannel.Result? = null

    private var currentAccessToken: String? = null
    private var currentOrderRef: String? = null
    private var currentOutletId: String? = null

    private val mainHandler = Handler(Looper.getMainLooper())

    /**
     * N-Genius configuration comes from Android BuildConfig.
     *
     * Configure these values in android/app/build.gradle.kts.
     */
    private val baseUrl: String
        get() = BuildConfig.NGENIUS_BASE_URL

    private val channelName: String
        get() = BuildConfig.NGENIUS_CHANNEL

    private fun resultMap(vararg pairs: Pair<String, Any?>): HashMap<String, Any?> {
        val map = HashMap<String, Any?>()

        for ((key, value) in pairs) {
            map[key] = value
        }

        return map
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext

        channel = MethodChannel(
            binding.binaryMessenger,
            channelName
        )

        channel?.setMethodCallHandler(this)

        Log.d(TAG, "Plugin attached to engine")
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity

        binding.addActivityResultListener(this)

        Log.d(TAG, "Plugin attached to activity")
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(
        binding: ActivityPluginBinding
    ) {
        activity = binding.activity

        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onMethodCall(
        call: MethodCall,
        result: MethodChannel.Result
    ) {
        Log.d(TAG, "onMethodCall: ${call.method}")

        when (call.method) {

            "initializeSDK" -> {
                payment.sdk.android.SDKConfig.shouldShowOrderAmount(true)
                result.success(true)
            }

            "getAccessToken" -> {
                val apiKey = call.argument<String>("apiKey")

                if (apiKey == null) {
                    result.error(
                        "INVALID_ARGS",
                        "apiKey is required",
                        null
                    )
                    return
                }

                getAccessToken(apiKey, result)
            }

            "createOrder" -> {
                val token = call.argument<String>("token")
                val amount = call.argument<Int>("amount")
                val currency = call.argument<String>("currency")
                val outletId = call.argument<String>("outletId")
                val referenceNumber =
                    call.argument<String>("referenceNumber")
                val customerEmail =
                    call.argument<String>("customerEmail")
                val description =
                    call.argument<String>("description")

                if (
                    token == null ||
                    amount == null ||
                    currency == null ||
                    outletId == null
                ) {
                    result.error(
                        "INVALID_ARGS",
                        "token, amount, currency, outletId required",
                        null
                    )
                    return
                }

                currentOutletId = outletId

                createOrder(
                    token = token,
                    amount = amount,
                    currency = currency,
                    outletId = outletId,
                    referenceNumber = referenceNumber,
                    customerEmail = customerEmail,
                    description = description,
                    result = result
                )
            }

            "startCardPayment" -> {
                val payPageUrl =
                    call.argument<String>("payPageUrl")

                val authUrl =
                    call.argument<String>("authUrl")

                if (payPageUrl == null || authUrl == null) {
                    result.error(
                        "INVALID_ARGS",
                        "payPageUrl and authUrl are required",
                        null
                    )
                    return
                }

                startCardPayment(
                    payPageUrl = payPageUrl,
                    authUrl = authUrl,
                    result = result
                )
            }

            "getOrderStatus" -> {
                val orderUrl =
                    call.argument<String>("orderUrl")

                val accessToken =
                    call.argument<String>("accessToken")

                if (orderUrl == null || accessToken == null) {
                    result.error(
                        "INVALID_ARGS",
                        "orderUrl and accessToken required",
                        null
                    )
                    return
                }

                getOrderStatus(
                    orderUrl = orderUrl,
                    accessToken = accessToken,
                    result = result
                )
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    private fun getOrderStatus(
        orderUrl: String,
        accessToken: String,
        result: MethodChannel.Result
    ) {
        Thread {
            try {
                val url = URL(orderUrl)

                val connection =
                    url.openConnection() as HttpsURLConnection

                connection.requestMethod = "GET"

                connection.setRequestProperty(
                    "Authorization",
                    "Bearer $accessToken"
                )

                connection.setRequestProperty(
                    "Accept",
                    "application/vnd.ni-payment.v2+json"
                )

                val responseCode = connection.responseCode

                if (responseCode == 200) {
                    val response =
                        connection.inputStream
                            .bufferedReader()
                            .readText()

                    val json = JSONObject(response)

                    val resultMap = HashMap<String, Any?>()

                    resultMap["reference"] =
                        json.optString("reference", "")

                    resultMap["state"] =
                        json.optString("state", "")

                    resultMap["fullResponse"] =
                        response

                    val embedded =
                        json.optJSONObject("_embedded")

                    val payments =
                        embedded?.optJSONArray("payment")

                    if (payments != null && payments.length() > 0) {
                        val payment =
                            payments.getJSONObject(0)

                        resultMap["paymentState"] =
                            payment.optString("state", "")

                        resultMap["authorizationCode"] =
                            payment.optString("authResponse", "")

                        resultMap["paymentReference"] =
                            payment.optString("reference", "")

                        val paymentMethod =
                            payment.optJSONObject("paymentMethod")

                        if (paymentMethod != null) {
                            resultMap["scheme"] =
                                paymentMethod.optString("name", "")

                            resultMap["pan"] =
                                paymentMethod.optString("pan", "")

                            resultMap["cardholderName"] =
                                paymentMethod.optString(
                                    "cardholderName",
                                    ""
                                )
                        }
                    }

                    mainHandler.post {
                        result.success(resultMap)
                    }
                } else {
                    val error =
                        connection.errorStream
                            ?.bufferedReader()
                            ?.readText()
                            ?: "Unknown"

                    mainHandler.post {
                        result.error(
                            "ORDER_STATUS_ERROR",
                            "HTTP $responseCode: $error",
                            null
                        )
                    }
                }

            } catch (e: Exception) {
                mainHandler.post {
                    result.error(
                        "ORDER_STATUS_ERROR",
                        e.message,
                        null
                    )
                }
            }
        }.start()
    }

    private fun getAccessToken(
        apiKey: String,
        result: MethodChannel.Result
    ) {
        Log.d(TAG, "=== Getting Access Token ===")

        Thread {
            try {
                val url =
                    URL("$baseUrl/identity/auth/access-token")

                val connection =
                    url.openConnection() as HttpsURLConnection

                connection.requestMethod = "POST"

                connection.setRequestProperty(
                    "Authorization",
                    "Basic $apiKey"
                )

                connection.setRequestProperty(
                    "Content-Type",
                    "application/vnd.ni-identity.v1+json"
                )

                connection.setRequestProperty(
                    "Accept",
                    "application/vnd.ni-identity.v1+json"
                )

                connection.doOutput = true

                connection.outputStream.use {
                    it.write(ByteArray(0))
                }

                val responseCode =
                    connection.responseCode

                Log.d(
                    TAG,
                    "Token response code: $responseCode"
                )

                if (responseCode == 200) {
                    val response =
                        connection.inputStream
                            .bufferedReader()
                            .readText()

                    val json =
                        JSONObject(response)

                    val token =
                        json.getString("access_token")

                    currentAccessToken = token

                    Log.d(
                        TAG,
                        "Access token obtained successfully"
                    )

                    mainHandler.post {
                        result.success(token)
                    }
                } else {
                    val error =
                        connection.errorStream
                            ?.bufferedReader()
                            ?.readText()
                            ?: "Unknown error"

                    Log.e(
                        TAG,
                        "Token error ($responseCode): $error"
                    )

                    mainHandler.post {
                        result.error(
                            "TOKEN_ERROR",
                            "HTTP $responseCode: $error",
                            null
                        )
                    }
                }

            } catch (e: Exception) {
                Log.e(
                    TAG,
                    "Token exception",
                    e
                )

                mainHandler.post {
                    result.error(
                        "TOKEN_ERROR",
                        e.message,
                        null
                    )
                }
            }
        }.start()
    }

    private fun createOrder(
        token: String,
        amount: Int,
        currency: String,
        outletId: String,
        referenceNumber: String?,
        customerEmail: String?,
        description: String?,
        result: MethodChannel.Result
    ) {
        Log.d(TAG, "=== Creating Order ===")

        Thread {
            try {
                val url =
                    URL(
                        "$baseUrl/transactions/outlets/$outletId/orders"
                    )

                val connection =
                    url.openConnection() as HttpsURLConnection

                connection.requestMethod = "POST"

                connection.setRequestProperty(
                    "Authorization",
                    "Bearer $token"
                )

                connection.setRequestProperty(
                    "Content-Type",
                    "application/vnd.ni-payment.v2+json"
                )

                connection.setRequestProperty(
                    "Accept",
                    "application/vnd.ni-payment.v2+json"
                )

                connection.doOutput = true

                val body =
                    JSONObject().apply {

                        put(
                            "action",
                            "SALE"
                        )

                        put(
                            "amount",
                            JSONObject().apply {
                                put(
                                    "currencyCode",
                                    currency
                                )

                                put(
                                    "value",
                                    amount
                                )
                            }
                        )

                        put(
                            "merchantAttributes",
                            JSONObject().apply {
                                put(
                                    "redirectUrl",
                                    "https://smartfujairah.ae/payment/callback"
                                )
                            }
                        )

                        if (!referenceNumber.isNullOrEmpty()) {
                            put(
                                "merchantOrderReference",
                                referenceNumber
                            )
                        }

                        if (!customerEmail.isNullOrEmpty()) {
                            put(
                                "emailAddress",
                                customerEmail
                            )
                        }

                        if (!description.isNullOrEmpty()) {
                            put(
                                "merchantDefinedData",
                                JSONObject().apply {
                                    put(
                                        "description",
                                        description
                                    )
                                }
                            )
                        }
                    }

                Log.d(
                    TAG,
                    "Create order body: $body"
                )

                val writer =
                    OutputStreamWriter(
                        connection.outputStream
                    )

                writer.write(body.toString())
                writer.flush()
                writer.close()

                val responseCode =
                    connection.responseCode

                Log.d(
                    TAG,
                    "Order response code: $responseCode"
                )

                if (
                    responseCode == 200 ||
                    responseCode == 201
                ) {
                    val response =
                        connection.inputStream
                            .bufferedReader()
                            .readText()

                    Log.d(
                        TAG,
                        "Order response: $response"
                    )

                    val json =
                        JSONObject(response)

                    val orderRef =
                        json.optString(
                            "reference",
                            ""
                        )

                    currentOrderRef = orderRef

                    Log.d(
                        TAG,
                        "Order reference: $orderRef"
                    )

                    val links =
                        json.optJSONObject("_links")

                    val payPageUrl =
                        links
                            ?.optJSONObject("payment")
                            ?.optString("href", "")
                            ?: ""

                    val authUrl =
                        links
                            ?.optJSONObject(
                                "payment-authorization"
                            )
                            ?.optString("href", "")
                            ?: ""

                    val selfLink =
                        links
                            ?.optJSONObject("self")
                            ?.optString("href", "")
                            ?: ""

                    Log.d(
                        TAG,
                        "Pay page URL: $payPageUrl"
                    )

                    Log.d(
                        TAG,
                        "Auth URL: $authUrl"
                    )

                    val resultMap =
                        HashMap<String, Any?>()

                    resultMap["orderRef"] =
                        orderRef

                    resultMap["payPageUrl"] =
                        payPageUrl

                    resultMap["authUrl"] =
                        authUrl

                    resultMap["selfUrl"] =
                        selfLink

                    resultMap["orderResponse"] =
                        response

                    resultMap["merchantOrderReference"] =
                        referenceNumber

                    mainHandler.post {
                        result.success(resultMap)
                    }

                } else {
                    val error =
                        connection.errorStream
                            ?.bufferedReader()
                            ?.readText()
                            ?: "Unknown error"

                    Log.e(
                        TAG,
                        "Order error ($responseCode): $error"
                    )

                    mainHandler.post {
                        result.error(
                            "ORDER_ERROR",
                            "HTTP $responseCode: $error",
                            null
                        )
                    }
                }

            } catch (e: Exception) {
                Log.e(
                    TAG,
                    "Order exception",
                    e
                )

                mainHandler.post {
                    result.error(
                        "ORDER_ERROR",
                        e.message,
                        null
                    )
                }
            }
        }.start()
    }

    private fun startCardPayment(
        payPageUrl: String,
        authUrl: String,
        result: MethodChannel.Result
    ) {
        val act = activity

        if (act == null) {
            result.error(
                "NO_ACTIVITY",
                "Activity not available",
                null
            )
            return
        }

        pendingResult = result

        try {
            Log.d(
                TAG,
                "=== Starting Payment ==="
            )

            Log.d(
                TAG,
                "Pay page URL: $payPageUrl"
            )

            Log.d(
                TAG,
                "Auth URL: $authUrl"
            )

            val request =
                PaymentsRequest.builder()
                    .gatewayAuthorizationUrl(authUrl)
                    .payPageUrl(payPageUrl)
                    .build()

            Log.d(
                TAG,
                "PaymentsRequest built successfully"
            )

            val intent =
                request.toIntent(act)

            act.startActivityForResult(
                intent,
                PAYMENT_REQUEST_CODE
            )

            Log.d(
                TAG,
                "PaymentsActivity launched"
            )

        } catch (e: Exception) {
            Log.e(
                TAG,
                "Error starting payment",
                e
            )

            pendingResult = null

            result.error(
                "PAYMENT_ERROR",
                "Failed to launch payment: ${e.message}",
                null
            )
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ): Boolean {

        Log.d(
            TAG,
            "=== onActivityResult ==="
        )

        Log.d(
            TAG,
            "requestCode=$requestCode, resultCode=$resultCode"
        )

        if (requestCode != PAYMENT_REQUEST_CODE) {
            return false
        }

        val result = pendingResult

        if (result == null) {
            Log.e(
                TAG,
                "No pending result for payment callback"
            )

            return true
        }

        pendingResult = null

        if (resultCode == Activity.RESULT_CANCELED) {
            Log.d(
                TAG,
                "Payment cancelled by user"
            )

            result.success(
                resultMap(
                    "status" to "cancelled",
                    "reason" to "User cancelled payment"
                )
            )

            return true
        }

        if (resultCode == Activity.RESULT_OK) {

            if (data != null) {
                try {
                    val cardPaymentData =
                        CardPaymentData.getFromIntent(data)

                    val code =
                        cardPaymentData.code

                    val reason =
                        cardPaymentData.reason
                            ?: "unknown"

                    Log.d(
                        TAG,
                        "CardPaymentData.code: $code, reason: $reason"
                    )

                    when (code) {

                        CardPaymentData.STATUS_PAYMENT_AUTHORIZED,
                        CardPaymentData.STATUS_PAYMENT_CAPTURED,
                        CardPaymentData.STATUS_PAYMENT_PURCHASED -> {

                            fetchFullOrderDetails(
                                result,
                                reason
                            )

                            return true
                        }

                        CardPaymentData.STATUS_PAYMENT_FAILED -> {

                            result.success(
                                resultMap(
                                    "status" to "failed",
                                    "reason" to reason
                                )
                            )

                            return true
                        }

                        CardPaymentData.STATUS_GENERIC_ERROR -> {

                            result.success(
                                resultMap(
                                    "status" to "failed",
                                    "reason" to "Error: $reason"
                                )
                            )

                            return true
                        }
                    }

                } catch (e: Exception) {
                    Log.w(
                        TAG,
                        "CardPaymentData.getFromIntent failed, checking order status...",
                        e
                    )
                }
            }

            checkOrderStatusAsync(
                result,
                "Payment completed, verifying status"
            )

            return true
        }

        result.success(
            resultMap(
                "status" to "failed",
                "reason" to "Unknown result code: $resultCode"
            )
        )

        return true
    }

    private fun fetchFullOrderDetails(
        result: MethodChannel.Result,
        originalReason: String
    ) {
        val token = currentAccessToken
        val orderRef = currentOrderRef
        val outletId = currentOutletId

        if (
            token == null ||
            orderRef == null ||
            outletId == null
        ) {
            result.success(
                resultMap(
                    "status" to "captured",
                    "reason" to originalReason
                )
            )

            return
        }

        Thread {
            try {
                Thread.sleep(1000)

                val url =
                    URL(
                        "$baseUrl/transactions/outlets/$outletId/orders/$orderRef"
                    )

                val connection =
                    url.openConnection() as HttpsURLConnection

                connection.requestMethod = "GET"

                connection.setRequestProperty(
                    "Authorization",
                    "Bearer $token"
                )

                connection.setRequestProperty(
                    "Accept",
                    "application/vnd.ni-payment.v2+json"
                )

                val responseCode =
                    connection.responseCode

                Log.d(
                    TAG,
                    "Full order status response code: $responseCode"
                )

                if (responseCode == 200) {

                    val response =
                        connection.inputStream
                            .bufferedReader()
                            .readText()

                    val json =
                        JSONObject(response)

                    Log.d(
                        TAG,
                        "Full order response: $response"
                    )

                    val embedded =
                        json.optJSONObject("_embedded")

                    val payments =
                        embedded?.optJSONArray("payment")

                    var paymentState = "captured"
                    var authCode = ""
                    var scheme = ""
                    var pan = ""
                    var cardholderName = ""
                    var paymentRef = ""

                    if (
                        payments != null &&
                        payments.length() > 0
                    ) {
                        val payment =
                            payments.getJSONObject(0)

                        paymentState =
                            payment.optString(
                                "state",
                                "CAPTURED"
                            ).lowercase()

                        authCode =
                            payment.optString(
                                "authResponse",
                                ""
                            )

                        paymentRef =
                            payment.optString(
                                "reference",
                                ""
                            )

                        val paymentCard =
                            payment.optJSONObject(
                                "paymentMethod"
                            )

                        if (paymentCard != null) {

                            scheme =
                                paymentCard.optString(
                                    "name",
                                    ""
                                )

                            pan =
                                paymentCard.optString(
                                    "pan",
                                    ""
                                )

                            cardholderName =
                                paymentCard.optString(
                                    "cardholderName",
                                    ""
                                )
                        }

                        val threeDSAuth =
                            payment.optJSONObject("3ds")

                        if (
                            authCode.isEmpty() &&
                            threeDSAuth != null
                        ) {
                            authCode =
                                threeDSAuth.optString(
                                    "authorizationCode",
                                    ""
                                )
                        }

                        if (authCode.isEmpty()) {
                            authCode =
                                payment.optString(
                                    "authorizationCode",
                                    ""
                                )
                        }
                    }

                    val status =
                        when (paymentState.uppercase()) {
                            "CAPTURED",
                            "PURCHASED" -> "captured"

                            "AUTHORIZED" -> "authorized"

                            else -> paymentState
                        }

                    mainHandler.post {

                        result.success(
                            resultMap(
                                "status" to status,
                                "reason" to originalReason,
                                "authCode" to authCode,
                                "scheme" to scheme,
                                "pan" to pan,
                                "cardholderName" to cardholderName,
                                "paymentReference" to paymentRef,
                                "orderReference" to orderRef
                            )
                        )
                    }

                } else {

                    Log.e(
                        TAG,
                        "Failed to fetch order details: $responseCode"
                    )

                    mainHandler.post {
                        result.success(
                            resultMap(
                                "status" to "captured",
                                "reason" to originalReason
                            )
                        )
                    }
                }

            } catch (e: Exception) {

                Log.e(
                    TAG,
                    "fetchFullOrderDetails exception",
                    e
                )

                mainHandler.post {
                    result.success(
                        resultMap(
                            "status" to "captured",
                            "reason" to originalReason
                        )
                    )
                }
            }
        }.start()
    }

    private fun checkOrderStatusAsync(
        result: MethodChannel.Result,
        originalReason: String
    ) {
        val token = currentAccessToken
        val orderRef = currentOrderRef
        val outletId = currentOutletId

        if (
            token == null ||
            orderRef == null ||
            outletId == null
        ) {
            result.success(
                resultMap(
                    "status" to "unknown",
                    "reason" to originalReason
                )
            )

            return
        }

        Thread {

            var retryCount = 0
            val maxRetries = 3

            while (retryCount < maxRetries) {

                try {

                    val sleepMs =
                        if (retryCount == 0) {
                            2000L
                        } else {
                            3000L
                        }

                    Thread.sleep(sleepMs)

                    val url =
                        URL(
                            "$baseUrl/transactions/outlets/$outletId/orders/$orderRef"
                        )

                    val connection =
                        url.openConnection() as HttpsURLConnection

                    connection.requestMethod = "GET"

                    connection.setRequestProperty(
                        "Authorization",
                        "Bearer $token"
                    )

                    connection.setRequestProperty(
                        "Accept",
                        "application/vnd.ni-payment.v2+json"
                    )

                    val responseCode =
                        connection.responseCode

                    if (responseCode == 200) {

                        val response =
                            connection.inputStream
                                .bufferedReader()
                                .readText()

                        val json =
                            JSONObject(response)

                        val embedded =
                            json.optJSONObject("_embedded")

                        val payments =
                            embedded?.optJSONArray("payment")

                        var paymentState =
                            json.optString(
                                "state",
                                "UNKNOWN"
                            )

                        if (
                            payments != null &&
                            payments.length() > 0
                        ) {
                            paymentState =
                                payments
                                    .getJSONObject(0)
                                    .optString(
                                        "state",
                                        "UNKNOWN"
                                    )
                        }

                        if (
                            paymentState == "STARTED" &&
                            retryCount < maxRetries - 1
                        ) {
                            retryCount++
                            continue
                        }

                        val status =
                            when (paymentState.uppercase()) {

                                "CAPTURED",
                                "PURCHASED" -> "captured"

                                "AUTHORIZED" -> "authorized"

                                "FAILED" -> "failed"

                                "STARTED" -> "pending"

                                else -> "unknown"
                            }

                        mainHandler.post {

                            result.success(
                                resultMap(
                                    "status" to status,
                                    "reason" to "Order: $paymentState"
                                )
                            )
                        }

                        return@Thread
                    }

                } catch (e: Exception) {

                    Log.e(
                        TAG,
                        "Order status exception (retry $retryCount)",
                        e
                    )
                }

                retryCount++
            }

            mainHandler.post {

                result.success(
                    resultMap(
                        "status" to "unknown",
                        "reason" to originalReason
                    )
                )
            }
        }.start()
    }
}