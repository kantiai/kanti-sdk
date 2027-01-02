#if UNITY_IOS && UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.Callbacks;

namespace KantiTiny.Editor
{
    /// <summary>Copies kt_fast.inc, kt_math.inc and kt_simd.inc next to the C source in the Xcode project. Unity copies .c and .h files but not .inc.</summary>
    internal static class KantiIOS
    {
        const string IncludeGuid = "0b0066558e0c1e2b14bd3ac7ad346aaa";

        [PostProcessBuild(100)]
        static void CopyInclude(BuildTarget target, string project)
        {
            if (target != BuildTarget.iOS) return;
            // Found by its GUID, so the folder can be moved or installed as a package.
            string source = Path.GetFullPath(AssetDatabase.GUIDToAssetPath(IncludeGuid));
            foreach (string path in Directory.EnumerateFiles(project, "kt.c", SearchOption.AllDirectories))
            {
                if (!File.ReadAllText(path).Contains("kt_math.inc")) continue;
                foreach (string name in new[] { "kt_fast.inc", "kt_math.inc", "kt_simd.inc" })
                    File.Copy(Path.Combine(Path.GetDirectoryName(source), name), Path.Combine(Path.GetDirectoryName(path), name), true);
            }
        }
    }
}
#endif
