package com.burnoutguard.app

import com.burnoutguard.core.Edition
import com.burnoutguard.core.ProfessionalField

/**
 * What differs between Burnout Guard and Nurse Burnout Guard in the app layer
 * (docs/PRODUCT-nurse.md). Strings that carry the app's name are flavor resources
 * (src/nurse/res); this is for code that has no Context.
 */
object AppEdition {
    val isNurse: Boolean get() = Edition.current == Edition.NURSE

    /** The name on screen. Matches the app_name resource of each flavor. */
    val name: String get() = if (isNurse) "Nurse Burnout Guard" else "Burnout Guard"

    /** Nurse Burnout Guard has no field picker: it is always Nursing. */
    val NURSE_FIELD: String = ProfessionalField.NURSING.rawValue

    /** The "What would be shared" field before the user picks one: Nursing in the nurse app, none otherwise. */
    val defaultProfessionalField: String get() = if (isNurse) NURSE_FIELD else ""
}
