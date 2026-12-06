using UnityEngine;

namespace SXD
{
    public sealed class SXDObjective : MonoBehaviour
    {
        [SerializeField] private float spinSpeed = 55f;
        private bool collected;

        private void Update()
        {
            transform.Rotate(Vector3.up, spinSpeed * Time.deltaTime, Space.World);
        }

        private void OnTriggerEnter(Collider other)
        {
            if (collected || !other.GetComponent<SXDPlayerController>()) return;
            collected = true;
            SXDGameManager.Instance?.CollectObjective();
            Destroy(gameObject);
        }
    }
}
