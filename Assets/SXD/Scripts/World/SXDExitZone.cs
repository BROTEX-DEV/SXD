using UnityEngine;

namespace SXD
{
    public sealed class SXDExitZone : MonoBehaviour
    {
        private void OnTriggerEnter(Collider other)
        {
            if (other.GetComponent<SXDPlayerController>())
                SXDGameManager.Instance?.TryEscape();
        }
    }
}
