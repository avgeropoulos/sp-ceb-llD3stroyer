package com.burnoutguard.app.data

import android.content.Context
import androidx.room.AutoMigration
import androidx.room.Dao
import androidx.room.Database
import androidx.room.Entity
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.PrimaryKey
import androidx.room.Query
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.Upsert
import kotlinx.coroutines.flow.Flow

/**
 * One morning check-in. [day] is "yyyy-MM-dd" in the user's own calendar and is
 * the primary key, so there is at most one check-in per day.
 */
@Entity(tableName = "check_ins")
data class CheckInEntity(
    @PrimaryKey val day: String,
    val sleep: Int,
    val energy: Int,
    val mood: Int,
    /** Body signal raw values ("tension", "headache", ...) joined with commas. Empty when none. */
    val bodySignals: String,
    val hadDowntime: Boolean,
    /** Milliseconds since the epoch. */
    val recordedAt: Long,
    /** Null when the user did not answer (or did not work yesterday). */
    val tookLunchBreak: Boolean?,
    /** Added in version 2 (Nurse Burnout Guard): a [com.burnoutguard.core.ShiftType] raw value. Null when not asked. */
    val shift: String? = null,
    /** Added in version 2: a [com.burnoutguard.core.ShiftLength] raw value. Null when not answered. */
    val shiftLength: String? = null,
    /** Added in version 2. Null when not answered. */
    val stayedLate: Boolean? = null,
)

/** The single nudge shown on [day]. */
@Entity(tableName = "daily_nudges")
data class DailyNudgeEntity(
    @PrimaryKey val day: String,
    val nudgeId: String,
    val title: String,
    val body: String,
    val reason: String,
    val action: String,
    val showsSupport: Boolean,
)

/** A day on which the user finished all six breaths. */
@Entity(tableName = "breathing_days")
data class BreathingDayEntity(@PrimaryKey val day: String)

@Dao
interface CheckInDao {
    @Query("SELECT * FROM check_ins ORDER BY day")
    fun observeAll(): Flow<List<CheckInEntity>>

    @Query("SELECT * FROM check_ins ORDER BY day")
    suspend fun all(): List<CheckInEntity>

    /** Same day replaces. */
    @Upsert
    suspend fun upsert(entity: CheckInEntity)

    @Query("DELETE FROM check_ins")
    suspend fun deleteAll()
}

@Dao
interface NudgeDao {
    @Query("SELECT * FROM daily_nudges WHERE day = :day")
    fun observeOn(day: String): Flow<DailyNudgeEntity?>

    @Query("SELECT * FROM daily_nudges WHERE day = :day")
    suspend fun on(day: String): DailyNudgeEntity?

    @Query("SELECT * FROM daily_nudges ORDER BY day")
    suspend fun all(): List<DailyNudgeEntity>

    /** Keeps the nudge already shown for that day, if there is one. Returns -1 when ignored. */
    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertIfAbsent(entity: DailyNudgeEntity): Long

    @Query("DELETE FROM daily_nudges")
    suspend fun deleteAll()
}

@Dao
interface BreathingDao {
    @Query("SELECT * FROM breathing_days ORDER BY day")
    fun observeAll(): Flow<List<BreathingDayEntity>>

    @Query("SELECT * FROM breathing_days ORDER BY day")
    suspend fun all(): List<BreathingDayEntity>

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insert(entity: BreathingDayEntity)

    @Query("DELETE FROM breathing_days")
    suspend fun deleteAll()
}

@Database(
    entities = [CheckInEntity::class, DailyNudgeEntity::class, BreathingDayEntity::class],
    // Version 2 adds the optional shift answers. Test builds with real check-ins are
    // installed, so every change must be a migration that keeps the data: never
    // fallbackToDestructiveMigration. Room checks each step against app/schemas.
    version = 2,
    exportSchema = true,
    autoMigrations = [AutoMigration(from = 1, to = 2)],
)
abstract class BurnoutGuardDatabase : RoomDatabase() {
    abstract fun checkIns(): CheckInDao
    abstract fun nudges(): NudgeDao
    abstract fun breathing(): BreathingDao

    companion object {
        const val FILE_NAME = "burnout-guard.db"

        fun create(context: Context): BurnoutGuardDatabase =
            Room.databaseBuilder(context.applicationContext, BurnoutGuardDatabase::class.java, FILE_NAME).build()
    }
}
