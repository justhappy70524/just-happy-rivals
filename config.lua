local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

Ctx.Weapons = {
	Primary = {
		"Assault Rifle", "Burst Rifle", "Sniper", "Shotgun", "Bow", "Crossbow",
		"Paintball Gun", "Energy Rifle", "Flamethrower", "Grenade Launcher",
		"RPG", "Minigun", "Gunblade", "Distortion", "None"
	},
	Secondary = {
		"Handgun", "Revolver", "Uzi", "Shorty", "Slingshot", "Flare Gun",
		"Spray", "Exogun", "Energy Pistols", "Daggers", "None"
	},
	Melee = {
		"Fists", "Knife", "Battle Axe", "Scythe", "Katana", "Chainsaw",
		"Riot Shield", "Trowel", "None"
	},
	Utility = {
		"Grenade", "Smoke Grenade", "Flashbang", "Molotov", "Medkit",
		"Subspace Tripmine", "Freeze Ray", "Jump Pad", "War Horn", "Satchel", "None"
	}
}

Ctx.ESPColorOptions = { "Red", "Green", "Blue", "Yellow", "Cyan", "Purple", "White", "Black" }

Ctx.Lang = {
	KO = {
		Combat = "Combat", Movement = "Movement", Teleport = "Teleport", Visuals = "Visuals", Config = "Config",
		FireButton = "연속 사격 마우스 버튼 (좌/우)",
		TargetPriority = "타겟 우선순위 (Closest / LowestHP)",
		BackstabAssist = "칼찌(백스탭) 등 뒤 밀착 + 시점 동기화",
		HitboxExpand = "로컬 타겟 히트박스 크기 배율 (1.0 = 기본)",
		TargetPart = "히트앤런 타겟 부위 설정", Whitelist = "화이트리스트 유저 ",
		AutoPick = "무기 자동 선택 활성화", Slot1 = "  └ 슬롯 1 (주무기)", Slot2 = "  └ 슬롯 2 (보조무기)", Slot3 = "  └ 슬롯 3 (근접무기)", Slot4 = "  └ 슬롯 4 (유틸리티)",
		Noclip = "노클립 (벽 통과)", AutoJoin = "오토 매칭 (자동 게임 시작)", MatchMode = "  └ 매칭 모드 셀렉터",
		TargetName = "대상 유저 닉네임", ImmediateTP = "대상에게 즉시 순간이동 (TP)",
		LoopTP = "대상에게 무한 루프 TP 고정",
		FacingMode = "TP 시 캐릭터 방향 모드 (None/LookAt/MatchDir)",
		Orbit = "머리 위 초고속 회전 TP (Orbit)", OrbitRad = "회전 가변 반경 (Orbit Radius)",
		OrbitH = "회전 가변 높이 (Orbit Height)", OrbitSp = "회전 가변 속도 (Orbit Speed)", AutoEnemy = "적 자동 인식 순간이동",
		OffsetX = "TP 오프셋 X (좌우)", OffsetY = "TP 오프셋 Y (상하)", OffsetZ = "TP 오프셋 Z (거리)", HemiTP = "[통합] 히트앤런 + 초고속 회전 (Orbit)",
		HemiDelay = "└ TP 후 총 쏠 때까지 대기 시간 (초)", AutoShoot = "└ 0번 밀착 시 자동 연사",
		AttackTime = "└ [통합] 공격 지속 시간 (초, 0 가능)", VoidTime = "└ [통합] 공허 대기 시간 (초, 0 가능)", VoidSpeed = "└ [공허] 회전 속도 (슬라이드 0~10000 / 직접입력 무제한)",
		HemiTarget = "└ 히트앤런 타깃 특정 유저 지정", HemiOffset = "└ 타깃 기준 공격 거리 오프셋",
		AutoRespawn = "오토 리스폰 (사망시 스페이스바 연타 부활)", AutoWeaponSwitch = "지정 슬롯 키 반복 연사", WeaponSwitchSlot = "  └ 연사할 무기 슬롯 지정",
		PoseEnabled = "안티에임 / 포즈 모드 활성화", PoseMode = "  └ 모드 선택 (뒤집기/눕기/Y회전)", PoseSpeed = "  └ 회전 속도",
		HemiRad = "└ 반구 거리/반지름 (슬라이드 0~10000 / 직접입력 무제한)", HemiCenter = "└ 반구 높이 (슬라이드 0~10000 / 직접입력 무제한)", MultiTP = "멀티 타겟 순환 TP", MultiTPSpeed = "└ 순환 속도 (초당 횟수)",
		ESP = "ESP 마스터 활성화",
		ESPTeam = "  └ 팀(아군) ESP 표시", ESPTeamColor = "  └ 팀(아군) ESP 색상",
		ESPEnemy = "  └ 적 ESP 표시", ESPEnemyColor = "  └ 적 ESP 색상",
		ESPLobby = "  └ 로비(비교전) ESP 표시", ESPLobbyColor = "  └ 로비(비교전) ESP 색상",
		ESPShowHP = "적 상세 정보: 체력 표시", ESPShowDist = "적 상세 정보: 거리 표시",
		Crosshair = "화면 중앙 회전 조준점", CrosshairSp = "조준점 자전 속도",
		PresetNameInput = "새 프리셋 이름",
		CreatePreset = "만들기",
		LoadPreset = "불러오기",
		SavePreset = "저장",
		DeletePreset = "삭제",
		GlobalAutoLoadPreset = "전체 자동 불러오기 사용 (실행 시 지정 프리셋 자동 로드)",
		GlobalAutoLoadTarget = "전체 자동 불러오기 대상 프리셋",
		ProfileVis = "상단 프로필 바 활성화", ProfileX = "상단바 X 위치 조절", ProfileY = "상단바 Y 위치 조절",
		ThemeColor = "전체 테마 색상 변경", AutoLoad = "서버 이동시 오토 로드", Unload = "스크립트 완전 종료 (Unload)", LangOpt = "언어 / Language"
	},
	EN = {
		Combat = "Combat", Movement = "Movement", Teleport = "Teleport", Visuals = "Visuals", Config = "Config",
		FireButton = "Rapid Fire Mouse Button (Left/Right)",
		TargetPriority = "Target Priority (Closest / LowestHP)",
		BackstabAssist = "Backstab Back-Snap + Camera Sync",
		HitboxExpand = "Local Target Hitbox Scale (1.0 = Default)",
		TargetPart = "Hit & Run Target Part", Whitelist = "Whitelist User ",
		AutoPick = "Auto Pick Weapons Enabled", Slot1 = "  └ Slot 1 (Primary)", Slot2 = "  └ Slot 2 (Secondary)", Slot3 = "  └ Slot 3 (Melee)", Slot4 = "  └ Slot 4 (Utility)",
		Noclip = "Noclip (Pass Through Walls)", AutoJoin = "Auto Matchmaking (Auto Join)", MatchMode = "  └ Matchmaking Mode Selector",
		TargetName = "Target Player Name", ImmediateTP = "Instant TP to Target",
		LoopTP = "Infinite Loop TP to Target",
		FacingMode = "TP Character Facing Mode (None/LookAt/MatchDir)",
		Orbit = "Head Orbit TP (Orbit)", OrbitRad = "Orbit Radius",
		OrbitH = "Orbit Height", OrbitSp = "Orbit Speed", AutoEnemy = "Auto Enemy Detect TP",
		OffsetX = "TP Offset X (Left/Right)", OffsetY = "TP Offset Y (Up/Down)", OffsetZ = "TP Offset Z (Distance)", HemiTP = "[Integrated] Hit & Run + Orbit",
		HemiDelay = "└ Shoot Delay After TP (sec)", AutoShoot = "└ Auto Fire on Teleport",
		AttackTime = "└ [Integrated] Attack Duration (sec, 0 allowed)", VoidTime = "└ [Integrated] Void Duration (sec, 0 allowed)", VoidSpeed = "└ [Void] Speed (Slide 0~10000 / Input Unlimited)",
		HemiTarget = "└ Specific Target User Select", HemiOffset = "└ Attack Offset Distance",
		AutoRespawn = "Auto Respawn (Spam Spacebar on Death)", AutoWeaponSwitch = "Specific Slot Key Spam", WeaponSwitchSlot = "  └ Target Slot for Spam",
		PoseEnabled = "Anti-Aim / Pose Mode Enabled", PoseMode = "  └ Mode Select (Flip/LieUp/SpinY)", PoseSpeed = "  └ Rotation Speed",
		HemiRad = "└ Hemi Distance/Radius (Slide 0~10000 / Input Unlimited)", HemiCenter = "└ Hemi Height (Slide 0~10000 / Input Unlimited)", MultiTP = "Multi-Target Cycle TP", MultiTPSpeed = "└ Cycle Speed (per sec)",
		ESP = "ESP Master Enabled",
		ESPTeam = "  └ Team (Ally) ESP", ESPTeamColor = "  └ Team (Ally) ESP Color",
		ESPEnemy = "  └ Enemy ESP", ESPEnemyColor = "  └ Enemy ESP Color",
		ESPLobby = "  └ Lobby (Non-Match) ESP", ESPLobbyColor = "  └ Lobby (Non-Match) ESP Color",
		ESPShowHP = "Enemy Info: Show HP", ESPShowDist = "Enemy Info: Show Distance",
		Crosshair = "Center Rotating Crosshair", CrosshairSp = "Crosshair Spin Speed",
		PresetNameInput = "New Preset Name",
		CreatePreset = "Create",
		LoadPreset = "Load",
		SavePreset = "Save",
		DeletePreset = "Delete",
		GlobalAutoLoadPreset = "Global Auto-Load (Auto-load target preset on start)",
		GlobalAutoLoadTarget = "Global Auto-Load Target Preset",
		ProfileVis = "Enable Top Profile Bar", ProfileX = "Profile Bar X Adjust", ProfileY = "Profile Bar Y Adjust",
		ThemeColor = "Change Overall Theme Color", AutoLoad = "Auto Load on Teleport", Unload = "Complete Script Unload", LangOpt = "Language / 언어"
	}
}

