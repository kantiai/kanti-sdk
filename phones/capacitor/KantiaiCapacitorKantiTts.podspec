require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name = "KantiaiCapacitorKantiTts"
  s.version = package["version"]
  s.summary = package["description"]
  s.license = { :type => "Apache-2.0", :file => "LICENSE" }
  s.homepage = package["homepage"]
  s.author = "Kanti AI"
  s.source = { :git => "https://github.com/kantiai/kanti-sdk.git", :tag => s.version.to_s }
  s.source_files = [
    "ios/Sources/**/*.{swift,h,m,c}",
    "ios/Sources/CKantiCap/engine/*.h",
    "ios/Sources/CKantiCap/engine/*.inc"
  ]
  s.public_header_files = "ios/Sources/CKantiCap/include/CKantiCap.h"
  s.private_header_files = "ios/Sources/CKantiCap/engine/*.h"
  s.exclude_files = [
    "ios/Sources/CKantiCap/engine/kt.c",
    "ios/Sources/CKantiCap/engine/g2p.c"
  ]
  s.preserve_paths = [
    "ios/Sources/CKantiCap/engine/kt.c",
    "ios/Sources/CKantiCap/engine/g2p.c",
    "LICENSE",
    "NOTICE",
    "CMUDICT-LICENSE"
  ]
  s.ios.deployment_target = "13.0"
  s.dependency "Capacitor"
  s.swift_version = "5.9"
  s.frameworks = ["AVFoundation"]
  s.pod_target_xcconfig = {
    "DEFINES_MODULE" => "YES",
    "GCC_PREPROCESSOR_DEFINITIONS" => "$(inherited) KT_WEIGHTS=\\\"kt_weights.h\\\"",
    "HEADER_SEARCH_PATHS" => "\"$(PODS_TARGET_SRCROOT)/ios/Sources/CKantiCap/engine\"",
    "GCC_C_LANGUAGE_STANDARD" => "c99",
    "OTHER_CFLAGS" => "$(inherited) -O3 -ffp-contract=off -fno-fast-math"
  }
end
