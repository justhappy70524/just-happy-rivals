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

Ctx.Lang = {
	KO = {
		Combat = "Combat", Movement = "Movement", Teleport = "Teleport", Visuals = "Visuals", Config = "Config",
		TeamCheck = "팀체크 (적 유저만 조준 필터링)", TargetPart = "히트앤런 타겟 부위 설정", Whitelist = "화이트리스트 유저 ",
		AutoPick = "무기 자동 선택 활성화", Slot1 = "  └ 슬롯 1 (주무기)", Slot2 = "  └ 슬롯 2 (보조무기)", Slot3 = "  └ 슬롯 3 (근접무기)", Slot4 = "  └ 슬롯 4 (유틸리티)",
		Noclip = "노클립 (벽 통과)", AntiVoid = "낙사 방지 (FallenPartsDestroy 우회)", AutoJoin = "오토 매칭 (자동 게임 시작)", MatchMode = "  └ 매칭 모드 셀렉터",
		TargetName = "대상 유저 닉네임", ImmediateTP = "대상에게 즉시 순간이동 (TP)",
		LoopTP = "대상에게 무한 루프 TP 고정", Orbit = "머리 위 초고속 회전 TP (Orbit)", OrbitRad = "회전 가변 반경 (Orbit Radius)",
		OrbitH = "회전 가변 높이 (Orbit Height)", OrbitSp = "회전 가변 속도 (Orbit Speed)", AutoEnemy = "적 자동 인식 순간이동",
		OffsetX = "TP 오프셋 X (좌우)", OffsetY = "TP 오프셋 Y (상하)", OffsetZ = "TP 오프셋 Z (거리)", HemiTP = "[통합] 히트앤런 + 초고속 회전 (Orbit)",
		HemiDelay = "└ TP 후 총 쏠 때까지 대기 시간 (초)", AutoShoot = "└ 0번 밀착 시 자동 연사",
		AttackTime = "└ [통합] 공격 지속 시간 (초)", VoidTime = "└ [통합] 공허 대기 시간 (초)", VoidSpeed = "└ [공허] 회전 횟수 (직접 입력)",
		HemiTarget = "└ 히트앤런 타깃 특정 유저 지정", HemiOffset = "└ 타깃 기준 공격 거리 오프셋",
		AutoRespawn = "오토 리스폰 (사망시 스페이스바 연타 부활)", AutoWeaponSwitch = "지정 슬롯 키 반복 연사", WeaponSwitchSlot = "  └ 연사할 무기 슬롯 지정",
		BodySpin = "캐릭터 몸체 자동 회전", BodySpinSpeed = "  └ 몸체 회전 속도", BodySpinDir = "  └ 회전 방향 선택",
		PoseEnabled = "포즈/회전 모드 활성화", PoseMode = "  └ 모드 선택 (뒤집기/눕기/Y회전)", PoseSpeed = "  └ Y축 회전 속도",
		HemiRad = "└ 반구 작동 반지름 (Radius)", HemiCenter = "└ 반구 중심축 기준 높이 보정", MultiTP = "멀티 타겟 순환 TP", MultiTPSpeed = "└ 순환 속도 (초당 횟수)", ESP = "벽 너머 적 투시 레이더 (ESP)", ESPInfo = "적 상세 정보 표시 (체력/거리/무기)",
		Crosshair = "화면 중앙 회전 조준점", CrosshairSp = "조준점 자전 속도", SaveSet = "현재 세팅 저장", LoadSet = "저장 파일 로드",
		ProfileVis = "상단 프로필 바 활성화", ProfileX = "상단바 X 위치 조절", ProfileY = "상단바 Y 위치 조절",
		ThemeColor = "전체 테마 색상 변경", AutoLoad = "서버 이동시 오토 로드", Unload = "스크립트 완전 종료 (Unload)", LangOpt = "언어 / Language"
	},
	EN = {
		Combat = "Combat", Movement = "Movement", Teleport = "Teleport", Visuals = "Visuals", Config = "Config",
		TeamCheck = "Team Check (Target Enemy Only)", TargetPart = "Hit & Run Target Part", Whitelist = "Whitelist User ",
		AutoPick = "Auto Pick Weapons Enabled", Slot1 = "  └ Slot 1 (Primary)", Slot2 = "  └ Slot 2 (Secondary)", Slot3 = "  └ Slot 3 (Melee)", Slot4 = "  └ Slot 4 (Utility)",
		Noclip = "Noclip (Pass Through Walls)", AntiVoid = "Anti Void (Bypass FallenParts)", AutoJoin = "Auto Matchmaking (Auto Join)", MatchMode = "  └ Matchmaking Mode Selector",
		TargetName = "Target Player Name", ImmediateTP = "Instant TP to Target",
		LoopTP = "Infinite Loop TP to Target", Orbit = "Head Orbit TP (Orbit)", OrbitRad = "Orbit Radius",
		OrbitH = "Orbit Height", OrbitSp = "Orbit Speed", AutoEnemy = "Auto Enemy Detect TP",
		OffsetX = "TP Offset X (Left/Right)", OffsetY = "TP Offset Y (Up/Down)", OffsetZ = "TP Offset Z (Distance)", HemiTP = "[Integrated] Hit & Run + Orbit",
		HemiDelay = "└ Shoot Delay After TP (sec)", AutoShoot = "└ Auto Fire on Teleport",
		AttackTime = "└ [Integrated] Attack Duration (sec)", VoidTime = "└ [Integrated] Void Duration (sec)", VoidSpeed = "└ [Void] Rotations (Direct Input)",
		HemiTarget = "└ Specific Target User Select", HemiOffset = "└ Attack Offset Distance",
		AutoRespawn = "Auto Respawn (Spam Spacebar on Death)", AutoWeaponSwitch = "Specific Slot Key Spam", WeaponSwitchSlot = "  └ Target Slot for Spam",
		BodySpin = "Character Body Auto Spin", BodySpinSpeed = "  └ Body Spin Speed", BodySpinDir = "  └ Spin Direction",
		PoseEnabled = "Pose / Spin Mode Enabled", PoseMode = "  └ Mode Select (Flip/LieUp/SpinY)", PoseSpeed = "  └ Y-Axis Spin Speed",
		HemiRad = "└ Hemi Radius", HemiCenter = "└ Hemi Height Offset", MultiTP = "Multi-Target Cycle TP", MultiTPSpeed = "└ Cycle Speed (per sec)", ESP = "Wall ESP (Radar)", ESPInfo = "Show Enemy Details (HP/Dist/Weapon)",
		Crosshair = "Center Rotating Crosshair", CrosshairSp = "Crosshair Spin Speed", SaveSet = "Save Current Settings", LoadSet = "Load Saved Settings",
		ProfileVis = "Enable Top Profile Bar", ProfileX = "Profile Bar X Adjust", ProfileY = "Profile Bar Y Adjust",
		ThemeColor = "Change Overall Theme Color", AutoLoad = "Auto Load on Teleport", Unload = "Complete Script Unload", LangOpt = "Language / 언어"
	}
}

