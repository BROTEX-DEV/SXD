using UnityEngine;

namespace SXD
{
    public sealed class SXDMonsterChaser : MonoBehaviour
    {
        [SerializeField] private float moveSpeed = 1.8f;
        [SerializeField] private float noticeDistance = 13f;
        [SerializeField] private float catchDistance = 1.25f;
        private Transform target;

        public void SetTarget(Transform player) => target = player;

        private void Update()
        {
            if (target == null || SXDGameManager.Instance == null || SXDGameManager.Instance.IsFinished) return;
            float distance = Vector3.Distance(transform.position, target.position);
            if (distance > noticeDistance) return;

            Vector3 destination = target.position;
            destination.y = transform.position.y;
            transform.position = Vector3.MoveTowards(transform.position, destination, moveSpeed * Time.deltaTime);

            if (distance <= catchDistance)
                Debug.Log("SXD: The monster found you! Try again.");
        }
    }
}
