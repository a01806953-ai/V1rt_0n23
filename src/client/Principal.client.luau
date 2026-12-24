--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local vide = require(ReplicatedStorage:WaitForChild("Vendor"):WaitForChild("vide"))
local Interfaz = require(script.Parent:WaitForChild("Interfaz"))
local remotos = ReplicatedStorage:WaitForChild("Remotos")

local jugador = Players.LocalPlayer
local modulo = require(jugador:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")) :: any
local controles = modulo:GetControls()

local estado = vide.source(nil)
local desfilando = false

vide.mount(function()
	return Interfaz.crear(vide, Config, remotos, estado)
end, jugador:WaitForChild("PlayerGui"))

remotos:WaitForChild("Estado").OnClientEvent:Connect(function(nuevo: any)
	estado(nuevo)
	-- Mientras desfilas, el servidor mueve tu personaje y tus controles se apagan.
	local ahora = nuevo.fase == "Pasarela" and nuevo.enPasarela == jugador.UserId
	if ahora ~= desfilando then
		desfilando = ahora
		if ahora then
			controles:Disable()
		else
			controles:Enable()
		end
	end
end)

remotos:WaitForChild("Listo"):FireServer()
