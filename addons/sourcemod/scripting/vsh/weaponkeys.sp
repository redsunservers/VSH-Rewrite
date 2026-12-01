#define WEAPONKEYS_DONK_WINDOW	0.5
#define WEAPONKEYS_DMG_USEDISTANCEMOD	(1 << 21)
#define WEAPONKEYS_FALLOFF_DISTANCE	512.0
#define WEAPONKEYS_JAR_RECHARGE_TIME	20.1
#define WEAPONKEYS_SHOVE_CLASSNAME	"tf_weapon_handgun_scout_primary"
#define WEAPONKEYS_SCATTERGUN_PUSH	300.0
#define WEAPONKEYS_SCATTERGUN_PUSH_UP	50.0
#define WEAPONKEYS_SCATTERGUN_PUSH_TOLERANCE	2.0
#define WEAPONKEYS_MISS_CHECK_TIME	0.3
#define WEAPONKEYS_MISS_GRACE	0.25
#define WEAPONKEYS_MISS_READY	0.05
#define WEAPONKEYS_MISS_SWING_MIN	0.25
#define WEAPONKEYS_CABER_DAMAGE	75.0
#define WEAPONKEYS_CABER_RADIUS	100.0
#define WEAPONKEYS_CABER_SELF_SCALE	0.75
#define WEAPONKEYS_DMG_MELEE	(1 << 27)
#define WEAPONKEYS_EXPLOSION_WEAPONID	23
#define WEAPONKEYS_EXPLOSION_SOUND	11
#define WEAPONKEYS_EXPLOSION_NO_PARTICLE	65535
#define WEAPONKEYS_PASS_CHECK_FROM	0.2
#define WEAPONKEYS_PASS_CHECK_UNTIL	0.4
#define WEAPONKEYS_PASS_CHECK_MISSES	8
#define WEAPONKEYS_PASS_BOX_MARGIN	2.0
#define WEAPONKEYS_PASS_MAX_DISTANCE	128.0
#define WEAPONKEYS_PASS_MAX_PLAYERS	4
#define WEAPONKEYS_CHARGE_HOLD	1.0
#define WEAPONKEYS_CHARGE_HOLD_MIN	0.5
#define WEAPONKEYS_CHARGE_FIRE_CMDS	10
#define WEAPONKEYS_CHARGE_KEY_CMDS	66
#define WEAPONKEYS_CHARGE_GRACE_MAX	0.25
#define WEAPONKEYS_CHARGE_GRACE_CMDS	2
#define WEAPONKEYS_CHARGE_READY_SOUND	"TFPlayer.ReCharged"
#define WEAPONKEYS_HEAL_OVERHEAL	0.5
#define WEAPONKEYS_HEAL_RING_TIME	1.0
#define WEAPONKEYS_HEAL_RING_REDRAW	0.1
#define WEAPONKEYS_HEAL_RING_WIDTH	8.0
#define WEAPONKEYS_HEAL_RING_HEIGHT	8.0
#define WEAPONKEYS_HEAL_MAX_RINGS	8
#define WEAPONKEYS_ATTRIB_HEALING_FROM_MEDICS	740

enum struct WeaponKeysHealBolt
{
	int iRef;
	int iOwner;
	int iTeam;
	float flHeal;
	float flRadius;
	float vecPos[3];
}

static int g_iWeaponKeysCollideOffset = -1;
static int g_iWeaponKeysCollideState;
static int g_iWeaponKeysCollideMisses;
static ArrayList g_aWeaponKeysProjectiles;
static bool g_bWeaponKeysProjWatched[2048+1];
static int g_iWeaponKeysProjTick[2048+1];
static int g_iWeaponKeysProjZeroTick[2048+1];
static bool g_bWeaponKeysProjMissed[2048+1];
static int g_iWeaponKeysProjBlocker[2048+1];
static float g_vecWeaponKeysProjVelocity[2048+1][3];

static ConVar g_cvWeaponKeysDonkWindow;
static float g_flWeaponKeysDonkEnd[MAXPLAYERS][MAXPLAYERS];
static int g_iWeaponKeysDonkVictim;
static int g_iWeaponKeysDonkAttacker;
static float g_flWeaponKeysDonkBonus;
static float g_flWeaponKeysDonkTime = -1.0;

static int g_iWeaponKeysPushUserId[MAXPLAYERS];
static bool g_bWeaponKeysPushAir[MAXPLAYERS];
static bool g_bWeaponKeysPushImmune[MAXPLAYERS];

static ConVar g_cvWeaponKeysDamageRange;
static ConVar g_cvWeaponKeysCritFalloff;
static ConVar g_cvWeaponKeysMiniCritFalloff;

static int g_iWeaponKeysFireWeapon[MAXPLAYERS];
static int g_iWeaponKeysMilkAttacker;
static int g_iWeaponKeysMilkTick;
static float g_flWeaponKeysNextAttack[MAXPLAYERS];
static float g_flWeaponKeysSwingTime[MAXPLAYERS];
static int g_iWeaponKeysCaberHitTick[MAXPLAYERS];
static int g_iWeaponKeysBlastClient;
static int g_iWeaponKeysBlastWeapon;
static float g_flWeaponKeysFireTime[MAXPLAYERS];

static int g_iWeaponKeysChargeWeapon[MAXPLAYERS];
static float g_flWeaponKeysChargeTime[MAXPLAYERS];
static int g_iWeaponKeysChargeKeyCmds[MAXPLAYERS];
static bool g_bWeaponKeysChargeBlocked[MAXPLAYERS];
static int g_iWeaponKeysChargeBlockedCmds[MAXPLAYERS];
static float g_flWeaponKeysChargeReady[MAXPLAYERS];
static float g_flWeaponKeysChargeWritten[MAXPLAYERS];
static int g_iWeaponKeysChargeStartTick[MAXPLAYERS];
static bool g_bWeaponKeysChargeTold[MAXPLAYERS];
static int g_iWeaponKeysChargeFireCmds[MAXPLAYERS];
static bool g_bWeaponKeysChargeFull[MAXPLAYERS];

static ArrayList g_aWeaponKeysHealBolts;
static float g_vecWeaponKeysRingPos[WEAPONKEYS_HEAL_MAX_RINGS][3];
static float g_flWeaponKeysRingRadius[WEAPONKEYS_HEAL_MAX_RINGS];
static float g_flWeaponKeysRingStart[WEAPONKEYS_HEAL_MAX_RINGS];
static float g_flWeaponKeysRingNextDraw[WEAPONKEYS_HEAL_MAX_RINGS];

static float g_flWeaponKeysBoltHeal[2048+1];
static int g_iWeaponKeysBoltTeam[2048+1];
static int g_iWeaponKeysBoltPatient;
static bool g_bWeaponKeysBoltPatientHad;
static float g_flWeaponKeysBoltPatientOld;

void WeaponKeys_Init()
{
	g_aWeaponKeysProjectiles = new ArrayList();
	g_aWeaponKeysHealBolts = new ArrayList(sizeof(WeaponKeysHealBolt));
	
	int iOffset = FindSendPropInfo("CTFGrenadePipebombProjectile", "m_hOriginalLauncher");
	if (iOffset > 4)
		g_iWeaponKeysCollideOffset = iOffset - 4;
	else
		LogMessage("Could not locate offset for CTFGrenadePipebombProjectile::m_hOriginalLauncher: grenades, stickies and jars bounce off teammates as in TF2, rockets, arrows, flares and syringes are only moved past them");
	
	g_cvWeaponKeysDonkWindow = FindConVar("tf_double_donk_window");
	g_cvWeaponKeysDamageRange = FindConVar("tf_damage_range");
	g_cvWeaponKeysCritFalloff = FindConVar("tf_weapon_criticals_distance_falloff");
	g_cvWeaponKeysMiniCritFalloff = FindConVar("tf_weapon_minicrits_distance_falloff");
}

