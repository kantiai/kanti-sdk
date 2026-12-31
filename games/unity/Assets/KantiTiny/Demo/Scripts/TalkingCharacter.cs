using UnityEngine;

namespace KantiTiny.Demo
{
    /// <summary>Small idle and talking moves for the demo character. The mouth itself is moved by Kanti Mouth.</summary>
    public sealed class TalkingCharacter : MonoBehaviour
    {
        [SerializeField] KantiSay voice;
        [SerializeField] Transform body;
        [SerializeField] Transform leftArm;
        [SerializeField] Transform rightArm;
        [SerializeField] Transform[] eyes;

        Vector3 bodyScale;
        Quaternion leftRest;
        Quaternion rightRest;
        Vector3[] eyeScales;
        float energy;
        float loud;
        float nextBlink = 2;

        void Awake()
        {
            bodyScale = body.localScale;
            leftRest = leftArm.localRotation;
            rightRest = rightArm.localRotation;
            eyeScales = new Vector3[eyes.Length];
            for (int i = 0; i < eyes.Length; ++i) eyeScales[i] = eyes[i].localScale;
        }

        void OnEnable() => voice.loudness.AddListener(Listen);
        void OnDisable() => voice.loudness.RemoveListener(Listen);
        void Listen(float loudness) => loud = loudness;

        void Update()
        {
            float now = Time.time;
            energy = Mathf.Lerp(energy, loud, 1 - Mathf.Exp(-10 * Time.deltaTime));

            float squash = 0.012f * Mathf.Sin(now * 2.4f) + 0.05f * energy;
            body.localScale = Vector3.Scale(bodyScale, new Vector3(1 - squash * 0.5f, 1 + squash, 1 - squash * 0.5f));
            transform.localRotation = Quaternion.Euler(0, 6 * Mathf.Sin(now * 0.7f), 3 * energy * Mathf.Sin(now * 5));

            float swing = 4 * Mathf.Sin(now * 1.6f) + 42 * energy;
            leftArm.localRotation = leftRest * Quaternion.Euler(0, 0, -swing);
            rightArm.localRotation = rightRest * Quaternion.Euler(0, 0, swing);

            if (now > nextBlink + 0.13f) nextBlink = now + Random.Range(1.6f, 4.2f);
            float lid = now > nextBlink ? 0.1f : 1;
            for (int i = 0; i < eyes.Length; ++i)
                eyes[i].localScale = new Vector3(eyeScales[i].x, eyeScales[i].y * lid, eyeScales[i].z);
        }
    }
}
