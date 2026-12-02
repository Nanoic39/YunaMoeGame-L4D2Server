#include <sourcemod>
#include <sdktools>
#include <left4dhooks>
#undef REQUIRE_PLUGIN
#include <l4d2_hybrid_scoremod>

#pragma semicolon 1
#pragma newdecls required

#define SCORE_SURVIVOR_SLOT 0
#define SCORE_INFECTED_SLOT 1
#define BONUS_SURVIVOR_SLOT 2
#define BONUS_INFECTED_SLOT 3
#define SERVER_NAME_SLOT 4
#define HUD_NO_BACKGROUND (1 << 6)
#define HUD_ALIGN_LEFT (1 << 8)
#define HUD_ALIGN_RIGHT (3 << 8)
#define HUD_SURVIVORS (1 << 10)
#define HUD_INFECTED (1 << 11)
#define HUD_TEXT (1 << 13)
#define HUD_HIDDEN (1 << 14)

public Plugin myinfo =
{
    name = "Yuna Versus HUD",
    author = "YunaMoeGame",
    description = "Shows the server name and survivor score in Versus",
    version = "1.0.0"
};

ConVar g_NameFile;
ConVar g_Hostname;
ConVar g_SurvivorLimit;
Handle g_UpdateTimer;
bool g_LayoutActive;
char g_LastName[128];
char g_LastScore[128];
char g_LastBonus[128];

public void OnPluginStart()
{
    g_Hostname = FindConVar("hostname");
    g_SurvivorLimit = FindConVar("survivor_limit");
    g_NameFile = CreateConVar("sm_yuna_hud_name_file", "configs/yuna_hostname.txt",
        "UTF-8 plain text server name file relative to addons/sourcemod.");
    AutoExecConfig(true, "yuna_versus_hud");
}

