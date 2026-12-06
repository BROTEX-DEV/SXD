#if UNITY_EDITOR
using System;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;

public static class SXDAndroidBuild
{
    public static void Build()
    {
        // Generate the prototype scene and add it to Build Settings.
        SXDPrototypeBuilder.Build();

        PlayerSettings.productName = "SXD";
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.brotex.sxd");
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;

        string outputDirectory = "build/Android";
        System.IO.Directory.CreateDirectory(outputDirectory);

        var options = new BuildPlayerOptions
        {
            scenes = new[] { "Assets/SXD/Scenes/SXD_Prototype.unity" },
            locationPathName = outputDirectory + "/SXD.apk",
            target = BuildTarget.Android,
            options = BuildOptions.None
        };

        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
        {
            throw new Exception("SXD Android build failed: " + report.summary.result);
        }

        Debug.Log("SXD APK created at " + options.locationPathName);
    }
}
#endif
