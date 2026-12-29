require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))
min_ios = defined?(min_ios_version_supported) ? min_ios_version_supported : "13.4"

Pod::Spec.new do |s|
  s.name         = "KantiTts"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = { :type => "Apache-2.0", :file => "LICENSE" }
  s.authors      = "Kanti AI"
  s.platforms    = { :ios => min_ios }
  s.source       = { :git => "https://github.com/kantiai/kanti-sdk.git", :tag => "#{s.version}" }
  s.swift_version = "5.9"

  s.source_files = [
    "ios/*.{h,m,mm,c}",
    "cpp/KantiTtsCore.{hpp,cpp}",
    "cpp/engine/*.h",
    "cpp/engine/*.inc"
  ]
  s.public_header_files = "ios/KantiNativeBridge.h"
  s.private_header_files = [
    "cpp/KantiTtsCore.hpp",
    "cpp/engine/*.h"
  ]

  s.preserve_paths = [
    "cpp/engine/kt.c",
    "cpp/engine/g2p.c",
    "LICENSE",
    "NOTICE",
    "CMUDICT-LICENSE"
  ]

  s.frameworks = ["AVFoundation"]

  s.pod_target_xcconfig = {
    "DEFINES_MODULE" => "YES",
    "GCC_PREPROCESSOR_DEFINITIONS" => "$(inherited) KT_WEIGHTS=\\\"kt_weights.h\\\"",
    "HEADER_SEARCH_PATHS" => "\"$(PODS_TARGET_SRCROOT)/cpp\" \"$(PODS_TARGET_SRCROOT)/cpp/engine\"",
    "GCC_C_LANGUAGE_STANDARD" => "c99",
    "CLANG_CXX_LANGUAGE_STANDARD" => "c++17",
    "OTHER_CFLAGS" => "$(inherited) -O3 -ffp-contract=off -fno-fast-math"
  }

  if respond_to?(:install_modules_dependencies, true)
    install_modules_dependencies(s)
  else
    s.dependency "React-Core"
  end
end
