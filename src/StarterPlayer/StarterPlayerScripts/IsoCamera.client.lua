-- IsoCamera (LocalScript) - locked isometric follow camera for Minute Civ
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local LOBBY_YAW = math.rad(45)
local LOBBY_ELEVATION = math.rad(35.264)
-- Match camera is a tilted north-up view (60 degrees above the map); the lobby keeps the orbiting avatar view.
local MATCH_YAW = math.rad(90)
local MATCH_ELEVATION = math.rad(60)
local DISTANCE_DEFAULT = 140
local DISTANCE_MIN = 95
local DISTANCE_MAX = 260
local FOV = 28
local LOBBY_DISTANCE = 236
local STRATEGY_PITCH_MIN = math.rad(25)
local STRATEGY_PITCH_MAX = math.rad(80)
local ORBIT_YAW_SENS = 0.006
local ORBIT_PITCH_SENS = 0.004
local MMO_WALKSPEED = 32
local MMO_JUMP_POWER = 45
local MMO_FOV = 70
local MMO_PITCH_MIN = math.rad(5)
local MMO_PITCH_MAX = math.rad(60)
local MMO_PITCH_DEFAULT = math.rad(16)
local MMO_DISTANCE = 28
local MMO_DISTANCE_MIN = 12
local MMO_DISTANCE_MAX = 70
local MMO_DISTANCE_ZOOM_STEP = 2
local STRATEGY_DISTANCE_ZOOM_STEP = 12
local SHAKE_AMOUNT = 1.4

local distance = DISTANCE_DEFAULT
local targetDistance = DISTANCE_DEFAULT
local lobbyYaw = LOBBY_YAW
local focus = Vector3.new(0, 0, 0)
local started = false
local wasLobby = false
-- Strategy camera orbit (right-drag), reset to north-up whenever a match starts.
local strategyYaw = MATCH_YAW
local strategyPitch = MATCH_ELEVATION

-- Third-person follow camera state (MMO mode): camera sits behind the avatar.
local mmoYaw = 0
local mmoPitch = MMO_PITCH_DEFAULT
local mmoDistance = MMO_DISTANCE
local mmoStarted = false

-- Right-drag orbit state, shared by strategy and MMO modes.
local orbiting = false
local orbitMode = nil
local orbitLastPos = nil

local function stopOrbit()
    orbiting = false
    orbitMode = nil
    orbitLastPos = nil
end

local function wrapAngle(a)
    return ((a + math.pi) % (math.pi * 2)) - math.pi
end

local function characterFocus()
    local char = player.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            return hrp.Position
        end
    end
    return nil
end

local function setupCharacter(char)
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        humanoid = char:WaitForChild("Humanoid", 5)
    end
    if humanoid then
        humanoid.WalkSpeed = MMO_WALKSPEED
        humanoid.JumpPower = MMO_JUMP_POWER
        humanoid.UseJumpPower = true
    end
end

player.CharacterAdded:Connect(function(char)
    task.spawn(setupCharacter, char)
end)

if player.Character then
    task.spawn(setupCharacter, player.Character)
end

UserInputService.InputChanged:Connect(function(input, gameProcessed)
    if orbiting and input.UserInputType == Enum.UserInputType.MouseMovement then
        -- Track position deltas rather than input.Delta: the mouse is free
        -- (not locked) while orbiting, and Delta is zero for some input sources.
        local pos = Vector2.new(input.Position.X, input.Position.Y)
        local delta = orbitLastPos and (pos - orbitLastPos) or Vector2.new(0, 0)
        orbitLastPos = pos
        -- Keep rotating while the right button is held, even if the cursor
        -- crosses a HUD element mid-drag.
        if orbitMode == "MMO" then
            mmoYaw = wrapAngle(mmoYaw - delta.X * ORBIT_YAW_SENS)
            mmoPitch = math.clamp(mmoPitch + delta.Y * ORBIT_PITCH_SENS, MMO_PITCH_MIN, MMO_PITCH_MAX)
        elseif orbitMode == "Strategy" then
            -- ISO offset uses (cos,sin) vs MMO (sin,cos), so the yaw sign must
            -- flip here for a right-drag to orbit the same way as the WoW camera.
            strategyYaw = wrapAngle(strategyYaw + delta.X * ORBIT_YAW_SENS)
            strategyPitch = math.clamp(strategyPitch + delta.Y * ORBIT_PITCH_SENS, STRATEGY_PITCH_MIN, STRATEGY_PITCH_MAX)
        end
        return
    end
    if gameProcessed then return end
    if input.UserInputType == Enum.UserInputType.MouseWheel then
        if camera:GetAttribute("CameraMode") == "MMO" then
            mmoDistance = math.clamp(mmoDistance - input.Position.Z * MMO_DISTANCE_ZOOM_STEP, MMO_DISTANCE_MIN, MMO_DISTANCE_MAX)
        else
            targetDistance = math.clamp(targetDistance - input.Position.Z * STRATEGY_DISTANCE_ZOOM_STEP, DISTANCE_MIN, DISTANCE_MAX)
        end
    end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.UserInputType ~= Enum.UserInputType.MouseButton2 then return end
    if gameProcessed then return end
    if camera:GetAttribute("LobbyView") == true then return end
    local mode = camera:GetAttribute("CameraMode")
    if mode == "MMO" or mode == "Strategy" then
        orbiting = true
        orbitMode = mode
        orbitLastPos = Vector2.new(input.Position.X, input.Position.Y)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        stopOrbit()
    end
end)

