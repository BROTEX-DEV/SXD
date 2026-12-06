using UnityEngine;

namespace SXD
{
    [RequireComponent(typeof(CharacterController))]
    public sealed class SXDPlayerController : MonoBehaviour
    {
        [Header("Movement")]
        [SerializeField] private float walkSpeed = 3.2f;
        [SerializeField] private float runSpeed = 5.2f;
        [SerializeField] private float gravity = -18f;

        [Header("Look")]
        [SerializeField] private float lookSensitivity = 0.12f;
        [SerializeField] private float maxLookAngle = 80f;
        [SerializeField] private Camera playerCamera;

        private CharacterController controller;
        private float verticalVelocity;
        private float pitch;
        private Vector2 moveInput;
        private Vector2 lookInput;
        private bool runHeld;

        public void SetMoveInput(Vector2 value) => moveInput = Vector2.ClampMagnitude(value, 1f);
        public void SetLookInput(Vector2 value) => lookInput = value;
        public void SetRun(bool value) => runHeld = value;

        private void Awake()
        {
            controller = GetComponent<CharacterController>();
            if (playerCamera == null) playerCamera = GetComponentInChildren<Camera>();
        }

        private void Update()
        {
            // Keyboard fallback is useful while testing in the Unity Editor.
            Vector2 keyboardMove = new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical"));
            Vector2 movement = moveInput.sqrMagnitude > 0.001f ? moveInput : keyboardMove;
            bool running = runHeld || Input.GetKey(KeyCode.LeftShift);

            Vector3 direction = transform.right * movement.x + transform.forward * movement.y;
            float speed = running ? runSpeed : walkSpeed;
            if (controller.isGrounded && verticalVelocity < 0f) verticalVelocity = -2f;
            verticalVelocity += gravity * Time.deltaTime;

            Vector3 velocity = direction * speed;
            velocity.y = verticalVelocity;
            controller.Move(velocity * Time.deltaTime);

            Vector2 mouseLook = new Vector2(Input.GetAxis("Mouse X"), Input.GetAxis("Mouse Y"));
            Vector2 look = lookInput.sqrMagnitude > 0.001f ? lookInput : mouseLook * 8f;
            transform.Rotate(Vector3.up * look.x * lookSensitivity);
            pitch = Mathf.Clamp(pitch - look.y * lookSensitivity, -maxLookAngle, maxLookAngle);
            if (playerCamera != null) playerCamera.transform.localRotation = Quaternion.Euler(pitch, 0f, 0f);
            lookInput = Vector2.zero;
        }
    }
}
