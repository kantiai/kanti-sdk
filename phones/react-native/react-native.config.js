module.exports = {
  dependency: {
    platforms: {
      ios: {
        podspecPath: "./KantiTts.podspec",
      },
      android: {
        sourceDir: "./android",
        packageImportPath: "import com.kantiai.rn.KantiTtsPackage;",
        packageInstance: "new KantiTtsPackage()",
      },
    },
  },
};