void WeaponKeys_OnEntityCreated(int iEntity, const char[] sClassname)
{
	if (iEntity <= MaxClients || iEntity >= sizeof(g_iWeaponKeysProjTick))
		return;
	
	g_bWeaponKeysProjWatched[iEntity] = false;
	g_iWeaponKeysProjBlocker[iEntity] = 0;
	g_flWeaponKeysBoltHeal[iEntity] = 0.0;
	
	if (strcmp(sClassname, "tf_projectile_healing_bolt") == 0)
		SDKHook(iEntity, SDKHook_SpawnPost, WeaponKeys_HealBoltSpawnPost);

	if (strcmp(sClassname, "tf_projectile_healing_bolt") == 0 || strcmp(sClassname, "tf_projectile_grapplinghook") == 0)
		return;
	
	if (strcmp(sClassname, "tf_projectile_syringe") == 0 || strcmp(sClassname, "tf_projectile_rocket") == 0
		|| strcmp(sClassname, "tf_projectile_sentryrocket") == 0 || strcmp(sClassname, "tf_projectile_flare") == 0
		|| strcmp(sClassname, "tf_projectile_arrow") == 0 || strcmp(sClassname, "tf_projectile_energy_ball") == 0)
		SDKHook(iEntity, SDKHook_Touch, WeaponKeys_ProjectileTouch);
	
	if (g_iWeaponKeysCollideOffset <= 0 || g_iWeaponKeysCollideState == -1 || GetEntSendPropOffs(iEntity, "m_hOriginalLauncher", true) != g_iWeaponKeysCollideOffset + 4)
		return;
	
	g_bWeaponKeysProjWatched[iEntity] = true;
	g_iWeaponKeysProjTick[iEntity] = GetGameTickCount();
	g_iWeaponKeysProjZeroTick[iEntity] = 0;
	g_bWeaponKeysProjMissed[iEntity] = false;
	g_aWeaponKeysProjectiles.Push(EntIndexToEntRef(iEntity));
	SDKHook(iEntity, SDKHook_VPhysicsUpdate, WeaponKeys_ProjectileVPhysicsUpdate);
}

void WeaponKeys_OnGameFrame()
{
	WeaponKeys_HealBoltThink();
	WeaponKeys_HealRingThink();
	WeaponKeys_HealBoltRestore();

	for (int i = g_aWeaponKeysProjectiles.Length - 1; i >= 0; i--)
	{
		int iEntity = EntRefToEntIndex(g_aWeaponKeysProjectiles.Get(i));
		if (iEntity <= MaxClients || iEntity >= sizeof(g_iWeaponKeysProjTick) || !WeaponKeys_KeepCollideOff(iEntity))
			g_aWeaponKeysProjectiles.Erase(i);
	}
}

public void WeaponKeys_ProjectileVPhysicsUpdate(int iEntity)
{
	if (iEntity > MaxClients && iEntity < sizeof(g_iWeaponKeysProjTick) && g_bWeaponKeysProjWatched[iEntity])
		WeaponKeys_KeepCollideOff(iEntity);
}

static bool WeaponKeys_KeepCollideOff(int iEntity)
{
	if (g_iWeaponKeysCollideState == -1)
		return false;
	
	int iNow = GetGameTickCount();
	if (iNow <= g_iWeaponKeysProjTick[iEntity] || GetEntProp(iEntity, Prop_Send, "m_iTeamNum") != view_as<int>(TFTeam_Attack))
		return true;
	
	int iValue = GetEntData(iEntity, g_iWeaponKeysCollideOffset, 1);
	if (g_iWeaponKeysCollideState == 1)
	{
		if (iValue == 1)
			SetEntData(iEntity, g_iWeaponKeysCollideOffset, 0, 1);
		
		return true;
	}
	
	if (iValue != 0 && iValue != 1)
	{
		WeaponKeys_CollideCheckFailed();
		return false;
	}
	
	float flAge = float(iNow - g_iWeaponKeysProjTick[iEntity]) * GetTickInterval();
	if (iValue == 0)
	{
		g_iWeaponKeysProjZeroTick[iEntity] = iNow;
	}
	else if (iNow - g_iWeaponKeysProjZeroTick[iEntity] <= 2 && flAge > WEAPONKEYS_PASS_CHECK_FROM && flAge < WEAPONKEYS_PASS_CHECK_UNTIL)
	{
		g_iWeaponKeysCollideState = 1;
		SetEntData(iEntity, g_iWeaponKeysCollideOffset, 0, 1);
		return true;
	}
	
	if (flAge > WEAPONKEYS_PASS_CHECK_UNTIL && !g_bWeaponKeysProjMissed[iEntity])
	{
		g_bWeaponKeysProjMissed[iEntity] = true;
		g_iWeaponKeysCollideMisses++;
		if (g_iWeaponKeysCollideMisses >= WEAPONKEYS_PASS_CHECK_MISSES)
		{
			WeaponKeys_CollideCheckFailed();
			return false;
		}
	}
	
	return true;
}

static void WeaponKeys_CollideCheckFailed()
{
	g_iWeaponKeysCollideState = -1;
	LogMessage("Offset check failed for CBaseProjectile::m_bCanCollideWithTeammates (m_hOriginalLauncher - 4): until the plugin reloads grenades, stickies and jars bounce off teammates as in TF2, rockets, arrows, flares and syringes are only moved past them");
}

public Action WeaponKeys_ProjectileTouch(int iEntity, int iOther)
{
	if (iOther <= 0 || iOther > MaxClients || iEntity <= MaxClients || iEntity >= sizeof(g_iWeaponKeysProjBlocker))
		return Plugin_Continue;
	
	int iTeam = GetEntProp(iEntity, Prop_Send, "m_iTeamNum");
	if (iTeam != view_as<int>(TFTeam_Attack) || GetClientTeam(iOther) != iTeam)
		return Plugin_Continue;
	
	MoveType nMoveType = GetEntityMoveType(iEntity);
	if (nMoveType != MOVETYPE_FLY && nMoveType != MOVETYPE_FLYGRAVITY)
		return Plugin_Continue;
	
	float vecVelocity[3];
	GetEntPropVector(iEntity, Prop_Data, "m_vecAbsVelocity", vecVelocity);
	if (GetVectorLength(vecVelocity) < 1.0)
		return Plugin_Continue;
	
	g_iWeaponKeysProjBlocker[iEntity] = iOther;
	g_vecWeaponKeysProjVelocity[iEntity] = vecVelocity;
	RequestFrame(WeaponKeys_ProjectileMovePast, EntIndexToEntRef(iEntity));
	return Plugin_Handled;
}

