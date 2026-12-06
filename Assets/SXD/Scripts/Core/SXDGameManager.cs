using UnityEngine;

namespace SXD
{
    public sealed class SXDGameManager : MonoBehaviour
    {
        public static SXDGameManager Instance { get; private set; }

        [SerializeField] private int objectivesRequired = 3;
        private int objectivesCollected;
        private bool finished;

        public int ObjectivesCollected => objectivesCollected;
        public int ObjectivesRequired => objectivesRequired;
        public bool IsFinished => finished;

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }
            Instance = this;
        }

        public void CollectObjective()
        {
            if (finished) return;
            objectivesCollected = Mathf.Min(objectivesCollected + 1, objectivesRequired);
        }

        public void TryEscape()
        {
            if (finished || objectivesCollected < objectivesRequired) return;
            finished = true;
            Debug.Log("SXD: You escaped!");
        }

        private void OnGUI()
        {
            GUI.Box(new Rect(12, 12, 245, 72),
                "SXD  |  " + objectivesCollected + "/" + objectivesRequired + " items");
            if (finished)
                GUI.Box(new Rect(Screen.width / 2f - 120, Screen.height / 2f - 30, 240, 60),
                    "YOU ESCAPED!  /  فرار کردی!");
            else if (objectivesCollected >= objectivesRequired)
                GUI.Box(new Rect(12, 90, 245, 34), "Find the green exit!");
        }
    }
}
