print("[SystemTest] ทดสอบระบบ | Egg Riders Server เริ่มทำงานแล้ว")

-- Host publishes the folder after registering its remote handlers.
local shared = game:GetService("ReplicatedStorage").Shared
local names = require(shared.Net.NetworkNames)
local remotes = shared:WaitForChild(names.FolderName, 10)
local snapshot = remotes and remotes:FindFirstChild(names.Functions.ClientToServer.GetSnapshot)

if snapshot and snapshot:IsA("RemoteFunction") then
    print("[SystemTest] พบ GetSnapshot | API v" .. names.Version)
else
    warn("[SystemTest] ไม่พบ RemoteFunction GetSnapshot ภายใน 10 วินาที ตรวจสอบ Bootstrap และ Host")
end
