// Zero-config Expo config plugin for @kantiai/react-native-kanti-tts.
// Expo autolinks the native module automatically via expo-module.config.json
// and React Native autolinking. Adding this plugin in app.json is optional and
// configures iOS background audio if requested.
function withKantiTts(config, options = {}) {
  if (options && options.backgroundAudio) {
    config.ios = config.ios || {};
    config.ios.infoPlist = config.ios.infoPlist || {};
    const modes = new Set(config.ios.infoPlist.UIBackgroundModes || []);
    modes.add("audio");
    config.ios.infoPlist.UIBackgroundModes = Array.from(modes);
  }
  return config;
}

module.exports = withKantiTts;
module.exports.default = withKantiTts;
