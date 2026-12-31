using UnityEditor;

/// <summary>Exports the package from inside the editor. The demo scene is written by store/scene.py.</summary>
public static class Export
{
    public static void Run() => AssetDatabase.ExportPackage("Assets/KantiTiny", System.Environment.GetEnvironmentVariable("KANTI_EXPORT"), ExportPackageOptions.Recurse);
}