public void WeaponKeys_ProjectileMovePast(int iRef)
{
	int iEntity = EntRefToEntIndex(iRef);
	if (iEntity <= MaxClients || iEntity >= sizeof(g_iWeaponKeysProjBlocker))
		return;
	
	float vecOrigin[3], vecVelocity[3], vecDirection[3];
	GetEntPropVector(iEntity, Prop_Data, "m_vecAbsOrigin", vecOrigin);
	vecVelocity = g_vecWeaponKeysProjVelocity[iEntity];
	float flSpeed = GetVectorLength(vecVelocity);
	if (flSpeed < 1.0)
		return;
	
	for (int i = 0; i < 3; i++)
		vecDirection[i] = vecVelocity[i] / flSpeed;
	
	int iTeam = GetEntProp(iEntity, Prop_Send, "m_iTeamNum");
	int iOwner = GetEntPropEnt(iEntity, Prop_Send, "m_hOwnerEntity");
	int iBlocker = g_iWeaponKeysProjBlocker[iEntity];
	g_iWeaponKeysProjBlocker[iEntity] = 0;
	if (iBlocker <= 0 || iBlocker > MaxClients || !IsClientInGame(iBlocker) || !IsPlayerAlive(iBlocker))
		iBlocker = WeaponKeys_FindTeammateAt(vecOrigin, iTeam, iOwner);
	
	for (int i = 0; i < WEAPONKEYS_PASS_MAX_PLAYERS && iBlocker > 0; i++)
	{
		WeaponKeys_MovePastPlayer(vecOrigin, vecDirection, iBlocker);
		iBlocker = WeaponKeys_FindTeammateAt(vecOrigin, iTeam, iOwner);
	}
	
	TeleportEntity(iEntity, vecOrigin, NULL_VECTOR, vecVelocity);
}

static void WeaponKeys_MovePastPlayer(float vecOrigin[3], const float vecDirection[3], int iPlayer)
{
	float vecPlayer[3], vecMins[3], vecMaxs[3];
	GetClientAbsOrigin(iPlayer, vecPlayer);
	GetClientMins(iPlayer, vecMins);
	GetClientMaxs(iPlayer, vecMaxs);
	
	float flExit = WEAPONKEYS_PASS_MAX_DISTANCE;
	for (int i = 0; i < 3; i++)
	{
		if (FloatAbs(vecDirection[i]) < 0.001)
			continue;
		
		float flSide = vecPlayer[i] + ((vecDirection[i] > 0.0) ? (vecMaxs[i] + WEAPONKEYS_PASS_BOX_MARGIN) : (vecMins[i] - WEAPONKEYS_PASS_BOX_MARGIN));
		float flDistance = (flSide - vecOrigin[i]) / vecDirection[i];
		if (flDistance < flExit)
			flExit = flDistance;
	}
	
	if (flExit < 0.0)
		flExit = 0.0;
	
	for (int i = 0; i < 3; i++)
		vecOrigin[i] += vecDirection[i] * (flExit + 1.0);
}

static int WeaponKeys_FindTeammateAt(const float vecPoint[3], int iTeam, int iIgnore)
{
	for (int iClient = 1; iClient <= MaxClients; iClient++)
	{
		if (iClient == iIgnore || !IsClientInGame(iClient) || !IsPlayerAlive(iClient) || GetClientTeam(iClient) != iTeam)
			continue;
		
		float vecPlayer[3], vecMins[3], vecMaxs[3];
		GetClientAbsOrigin(iClient, vecPlayer);
		GetClientMins(iClient, vecMins);
		GetClientMaxs(iClient, vecMaxs);
		
		bool bInside = true;
		for (int i = 0; i < 3 && bInside; i++)
			bInside = (vecPoint[i] > vecPlayer[i] + vecMins[i] - WEAPONKEYS_PASS_BOX_MARGIN && vecPoint[i] < vecPlayer[i] + vecMaxs[i] + WEAPONKEYS_PASS_BOX_MARGIN);
		
		if (bInside)
			return iClient;
	}
	
	return 0;
}

bool WeaponKeys_OnTakeDamage(int iVictim, int iAttacker, int &iDamageType, int iWeapon, int iDamageCustom)
{
	g_flWeaponKeysDonkTime = -1.0;

	g_iWeaponKeysMilkAttacker = 0;
	if (iVictim != iAttacker && SaxtonHale_IsValidAttack(iAttacker) && TF2_IsPlayerInCondition(iVictim, TFCond_Milked))
	{
		g_iWeaponKeysMilkAttacker = iAttacker;
		g_iWeaponKeysMilkTick = GetGameTickCount();
	}
	
	bool bChanged = false;
	
	if (iVictim != iAttacker && 0 < iAttacker <= MaxClients && iDamageCustom != TF_CUSTOM_STICKBOMB_EXPLOSION && !(iDamageType & DMG_BLAST)
		&& iWeapon > MaxClients && IsValidEntity(iWeapon) && HasEntProp(iWeapon, Prop_Send, "m_iDetonated"))
		g_iWeaponKeysCaberHitTick[iAttacker] = GetGameTickCount();
	
	if (iVictim != iAttacker && SaxtonHale_IsValidAttack(iAttacker) && GetClientTeam(iVictim) != GetClientTeam(iAttacker)
		&& Config_GetWeaponKeyInt(iAttacker, iWeapon, "noknockback") == 1)
	{
		iDamageType |= DMG_PREVENT_PHYSICS_FORCE;
		WeaponKeys_BlockPushback(iVictim);
		bChanged = true;
	}
	
	if (iVictim == iAttacker || !SaxtonHale_IsValidBoss(iVictim, false) || !SaxtonHale_IsValidAttack(iAttacker))
		return bChanged;
	
	if (Config_GetWeaponKeyInt(iAttacker, iWeapon, "nobosspush") == 1)
	{
		iDamageType |= DMG_PREVENT_PHYSICS_FORCE;
		bChanged = true;
		
		if (iDamageCustom == TF_CUSTOM_CANNONBALL_PUSH)
			WeaponKeys_BlockImpactPush(iVictim);
	}
	
	float flBonus = Config_GetWeaponKeyFloat(iAttacker, iWeapon, "doubledonk");
	if (flBonus != 0.0 && (iDamageType & DMG_BLAST))
	{
		char sClassname[64];
		GetEntityClassname(iWeapon, sClassname, sizeof(sClassname));
		if (strcmp(sClassname, "tf_weapon_cannon") == 0)
		{
			float flNow = GetGameTime();
			float flWindow = (g_cvWeaponKeysDonkWindow != null) ? g_cvWeaponKeysDonkWindow.FloatValue : WEAPONKEYS_DONK_WINDOW;
			
			float flLeft = g_flWeaponKeysDonkEnd[iVictim][iAttacker] - flNow;
			if (flLeft > 0.0 && flLeft <= flWindow)
			{
				g_iWeaponKeysDonkVictim = iVictim;
				g_iWeaponKeysDonkAttacker = iAttacker;
				g_flWeaponKeysDonkBonus = flBonus;
				g_flWeaponKeysDonkTime = flNow;
			}
			
			if (iDamageCustom == TF_CUSTOM_CANNONBALL_PUSH)
				g_flWeaponKeysDonkEnd[iVictim][iAttacker] = flNow + flWindow;
		}
	}
	
	return bChanged;
}

bool WeaponKeys_OnTakeDamageAlive(int iVictim, int iAttacker, float &flDamage)
{
	if (g_flWeaponKeysDonkTime != GetGameTime() || g_iWeaponKeysDonkVictim != iVictim || g_iWeaponKeysDonkAttacker != iAttacker)
		return false;
	
	g_flWeaponKeysDonkTime = -1.0;
	flDamage += g_flWeaponKeysDonkBonus;
	return true;
}

static void WeaponKeys_BlockImpactPush(int iBoss)
{
	bool bQueue = false;
	
	if (!TF2_IsPlayerInCondition(iBoss, TFCond_KnockedIntoAir))
	{
		TF2_AddCondition(iBoss, TFCond_KnockedIntoAir, TFCondDuration_Infinite);
		g_bWeaponKeysPushAir[iBoss] = true;
		bQueue = true;
	}
	
	if (!TF2_IsPlayerInCondition(iBoss, TFCond_ImmuneToPushback))
	{
		TF2_AddCondition(iBoss, TFCond_ImmuneToPushback, TFCondDuration_Infinite);
		g_bWeaponKeysPushImmune[iBoss] = true;
		bQueue = true;
	}
	
	if (bQueue)
	{
		g_iWeaponKeysPushUserId[iBoss] = GetClientUserId(iBoss);
		RequestFrame(WeaponKeys_RemovePushConds, iBoss);
	}
}