Ctx.DefaultSet = {
	Combat = {
		TeamCheck = true, TargetPart = "Head", AutoPickWeapons = false,
		WeaponSlot1 = "Assault Rifle", WeaponSlot2 = "Handgun", WeaponSlot3 = "Fists", WeaponSlot4 = "Grenade",
		Whitelist = { "", "", "", "", "", "", "", "", "", "" }
	},
	Matchmaking = { AutoJoin = false, Mode = "1v1" },
	Movement = {
		NoclipEnabled = false, AntiVoid = true, AutoRespawn = false,
		AutoWeaponSwitch = false, WeaponSlotIndex = "1",
		BodySpin = false, BodySpinSpeed = 10, BodySpinDir = "Right",
		PoseEnabled = false, PoseMode = "Flip", PoseSpeed = 1
	},
	Teleport = {
		TargetPlayerName = "", LoopTPTo = false, AutoEnemyTP = false, OrbitTP = false,
		XOffset = 0, YOffset = 0, ZOffset = 3, OrbitRadius = 7, OrbitHeight = 10, OrbitSpeed = 25,
		HemiTPEnabled = false, HemiRadius = 5000, HemiCenterY = 400, HemiShootDelay = 0.5,
		HemiAutoShoot = true, HemiAttackTime = 3, HemiVoidTime = 2, VoidSpinSpeed = 7,
		HemiTargetName = "", HemiOffsetDist = 0.5, MultiTPEnabled = false, MultiTPSpeed = 5
	},
	Visuals = {
		ESPEnabled = false, ESPInfoEnabled = false, CrosshairEnabled = false, CrosshairSpeed = 4,
		ProfileVisible = true, ProfileX = 15, ProfileY = 45, ThemeColor = "Green",
		AutoScriptLoad = true, Language = "KO"
	},
	Unloaded = false
}
