package com.kantiai.rn

import com.facebook.react.BaseReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.model.ReactModuleInfo
import com.facebook.react.module.model.ReactModuleInfoProvider

/**
 * React Native package compatible with both Old Architecture and New Architecture
 * (TurboModule interop).
 */
class KantiTtsPackage : BaseReactPackage() {
    override fun getModule(name: String, reactContext: ReactApplicationContext): NativeModule? {
        return if (name == KantiTtsModule.NAME) {
            KantiTtsModule(reactContext)
        } else {
            null
        }
    }

    override fun getReactModuleInfoProvider(): ReactModuleInfoProvider {
        return ReactModuleInfoProvider {
            mapOf(
                KantiTtsModule.NAME to ReactModuleInfo(
                    KantiTtsModule.NAME,
                    KantiTtsModule::class.java.name,
                    false, // canOverrideExistingModule
                    false, // needsEagerInit
                    false, // isCxxModule
                    false  // isTurboModule (interop-compatible across Old & New Arch)
                )
            )
        }
    }
}
