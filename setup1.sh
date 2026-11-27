#!/usr/bin/env bash
# Redat part 1 of 4: build config, manifest, icons, fare logic and the telebirr SMS reader.
set -euo pipefail
mkdir -p app/src/main/java/com/redat/taxi app/src/main/res/drawable

cat > settings.gradle.kts <<'EOF'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "Redat"
include(":app")
EOF

cat > build.gradle.kts <<'EOF'
plugins {
    id("com.android.application") version "8.7.3" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.0.21" apply false
}
EOF

cat > gradle.properties <<'EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
android.nonTransitiveRClass=true
kotlin.code.style=official
EOF

cat > app/build.gradle.kts <<'EOF'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "com.redat.taxi"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.redat.taxi"
        minSdk = 26
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
    }
    buildTypes {
        release { isMinifyEnabled = false }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    buildFeatures { compose = true }
}

dependencies {
    implementation(platform("androidx.compose:compose-bom:2024.12.01"))
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.8.1")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-core")
}
EOF

cat > app/src/main/AndroidManifest.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-feature android:name="android.hardware.telephony" android:required="false" />

    <uses-permission android:name="android.permission.RECEIVE_SMS" />
    <uses-permission android:name="android.permission.READ_SMS" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />
    <uses-permission android:name="android.permission.VIBRATE" />

    <application
        android:allowBackup="false"
        android:icon="@drawable/ic_launcher"
        android:roundIcon="@drawable/ic_launcher"
        android:label="Redat"
        android:supportsRtl="true"
        android:theme="@android:style/Theme.Material.NoActionBar">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <!-- Full-screen board that opens over the lock screen without unlocking -->
        <activity
            android:name=".BoardActivity"
            android:exported="false"
            android:excludeFromRecents="true"
            android:launchMode="singleTask"
            android:showWhenLocked="true"
            android:taskAffinity=""
            android:turnScreenOn="true" />

        <service
            android:name=".TripService"
            android:exported="false"
            android:foregroundServiceType="specialUse">
            <property
                android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
                android:value="Live lock-screen list of telebirr fare payments for the current taxi trip" />
        </service>

        <!-- Only the phone system can send SMS here (BROADCAST_SMS), so other apps can't fake it -->
        <receiver
            android:name=".SmsReceiver"
            android:exported="true"
            android:permission="android.permission.BROADCAST_SMS">
            <intent-filter android:priority="999">
                <action android:name="android.provider.Telephony.SMS_RECEIVED" />
            </intent-filter>
        </receiver>

        <receiver
            android:name=".BootReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
            </intent-filter>
        </receiver>
    </application>
</manifest>
EOF

cat > app/src/main/res/drawable/ic_stat_bus.xml <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF" android:fillType="evenOdd"
        android:pathData="M6,3H18A3,3 0 0,1 21,6V16A2,2 0 0,1 19,18H5A2,2 0 0,1 3,16V6A3,3 0 0,1 6,3Z M5.5,6.5H11.25V11H5.5Z M12.75,6.5H18.5V11H12.75Z M5.5,13.5H8.5V15.5H5.5Z M15.5,13.5H18.5V15.5H15.5Z" />
    <path android:fillColor="#FFFFFFFF"
        android:pathData="M5,17.5H8.5V20A1,1 0 0,1 7.5,21H6A1,1 0 0,1 5,20Z M15.5,17.5H19V20A1,1 0 0,1 18,21H16.5A1,1 0 0,1 15.5,20Z" />
</vector>
EOF

cat > app/src/main/res/drawable/ic_launcher.xml <<'EOF'
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_bg" />
    <foreground android:drawable="@drawable/ic_launcher_fg" />
</adaptive-icon>
EOF

cat > app/src/main/res/drawable/ic_launcher_bg.xml <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#FF0A2F6B" android:pathData="M0,0h108v108h-108z" />
    <path android:fillColor="#FF1E6FD9" android:pathData="M0,0h108v62L0,86z" />
</vector>
EOF