public void WeaponKeys_RemovePushConds(int iBoss)
{
	if (IsClientInGame(iBoss) && GetClientUserId(iBoss) == g_iWeaponKeysPushUserId[iBoss])
	{
		if (g_bWeaponKeysPushAir[iBoss])
			TF2_RemoveCondition(iBoss, TFCond_KnockedIntoAir);
		
		if (g_bWeaponKeysPushImmune[iBoss])
			TF2_RemoveCondition(iBoss, TFCond_ImmuneToPushback);
	}
	
	g_bWeaponKeysPushAir[iBoss] = false;
	g_bWeaponKeysPushImmune[iBoss] = false;
}

static void WeaponKeys_BlockPushback(int iVictim)
{
	if (TF2_IsPlayerInCondition(iVictim, TFCond_ImmuneToPushback))
		return;
	
	TF2_AddCondition(iVictim, TFCond_ImmuneToPushback, TFCondDuration_Infinite);
	g_bWeaponKeysPushImmune[iVictim] = true;
	g_iWeaponKeysPushUserId[iVictim] = GetClientUserId(iVictim);
	RequestFrame(WeaponKeys_RemovePushConds, iVictim);
}

void WeaponKeys_OnThink(int iClient)
{
	if (!IsPlayerAlive(iClient))
		return;
	
	int iWeapon = GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon");
	if (iWeapon <= MaxClients || !IsValidEntity(iWeapon))
		return;
	
	if (TF2_GetPlayerClass(iClient) != TFClass_Scout)
		return;
	
	char sClassname[64];
	GetEntityClassname(iWeapon, sClassname, sizeof(sClassname));
	if (strcmp(sClassname, WEAPONKEYS_SHOVE_CLASSNAME) != 0 || Config_GetWeaponKeyInt(iClient, iWeapon, "noknockback") != 1)
		return;
	
	float flBlock = GetGameTime() + 1.0;
	if (GetEntPropFloat(iWeapon, Prop_Send, "m_flNextSecondaryAttack") < flBlock)
		SetEntPropFloat(iWeapon, Prop_Send, "m_flNextSecondaryAttack", flBlock + 1.0);
}

bool WeaponKeys_OnTakeDamageAliveFalloff(int iVictim, int iAttacker, float &flDamage, int iDamageType, int iWeapon)
{
	if (flDamage <= 0.0 || iVictim == iAttacker || !SaxtonHale_IsValidAttack(iAttacker))
		return false;
	
	if ((iDamageType & DMG_BLAST) || !(iDamageType & WEAPONKEYS_DMG_USEDISTANCEMOD))
		return false;
	
	float flScale = Config_GetWeaponKeyFloat(iAttacker, iWeapon, "falloffscale");
	if (flScale <= 0.0 || flScale == 1.0)
		return false;
	
	if (iDamageType & DMG_CRIT)
	{
		if (g_cvWeaponKeysCritFalloff == null || !g_cvWeaponKeysCritFalloff.BoolValue)
			return false;
	}
	else if (WeaponKeys_IsMiniCrit(iVictim, iAttacker, iWeapon))
	{
		if (g_cvWeaponKeysMiniCritFalloff == null || !g_cvWeaponKeysMiniCritFalloff.BoolValue)
			return false;
	}
	
	if (TF2_IsPlayerInCondition(iAttacker, TFCond_RunePrecision) || TF2_IsPlayerInCondition(iAttacker, TFCond_RuneStrength))
		return false;
	
	float vecAttacker[3], vecVictim[3];
	WeaponKeys_GetWorldSpaceCenter(iAttacker, vecAttacker);
	WeaponKeys_GetWorldSpaceCenter(iVictim, vecVictim);
	float flDistance = GetVectorDistance(vecAttacker, vecVictim);
	
	float flCenter = 1.0 - flDistance / (WEAPONKEYS_FALLOFF_DISTANCE * 2.0);
	if (flCenter >= 0.5)
		return false;
	
	float flValue = (flCenter > 0.1) ? flCenter : 0.1;
	float flSpline = flValue * flValue * (3.0 - 2.0 * flValue);
	float flRange = (g_cvWeaponKeysDamageRange != null) ? g_cvWeaponKeysDamageRange.FloatValue : 0.5;
	float flLoss = flRange * (2.0 * flSpline - 1.0);
	if (flLoss >= 0.0 || 1.0 + flLoss <= 0.0)
		return false;
	
	flDamage *= (1.0 + flLoss * flScale) / (1.0 + flLoss);
	return true;
}

static bool WeaponKeys_IsMiniCrit(int iVictim, int iAttacker, int iWeapon)
{
	if (TF2_IsPlayerInCondition(iVictim, TFCond_Jarated) || TF2_IsPlayerInCondition(iVictim, TFCond_MarkedForDeath)
		|| TF2_IsPlayerInCondition(iVictim, TFCond_MarkedForDeathSilent) || TF2_IsPlayerInCondition(iVictim, TFCond_PasstimePenaltyDebuff))
		return true;
	
	if (TF2_IsPlayerInCondition(iAttacker, TFCond_Buffed) || TF2_IsPlayerInCondition(iAttacker, TFCond_NoHealingDamageBuff)
		|| TF2_IsPlayerInCondition(iAttacker, TFCond_CritCola))
		return true;
	
	if (iWeapon <= MaxClients || !IsValidEntity(iWeapon))
		return false;
	
	if (TF2_GetPlayerClass(iAttacker) == TFClass_Scout && !(GetEntityFlags(iAttacker) & FL_ONGROUND)
		&& iWeapon == GetEntPropEnt(iAttacker, Prop_Send, "m_hActiveWeapon") && TF2Attrib_HookValueInt(0, "air_dash_count", iWeapon) != 0)
		return true;
	
	if (TF2Attrib_HookValueInt(0, "closerange_backattack_minicrits", iWeapon) == 1)
	{
		float vecAttacker[3], vecVictim[3], vecToVictim[3], vecAngles[3], vecForward[3];
		GetClientAbsOrigin(iAttacker, vecAttacker);
		GetClientAbsOrigin(iVictim, vecVictim);
		SubtractVectors(vecVictim, vecAttacker, vecToVictim);
		if (GetVectorLength(vecToVictim, true) < 512.0 * 512.0)
		{
			GetClientEyeAngles(iVictim, vecAngles);
			GetAngleVectors(vecAngles, vecForward, NULL_VECTOR, NULL_VECTOR);
			vecToVictim[2] = 0.0;
			NormalizeVector(vecToVictim, vecToVictim);
			if (GetVectorDotProduct(vecToVictim, vecForward) > 0.259)
				return true;
		}
	}
	
	return false;
}

static void WeaponKeys_GetWorldSpaceCenter(int iClient, float vecCenter[3])
{
	float vecMins[3], vecMaxs[3];
	GetClientAbsOrigin(iClient, vecCenter);
	GetClientMins(iClient, vecMins);
	GetClientMaxs(iClient, vecMaxs);
	for (int i = 0; i < 3; i++)
		vecCenter[i] += (vecMins[i] + vecMaxs[i]) * 0.5;
}

