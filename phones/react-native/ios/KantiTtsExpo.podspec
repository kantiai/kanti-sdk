require "json"

package = JSON.parse(File.read(File.join(__dir__, "..", "package.json")))
min_ios = defined?(min_ios_version_supported) ? min_ios_version_supported : "13.4"

Pod::Spec.new do |s|
  s.name          = "KantiTtsExpo"
  s.version       = package["version"]
  s.summary       = package["description"]
  s.homepage      = package["homepage"]
  s.license       = { :type => "Apache-2.0", :file => "../LICENSE" }
  s.authors       = "Kanti AI"
  s.platforms     = { :ios => min_ios }
  s.source        = { :git => "https://github.com/kantiai/kanti-sdk.git", :tag => "#{s.version}" }
  s.swift_version = "5.9"

  s.source_files  = "expo/**/*.swift"
  s.frameworks    = ["AVFoundation"]

  s.dependency "ExpoModulesCore"
  s.dependency "KantiTts"

  s.pod_target_xcconfig = {
    "DEFINES_MODULE" => "YES"
  }
end