cat > app/src/main/res/drawable/ic_launcher_fg.xml <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <group android:scaleX="2.5" android:scaleY="2.5" android:translateX="24" android:translateY="24">
        <path android:fillColor="#FFFFFFFF" android:fillType="evenOdd"
            android:pathData="M6,3H18A3,3 0 0,1 21,6V16A2,2 0 0,1 19,18H5A2,2 0 0,1 3,16V6A3,3 0 0,1 6,3Z M5.5,6.5H11.25V11H5.5Z M12.75,6.5H18.5V11H12.75Z M5.5,13.5H8.5V15.5H5.5Z M15.5,13.5H18.5V15.5H15.5Z" />
        <path android:fillColor="#FFFFFFFF"
            android:pathData="M5,17.5H8.5V20A1,1 0 0,1 7.5,21H6A1,1 0 0,1 5,20Z M15.5,17.5H19V20A1,1 0 0,1 18,21H16.5A1,1 0 0,1 15.5,20Z" />
    </group>
    <path android:fillColor="#FF0A2F6B" android:pathData="M55,68a13,13 0 1,0 26,0a13,13 0 1,0 -26,0z" />
    <path android:fillColor="#FF22C55E" android:pathData="M57.5,68a10.5,10.5 0 1,0 21,0a10.5,10.5 0 1,0 -21,0z" />
    <path android:fillColor="#00000000" android:strokeColor="#FFFFFFFF" android:strokeWidth="3"
        android:strokeLineCap="round" android:strokeLineJoin="round"
        android:pathData="M62.5,68.5L66.5,72.5L74,64.5" />
</vector>
EOF

cat > app/src/main/java/com/redat/taxi/Core.kt <<'EOF'
package com.redat.taxi

import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.Random
import kotlin.math.floor

enum class Source { TELEBIRR, CASH, TEST }

const val UNKNOWN = "Unknown sender"

data class Payment(
    val id: String,
    val name: String,
    val phone: String,
    val amount: Double,
    val txn: String,
    val time: Long,
    val source: Source,
)

/** Same person in the same trip = one passenger, so 10 + a 5 top-up counts as 15 paid. */
val Payment.key: String
    get() = if (source == Source.CASH || name == UNKNOWN) id
    else name.lowercase(Locale.US) + "|" + phone.filter { it.isDigit() || it == '*' }

enum class Status { NO_FARE, PAID, UNDERPAID, TIP, ACCEPTED, CHANGE_GIVEN }

data class Check(val status: Status, val seats: Int, val short: Double, val tip: Double)

object Fare {
    /** Less than the fare = UNDERPAID. More than the fare (or N x fare) = TIP. */
    fun check(amount: Double, fare: Double, multiSeat: Boolean, settled: Boolean): Check {
        if (fare <= 0.0) return Check(Status.NO_FARE, 1, 0.0, 0.0)
        if (amount + 0.005 < fare) {
            return if (settled) Check(Status.ACCEPTED, 1, 0.0, 0.0)
            else Check(Status.UNDERPAID, 0, fare - amount, 0.0)
        }
        val seats = if (multiSeat) floor((amount + 0.005) / fare).toInt().coerceAtLeast(1) else 1
        val extra = amount - seats * fare
        return when {
            extra < 0.01 -> Check(Status.PAID, seats, 0.0, 0.0)
            settled -> Check(Status.CHANGE_GIVEN, seats, 0.0, 0.0)
            else -> Check(Status.TIP, seats, 0.0, extra)
        }
    }

    fun label(c: Check): String {
        val x = if (c.seats > 1) "×${c.seats} · " else ""
        return when (c.status) {
            Status.NO_FARE -> ""
            Status.PAID -> if (c.seats > 1) "PAID ×${c.seats}" else "PAID ✓"
            Status.UNDERPAID -> "UNDERPAID −${Fmt.money(c.short)}"
            Status.TIP -> "${x}TIP +${Fmt.money(c.tip)}"
            Status.ACCEPTED -> "ACCEPTED"
            Status.CHANGE_GIVEN -> "${x}CHANGE GIVEN"
        }
    }

    fun symbol(c: Check): String = when (c.status) {
        Status.UNDERPAID -> "⚠"
        Status.TIP -> "★"
        else -> "✓"
    }
}

data class Passenger(val key: String, val payments: List<Payment>, val check: Check) {
    val name: String get() = payments.last().name
    val phone: String get() = payments.last().phone
    val amount: Double get() = payments.sumOf { it.amount }
    val time: Long get() = payments.last().time
    val source: Source get() = payments.last().source
}