void WeaponKeys_OnTakeDamagePost(int iVictim, int iAttacker, float flDamage)
{
	g_iWeaponKeysMilkAttacker = 0;

	if (flDamage <= 0.0 || iVictim == iAttacker || !SaxtonHale_IsValidAttack(iAttacker) || !IsPlayerAlive(iAttacker))
		return;
	
	if (iVictim <= 0 || iVictim > MaxClients || !IsClientInGame(iVictim) || GetClientTeam(iVictim) == GetClientTeam(iAttacker))
		return;
	
	float flNow = GetGameTime();
	for (int iSlot = WeaponSlot_Primary; iSlot <= WeaponSlot_Melee; iSlot++)
	{
		int iWeapon = TF2_GetItemInSlot(iAttacker, iSlot);
		if (iWeapon <= MaxClients || !HasEntProp(iWeapon, Prop_Send, "m_flEffectBarRegenTime"))
			continue;
		
		float flDamageFull = Config_GetWeaponKeyFloat(iAttacker, iWeapon, "rechargedamage");
		if (flDamageFull <= 0.0)
			continue;
		
		float flRegenTime = GetEntPropFloat(iWeapon, Prop_Send, "m_flEffectBarRegenTime");
		if (flRegenTime <= flNow)
			continue;
		
		float flFullTime = TF2Attrib_HookValueFloat(WEAPONKEYS_JAR_RECHARGE_TIME, "effectbar_recharge_rate", iWeapon);
		flRegenTime -= flFullTime * flDamage / flDamageFull;
		SetEntPropFloat(iWeapon, Prop_Send, "m_flEffectBarRegenTime", (flRegenTime > flNow) ? flRegenTime : flNow);
	}
}

void WeaponKeys_OnPlayerRunCmdPost(int iClient)
{
	int iWeapon = GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon");
	if (iWeapon <= MaxClients || !HasEntProp(iWeapon, Prop_Send, "m_flLastFireTime"))
	{
		g_iWeaponKeysFireWeapon[iClient] = 0;
		g_flWeaponKeysSwingTime[iClient] = 0.0;
		return;
	}
	
	int iRef = EntIndexToEntRef(iWeapon);
	bool bSameWeapon = (iRef == g_iWeaponKeysFireWeapon[iClient]);
	float flFireTime = GetEntPropFloat(iWeapon, Prop_Send, "m_flLastFireTime");
	bool bFired = (bSameWeapon && flFireTime > g_flWeaponKeysFireTime[iClient]);
	g_iWeaponKeysFireWeapon[iClient] = iRef;
	g_flWeaponKeysFireTime[iClient] = flFireTime;

	if (g_iWeaponKeysChargeFireCmds[iClient] > 0)
		WeaponKeys_ChargeShotPost(iClient, iWeapon, bFired);
	
	WeaponKeys_MissExplodeThink(iClient, iWeapon, bSameWeapon);
	
	if (!bFired)
		return;
	
	char sSound[PLATFORM_MAX_PATH];
	if (Config_GetWeaponKey(iClient, iWeapon, "extrafiresound", sSound, sizeof(sSound)) && sSound[0] != '\0')
		WeaponKeys_PlayFireSound(iClient, sSound);
	
	float flScale = Config_GetWeaponKeyFloat(iClient, iWeapon, "selfpushscale");
	if (flScale > 0.0 && flScale != 1.0)
		WeaponKeys_ScaleScattergunPush(iClient, flScale);
}

void WeaponKeys_OnPlayerHealed(int iPatient, int iHealer, int iAmount)
{
	if (iPatient <= 0 || iPatient != g_iWeaponKeysMilkAttacker || GetGameTickCount() != g_iWeaponKeysMilkTick)
		return;

	if (!IsClientInGame(iPatient) || !SaxtonHale_IsValidAttack(iHealer))
		return;

	int iMissing = SDK_GetMaxHealth(iPatient) - GetClientHealth(iPatient);
	if (iAmount > iMissing)
		iAmount = iMissing;

	if (iAmount > 0)
		g_iPlayerAssistDamage[iHealer] += iAmount;
}

static void WeaponKeys_MissExplodeThink(int iClient, int iWeapon, bool bSameWeapon)
{
	float flNextAttack = GetEntPropFloat(iWeapon, Prop_Send, "m_flNextPrimaryAttack");
	float flPrevAttack = g_flWeaponKeysNextAttack[iClient];
	g_flWeaponKeysNextAttack[iClient] = flNextAttack;
	
	if (!bSameWeapon)
	{
		g_flWeaponKeysSwingTime[iClient] = 0.0;
		return;
	}
	
	float flNow = float(GetEntProp(iClient, Prop_Send, "m_nTickBase") - 1) * GetTickInterval();
	
	if (g_flWeaponKeysSwingTime[iClient] > 0.0)
	{
		float flSince = flNow - g_flWeaponKeysSwingTime[iClient];
		if (flSince >= 0.0 && flSince < WEAPONKEYS_MISS_CHECK_TIME)
			return;
		
		g_flWeaponKeysSwingTime[iClient] = 0.0;
		if (flSince < 0.0 || flSince > WEAPONKEYS_MISS_CHECK_TIME + WEAPONKEYS_MISS_GRACE)
			return;
		
		if (Config_GetWeaponKeyFloat(iClient, iWeapon, "missexplode") > 0.0 && HasEntProp(iWeapon, Prop_Send, "m_iDetonated") && GetEntProp(iWeapon, Prop_Send, "m_iDetonated") == 0)
			WeaponKeys_MissExplode(iClient, iWeapon);
		
		return;
	}
	
	if (!(GetClientButtons(iClient) & IN_ATTACK) || flPrevAttack > flNow + WEAPONKEYS_MISS_READY || flNextAttack < flNow + WEAPONKEYS_MISS_SWING_MIN)
		return;
	
	if (!HasEntProp(iWeapon, Prop_Send, "m_iDetonated") || GetEntProp(iWeapon, Prop_Send, "m_iDetonated") != 0)
		return;
	
	if (Config_GetWeaponKeyFloat(iClient, iWeapon, "missexplode") > 0.0)
		g_flWeaponKeysSwingTime[iClient] = flNow;
}

static void WeaponKeys_MissExplode(int iClient, int iWeapon)
{
	SetEntProp(iWeapon, Prop_Send, "m_iDetonated", 1);
	if (HasEntProp(iWeapon, Prop_Send, "m_bBroken"))
		SetEntProp(iWeapon, Prop_Send, "m_bBroken", 1);
	
	float vecPos[3];
	GetClientEyePosition(iClient, vecPos);
	
	float flRadius = TF2Attrib_HookValueFloat(WEAPONKEYS_CABER_RADIUS, "mult_explosion_radius", iWeapon);
	int iDamageType = DMG_BLAST | WEAPONKEYS_DMG_USEDISTANCEMOD | WEAPONKEYS_DMG_MELEE;
	if (TF2_IsForceCrit(iClient) || TF2_IsPlayerInCondition(iClient, TFCond_Kritzkrieged))
		iDamageType |= DMG_CRIT;
	
	g_iWeaponKeysBlastClient = iClient;
	g_iWeaponKeysBlastWeapon = iWeapon;
	
	TFTeam nTeam = TF2_GetClientTeam(iClient);
	for (int iVictim = 1; iVictim <= MaxClients; iVictim++)
	{
		if (iVictim == iClient || !IsClientInGame(iVictim) || !IsPlayerAlive(iVictim) || TF2_GetClientTeam(iVictim) == nTeam)
			continue;
		
		if (RageMeteor_GetBoxDistance(iVictim, vecPos) > flRadius || !RageMeteor_IsInSight(vecPos, iVictim))
			continue;
		
		SDKHooks_TakeDamage(iVictim, iClient, iClient, WeaponKeys_GetBlastDamage(iVictim, vecPos, flRadius), iDamageType, iWeapon, NULL_VECTOR, vecPos, false);
	}
	
	if (IsClientInGame(iClient) && IsPlayerAlive(iClient))
		SDKHooks_TakeDamage(iClient, iClient, iClient, WeaponKeys_GetBlastDamage(iClient, vecPos, flRadius) * WEAPONKEYS_CABER_SELF_SCALE, iDamageType, iWeapon, NULL_VECTOR, vecPos, false);
	
	g_iWeaponKeysBlastClient = 0;
	g_iWeaponKeysBlastWeapon = 0;
	
	float vecNormal[3] = {0.0, 0.0, 1.0};
	TE_Start("TFExplosion");
	TE_WriteFloat("m_vecOrigin[0]", vecPos[0]);
	TE_WriteFloat("m_vecOrigin[1]", vecPos[1]);
	TE_WriteFloat("m_vecOrigin[2]", vecPos[2]);
	TE_WriteVector("m_vecNormal", vecNormal);
	TE_WriteNum("m_iWeaponID", WEAPONKEYS_EXPLOSION_WEAPONID);
	TE_WriteNum("entindex", iClient);
	TE_WriteNum("m_nDefID", -1);
	TE_WriteNum("m_nSound", WEAPONKEYS_EXPLOSION_SOUND);
	TE_WriteNum("m_iCustomParticleIndex", WEAPONKEYS_EXPLOSION_NO_PARTICLE);
	TE_SendToAll();
}

