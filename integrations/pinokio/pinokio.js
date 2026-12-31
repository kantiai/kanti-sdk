module.exports = {
  version: "5.0",
  title: "Kanti Text to Speech",
  description: "Type a sentence and hear it. An English voice in 254 KB that runs on the CPU. No model to download, no API key.",
  icon: "icon.png",
  menu: async (kernel, info) => {
    if (info.running("install.json")) {
      return [{default: true, icon: "fa-solid fa-plug", text: "Installing", href: "install.json"}]
    }
    if (!info.exists("node_modules/kanti-tts")) {
      return [{default: true, icon: "fa-solid fa-plug", text: "Install", href: "install.json"}]
    }
    if (info.running("start.json")) {
      const {url} = info.local("start.json") || {}
      const terminal = {default: !url, icon: "fa-solid fa-terminal", text: "Terminal", href: "start.json"}
      return url ? [{default: true, icon: "fa-solid fa-comment", text: "Speak", href: url}, terminal] : [terminal]
    }
    if (info.running("update.json")) {
      return [{default: true, icon: "fa-solid fa-terminal", text: "Updating", href: "update.json"}]
    }
    return [
      {default: true, icon: "fa-solid fa-power-off", text: "Start", href: "start.json"},
      {icon: "fa-solid fa-rotate", text: "Update", href: "update.json"},
    ]
  },
}
