-- Obby automatico: pegar en un Script dentro de ServerScriptService
local Players = game:GetService("Players")

-- Si ya hay un Obby armado, se reemplaza
local viejo = workspace:FindFirstChild("Obby")
if viejo then
	viejo:Destroy()
end

local carpeta = Instance.new("Folder")
carpeta.Name = "Obby"
carpeta.Parent = workspace

local ALTURA = 50
local puntos = {}  -- checkpoint guardado de cada jugador
local inicio = CFrame.new(0, ALTURA + 4, 0)

local function bloque(tamano, posicion, color, material)
	local p = Instance.new("Part")
	p.Size = tamano
	p.Position = posicion
	p.Anchored = true
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = carpeta
	return p
end

local function jugadorDe(parte)
	return Players:GetPlayerFromCharacter(parte.Parent)
end

local function checkpoint(z)
	local c = bloque(Vector3.new(12, 1, 12), Vector3.new(0, ALTURA, z), Color3.fromRGB(0, 200, 80))
	c.Touched:Connect(function(parte)
		local jugador = jugadorDe(parte)
		if jugador then
			local nuevo = CFrame.new(0, ALTURA + 4, z)
			-- solo avanza, nunca retrocede
			if not puntos[jugador] or nuevo.Z > puntos[jugador].Z then
				puntos[jugador] = nuevo
			end
		end
	end)
end

-- Armar el recorrido: 3 niveles
local z = 0
checkpoint(z)
z += 14

local colores = {
	Color3.fromRGB(0, 170, 255),
	Color3.fromRGB(255, 200, 0),
	Color3.fromRGB(180, 80, 255),
}

for nivel = 1, 3 do
	local ancho = 8 - nivel * 1.5  -- cada nivel, bloques mas chicos
	for i = 1, 8 do
		local x = (i % 2 == 0) and 3 or -3
		bloque(Vector3.new(ancho, 1, ancho), Vector3.new(x, ALTURA, z), colores[nivel])
		z += 11
	end
	z += 3
	if nivel < 3 then
		checkpoint(z)
		z += 14
	end
end

-- Meta
local meta = bloque(Vector3.new(16, 1, 16), Vector3.new(0, ALTURA, z + 2), Color3.fromRGB(255, 215, 0), Enum.Material.Neon)
local ganadores = {}
meta.Touched:Connect(function(parte)
	local jugador = jugadorDe(parte)
	if jugador and not ganadores[jugador] then
		ganadores[jugador] = true
		local aviso = Instance.new("Message")
		aviso.Text = jugador.Name .. " completo el obby!"
		aviso.Parent = workspace
		task.delay(4, function()
			aviso:Destroy()
		end)
	end
end)

-- Lava
local lava = bloque(Vector3.new(80, 2, z + 60), Vector3.new(0, ALTURA - 15, z / 2), Color3.fromRGB(255, 60, 0), Enum.Material.Neon)
lava.Touched:Connect(function(parte)
	local humanoide = parte.Parent:FindFirstChildOfClass("Humanoid")
	if humanoide then
		humanoide.Health = 0
	end
end)

-- Pared de lava que persigue
local VELOCIDAD = 6  -- mas alto = mas dificil
local ESPERA = 3     -- segundos antes de que arranque
local VENTAJA = 25   -- distancia detras tuyo al aparecer

local pared = bloque(Vector3.new(40, 30, 2), Vector3.new(0, ALTURA, -VENTAJA), Color3.fromRGB(255, 60, 0), Enum.Material.Neon)
pared.CanCollide = false
pared.Transparency = 0.2

local paredZ = -VENTAJA
local quieta = ESPERA
local listos = {}  -- jugadores ya puestos en su checkpoint

game:GetService("RunService").Heartbeat:Connect(function(dt)
	if next(listos) == nil then
		return
	end
	if quieta > 0 then
		quieta -= dt
	else
		paredZ = math.min(paredZ + VELOCIDAD * dt, meta.Position.Z - 9)
	end
	pared.Position = Vector3.new(0, ALTURA, paredZ)

	for jugador in listos do
		local personaje = jugador.Character
		local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart")
		local humanoide = personaje and personaje:FindFirstChildOfClass("Humanoid")
		if raiz and humanoide and humanoide.Health > 0 and not ganadores[jugador] then
			if raiz.Position.Z <= paredZ + 1 then
				listos[jugador] = nil
				humanoide.Health = 0
			end
		end
	end
end)

-- Reaparecer en el ultimo checkpoint
local function preparar(jugador)
	local function aparecer(personaje)
		listos[jugador] = nil
		task.wait(0.2)
		local destino = puntos[jugador] or inicio
		personaje:PivotTo(destino)
		-- la pared vuelve atras de tu checkpoint
		paredZ = destino.Z - VENTAJA
		quieta = ESPERA
		listos[jugador] = true
	end
	jugador.CharacterAdded:Connect(aparecer)
	if jugador.Character then
		task.spawn(aparecer, jugador.Character)
	end
end

Players.PlayerAdded:Connect(preparar)
for _, jugador in Players:GetPlayers() do
	preparar(jugador)
end

Players.PlayerRemoving:Connect(function(jugador)
	puntos[jugador] = nil
	ganadores[jugador] = nil
	listos[jugador] = nil
end)
