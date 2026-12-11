package com.techkadak.kadakstore

import android.service.voice.VoiceInteractionService

class RiddhiVoiceInteractionService : VoiceInteractionService() {
    companion object {
        @Volatile
        var isServiceReady: Boolean = false
            private set
    }

    override fun onReady() {
        super.onReady()
        isServiceReady = true
    }

    override fun onShutdown() {
        isServiceReady = false
        super.onShutdown()
    }
}
