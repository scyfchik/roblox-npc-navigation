local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local Navigator = {}
Navigator.__index = Navigator

function Navigator.new(model, options)
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    assert(humanoid and root and root:IsA("BasePart"), "NPC needs a Humanoid and root")
    options = options or {}
    local self = setmetatable({Model = model, Humanoid = humanoid, Root = root,
        Agent = options.Agent or {AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 5},
        Interval = options.RepathInterval or 1.5, Generation = 0, RequestedAt = -math.huge,
        Status = "Idle", LastPosition = root.Position, StuckTime = 0}, Navigator)
    self.Connection = RunService.Heartbeat:Connect(function(dt) self:Step(dt) end)
    return self
end

function Navigator:SetGoal(goal)
    assert(typeof(goal) == "Vector3", "Expected a Vector3")
    if self.Destroyed then return end
    self.Generation += 1
    self.Goal, self.Path, self.Index = goal, nil, nil
    self.RequestedAt, self.StuckTime, self.Status = -math.huge, 0, "Moving"
    self.LastPosition = self.Root.Position
    self.Humanoid:MoveTo(self.Root.Position)
end

function Navigator:RequestPath()
    if self.Computing or not self.Goal or self.Destroyed then return end
    self.Computing = true
    self.RequestedAt = os.clock()
    local generation, from, goal = self.Generation, self.Root.Position, self.Goal
    task.spawn(function()
        local path
        local ok, waypoints = pcall(function()
            path = PathfindingService:CreatePath(self.Agent)
            path:ComputeAsync(from, goal)
            if path.Status == Enum.PathStatus.Success then return path:GetWaypoints() end
        end)
        if path then path:Destroy() end
        if not ok then waypoints = nil end
        self.Computing = false
        if self.Destroyed or generation ~= self.Generation or not self.Root.Parent or not self.Humanoid.Parent then return end
        if waypoints and #waypoints > 0 then
            self.Path, self.Index = waypoints, math.min(2, #waypoints)
            self.Status = "Moving"
        else
            self.Path, self.Index = nil, nil
            self.Status = "NoPath"
            self.Humanoid:MoveTo(self.Root.Position)
        end
    end)
end

function Navigator:Step(dt)
    if self.Destroyed or not self.Model.Parent or not self.Root.Parent or not self.Humanoid.Parent or self.Humanoid.Health <= 0 then
        self:Destroy()
        return
    end
    if not self.Goal then return end
    if os.clock() - self.RequestedAt >= self.Interval then self:RequestPath() end
    local waypoint = self.Path and self.Path[self.Index]
    if not waypoint then return end
    local delta = self.Root.Position - waypoint.Position
    if Vector3.new(delta.X, 0, delta.Z).Magnitude < 2.5 and math.abs(delta.Y) < 5 then
        self.Index += 1
        waypoint = self.Path[self.Index]
        if not waypoint then
            self:Stop("Arrived")
            return
        end
    end
    if waypoint.Action == Enum.PathWaypointAction.Jump then self.Humanoid.Jump = true end
    self.Humanoid:MoveTo(waypoint.Position)
    if (self.Root.Position - self.LastPosition).Magnitude < 0.02 then
        self.StuckTime += dt
        if self.StuckTime > 2 then
            self.RequestedAt = -math.huge
            self.StuckTime = 0
        end
    else
        self.StuckTime = 0
    end
    self.LastPosition = self.Root.Position
end

function Navigator:Stop(status)
    self.Generation += 1
    self.Goal, self.Path, self.Index = nil, nil, nil
    self.Status = status or "Idle"
    if self.Root.Parent and self.Humanoid.Parent then self.Humanoid:MoveTo(self.Root.Position) end
end

function Navigator:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true
    self:Stop("Destroyed")
    if self.Connection then self.Connection:Disconnect(); self.Connection = nil end
end

return Navigator
