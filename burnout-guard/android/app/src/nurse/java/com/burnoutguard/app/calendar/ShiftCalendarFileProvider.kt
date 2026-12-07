package com.burnoutguard.app.calendar

import androidx.core.content.FileProvider

/**
 * Nurse Burnout Guard's FileProvider for "Add to your calendar" (docs/NURSE-CALENDAR.md part 2).
 * A class of its own so the manifest can declare it next to the test builds' FileProvider.
 */
class ShiftCalendarFileProvider : FileProvider()