UserInputService.WindowFocusReleased:Connect(stopOrbit)
camera:GetAttributeChangedSignal("CameraMode"):Connect(stopOrbit)
camera:GetAttributeChangedSignal("LobbyView"):Connect(stopOrbit)

RunService.RenderStepped:Connect(function(dt)
    local mmoMode = camera:GetAttribute("CameraMode") == "MMO"
    if not mmoMode then
        if camera.CameraType ~= Enum.CameraType.Scriptable then
            camera.CameraType = Enum.CameraType.Scriptable
        end
        if math.abs(camera.FieldOfView - FOV) > 0.1 then
            camera.FieldOfView = FOV
        end
    end

    local shakeUntil = tonumber(camera:GetAttribute("ShakeUntil")) or 0
    local shakeOffset = Vector3.new(0, 0, 0)
    if os.clock() < shakeUntil then
        shakeOffset = Vector3.new((math.random() - 0.5) * SHAKE_AMOUNT, (math.random() - 0.5) * SHAKE_AMOUNT, (math.random() - 0.5) * SHAKE_AMOUNT)
    end

    local lobbyMode = camera:GetAttribute("LobbyView") == true
    if lobbyMode then
        wasLobby = true
        started = false
        lobbyYaw += dt * 0.10
        local d = LOBBY_DISTANCE + math.sin(os.clock() * 0.4) * 8
        local dir = Vector3.new(
            math.cos(LOBBY_ELEVATION) * math.cos(lobbyYaw),
            math.sin(LOBBY_ELEVATION),
            math.cos(LOBBY_ELEVATION) * math.sin(lobbyYaw)
        )
        local lobbyFocus = Vector3.new(0, 2, 0)
        camera.CFrame = CFrame.lookAt(lobbyFocus + dir * d + shakeOffset, lobbyFocus)
        return
    end

    if wasLobby then
        wasLobby = false
        started = false
        strategyYaw = MATCH_YAW
        strategyPitch = MATCH_ELEVATION
        stopOrbit()
    end

    if mmoMode then
        if camera.CameraType ~= Enum.CameraType.Scriptable then
            camera.CameraType = Enum.CameraType.Scriptable
        end
        if math.abs(camera.FieldOfView - MMO_FOV) > 0.1 then
            camera.FieldOfView = MMO_FOV
        end
        local char = player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            if not mmoStarted then
                local look = hrp.CFrame.LookVector
                mmoYaw = math.atan2(-look.X, -look.Z)
                mmoPitch = MMO_PITCH_DEFAULT
                mmoStarted = true
            end
            local focusPos = hrp.Position + Vector3.new(0, 2.2, 0)
            local cp = math.cos(mmoPitch)
            local offset = Vector3.new(math.sin(mmoYaw) * cp, math.sin(mmoPitch), math.cos(mmoYaw) * cp) * mmoDistance
            camera.CFrame = CFrame.lookAt(focusPos + offset, focusPos)
        end
        return
    end
    mmoStarted = false

    local target = characterFocus()
    if target then
        if not started then
            focus = target
            started = true
        else
            focus = focus:Lerp(target, math.clamp(dt * 8, 0, 1))
        end
    end

    distance = distance + (targetDistance - distance) * math.clamp(dt * 6, 0, 1)
    local cp = math.cos(strategyPitch)
    local dir = Vector3.new(cp * math.cos(strategyYaw), math.sin(strategyPitch), cp * math.sin(strategyYaw))
    camera.CFrame = CFrame.lookAt(focus + dir * distance + shakeOffset, focus)
end)
