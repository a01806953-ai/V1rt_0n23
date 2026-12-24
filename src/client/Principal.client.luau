--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local vide = require(ReplicatedStorage:WaitForChild("Vendor"):WaitForChild("vide"))
local Desfile = require(script.Parent:WaitForChild("Desfile"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local Recorrido = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Recorrido"))
local remotos = ReplicatedStorage:WaitForChild("Remotos")

local jugador = Players.LocalPlayer
local modulo = require(jugador:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")) :: any
local controles = modulo:GetControls()

local estado = vide.source(nil)

local desfile = Desfile.nuevo({
	controles = controles,
	humanoide = function()
		local personaje = jugador.Character
		return personaje and personaje:FindFirstChildOfClass("Humanoid")
	end,
	recorrido = function()
		local pasarela = workspace:FindFirstChild("Pasarela") :: BasePart?
		if not pasarela then
			return nil, nil
		end
		return Recorrido.puntos(pasarela)
	end,
	reloj = time,
	quieto = Vector3.zero,
})

vide.mount(function()
	return Interfaz.crear(vide, Config, remotos, estado)
end, jugador:WaitForChild("PlayerGui"))

remotos:WaitForChild("Estado").OnClientEvent:Connect(function(nuevo: any)
	estado(nuevo)
	-- Mientras desfilas, tu personaje camina solo y tus controles se apagan.
	desfile:actualizar(nuevo.fase == "Pasarela" and nuevo.enPasarela == jugador.UserId)
end)

task.spawn(function()
	while true do
		desfile:paso()
		task.wait(0.25)
	end
end)

remotos:WaitForChild("Listo"):FireServer()