static float WeaponKeys_GetBlastDamage(int iVictim, const float vecPos[3], float flRadius)
{
	float vecCenter[3], vecOrigin[3];
	WeaponKeys_GetWorldSpaceCenter(iVictim, vecCenter);
	GetClientAbsOrigin(iVictim, vecOrigin);
	
	float flDistance = GetVectorDistance(vecPos, vecCenter);
	float flToOrigin = GetVectorDistance(vecPos, vecOrigin);
	if (flToOrigin < flDistance)
		flDistance = flToOrigin;
	
	if (flDistance > flRadius)
		flDistance = flRadius;
	
	float flEdge = WEAPONKEYS_CABER_DAMAGE / flRadius;
	if (flEdge > 1.0)
		flEdge = 1.0;
	
	return WEAPONKEYS_CABER_DAMAGE * (1.0 - (1.0 - flEdge) * flDistance / flRadius);
}

int WeaponKeys_GetDamageCustom(int iVictim, int iAttacker, int iWeapon, int iDamageCustom)
{
	bool bCodeBlast = (g_iWeaponKeysBlastClient != 0 && iAttacker == g_iWeaponKeysBlastClient && iWeapon == g_iWeaponKeysBlastWeapon);
	if (!bCodeBlast && iDamageCustom != TF_CUSTOM_STICKBOMB_EXPLOSION)
		return iDamageCustom;
	
	if (iVictim == iAttacker)
		return TF_CUSTOM_STICKBOMB_EXPLOSION;
	
	if (bCodeBlast)
		return TAGS_DAMAGECUSTOM_CABERMISS;
	
	if (iAttacker <= 0 || iAttacker > MaxClients || g_iWeaponKeysCaberHitTick[iAttacker] == GetGameTickCount())
		return iDamageCustom;
	
	if (Config_GetWeaponKeyFloat(iAttacker, iWeapon, "missexplode") <= 0.0)
		return iDamageCustom;
	
	return TAGS_DAMAGECUSTOM_CABERMISS;
}

static void WeaponKeys_PlayFireSound(int iClient, const char[] sGameSound)
{
	if (!PrecacheScriptSound(sGameSound))
		return;
	
	int iChannel, iLevel, iPitch;
	float flVolume;
	char sSample[PLATFORM_MAX_PATH];
	if (!GetGameSoundParams(sGameSound, iChannel, iLevel, flVolume, iPitch, sSample, sizeof(sSample), iClient))
		return;
	
	EmitSoundToAll(sSample, iClient, SNDCHAN_AUTO, iLevel, SND_NOFLAGS, flVolume, iPitch);
}

static void WeaponKeys_ScaleScattergunPush(int iClient, float flScale)
{
	if (GetEntityFlags(iClient) & FL_ONGROUND)
		return;
	
	float vecAngles[3], vecForward[3], vecVelocity[3];
	GetClientEyeAngles(iClient, vecAngles);
	GetAngleVectors(vecAngles, vecForward, NULL_VECTOR, NULL_VECTOR);
	GetEntPropVector(iClient, Prop_Data, "m_vecVelocity", vecVelocity);
	
	float flPushed = -WEAPONKEYS_SCATTERGUN_PUSH + WEAPONKEYS_SCATTERGUN_PUSH_UP * vecForward[2];
	if (FloatAbs(GetVectorDotProduct(vecVelocity, vecForward) - flPushed) > WEAPONKEYS_SCATTERGUN_PUSH_TOLERANCE)
		return;
	
	float flExtra = flScale - 1.0;
	for (int i = 0; i < 3; i++)
		vecVelocity[i] -= vecForward[i] * WEAPONKEYS_SCATTERGUN_PUSH * flExtra;
	
	vecVelocity[2] += WEAPONKEYS_SCATTERGUN_PUSH_UP * flExtra;
	TeleportEntity(iClient, NULL_VECTOR, NULL_VECTOR, vecVelocity);
}

void WeaponKeys_OnPlayerRunCmd(int iClient, int &iButtons)
{
	int iWeapon = IsPlayerAlive(iClient) ? GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon") : -1;
	int iRef = (iWeapon > MaxClients) ? EntIndexToEntRef(iWeapon) : INVALID_ENT_REFERENCE;

	g_iWeaponKeysChargeKeyCmds[iClient]--;
	if (iRef != g_iWeaponKeysChargeWeapon[iClient] || g_iWeaponKeysChargeKeyCmds[iClient] <= 0)
	{
		float flTime = 0.0;
		if (iWeapon > MaxClients && HasEntProp(iWeapon, Prop_Send, "m_iReloadMode"))
			flTime = Config_GetWeaponKeyFloat(iClient, iWeapon, "chargeshot");

		if (iRef != g_iWeaponKeysChargeWeapon[iClient] || (flTime > 0.0) != (g_flWeaponKeysChargeTime[iClient] > 0.0))
			WeaponKeys_ChargeReset(iClient, iRef);

		g_flWeaponKeysChargeTime[iClient] = flTime;
		g_iWeaponKeysChargeKeyCmds[iClient] = WEAPONKEYS_CHARGE_KEY_CMDS;
	}

	if (g_flWeaponKeysChargeTime[iClient] <= 0.0)
		return;

	float flPlayerTime = float(GetEntProp(iClient, Prop_Send, "m_nTickBase")) * GetTickInterval();
	float flNext = GetEntPropFloat(iWeapon, Prop_Send, "m_flNextPrimaryAttack");

	if (!g_bWeaponKeysChargeBlocked[iClient] || flNext != g_flWeaponKeysChargeWritten[iClient])
	{
		g_flWeaponKeysChargeReady[iClient] = flNext;
		g_bWeaponKeysChargeBlocked[iClient] = false;
	}

	if (GetEntProp(iWeapon, Prop_Send, "m_iClip1") <= 0 || GetEntProp(iWeapon, Prop_Send, "m_iReloadMode") != 0)
	{
		WeaponKeys_ChargeUnblock(iClient, iWeapon);
		g_iWeaponKeysChargeStartTick[iClient] = 0;
		g_bWeaponKeysChargeTold[iClient] = false;
		g_iWeaponKeysChargeFireCmds[iClient] = 0;
		g_bWeaponKeysChargeFull[iClient] = false;
		return;
	}

	if (g_iWeaponKeysChargeFireCmds[iClient] > 0)
	{
		WeaponKeys_ChargeUnblock(iClient, iWeapon);
		iButtons |= IN_ATTACK;
		return;
	}

	bool bHeld = (iButtons & IN_ATTACK) != 0;

	if (g_iWeaponKeysChargeStartTick[iClient] != 0)
	{
		bool bFull = (float(GetGameTickCount() - g_iWeaponKeysChargeStartTick[iClient]) * GetTickInterval() >= g_flWeaponKeysChargeTime[iClient]);
		if (bHeld)
		{
			iButtons &= ~IN_ATTACK;
			WeaponKeys_ChargeBlock(iClient, iWeapon, flPlayerTime);

			if (bFull && !g_bWeaponKeysChargeTold[iClient])
			{
				g_bWeaponKeysChargeTold[iClient] = true;
				EmitGameSoundToClient(iClient, WEAPONKEYS_CHARGE_READY_SOUND);
			}

			return;
		}

		g_iWeaponKeysChargeStartTick[iClient] = 0;
		g_bWeaponKeysChargeTold[iClient] = false;
		g_bWeaponKeysChargeFull[iClient] = bFull;
		g_iWeaponKeysChargeFireCmds[iClient] = WEAPONKEYS_CHARGE_FIRE_CMDS;
		WeaponKeys_ChargeUnblock(iClient, iWeapon);
		iButtons |= IN_ATTACK;
		return;
	}

	if (!bHeld)
	{
		WeaponKeys_ChargeBlock(iClient, iWeapon, flPlayerTime);
		return;
	}

	if (!g_bWeaponKeysChargeBlocked[iClient] || g_iWeaponKeysChargeBlockedCmds[iClient] <= WeaponKeys_ChargeGraceCmds(iClient))
	{
		WeaponKeys_ChargeUnblock(iClient, iWeapon);
		return;
	}

	g_iWeaponKeysChargeStartTick[iClient] = GetGameTickCount();
	iButtons &= ~IN_ATTACK;
	WeaponKeys_ChargeBlock(iClient, iWeapon, flPlayerTime);
}