data class Trip(
    val number: Int,
    val startedAt: Long,
    val endedAt: Long = 0L,
    val fare: Double,
    val capacity: Int,
    val multiSeat: Boolean = true,
    val payments: List<Payment> = emptyList(),
    val dismissed: List<String> = emptyList(),
    val settled: List<String> = emptyList(),
) {
    val passengers: List<Passenger> by lazy {
        payments.groupBy { it.key }
            .map { (k, ps) -> Passenger(k, ps, Fare.check(ps.sumOf { it.amount }, fare, multiSeat, k in settled)) }
            .sortedBy { it.time }
    }
    val total: Double get() = payments.sumOf { it.amount }
    val cash: Double get() = payments.filter { it.source == Source.CASH }.sumOf { it.amount }
    val seatsPaid: Int get() = passengers.sumOf { it.check.seats }
    val tips: Double get() = passengers.sumOf { it.check.tip }
    val underpaid: List<Passenger> get() = passengers.filter { it.check.status == Status.UNDERPAID }
    val shortTotal: Double get() = underpaid.sumOf { it.check.short }
}

data class Config(
    val fare: Double = 0.0,
    val capacity: Int = 15,
    val multiSeat: Boolean = true,
    val senders: String = "127",
    val voice: Boolean = true,
    val autoStart: Boolean = true,
    val wakeOnPayment: Boolean = false,
    val keepScreenOn: Boolean = true,
)

data class AppState(
    val current: Trip? = null,
    val history: List<Trip> = emptyList(),
    val config: Config = Config(),
)

data class DaySummary(val trips: Int, val total: Double, val tips: Double, val seats: Int)

fun AppState.today(now: Long = System.currentTimeMillis()): DaySummary {
    val trips = history.filter { Fmt.sameDay(it.startedAt, now) } +
        listOfNotNull(current?.takeIf { Fmt.sameDay(it.startedAt, now) })
    return DaySummary(trips.size, trips.sumOf { it.total }, trips.sumOf { it.tips }, trips.sumOf { it.seatsPaid })
}

/** Undo is offered for 10 minutes after "New trip" or "End shift", while nothing new was paid. */
fun AppState.canUndo(now: Long = System.currentTimeMillis()): Boolean {
    val last = history.firstOrNull() ?: return false
    if (now - last.endedAt > 10 * 60_000L) return false
    val cur = current ?: return true
    return cur.payments.isEmpty() && cur.startedAt - last.endedAt in 0L..5_000L
}

object Fmt {
    private val sym = DecimalFormatSymbols(Locale.US)
    fun money(v: Double): String = DecimalFormat("#,##0.##", sym).format(v)
    fun plain(v: Double): String = DecimalFormat("0.##", sym).format(v)
    fun clock(ms: Long): String = SimpleDateFormat("HH:mm", Locale.US).format(Date(ms))
    fun day(ms: Long): String = SimpleDateFormat("EEE d MMM", Locale.US).format(Date(ms))
    fun minutes(ms: Long): String {
        val m = (ms / 60_000L).coerceAtLeast(0L)
        return if (m < 60) "$m min" else "${m / 60} h ${m % 60} min"
    }
    fun tail(phone: String): String {
        val d = phone.filter { it.isDigit() }
        return if (d.length >= 4) "…" + d.takeLast(4) else ""
    }
    fun initials(name: String): String =
        name.split(' ').filter { it.isNotBlank() }.take(2)
            .joinToString("") { it.first().uppercase() }.ifEmpty { "?" }
    fun firstName(name: String): String = name.trim().split(' ').firstOrNull { it.isNotBlank() } ?: name
    fun short(name: String): String {
        val p = name.trim().split(' ').filter { it.isNotBlank() }
        return if (p.size >= 2) "${p[0]} ${p[1].first()}." else name
    }
    fun sameDay(a: Long, b: Long): Boolean {
        val x = Calendar.getInstance().apply { timeInMillis = a }
        val y = Calendar.getInstance().apply { timeInMillis = b }
        return x.get(Calendar.YEAR) == y.get(Calendar.YEAR) &&
            x.get(Calendar.DAY_OF_YEAR) == y.get(Calendar.DAY_OF_YEAR)
    }
    fun prettyName(raw: String): String {
        val n = raw.trim().trim('.', ',', ':', ';', '-').replace(Regex("\\s+"), " ")
        if (n.isEmpty()) return n
        return if (n == n.uppercase() || n == n.lowercase())
            n.lowercase().split(' ').joinToString(" ") { w -> w.replaceFirstChar { it.titlecase() } }
        else n
    }
}

