script_name('PointsNews')
script_author("Serhiy_Rubin")
local samp = require 'samp.events'
local A = { mass = { }, mass1 = {}, activation = false, up = false }

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end
	sampRegisterChatCommand("points", ac)
	Dxut1 = dxutCreateDialog("")
	dxutSetDialogVisible(Dxut1, false)
	X, Y = getScreenResolution()
	dxutSetDialogPos(Dxut1, ((X / 2) - 175), ((Y / 2) - 100), 370, 200)
	dxutAddListbox(Dxut1, 0, 0, 0, 370, 200)
	dxutAddButton(Dxut1, 1, "+", 0, 200, 35, 35)
	dxutAddButton(Dxut1, 2, "-", 37, 200, 35, 35)
	dxutAddButton(Dxut1, 3, "Скрыть курсор", 74, 200, 142, 35)
	dxutAddButton(Dxut1, 5, "Помощь", 217, 200, 75, 35)
	dxutAddButton(Dxut1, 4, "Закрыть", 292, 200, 80, 35)
	dxutEnableDialogCaption(Dxut1, 0)
	lua_thread.create(Control)
	while true do
		wait(0)
		if dxutIsDialogVisible(Dxut1) and sampIsCursorActive() and not isKeyDown(4) then
			result, event, id = dxutPopEvent(Dxut1)
			if result then
				if event == 1793 then
					local element, listcount = dxutGetListboxSelectedItemAndCount(Dxut1, 0)
					if element ~= -1 then
						local A1, A2, A3 = string.match(A.mass1[element - 1], "%[(%d+)%] %[(.*)%] %[(%d+)%]")
						setClipboardText(string.gsub(A2, "_", ' '))
					end	
				end
				if event == 257 then
				local element, listcount = dxutGetListboxSelectedItemAndCount(Dxut1, 0)
					if element ~= -1 then
						if id == 1 then
							local A1, A2, A3 = string.match(A.mass1[element - 1], "%[(%d+)%] %[(.*)%] %[(%d+)%]")
							A3 = A3 + 1
							A.mass[A2] = A3
							A.up = true
						end
						if id == 2 then
							local A1, A2, A3 = string.match(A.mass1[element - 1], "%[(%d+)%] %[(.*)%] %[(%d+)%]")
							if tonumber(A3) > 0 then
								A3 = A3 - 1
								A.mass[A2] = A3
								A.up = true
							end
						end
	 				end
					if id == 3 then sampToggleCursor(false) end
					if id == 4 then ac() end
					if id == 5 then
						ac()
						local text = "{FFFFFF}Скрипт создан для фракции News на сервере Samp-Rp.\nС его помощью можно вести счет баллов в эфире.\nВ списке появляются только те игроки, которые присылали СМС в студию.\n\n*Колёсико мыши + N > Показать/скрыть окно.\n*Команда /points > Показать/скрыть окно.\n*Команда /points clear > Очистить список.\n*Колёсико мыши > Показать/скрыть курсор мыши.\n*Двойной клик по нику в списке копирует его без подчеркивания.\n\t\t\t\t\t\t\tАвтор: Serhiy_Rubin\n\t\t\t\t\t\t\tvk.com/club161589495\n\t\t\t\t\t\t\tvk.com/id353828351"
						sampShowDialog(0, "Помощь", text, "Закрыть", "", 0)
					end
				end
			end
		end
		if A.up then
			A.up = false
			dxutDeleteControl(Dxut1, 0)
			dxutAddListbox(Dxut1, 0, 0, 0, 370, 200)
			A.mass1 = {}
			local l = -1
	        for id = 0, 1000 do
	            local _, myid = sampGetPlayerIdByCharHandle(PLAYER_PED)
	            if sampIsPlayerConnected(id) or id == myid then
	                local name = sampGetPlayerNickname(id)
	                if A.mass[name] ~= nil then
						A.mass1[l] = string.format("[%s] [%s] [%s]", id, name, A.mass[name]) 
						dxutListboxInsertItem(Dxut1, 0, A.mass1[l], l, -1)
						l = l + 1
	            	end
	            end
	        end
		end
	end
end

function Control()
	while true do
		wait(0)
		if isKeyDown(4) and wasKeyPressed(78) then ac() end
		if dxutIsDialogVisible(Dxut1) and wasKeyPressed(4) and not isKeyDown(78) then sampToggleCursor(not sampIsCursorActive()) end
		if isKeyDown(1) and dxutIsDialogVisible(Dxut1) and sampIsCursorActive() then
			local X, Y = getCursorPos()
			local dX, dY, sX, sY = dxutGetDialogPosAndSize(Dxut1)
			if X > dX and Y > dY and (dX + sX) > X and (dY + sY) > Y then
				repeat
				wait(0)
				local XX, YY = getCursorPos()
				dxutSetDialogPos(Dxut1, (XX - (X - dX)), (YY - (Y - dY)), sX, sY)
				until not isKeyDown(1)
			end
		end
	end
end

function ac(param)
local CMD = true
if param == nil then param = "" end
	if CMD and param == "clear" then
		CMD = false
		A.mass = {}
		A.mass1 = {}
		A.up = true 
	end
	if CMD then
		CMD = false
		A.activation = not A.activation
		lua_thread.create(function()
	        repeat wait(0) until not sampIsChatInputActive()
			sampToggleCursor(A.activation)
			dxutSetDialogVisible(Dxut1, A.activation)
    	end)
	end
end

function samp.onServerMessage(color, message)
	if string.find(message, " NEWS SMS: (.*). Отправитель: (.*)") then
		local A1, A2, A3 = string.match(message, " NEWS SMS: (.*). Отправитель: (.*)%[(%d+)%]")
		if A.mass[A2] == nil then A.mass[A2] = 0 A.up = true end
	end
end