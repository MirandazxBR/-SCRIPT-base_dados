-- [SERVER-SIDE] base_dados/save_system.lua
local ID_MINIMO = 5000

-- 1. GERADOR DE ID (XML)
function gerarNovoID()
    local xml = xmlLoadFile("contador_ids.xml")
    if not xml then
        xml = xmlCreateFile("contador_ids.xml", "ids")
        local node = xmlCreateChild(xml, "contador") 
        xmlNodeSetAttribute(node, "valor", tostring(ID_MINIMO))
        xmlSaveFile(xml)
    end
    local node = xmlFindChild(xml, "contador", 0)
    local ultimoID = tonumber(xmlNodeGetAttribute(node, "valor")) or ID_MINIMO
    local proximoID = ultimoID + 1
    xmlNodeSetAttribute(node, "valor", tostring(proximoID))
    xmlSaveFile(xml)
    xmlUnloadFile(xml)
    return ultimoID
end

-- 2. CARREGAR DADOS
function carregarDados(p, conta)
    if not p or not conta or isGuestAccount(conta) then return end

    -- ID e Localização
    local idSalvo = getAccountData(conta, "player:id_fixo") or gerarNovoID()
    setAccountData(conta, "player:id_fixo", idSalvo)
    setElementData(p, "id:fixo", tonumber(idSalvo))
    setElementData(p, "ID", tonumber(idSalvo))

    local posData = getAccountData(conta, "p:posicao")
    local skinSalva = getAccountData(conta, "p:skin") or 0
    if posData then
        local pos = fromJSON(posData)
        spawnPlayer(p, pos[1], pos[2], pos[3], pos[4], skinSalva)
    else
        spawnPlayer(p, 1180.4, -1325.7, 13.5, 0, skinSalva)
    end
    setCameraTarget(p, p)

    -- STATUS DA HUD (Nomes idênticos ao seu script)
    setElementData(p, "hunger", tonumber(getAccountData(conta, "p:fome") or 100))
    setElementData(p, "thirst", tonumber(getAccountData(conta, "p:sede") or 100))
    setElementData(p, "temperature", tonumber(getAccountData(conta, "p:temp") or 36.6))
    setElementData(p, "virus", tonumber(getAccountData(conta, "p:virus") or 0))
    
    -- ESTADOS (Sangramento)
    local sangrando = getAccountData(conta, "p:sangrando") == "true" and true or false
    setElementData(p, "bleeding", sangrando)

    -- ATRIBUTOS FÍSICOS
    setPlayerMoney(p, tonumber(getAccountData(conta, "p:dinheiro") or 500))
    setElementHealth(p, tonumber(getAccountData(conta, "p:vida") or 100))
    setPedArmor(p, tonumber(getAccountData(conta, "p:colete") or 0))

    -- ARMAS
    local armas = getAccountData(conta, "p:armas")
    if armas then
        for _, v in ipairs(fromJSON(armas)) do giveWeapon(p, v[1], v[2]) end
    end
end

-- 3. SALVAR DADOS
function salvarDados(p)
    local conta = getPlayerAccount(p)
    if not p or isGuestAccount(conta) then return end
    
    -- Posição
    local x, y, z = getElementPosition(p)
    local _, _, r = getElementRotation(p)
    setAccountData(conta, "p:posicao", toJSON({x, y, z, r}))
    setAccountData(conta, "p:skin", getElementModel(p))

    -- Status HUD
    setAccountData(conta, "p:fome", getElementData(p, "hunger") or 100)
    setAccountData(conta, "p:sede", getElementData(p, "thirst") or 100)
    setAccountData(conta, "p:temp", getElementData(p, "temperature") or 36.6)
    setAccountData(conta, "p:virus", getElementData(p, "virus") or 0)
    setAccountData(conta, "p:sangrando", tostring(getElementData(p, "bleeding") or false))

    -- Atributos
    setAccountData(conta, "p:dinheiro", getPlayerMoney(p))
    setAccountData(conta, "p:vida", getElementHealth(p))
    setAccountData(conta, "p:colete", getPedArmor(p))
    
    -- Armas
    local armas = {}
    for i = 1, 12 do
        local arma = getPedWeapon(p, i)
        local muni = getPedTotalAmmo(p, i)
        if arma > 0 and muni > 0 then table.insert(armas, {arma, muni}) end
    end
    setAccountData(conta, "p:armas", toJSON(armas))
end

-- EVENTOS
addEventHandler("onPlayerLogin", root, function(_, conta) setTimer(carregarDados, 500, 1, source, conta) end)
addEventHandler("onPlayerQuit", root, function() salvarDados(source) end)
addEventHandler("onResourceStop", resourceRoot, function()
    for _, p in ipairs(getElementsByType("player")) do salvarDados(p) end
end)