public void OnConfigsExecuted()
{
    if (g_UpdateTimer == null && L4D_IsVersusMode())
        g_UpdateTimer = CreateTimer(1.0, UpdateHud, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

public void OnMapEnd()
{
    delete g_UpdateTimer;
    g_LayoutActive = false;
}

public void OnPluginEnd()
{
    if (!g_LayoutActive)
        return;

    HideSlot(SCORE_SURVIVOR_SLOT);
    HideSlot(SCORE_INFECTED_SLOT);
    HideSlot(BONUS_SURVIVOR_SLOT);
    HideSlot(BONUS_INFECTED_SLOT);
    HideSlot(SERVER_NAME_SLOT);
}

public Action UpdateHud(Handle timer)
{
    if (!g_LayoutActive || !GameRules_GetProp("m_bChallengeModeActive"))
    {
        GameRules_SetProp("m_bChallengeModeActive", 1, _, _, true);
        PlaceSlot(SCORE_SURVIVOR_SLOT, 0.02, 0.04);
        PlaceSlot(SCORE_INFECTED_SLOT, 0.02, 0.04);
        PlaceSlot(BONUS_SURVIVOR_SLOT, 0.02, 0.09, 0.96);
        PlaceSlot(BONUS_INFECTED_SLOT, 0.02, 0.09, 0.96);
        PlaceSlot(SERVER_NAME_SLOT, 0.54, 0.04);
        g_LastName[0] = '\0';
        g_LastScore[0] = '\0';
        g_LastBonus[0] = '\0';
        g_LayoutActive = true;
    }

    char name[128];
    ReadServerName(name, sizeof(name));
    if (!StrEqual(name, g_LastName))
    {
        SetSlot(SERVER_NAME_SLOT, HUD_ALIGN_RIGHT, name);
        strcopy(g_LastName, sizeof(g_LastName), name);
    }

    int team = GameRules_GetProp("m_bAreTeamsFlipped");
    int distanceScore;
    for (int i = 0; i < 4; i++)
        distanceScore += GameRules_GetProp("m_iVersusDistancePerSurvivor", _, i + 4 * team);

    int maxDistance = L4D_GetVersusMaxCompletionScore() * g_SurvivorLimit.IntValue / 4;
    char score[128], bonus[128];
    if (GetFeatureStatus(FeatureType_Native, "SMPlus_GetHealthBonus") == FeatureStatus_Available
        && GetFeatureStatus(FeatureType_Native, "SMPlus_GetDamageBonus") == FeatureStatus_Available
        && GetFeatureStatus(FeatureType_Native, "SMPlus_GetPillsBonus") == FeatureStatus_Available
        && GetFeatureStatus(FeatureType_Native, "SMPlus_GetMaxHealthBonus") == FeatureStatus_Available
        && GetFeatureStatus(FeatureType_Native, "SMPlus_GetMaxDamageBonus") == FeatureStatus_Available
        && GetFeatureStatus(FeatureType_Native, "SMPlus_GetMaxPillsBonus") == FeatureStatus_Available)
    {
        int health = SMPlus_GetHealthBonus();
        int damage = SMPlus_GetDamageBonus();
        int pills = SMPlus_GetPillsBonus();
        FormatEx(score, sizeof(score), "总分：%d | 路程分：%d / %d (%.1f%%)",
            (distanceScore + health + damage + pills), distanceScore, maxDistance, ScorePercent(distanceScore, maxDistance));
        FormatEx(bonus, sizeof(bonus), "血分[HB]：%d（%.1f%%） | 伤分[DB]：%d（%.1f%%） | 药分[PB]：%d（%.1f%%）",
            health, ScorePercent(health, SMPlus_GetMaxHealthBonus()),
            damage, ScorePercent(damage, SMPlus_GetMaxDamageBonus()),
            pills, ScorePercent(pills, SMPlus_GetMaxPillsBonus()));
    }
    else
    {
        FormatEx(score, sizeof(score), "总分 -- | 路程分 %d / %d (%.1f%%)",
            distanceScore, maxDistance, ScorePercent(distanceScore, maxDistance));
        strcopy(bonus, sizeof(bonus), "血分[HB]：-- | 伤分[DB]：-- | 药分[PB]：--");
    }

    if (!StrEqual(score, g_LastScore))
    {
        SetSlot(SCORE_SURVIVOR_SLOT, HUD_ALIGN_LEFT | HUD_SURVIVORS, score);
        SetSlot(SCORE_INFECTED_SLOT, HUD_ALIGN_LEFT | HUD_INFECTED, score);
        strcopy(g_LastScore, sizeof(g_LastScore), score);
    }

    if (!StrEqual(bonus, g_LastBonus))
    {
        SetSlot(BONUS_SURVIVOR_SLOT, HUD_ALIGN_LEFT | HUD_SURVIVORS, bonus);
        SetSlot(BONUS_INFECTED_SLOT, HUD_ALIGN_LEFT | HUD_INFECTED, bonus);
        strcopy(g_LastBonus, sizeof(g_LastBonus), bonus);
    }
    return Plugin_Continue;
}

float ScorePercent(int score, int maximum)
{
    return maximum > 0 ? float(score) * 100.0 / float(maximum) : 0.0;
}

void ReadServerName(char[] name, int length)
{
    name[0] = '\0';
    char relativePath[PLATFORM_MAX_PATH], path[PLATFORM_MAX_PATH], line[256];
    g_NameFile.GetString(relativePath, sizeof(relativePath));
    BuildPath(Path_SM, path, sizeof(path), "%s", relativePath);
    File file = relativePath[0] ? OpenFile(path, "r") : null;
    if (file != null)
    {
        while (file.ReadLine(line, sizeof(line)))
        {
            if ((line[0] & 0xFF) == 0xEF && (line[1] & 0xFF) == 0xBB && (line[2] & 0xFF) == 0xBF)
                for (int i = 0; (line[i] = line[i + 3]) != 0; i++) {}
            TrimString(line);
            if (line[0] && strncmp(line, "//", 2) != 0)
            {
                strcopy(name, length, line);
                break;
            }
        }
        delete file;
    }
    if (!name[0])
        g_Hostname.GetString(name, length);
}

void PlaceSlot(int slot, float x, float y, float width = 0.44)
{
    GameRules_SetPropFloat("m_fScriptedHUDPosX", x, slot, true);
    GameRules_SetPropFloat("m_fScriptedHUDPosY", y, slot, true);
    GameRules_SetPropFloat("m_fScriptedHUDWidth", width, slot, true);
    GameRules_SetPropFloat("m_fScriptedHUDHeight", 0.05, slot, true);
}

void SetSlot(int slot, int flags, const char[] text)
{
    GameRules_SetPropString("m_szScriptedHUDStringSet", text, true, slot);
    GameRules_SetProp("m_iScriptedHUDFlags", HUD_TEXT | HUD_NO_BACKGROUND | flags, _, slot, true);
}

void HideSlot(int slot)
{
    GameRules_SetProp("m_iScriptedHUDFlags", HUD_HIDDEN, _, slot, true);
    GameRules_SetPropString("m_szScriptedHUDStringSet", "", true, slot);
}
