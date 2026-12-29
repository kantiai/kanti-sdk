using UnityEngine;
using UnityEditor;
using UnityEditor.SceneManagement;
using KantiTiny;
using KantiTiny.Example;

public static class Export
{
    public static void Run()
    {
        var scene = EditorSceneManager.NewScene(NewSceneSetup.DefaultGameObjects);
        var camera = Camera.main;
        camera.orthographic = true;
        camera.orthographicSize = 2.8f;
        camera.transform.position = new Vector3(0,0,-8);
        camera.transform.rotation = Quaternion.identity;
        camera.clearFlags = CameraClearFlags.SolidColor;
        camera.backgroundColor = new Color(0.12f,0.16f,0.24f);
        string folder = "Assets/KantiTiny/Example/";
        var face = new GameObject("Guide");
        face.AddComponent<KantiSay>();
        var guide = face.AddComponent<Guide>();
        var ink = new Material(Shader.Find("Standard")) { color = new Color(0.04f,0.03f,0.1f) };
        var gold = new Material(ink) { color = new Color(1f,0.6f,0.16f) };
        AssetDatabase.CreateAsset(ink,folder+"Ink.mat");
        AssetDatabase.CreateAsset(gold,folder+"Gold.mat");
        Transform Part(string name, Vector3 p, Vector3 size, Material mat)
        {
            var item = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            item.name = name;
            item.transform.SetParent(face.transform);
            item.transform.localPosition = p;
            item.transform.localScale = size;
            item.GetComponent<Renderer>().sharedMaterial = mat;
            return item.transform;
        }
        Part("Head",Vector3.zero,new Vector3(3,3,1),gold);
        foreach (float x in new[]{-0.48f,0.48f})
            Part("Eye",new Vector3(x,0.3f,-0.5f),Vector3.one*0.25f,ink);
        guide.mouth = Part("Mouth",new Vector3(0,-0.45f,-0.5f),new Vector3(0.7f,0.05f,0.1f),ink);
        if (!EditorSceneManager.SaveScene(scene, folder+"Guide.unity")) throw new System.Exception("Scene save failed");
        AssetDatabase.SaveAssets();
        AssetDatabase.ExportPackage("Assets/KantiTiny",System.Environment.GetEnvironmentVariable("KANTI_EXPORT"),ExportPackageOptions.Recurse);
    }
}