Ctx.DefaultSet = {
	Combat = {
		FireMouseButton = "Left",
		TargetPriority = "Closest",
		BackstabAssist = true,
		HitboxScale = 1.0,
		TargetPart = "Head", AutoPickWeapons = false,
		WeaponSlot1 = "Assault Rifle", WeaponSlot2 = "Handgun", WeaponSlot3 = "Fists", WeaponSlot4 = "Grenade",
		Whitelist = { "", "", "", "", "", "", "", "", "", "" }
	},
	Matchmaking = { AutoJoin = false, Mode = "1v1" },
	Movement = {
		NoclipEnabled = false, AutoRespawn = false,
		AutoWeaponSwitch = false, WeaponSlotIndex = "1",
		PoseEnabled = false, PoseMode = "Flip", PoseSpeed = 1
	},
	Teleport = {
		TargetPlayerName = "", LoopTPTo = false, FacingMode = "None", AutoEnemyTP = false, OrbitTP = false,
		XOffset = 0, YOffset = 0, ZOffset = 3, OrbitRadius = 7, OrbitHeight = 10, OrbitSpeed = 25,
		HemiTPEnabled = false, HemiRadius = 5000, HemiCenterY = 400, HemiShootDelay = 0.5,
		HemiAutoShoot = true, HemiAttackTime = 3, HemiVoidTime = 2, VoidSpinSpeed = 7,
		HemiTargetName = "", HemiOffsetDist = 0.5, MultiTPEnabled = false, MultiTPSpeed = 5
	},
	Visuals = {
		ESPEnabled = false,
		ESPTeamEnabled = true, ESPTeamColor = "Blue",
		ESPEnemyEnabled = true, ESPEnemyColor = "Red",
		ESPLobbyEnabled = true, ESPLobbyColor = "Black",
		ESPShowHP = false, ESPShowDist = false,
		CrosshairEnabled = false, CrosshairSpeed = 4,
		ProfileVisible = true, ProfileX = 15, ProfileY = 45, ThemeColor = "Green",
		AutoScriptLoad = true, Language = "KO",
		GlobalAutoLoadPreset = false,
		GlobalAutoLoadTarget = ""
	},
	Unloaded = false
}