static void WeaponKeys_ChargeBlock(int iClient, int iWeapon, float flPlayerTime)
{
	if (!g_bWeaponKeysChargeBlocked[iClient])
	{
		g_bWeaponKeysChargeBlocked[iClient] = true;
		g_iWeaponKeysChargeBlockedCmds[iClient] = 0;
	}
	else
	{
		g_iWeaponKeysChargeBlockedCmds[iClient]++;
		if (g_flWeaponKeysChargeWritten[iClient] >= flPlayerTime + WEAPONKEYS_CHARGE_HOLD_MIN)
			return;
	}

	g_flWeaponKeysChargeWritten[iClient] = flPlayerTime + WEAPONKEYS_CHARGE_HOLD;
	SetEntPropFloat(iWeapon, Prop_Send, "m_flNextPrimaryAttack", g_flWeaponKeysChargeWritten[iClient]);
}

static void WeaponKeys_ChargeUnblock(int iClient, int iWeapon)
{
	if (g_bWeaponKeysChargeBlocked[iClient] && GetEntPropFloat(iWeapon, Prop_Send, "m_flNextPrimaryAttack") == g_flWeaponKeysChargeWritten[iClient])
		SetEntPropFloat(iWeapon, Prop_Send, "m_flNextPrimaryAttack", g_flWeaponKeysChargeReady[iClient]);

	g_bWeaponKeysChargeBlocked[iClient] = false;
}

static void WeaponKeys_ChargeReset(int iClient, int iRef)
{
	int iOld = EntRefToEntIndex(g_iWeaponKeysChargeWeapon[iClient]);
	if (iOld > MaxClients)
		WeaponKeys_ChargeUnblock(iClient, iOld);

	g_iWeaponKeysChargeWeapon[iClient] = iRef;
	g_flWeaponKeysChargeTime[iClient] = 0.0;
	g_bWeaponKeysChargeBlocked[iClient] = false;
	g_iWeaponKeysChargeBlockedCmds[iClient] = 0;
	g_iWeaponKeysChargeStartTick[iClient] = 0;
	g_bWeaponKeysChargeTold[iClient] = false;
	g_iWeaponKeysChargeFireCmds[iClient] = 0;
	g_bWeaponKeysChargeFull[iClient] = false;
}

static int WeaponKeys_ChargeGraceCmds(int iClient)
{
	float flLatency = IsFakeClient(iClient) ? 0.0 : GetClientAvgLatency(iClient, NetFlow_Both);
	if (flLatency > WEAPONKEYS_CHARGE_GRACE_MAX)
		flLatency = WEAPONKEYS_CHARGE_GRACE_MAX;

	return RoundToCeil(flLatency / GetTickInterval()) + WEAPONKEYS_CHARGE_GRACE_CMDS;
}

static void WeaponKeys_ChargeShotPost(int iClient, int iWeapon, bool bFired)
{
	if (!bFired)
	{
		g_iWeaponKeysChargeFireCmds[iClient]--;
		if (g_iWeaponKeysChargeFireCmds[iClient] <= 0)
			g_bWeaponKeysChargeFull[iClient] = false;

		return;
	}

	g_iWeaponKeysChargeFireCmds[iClient] = 0;
	g_bWeaponKeysChargeFull[iClient] = false;

	char sSound[PLATFORM_MAX_PATH];
	if (Config_GetWeaponKey(iClient, iWeapon, "chargeshotsound", sSound, sizeof(sSound)) && sSound[0] != '\0' && PrecacheScriptSound(sSound))
		EmitGameSoundToClient(iClient, sSound);
}

int WeaponKeys_GetChargeShotPercent(int iClient)
{
	if (g_iWeaponKeysChargeStartTick[iClient] == 0 || g_flWeaponKeysChargeTime[iClient] <= 0.0)
		return -1;

	int iPercent = RoundToFloor(float(GetGameTickCount() - g_iWeaponKeysChargeStartTick[iClient]) * GetTickInterval() / g_flWeaponKeysChargeTime[iClient] * 100.0);
	if (iPercent < 0)
		return 0;

	return (iPercent > 100) ? 100 : iPercent;
}

public void WeaponKeys_HealBoltSpawnPost(int iEntity)
{
	int iOwner = GetEntPropEnt(iEntity, Prop_Send, "m_hOwnerEntity");
	WeaponKeys_HealBoltDirect(iEntity, iOwner);
	
	if (iOwner <= 0 || iOwner > MaxClients || !g_bWeaponKeysChargeFull[iOwner] || g_iWeaponKeysChargeFireCmds[iOwner] <= 0)
		return;

	int iWeapon = EntRefToEntIndex(g_iWeaponKeysChargeWeapon[iOwner]);
	if (iWeapon <= MaxClients)
		return;

	g_bWeaponKeysChargeFull[iOwner] = false;

	WeaponKeysHealBolt bolt;
	bolt.iRef = EntIndexToEntRef(iEntity);
	bolt.iOwner = GetClientUserId(iOwner);
	bolt.iTeam = GetClientTeam(iOwner);
	bolt.flHeal = Config_GetWeaponKeyFloat(iOwner, iWeapon, "chargeshotheal");
	bolt.flRadius = Config_GetWeaponKeyFloat(iOwner, iWeapon, "chargeshotradius");
	GetEntPropVector(iEntity, Prop_Data, "m_vecAbsOrigin", bolt.vecPos);
	g_aWeaponKeysHealBolts.PushArray(bolt);
}

