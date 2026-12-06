#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using SXD;

public static class SXDPrototypeBuilder
{
    [MenuItem("SXD/Build Playable Prototype Scene")]
    public static void Build()
    {
        Scene scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

        var manager = new GameObject("SXD Game Manager");
        manager.AddComponent<SXDGameManager>();

        CreatePrimitive("Floor", PrimitiveType.Cube, new Vector3(0, -0.5f, 0),
            new Vector3(24, 1, 24), new Color(0.16f, 0.17f, 0.2f));

        // Simple blockout walls and cover. Art will be replaced with original models later.
        CreatePrimitive("North Wall", PrimitiveType.Cube, new Vector3(0, 1.5f, 12),
            new Vector3(24, 4, 0.5f), new Color(0.25f, 0.25f, 0.3f));
        CreatePrimitive("South Wall", PrimitiveType.Cube, new Vector3(0, 1.5f, -12),
            new Vector3(24, 4, 0.5f), new Color(0.25f, 0.25f, 0.3f));
        CreatePrimitive("East Wall", PrimitiveType.Cube, new Vector3(12, 1.5f, 0),
            new Vector3(0.5f, 4, 24), new Color(0.25f, 0.25f, 0.3f));
        CreatePrimitive("West Wall", PrimitiveType.Cube, new Vector3(-12, 1.5f, 0),
            new Vector3(0.5f, 4, 24), new Color(0.25f, 0.25f, 0.3f));

        CreatePrimitive("Cover A", PrimitiveType.Cube, new Vector3(-4, 0.8f, 2),
            new Vector3(2, 1.6f, 2), new Color(0.3f, 0.28f, 0.25f));
        CreatePrimitive("Cover B", PrimitiveType.Cube, new Vector3(4, 0.8f, -3),
            new Vector3(2, 1.6f, 2), new Color(0.3f, 0.28f, 0.25f));

        GameObject player = new GameObject("Player");
        player.transform.position = new Vector3(0, 0.1f, -8);
        var character = player.AddComponent<CharacterController>();
        character.height = 1.8f;
        character.radius = 0.35f;
        character.center = new Vector3(0, 0.9f, 0);
        var cameraObject = new GameObject("Player Camera");
        cameraObject.transform.SetParent(player.transform);
        cameraObject.transform.localPosition = new Vector3(0, 1.55f, 0);
        cameraObject.tag = "MainCamera";
        var camera = cameraObject.AddComponent<Camera>();
        camera.fieldOfView = 78f;
        player.AddComponent<AudioListener>();
        var controller = player.AddComponent<SXDPlayerController>();
        var serialized = new SerializedObject(controller);
        serialized.FindProperty("playerCamera").objectReferenceValue = camera;
        serialized.ApplyModifiedProperties();

        for (int i = 0; i < 3; i++)
        {
            GameObject item = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            item.name = "Objective " + (i + 1);
            item.transform.position = new Vector3((i - 1) * 5, 0.7f, 4 + (i % 2) * 2);
            item.transform.localScale = Vector3.one * 0.65f;
            item.GetComponent<Renderer>().sharedMaterial = MakeMaterial(new Color(1f, 0.72f, 0.12f));
            var collider = item.GetComponent<SphereCollider>();
            collider.isTrigger = true;
            item.AddComponent<SXDObjective>();
        }

        GameObject exit = CreatePrimitive("Escape Exit", PrimitiveType.Cube,
            new Vector3(0, 0.05f, 10.5f), new Vector3(3, 0.1f, 1),
            new Color(0.15f, 0.9f, 0.35f));
        exit.GetComponent<BoxCollider>().isTrigger = true;
        exit.AddComponent<SXDExitZone>();

        GameObject monster = CreatePrimitive("Funny Monster", PrimitiveType.Capsule,
            new Vector3(0, 1, 6), new Vector3(1.1f, 1.4f, 1.1f),
            new Color(0.55f, 0.18f, 0.72f));
        monster.AddComponent<SXDMonsterChaser>().SetTarget(player.transform);

        // A light makes the blockout readable; final maps will use authored lighting.
        var lightObject = new GameObject("Main Light");
        lightObject.transform.rotation = Quaternion.Euler(50, -30, 0);
        var light = lightObject.AddComponent<Light>();
        light.type = LightType.Directional;
        light.intensity = 0.8f;

        EditorSceneManager.SaveScene(scene, "Assets/SXD/Scenes/SXD_Prototype.unity");
        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene("Assets/SXD/Scenes/SXD_Prototype.unity", true)
        };
        Selection.activeGameObject = player;
        Debug.Log("SXD prototype scene created. Press Play to test.");
    }

    private static GameObject CreatePrimitive(string name, PrimitiveType type,
        Vector3 position, Vector3 scale, Color color)
    {
        GameObject obj = GameObject.CreatePrimitive(type);
        obj.name = name;
        obj.transform.position = position;
        obj.transform.localScale = scale;
        obj.GetComponent<Renderer>().sharedMaterial = MakeMaterial(color);
        return obj;
    }

    private static Material MakeMaterial(Color color)
    {
        Shader shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        Material material = new Material(shader);
        material.color = color;
        return material;
    }
}
#endif
