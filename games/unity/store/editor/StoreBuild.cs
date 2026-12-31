using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;

/// <summary>Batch steps for the store: put the demo in the build list, check it, and make a Mac player.</summary>
public static class StoreBuild
{
    const string Demo = "Assets/KantiTiny/Demo/KantiTinyDemo.unity";

    public static void Prepare()
    {
        var scene = EditorSceneManager.OpenScene(Demo);
        foreach (var root in scene.GetRootGameObjects())
            foreach (var part in root.GetComponentsInChildren<Component>(true))
                if (!part) throw new Exception("Missing script in the demo scene");
        foreach (var r in UnityEngine.Object.FindObjectsByType<MeshRenderer>(FindObjectsSortMode.None))
            if (!r.sharedMaterial || !r.sharedMaterial.shader.isSupported || r.sharedMaterial.shader.name != "Kanti Tiny/Demo Toon") throw new Exception("Bad material on " + r.name);
        EditorSceneManager.SaveScene(scene);
        EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(Demo, true) };
        AssetDatabase.SaveAssets();
        Debug.Log("KANTI prepare passed");
    }

    public static void Mac()
    {
        string path = Environment.GetEnvironmentVariable("KANTI_PLAYER");
        var report = BuildPipeline.BuildPlayer(EditorBuildSettings.scenes, path, BuildTarget.StandaloneOSX, BuildOptions.None);
        if (report.summary.result != BuildResult.Succeeded) throw new Exception("Build failed: " + report.summary.totalErrors + " errors");
        if (!Directory.Exists(Path.Combine(path, "Contents/PlugIns/kanti.bundle"))
            && !File.Exists(Path.Combine(path, "Contents/PlugIns/kanti.bundle"))) throw new Exception("The voice library is not in the player");
        Debug.Log("KANTI player passed, " + report.summary.totalSize + " bytes");
    }
}
