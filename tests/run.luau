--!strict
-- Corre cada archivo de tests/specs. Se ejecuta desde la raíz: lune run tests/run
local fs = require("@lune/fs")
local process = require("@lune/process")

local pasaron, fallaron = 0, 0
local fallos = {}

-- Una prueba que se queda suspendida cuenta como fallo.
local function correr(prueba: () -> ()): (boolean, string)
	local hilo = coroutine.create(prueba)
	local ok, err = coroutine.resume(hilo)
	if not ok then
		return false, tostring(err)
	end
	if coroutine.status(hilo) ~= "dead" then
		return false, "la prueba se suspendió y no terminó"
	end
	return true, ""
end

local nombres = fs.readDir("tests/specs")
table.sort(nombres)
for _, nombre in nombres do
	if string.match(nombre, "%.luau$") then
		local pruebas = require("./specs/" .. string.gsub(nombre, "%.luau$", ""))
		for _, prueba in pruebas do
			local ok, err = correr(prueba.run)
			if ok then
				pasaron += 1
			else
				fallaron += 1
				table.insert(fallos, `{nombre} :: {prueba.name}\n    {err}`)
			end
		end
	end
end

print(`{pasaron} passed, {fallaron} failed`)
for _, linea in fallos do
	print("FAILED " .. linea)
end
if fallaron > 0 then
	process.exit(1)
end