data class ParsedSms(val amount: Double, val name: String, val phone: String, val txn: String)

/**
 * Reads messages like:
 * "You have received ETB 28,000.00 from Zekariyas Bule(2519****8202) 264917 on 16/11/2026 20:08:02.
 *  Your transaction number is DKG89WU1S8. ..."
 * Only money RECEIVED counts. Money you send, airtime and balance messages are ignored.
 */
object TelebirrParser {
    private val ic = setOf(RegexOption.IGNORE_CASE)
    private const val NUM = """([0-9][0-9,]*(?:\.[0-9]+)?)"""
    private const val CUR = """(?:ETB|Birr|Br)"""
    private val received = Regex(
        """received\b[^0-9\n]{0,30}?$CUR\.?\s*$NUM|received\b[^0-9\n]{0,30}?$NUM\s*$CUR\b""", ic)
    private val fromPhone = Regex("""\bfrom\s+([^()\n]{1,80}?)\s*\(\s*([^)\n]{3,30}?)\s*\)""", ic)
    private val fromOn = Regex("""\bfrom\s+([^\n]{1,80}?)\s+(?:on|at)\s+\d""", ic)
    private val fromEnd = Regex("""\bfrom\s+([^\n.,;]{1,80})""", ic)
    private val txn = Regex("""transaction\s+(?:number|no\.?|id|ref(?:erence)?)\s*(?:is|:)?\s*([A-Z0-9]{6,20})""", ic)

    fun parse(body: String): ParsedSms? {
        val text = body.replace('\u00A0', ' ')
        val m = received.find(text) ?: return null
        val raw = m.groupValues[1].ifEmpty { m.groupValues[2] }
        val amount = raw.replace(",", "").toDoubleOrNull() ?: return null
        if (amount <= 0.0) return null
        val rest = text.substring(m.range.last + 1)
        var name: String
        var phone = ""
        val p = fromPhone.find(rest)
        if (p != null) {
            name = p.groupValues[1]
            phone = p.groupValues[2].trim()
        } else {
            name = (fromOn.find(rest) ?: fromEnd.find(rest))?.groupValues?.get(1).orEmpty()
        }
        val ref = txn.find(text)?.groupValues?.get(1)?.uppercase().orEmpty()
        return ParsedSms(amount, Fmt.prettyName(name).ifEmpty { UNKNOWN }, phone, ref)
    }
}

/** "127" matches 127 or +251127, but NOT a normal phone number like 0911000127. */
object Senders {
    fun trusted(sender: String?, list: String): Boolean {
        val a = sender?.lowercase()?.filter { it.isLetterOrDigit() }.orEmpty()
        if (a.isEmpty()) return false
        return list.split(',', ';', ' ', '\n')
            .map { s -> s.lowercase().filter { it.isLetterOrDigit() } }
            .filter { it.isNotEmpty() }
            .any { s -> a == s || (s.length >= 3 && a.endsWith(s) && a.length <= s.length + 3) }
    }
}

private val sampleNames = listOf(
    "Abebe Kebede", "Selam Tesfaye", "Dawit Haile", "Hana Girma",
    "Yonas Alemu", "Meron Bekele", "Biniam Tadesse", "Liya Mengistu",
)

/** A realistic test SMS in the exact telebirr format, with a new transaction number every time. */
fun sampleSms(amount: Double): String {
    val r = Random()
    val name = sampleNames[r.nextInt(sampleNames.size)]
    val chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    val txn = (1..10).map { chars[r.nextInt(chars.length)] }.joinToString("")
    val now = SimpleDateFormat("dd/MM/yyyy HH:mm:ss", Locale.US).format(Date())
    val amt = String.format(Locale.US, "%,.2f", amount)
    return "Dear Driver\nYou have received ETB $amt from $name(2519****${1000 + r.nextInt(9000)}) " +
        "264917 on $now. Your transaction number is $txn. Your current E-Money Account balance is " +
        "ETB 1,250.00.\nThank you for using telebirr\nEthio telecom"
}
EOF

echo "Redat part 1 of 4 created."