static void WeaponKeys_HealBoltDirect(int iEntity, int iOwner)
{
	if (iOwner <= 0 || iOwner > MaxClients || iEntity <= MaxClients || iEntity >= sizeof(g_flWeaponKeysBoltHeal))
		return;
	
	int iWeapon = GetEntPropEnt(iOwner, Prop_Send, "m_hActiveWeapon");
	if (iWeapon <= MaxClients)
		return;
	
	float flScale = Config_GetWeaponKeyFloat(iOwner, iWeapon, "directheal");
	if (flScale <= 0.0 || flScale == 1.0)
		return;
	
	g_flWeaponKeysBoltHeal[iEntity] = flScale;
	g_iWeaponKeysBoltTeam[iEntity] = GetClientTeam(iOwner);
	SDKHook(iEntity, SDKHook_Touch, WeaponKeys_HealBoltTouch);
	SDKHook(iEntity, SDKHook_TouchPost, WeaponKeys_HealBoltTouchPost);
}

public Action WeaponKeys_HealBoltTouch(int iEntity, int iOther)
{
	if (iOther <= 0 || iOther > MaxClients || iEntity <= MaxClients || iEntity >= sizeof(g_flWeaponKeysBoltHeal) || g_flWeaponKeysBoltHeal[iEntity] <= 0.0)
		return Plugin_Continue;
	
	int iTeam = g_iWeaponKeysBoltTeam[iEntity];
	if (GetEntProp(iEntity, Prop_Send, "m_iTeamNum") != iTeam || !IsClientInGame(iOther) || GetClientTeam(iOther) != iTeam)
		return Plugin_Continue;
	
	WeaponKeys_HealBoltRestore();
	
	float flOld = 1.0;
	Address pAttrib = TF2Attrib_GetByDefIndex(iOther, WEAPONKEYS_ATTRIB_HEALING_FROM_MEDICS);
	g_bWeaponKeysBoltPatientHad = (pAttrib != Address_Null);
	if (g_bWeaponKeysBoltPatientHad)
		flOld = TF2Attrib_GetValue(pAttrib);
	
	g_iWeaponKeysBoltPatient = GetClientUserId(iOther);
	g_flWeaponKeysBoltPatientOld = flOld;
	TF2Attrib_SetByDefIndex(iOther, WEAPONKEYS_ATTRIB_HEALING_FROM_MEDICS, flOld * g_flWeaponKeysBoltHeal[iEntity]);
	TF2Attrib_ClearCache(iOther);
	return Plugin_Continue;
}

public void WeaponKeys_HealBoltTouchPost(int iEntity, int iOther)
{
	WeaponKeys_HealBoltRestore();
}

static void WeaponKeys_HealBoltRestore()
{
	if (g_iWeaponKeysBoltPatient == 0)
		return;
	
	int iClient = GetClientOfUserId(g_iWeaponKeysBoltPatient);
	g_iWeaponKeysBoltPatient = 0;
	if (iClient <= 0 || !IsClientInGame(iClient))
		return;
	
	if (g_bWeaponKeysBoltPatientHad)
		TF2Attrib_SetByDefIndex(iClient, WEAPONKEYS_ATTRIB_HEALING_FROM_MEDICS, g_flWeaponKeysBoltPatientOld);
	else
		TF2Attrib_RemoveByDefIndex(iClient, WEAPONKEYS_ATTRIB_HEALING_FROM_MEDICS);
	
	TF2Attrib_ClearCache(iClient);
}

static void WeaponKeys_HealBoltThink()
{
	WeaponKeysHealBolt bolt;
	for (int i = g_aWeaponKeysHealBolts.Length - 1; i >= 0; i--)
	{
		g_aWeaponKeysHealBolts.GetArray(i, bolt);

		int iEntity = EntRefToEntIndex(bolt.iRef);
		if (iEntity > MaxClients)
		{
			if (GetEntProp(iEntity, Prop_Send, "m_iTeamNum") != bolt.iTeam)
			{
				g_aWeaponKeysHealBolts.Erase(i);
				continue;
			}

			GetEntPropVector(iEntity, Prop_Data, "m_vecAbsOrigin", bolt.vecPos);
			if (GetEntityMoveType(iEntity) != MOVETYPE_NONE)
			{
				g_aWeaponKeysHealBolts.SetArray(i, bolt);
				continue;
			}
		}

		g_aWeaponKeysHealBolts.Erase(i);
		WeaponKeys_HealExplosion(bolt);
	}
}

static void WeaponKeys_HealExplosion(WeaponKeysHealBolt bolt)
{
	if (bolt.flRadius <= 0.0)
		return;

	WeaponKeys_AddHealRing(bolt.vecPos, bolt.flRadius);

	int iHeal = RoundToNearest(bolt.flHeal);
	if (iHeal <= 0)
		return;

	for (int iClient = 1; iClient <= MaxClients; iClient++)
	{
		if (!IsClientInGame(iClient) || !IsPlayerAlive(iClient) || GetClientTeam(iClient) != bolt.iTeam)
			continue;

		if (RageMeteor_GetBoxDistance(iClient, bolt.vecPos) > bolt.flRadius)
			continue;

		Client_AddHealth(iClient, iHeal, RoundToFloor(float(SDK_GetMaxHealth(iClient)) * WEAPONKEYS_HEAL_OVERHEAL));
	}
}

static void WeaponKeys_AddHealRing(const float vecPos[3], float flRadius)
{
	float flNow = GetGameTime();
	int iSlot = 0;
	for (int i = 0; i < WEAPONKEYS_HEAL_MAX_RINGS; i++)
	{
		if (g_flWeaponKeysRingStart[i] <= 0.0 || flNow < g_flWeaponKeysRingStart[i] || flNow - g_flWeaponKeysRingStart[i] >= WEAPONKEYS_HEAL_RING_TIME)
		{
			iSlot = i;
			break;
		}
	}

	g_vecWeaponKeysRingPos[iSlot] = vecPos;
	g_vecWeaponKeysRingPos[iSlot][2] += WEAPONKEYS_HEAL_RING_HEIGHT;
	g_flWeaponKeysRingRadius[iSlot] = flRadius;
	g_flWeaponKeysRingStart[iSlot] = flNow;
	g_flWeaponKeysRingNextDraw[iSlot] = 0.0;
	WeaponKeys_HealRingThink();
}

static void WeaponKeys_HealRingThink()
{
	float flNow = GetGameTime();
	for (int i = 0; i < WEAPONKEYS_HEAL_MAX_RINGS; i++)
	{
		if (g_flWeaponKeysRingStart[i] <= 0.0)
			continue;

		float flAge = flNow - g_flWeaponKeysRingStart[i];
		if (flAge < 0.0 || flAge >= WEAPONKEYS_HEAL_RING_TIME)
		{
			g_flWeaponKeysRingStart[i] = 0.0;
			continue;
		}

		if (flNow < g_flWeaponKeysRingNextDraw[i])
			continue;

		g_flWeaponKeysRingNextDraw[i] = flNow + WEAPONKEYS_HEAL_RING_REDRAW;

		int iColor[4];
		iColor[1] = RoundToNearest(255.0 * (1.0 - flAge / WEAPONKEYS_HEAL_RING_TIME));
		iColor[3] = iColor[1];

		TE_SetupBeamRingPoint(g_vecWeaponKeysRingPos[i], g_flWeaponKeysRingRadius[i] * 2.0, g_flWeaponKeysRingRadius[i] * 2.0 + 1.0, g_iSpritesLaserbeam, g_iSpritesGlow, 0, 10, WEAPONKEYS_HEAL_RING_REDRAW + 0.1, WEAPONKEYS_HEAL_RING_WIDTH, 0.0, iColor, 10, 0);
		TE_SendToAll();
	}
}
