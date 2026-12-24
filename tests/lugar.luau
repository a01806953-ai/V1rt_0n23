--!strict
-- Revisa el lugar ya construido: lune run tests/lugar build/desfile.rbxl
-- Rojo descarta en silencio algunas propiedades al escribir .rbxl.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local juego = roblox.deserializePlace(fs.readFile(process.args[1]))
local fallos = {}

local function revisar(condicion: boolean, mensaje: string)
	if not condicion then
		table.insert(fallos, mensaje)
	end
end

local mundo = juego:GetService("Workspace")
for nombre, esperada in
	{
		Piso = roblox.Vector3.new(0, -0.5, 0),
		Pasarela = roblox.Vector3.new(0, 0.5, 0),
		SpawnLocation = roblox.Vector3.new(24, 0.5, 0),
	}
do
	local pieza = mundo:FindFirstChild(nombre)
	revisar(pieza ~= nil, `falta {nombre}`)
	if pieza then
		local posicion = pieza.CFrame.Position
		revisar(posicion == esperada, `{nombre} está en {posicion} y no en {esperada}`)
	end
end

local interfaz = juego:FindFirstChild("StarterGui")
revisar(
	interfaz ~= nil and interfaz.ScreenOrientation == roblox.Enum.ScreenOrientation.LandscapeSensor,
	"la pantalla no está fija en horizontal"
)

for _, fallo in fallos do
	print("FAILED " .. fallo)
end
if #fallos > 0 then
	process.exit(1)
end
print("el lugar está bien")
