--!strict
-- Conecta a los jugadores y sus peticiones con la partida.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Ronda = require(Shared:WaitForChild("Ronda"))
local Espera = require(script.Parent.Espera)
local Partida = require(script.Parent.Partida)
local Mundo = require(script.Parent.Mundo)

local remotos = ReplicatedStorage:WaitForChild("Remotos")
local partida: Partida.Partida
local mundo = Mundo.nuevo(
	remotos:WaitForChild("Estado"),
	workspace:WaitForChild("Pasarela") :: BasePart,
	function(id: number)
		partida:falloRopa(id, time())
	end
)
local azar = Random.new()
partida = Partida.nueva({
	Ronda = Ronda,
	config = Config,
	azar = function(n: number)
		return azar:NextInteger(1, n)
	end,
	mundo = mundo,
})

local presentes: { [Player]: boolean } = {}

local function entrar(jugador: Player)
	if presentes[jugador] then
		return
	end
	presentes[jugador] = true
	jugador.CharacterAppearanceLoaded:Connect(function(personaje)
		local aparecio = Espera.aparicion(function()
			return personaje:IsDescendantOf(workspace)
		end, function()
			return presentes[jugador] == true and jugador.Character == personaje
		end, function()
			task.wait(0.1)
		end, 100)
		if aparecio then
			partida:reaparecio(jugador.UserId, time())
		end
	end)
	partida:entrar(jugador.UserId, jugador.DisplayName, time())
end

Players.PlayerAdded:Connect(entrar)
for _, jugador in Players:GetPlayers() do
	task.spawn(entrar, jugador)
end

Players.PlayerRemoving:Connect(function(jugador)
	presentes[jugador] = nil
	partida:salir(jugador.UserId, time())
	mundo.olvidar(jugador.UserId)
end)

-- El cliente puede mandar cualquier cosa: Partida valida cada argumento.
remotos:WaitForChild("Listo").OnServerEvent:Connect(function(jugador: Player)
	partida:listo(jugador.UserId, time())
end)
remotos:WaitForChild("Vestir").OnServerEvent:Connect(function(jugador: Player, categoria: any, prenda: any)
	partida:vestir(jugador.UserId, categoria, prenda, time())
end)
remotos
	:WaitForChild("Calificar").OnServerEvent
	:Connect(function(jugador: Player, objetivo: any, estrellas: any)
		partida:calificar(jugador.UserId, objetivo, estrellas, time())
	end)

while true do
	partida:avanzar(time())
	task.wait(0.25)
end
