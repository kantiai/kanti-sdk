package com.kantiai.example

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.lifecycle.lifecycleScope
import com.kantiai.tts.KantiTts
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        lifecycleScope.launch {
            KantiTts.speak("Your coffee is ready.")
        }
    }

    override fun onDestroy() {
        KantiTts.stop()
        super.onDestroy()
    }
}
