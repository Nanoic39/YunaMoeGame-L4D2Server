#include <sourcemod>

#pragma semicolon 1
#pragma newdecls required

public Plugin myinfo =
{
    name = "Yuna Hostname",
    author = "HMBSbige, YunaMoeGame",
    description = "Sets the server hostname from a UTF-8 text file",
    version = "1.0.0",
    url = "https://github.com/HMBSbige/SouceModPlugins/blob/master/scripting/hostname.sp"
};

ConVar g_Hostname;

public void OnPluginStart()
{
    g_Hostname = FindConVar("hostname");
    HookEvent("round_start", OnRoundStart, EventHookMode_PostNoCopy);
    ApplyHostname();
}

public void OnConfigsExecuted()
{
    ApplyHostname();
}

public void OnRoundStart(Event event, const char[] name, bool dontBroadcast)
{
    ApplyHostname();
}

void ApplyHostname()
{
    char path[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, path, sizeof(path), "configs/yuna_hostname.txt");
    File file = OpenFile(path, "rt");
    if (file == null)
        return;

    char line[256];
    while (file.ReadLine(line, sizeof(line)))
    {
        int offset;
        if ((line[0] & 0xFF) == 0xEF && (line[1] & 0xFF) == 0xBB && (line[2] & 0xFF) == 0xBF)
            offset = 3;

        TrimString(line[offset]);
        if (line[offset] && strncmp(line[offset], "//", 2) != 0)
        {
            g_Hostname.SetString(line[offset]);
            break;
        }
    }
    delete file;
}
