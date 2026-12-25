using UnityEngine;

public class Bootstrap : MonoBehaviour
{
    void Start()
    {
        Application.targetFrameRate = 60;
        var cam = new GameObject("Camera").AddComponent<Camera>();
        cam.clearFlags = CameraClearFlags.SolidColor;
        cam.backgroundColor = new Color(0.08f, 0.12f, 0.1f);
    }

    void OnGUI()
    {
        var style = new GUIStyle(GUI.skin.label)
        {
            alignment = TextAnchor.MiddleCenter,
            fontSize = Screen.height / 10
        };
        GUI.Label(new Rect(0, 0, Screen.width, Screen.height), "GLOBAL FRONT\nStage 0", style);
    }
}
