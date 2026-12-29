#if UNITY_IOS && UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.Callbacks;
namespace KantiTiny.Editor
{
    internal static class KantiIOS
    {
        [PostProcessBuild(100)]
        static void CopyInclude(BuildTarget target, string project)
        {
            if (target != BuildTarget.iOS) return;
            var package = UnityEditor.PackageManager.PackageInfo.FindForAssetPath("Packages/com.kantiai.kanti-tts");
            var root = package == null ? "Assets/KantiTiny" : package.resolvedPath;
            var source = Path.Combine(root, "Runtime/Plugins/iOS/kt_math.inc");
            foreach (string path in Directory.EnumerateFiles(project, "kt.c", SearchOption.AllDirectories))
            {
                if (!File.ReadAllText(path).Contains("kt_math.inc")) continue;
                var dest = Path.Combine(Path.GetDirectoryName(path), "kt_math.inc");
                if (!File.Exists(dest)) File.Copy(source, dest);
            }
        }
    }
}
#endif
