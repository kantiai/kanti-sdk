Pod::Spec.new do |s|
  s.name             = 'kanti_tts'
  s.version          = '1.0.0'
  s.summary          = 'English text to speech in 254 KB, engine included.'
  s.description      = 'Kanti Tiny offline English text to speech plugin for Flutter via dart:ffi.'
  s.homepage         = 'https://kantiai.com'
  s.license          = { :type => 'Apache-2.0', :file => '../LICENSE' }
  s.author           = { 'Kanti AI' => 'desk@kantiai.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency       'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
  s.frameworks       = ['AVFoundation']
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386',
    'GCC_C_LANGUAGE_STANDARD' => 'c99',
    'GCC_PREPROCESSOR_DEFINITIONS' => '$(inherited) KT_WEIGHTS=\\"kt_weights.h\\" KANTI_FFI_BUILD_DLL=1',
    'HEADER_SEARCH_PATHS' => '"$(PODS_TARGET_SRCROOT)/../src" "$(PODS_TARGET_SRCROOT)/../src/engine"',
    'OTHER_CFLAGS' => '$(inherited) -O3 -ffp-contract=off -fno-fast-math'
  }
end
