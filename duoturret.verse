using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

# Keeps TurretChar at a fixed offset behind DriverChar
RepositionTurretLoop(DriverChar:fort_character, TurretChar:fort_character)<suspends>:void=
    Offset := vector3{ X := 0.0, Y := -100.0, Z := 50.0 }

    loop:
        # Exit if either character is inactive
        if (not DriverChar.IsActive[]):
            return
        if (not TurretChar.IsActive[]):
            return

        DriverPos := DriverChar.GetTransform().Translation
        TargetPos := vector3{
            X := DriverPos.X + Offset.X,
            Y := DriverPos.Y + Offset.Y,
            Z := DriverPos.Z + Offset.Z
        }

        # Keep turret's own view rotation so they can aim freely
        TurretChar.TeleportTo(TargetPos, TurretChar.GetViewRotation())
        Sleep(0.1)

# Device: pairs players and makes Player 2 a turret; prioritises PC players via editable list
duo_turret_device := class(creative_device):

    # Populate in editor with known PC players to prioritise them as the turret
    @editable
    PCPlayers:[]player = array{}

    OnBegin<override>()<suspends>:void=
        Playspace := GetPlayspace()
        Players := Playspace.GetPlayers()

        var i:int = 0
        while (i < Players.Length - 1):
            PlayerA := Players[i]
            PlayerB := Players[i + 1]

            Driver : player = PlayerA
            Turret : player = PlayerB

            # Prefer PC player as Turret
            if (IsPCPlayer(PlayerA) and not IsPCPlayer(PlayerB)):
                Driver = PlayerB
                Turret = PlayerA
            else if (IsPCPlayer(PlayerB) and not IsPCPlayer(PlayerA)):
                Driver = PlayerA
                Turret = PlayerB

            AttachTurret(Driver, Turret)
            set i += 2

    # Membership check against editable array using index-based loop (robust)
    IsPCPlayer(P:player):logic =
    {
        var j:int = 0
        while (j < PCPlayers.Length):
            if (PCPlayers[j] = P):
                return true
            set j += 1
        return false
    }

    # Attach TurretPlayer to DriverPlayer so Turret behaves like a back-mounted gunner
    AttachTurret(DriverPlayer:player, TurretPlayer:player):void=
        if (DriverChar := DriverPlayer.GetFortCharacter[]):
            if (TurretChar := TurretPlayer.GetFortCharacter[]):

                # Freeze turret movement but allow turning (aim/shoot) and falling with driver
                TurretChar.PutInStasis(stasis_args{
                    AllowTurning := true,
                    AllowFalling := true
                })

                # Leash turret to driver (zero radii = stay exactly on driver)
                if (Leash := TurretChar.GetFortLeashable[]):
                    Leash.ClearLeash()
                    Leash.SetLeashAgent(DriverChar.GetAgent[], 0.0, 0.0)

                # Start the background repositioning loop
                spawn { RepositionTurretLoop(DriverChar, TurretChar) }
