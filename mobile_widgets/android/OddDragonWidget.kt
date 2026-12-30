package com.odddragon.island.widget

import android.content.Context
import org.json.JSONObject
import java.io.File

data class DragonWidgetState(
    val activeDragonId: String,
    val stage: Int,
    val mood: String,
    val relicCount: Int,
    val framePrefix: String
)

object WidgetStateReader {
    fun read(context: Context): DragonWidgetState {
        val file = File(context.filesDir, "widget_state.json")
        if (!file.exists()) {
            return DragonWidgetState("DRG_01", 1, "happy", 0, "drg_01_s1_def")
        }
        val j = JSONObject(file.readText())
        return DragonWidgetState(
            activeDragonId = j.optString("active_dragon_id", "DRG_01"),
            stage = j.optInt("stage", 1),
            mood = j.optString("mood", "happy"),
            relicCount = j.optInt("relic_count", 0),
            framePrefix = j.optString("frame_prefix", "drg_01_s1_def")
        )
    }
}
