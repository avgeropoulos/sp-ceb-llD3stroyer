package com.burnoutguard.app

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.data.BurnoutGuardDatabase
import com.burnoutguard.app.data.CheckInRepository
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftType
import java.io.File
import java.time.Instant
import kotlinx.coroutines.test.runTest
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Test builds with real check-ins are installed, so the database must move from
 * version 1 to 2 without losing anything. This builds a real version 1 database
 * from the committed schema (app/schemas/.../1.json, exactly what shipped), puts a
 * check-in, a nudge and a breathing day in it, then opens it with the current app
 * code. Room runs the automatic migration and checks the result against the
 * version 2 schema; a mismatch throws.
 */
@RunWith(AndroidJUnit4::class)
class DatabaseMigrationTest {
    private lateinit var context: Context
    private var db: BurnoutGuardDatabase? = null

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        context.deleteDatabase(BurnoutGuardDatabase.FILE_NAME)
    }

    @After
    fun tearDown() {
        db?.close()
        context.deleteDatabase(BurnoutGuardDatabase.FILE_NAME)
    }

    private fun schema(version: Int): JSONObject {
        val dir = File(System.getProperty("roomSchemaDir") ?: "schemas", BurnoutGuardDatabase::class.java.name)
        return JSONObject(File(dir, "$version.json").readText()).getJSONObject("database")
    }

    /** Creates the version 1 database the way Room 1 did: its tables, then its identity hash. */
    private fun createVersion1() {
        val v1 = schema(1)
        assertEquals(1, v1.getInt("version"))
        val file = context.getDatabasePath(BurnoutGuardDatabase.FILE_NAME)
        file.parentFile?.mkdirs()
        SQLiteDatabase.openOrCreateDatabase(file, null).use { sql ->
            val entities = v1.getJSONArray("entities")
            for (i in 0 until entities.length()) {
                val entity = entities.getJSONObject(i)
                sql.execSQL(entity.getString("createSql").replace("\${TABLE_NAME}", entity.getString("tableName")))
            }
            val setup = v1.getJSONArray("setupQueries")
            for (i in 0 until setup.length()) sql.execSQL(setup.getString(i))
            sql.execSQL(
                "INSERT INTO check_ins (day, sleep, energy, mood, bodySignals, hadDowntime, recordedAt, tookLunchBreak) " +
                    "VALUES ('2026-11-27', 2, 3, 4, 'headache,tension', 1, 1764228660000, 0)",
            )
            sql.execSQL(
                "INSERT INTO check_ins (day, sleep, energy, mood, bodySignals, hadDowntime, recordedAt, tookLunchBreak) " +
                    "VALUES ('2026-11-28', 5, 5, 5, '', 0, 1764315060000, NULL)",
            )
            sql.execSQL(
                "INSERT INTO daily_nudges (day, nudgeId, title, body, reason, action, showsSupport) " +
                    "VALUES ('2026-11-28', 'steady.lunch', 'Keep your lunch break', 'Body', 'Reason', 'lunchReminder', 0)",
            )
            sql.execSQL("INSERT INTO breathing_days (day) VALUES ('2026-11-26')")
            sql.version = 1
        }
    }

    private fun openCurrent(): BurnoutGuardDatabase =
        BurnoutGuardDatabase.create(context).also { db = it }

    @Test
    fun version1DataSurvivesWithTheNewAnswersEmpty() = runTest {
        createVersion1()
        val repository = CheckInRepository(openCurrent())

        val checkIns = repository.checkIns()
        assertEquals(listOf(DayKey(2026, 11, 27), DayKey(2026, 11, 28)), checkIns.map { it.day })
        val first = checkIns.first()
        assertEquals(2, first.sleep)
        assertEquals(3, first.energy)
        assertEquals(4, first.mood)
        assertEquals(setOf(BodySignal.HEADACHE, BodySignal.TENSION), first.bodySignals)
        assertEquals(true, first.hadDowntime)
        assertEquals(Instant.ofEpochMilli(1764228660000), first.recordedAt)
        assertEquals(false, first.tookLunchBreak)
        assertNull(checkIns.last().tookLunchBreak)
        for (checkIn in checkIns) {
            assertNull(checkIn.shift)
            assertNull(checkIn.shiftLength)
            assertNull(checkIn.stayedLate)
        }
        val data = repository.storedData()
        assertEquals("steady.lunch", data.nudges.single().nudge.id)
        assertEquals(listOf(DayKey(2026, 11, 26)), data.breathingDays)
    }

    @Test
    fun theMigratedTableHasNullableShiftColumnsAndVersion2() = runTest {
        createVersion1()
        val database = openCurrent()
        val sql = database.openHelper.writableDatabase
        assertEquals(2, sql.version)
        val columns = mutableMapOf<String, Boolean>()
        sql.query("PRAGMA table_info(check_ins)").use { c ->
            while (c.moveToNext()) {
                columns[c.getString(c.getColumnIndexOrThrow("name"))] = c.getInt(c.getColumnIndexOrThrow("notnull")) == 1
            }
        }
        assertEquals(false, columns["shift"])
        assertEquals(false, columns["shiftLength"])
        assertEquals(false, columns["stayedLate"])
        sql.query("SELECT COUNT(*) FROM check_ins WHERE shift IS NULL AND shiftLength IS NULL AND stayedLate IS NULL").use { c ->
            assertTrue(c.moveToFirst())
            assertEquals(2, c.getInt(0))
        }
    }

    @Test
    fun afterTheMigrationShiftAnswersAreSaved() = runTest {
        createVersion1()
        val repository = CheckInRepository(openCurrent())
        val today = DayKey(2026, 11, 29)
        repository.saveCheckIn(
            CheckIn(
                day = today, sleep = 3, energy = 3, mood = 3, hadDowntime = false, tookLunchBreak = false,
                shift = ShiftType.NIGHT, shiftLength = ShiftLength.TWELVE_PLUS, stayedLate = true,
            ),
        )
        val saved = repository.checkIns().single { it.day == today }
        assertEquals(ShiftType.NIGHT, saved.shift)
        assertEquals(ShiftLength.TWELVE_PLUS, saved.shiftLength)
        assertEquals(true, saved.stayedLate)
        assertEquals(3, repository.checkIns().size)
    }

    @Test
    fun theVersion2SchemaIsCommitted() {
        val v2 = schema(2)
        assertEquals(2, v2.getInt("version"))
        val checkIns = (0 until v2.getJSONArray("entities").length())
            .map { v2.getJSONArray("entities").getJSONObject(it) }
            .single { it.getString("tableName") == "check_ins" }
        val fields = checkIns.getJSONArray("fields")
        val byName = (0 until fields.length()).map { fields.getJSONObject(it) }.associateBy { it.getString("columnName") }
        for (name in listOf("shift", "shiftLength", "stayedLate")) {
            assertEquals("$name is optional", false, byName.getValue(name).optBoolean("notNull", false))
        }
    }
}
