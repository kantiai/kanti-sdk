using UnityEngine;
namespace KantiTiny.Example
{
    public sealed class Guide : MonoBehaviour
    {
        public Transform mouth;
        public string line = "Welcome back, captain. The lighthouse is straight ahead.";
        void Awake()
        {
            if (mouth) return;
            if (!GetComponent<KantiSay>()) gameObject.AddComponent<KantiSay>();
            var camera = new GameObject("Camera").AddComponent<Camera>();
            camera.gameObject.AddComponent<AudioListener>();
            camera.transform.position = new Vector3(0,0,-8);
            camera.orthographic = true;
            camera.orthographicSize = 2.8f;
            camera.clearFlags = CameraClearFlags.SolidColor;
            camera.backgroundColor = new Color(.12f,.16f,.24f);
            var light = new GameObject("Sun").AddComponent<Light>();
            light.type = LightType.Directional;
            light.transform.rotation = Quaternion.Euler(25,-25,0);
            Transform Part(string label, Vector3 pos, Vector3 size, Color color)
            {
                var part = GameObject.CreatePrimitive(PrimitiveType.Sphere);
                part.name = label;
                part.transform.SetParent(transform);
                part.transform.localPosition = pos;
                part.transform.localScale = size;
                var props = new MaterialPropertyBlock();
                props.SetColor("_BaseColor", color);
                props.SetColor("_Color", color);
                part.GetComponent<Renderer>().SetPropertyBlock(props);
                return part.transform;
            }
            Part("Head", Vector3.zero, new Vector3(3,3,1), new Color(1,.6f,.16f));
            foreach (float x in new[]{-.48f,.48f})
                Part("Eye", new Vector3(x,.3f,-.5f), Vector3.one*.25f, Color.black);
            mouth = Part("Mouth", new Vector3(0,-.45f,-.5f), new Vector3(.7f,.05f,.1f), Color.black);
        }
        async void Start()
        {
            var voice = GetComponent<KantiSay>();
            voice.loudness.AddListener(v => mouth.localScale = new Vector3(0.7f, 0.05f + v * 0.5f, 0.1f));
            await voice.Speak(line);
        }
    }
}
