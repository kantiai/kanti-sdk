using UnityEngine;

namespace KantiTiny
{
    /// <summary>Opens this Transform with the loudness of the voice. Put it on a mouth or a jaw.</summary>
    [AddComponentMenu("Kanti Tiny/Kanti Mouth")]
    public sealed class KantiMouth : MonoBehaviour
    {
        [Tooltip("The voice to follow. Leave it empty to use the one on a parent.")]
        [SerializeField] KantiSay voice;
        [Tooltip("Local scale when the mouth is wide open. The scale in the scene is the closed mouth.")]
        [SerializeField] Vector3 openScale = new Vector3(1, 1, 1);
        [Tooltip("How fast the mouth follows the sound.")]
        [SerializeField, Min(1)] float speed = 28;

        Vector3 closedScale;
        float target;
        float open;

        void Awake()
        {
            closedScale = transform.localScale;
            if (!voice) voice = GetComponentInParent<KantiSay>();
            if (!voice) Debug.LogError("Kanti Mouth needs a Kanti Say on this object or a parent.", this);
        }

        void OnEnable() { if (voice) voice.loudness.AddListener(Follow); }

        void OnDisable()
        {
            if (voice) voice.loudness.RemoveListener(Follow);
            target = open = 0;
            transform.localScale = closedScale;
        }

        void Follow(float loudness) => target = loudness;

        void Update()
        {
            open = Mathf.Lerp(open, target, 1 - Mathf.Exp(-speed * Time.deltaTime));
            transform.localScale = Vector3.LerpUnclamped(closedScale, openScale, open);
        }
    }
}
