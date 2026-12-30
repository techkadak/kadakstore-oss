package com.techkadak.kadakstore

import android.content.Intent
import android.os.Bundle
import android.service.voice.VoiceInteractionService
import android.service.voice.VoiceInteractionSession
import android.service.voice.VoiceInteractionSessionService
import android.speech.RecognitionService

/**
 * Power-button hold / default assistant hissa. User phone settings
 * mein KadakStore ko default assistant chune tabhi chalta hai.
 * Session khulte hi transparent wake screen aa jati hai.
 */
class AssistantVoiceInteractionService : VoiceInteractionService()

class AssistantVoiceSessionService : VoiceInteractionSessionService() {
    override fun onNewSession(args: Bundle?): VoiceInteractionSession =
        AssistantVoiceSession(this)
}

class AssistantVoiceSession(context: android.content.Context) :
    VoiceInteractionSession(context) {
    override fun onShow(args: Bundle?, showFlags: Int) {
        super.onShow(args, showFlags)
        context.startActivity(
            Intent(context, AssistantWakeActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
        hide()
    }
}

/** Default-assistant registration ke liye zaroori recognition service.
 *  Asal sunna wake screen mein Android recognizer se hota hai. */
class AssistantRecognitionService : RecognitionService() {
    override fun onStartListening(recognizerIntent: Intent?, listener: Callback?) {
        listener?.error(android.speech.SpeechRecognizer.ERROR_CLIENT)
    }
    override fun onCancel(listener: Callback?) {}
    override fun onStopListening(listener: Callback?) {}
}
