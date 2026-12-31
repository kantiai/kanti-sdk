namespace UnityEditor
{
    public enum BuildTarget { iOS, StandaloneOSX }
    public static class AssetDatabase { public static string GUIDToAssetPath(string guid) => guid; }
}
namespace UnityEditor.Callbacks { public class PostProcessBuildAttribute : System.Attribute { public PostProcessBuildAttribute(int order) { } } }
